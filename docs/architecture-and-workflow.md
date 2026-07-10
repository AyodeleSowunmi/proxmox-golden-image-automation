# Architecture and Workflow

## Scope

This repository contains sanitized examples from a Proxmox homelab workflow for building reusable Linux templates and performing first-boot configuration with Cloud-Init.

The public implementation focuses on:

- Proxmox template metadata
- Cloud-Init NoCloud orchestration
- guest DNS configuration
- one-time DNS registration over SSH
- CoreDNS static and dynamic zone separation
- validation evidence and known limitations

Environment-specific and proprietary software bootstrap logic is intentionally excluded.

## Architecture

```text
Proxmox template
      |
      | clone
      v
Linux virtual machine
      |
      | Cloud-Init / NoCloud
      v
First-boot orchestration
      |
      +--> Configure guest DNS
      |
      +--> Register hostname and IPv4 address
                 |
                 | SSH using a per-template key
                 v
          Dedicated registration account
                 |
                 | narrowly scoped sudo command
                 v
          Server-side registration script
                 |
                 +--> validate hostname
                 +--> validate IPv4 address
                 +--> restrict reverse updates
                 |    to the managed subnet
                 +--> update or create A record
                 +--> update or create PTR record
                 +--> reload CoreDNS
```

## Proxmox Template Configuration

The inspected templates use Proxmox Cloud-Init metadata so clones receive a consistent initial configuration.

The relevant template properties include:

- genuine Proxmox template status
- a Cloud-Init drive
- DHCP networking through `ipconfig0`
- a configured DNS server
- a configured DNS search domain
- an injected public SSH key
- QEMU guest-agent enablement
- a reusable base disk

See [the sanitized template configuration](../examples/proxmox/template-config.txt).

## First-Boot Orchestration

Cloud-Init invokes the guest-side actions in this order:

1. configure guest DNS;
2. register the hostname and current IPv4 address;
3. optionally invoke an environment-specific service bootstrap.

The public example omits the optional bootstrap implementation.

Each supporting action is deliberately non-fatal. A DNS or bootstrap failure does not prevent the instance from completing its first boot.

See [the Cloud-Init example](../examples/cloud-init/first-boot.yaml).

## Guest DNS Configuration

The public DNS configuration script demonstrates the NetworkManager-based implementation used by the directly inspected RHEL clones.

It:

1. confirms that `nmcli` is available;
2. identifies the first active non-loopback connection;
3. disables DNS values received automatically for that connection;
4. sets the intended DNS servers;
5. sets the DNS search domain;
6. reapplies the connection.

This script is not presented as a universal implementation for every Linux networking stack.

See [`configure-guest-dns.sh`](../scripts/configure-guest-dns.sh).

## DNS Registration Client

The guest-side registration client:

1. waits for a default route;
2. derives the default-route interface;
3. obtains the current IPv4 address from that interface;
4. determines the short hostname;
5. refreshes the registration server entry in `known_hosts`;
6. connects over SSH using a dedicated account and per-template key;
7. invokes the server-side registration command;
8. reports failure without failing the overall provisioning sequence.

The client performs registration when Cloud-Init first runs. It is not a continuous DNS reconciliation service.

See [`register-dns-client.sh`](../scripts/register-dns-client.sh).

## Server-Side Registration

The server-side registration script accepts:

```text
<hostname> <ipv4-address>
```

It then:

1. validates that both arguments are present;
2. restricts the hostname to a simple DNS-label format;
3. validates the IPv4 address format;
4. rejects reverse updates outside the managed subnet;
5. updates or appends the forward A record;
6. updates or appends the reverse PTR record for the submitted address;
7. reloads or restarts CoreDNS.

See [`register-dns-server.sh`](../scripts/register-dns-server.sh).

## CoreDNS Zone Structure

CoreDNS loads parent forward and reverse zone files.

Each parent file uses `$INCLUDE` directives to separate:

- manually managed static records;
- records written by the registration workflow.

```text
forward-zone.db
├── db.example.internal.static
└── db.example.internal.dynamic

reverse-zone.db
├── db.192.0.2.rev.static
└── db.192.0.2.rev.dynamic
```

This keeps automation-written records separate from records intended for manual administration.

See the [sanitized CoreDNS examples](../examples/coredns/).

## Runtime Requirements

The reference implementation assumes Linux systems with:

- Bash;
- `ip` from iproute2;
- OpenSSH client tools;
- `awk`, `grep`, `sed`, `mktemp`, and standard GNU core utilities;
- NetworkManager and `nmcli` for the published guest DNS script;
- `flock` on the registration server;
- CoreDNS managed by systemd.

The guest DNS example is intentionally NetworkManager-specific. Other networking stacks require a different DNS configuration implementation.

## Deployment Integration

The published files are reference artifacts and are not installed automatically by this repository.

A working deployment requires:

1. installing `configure-guest-dns.sh` and `register-dns-client.sh` under `/usr/local/sbin/` in the source VM before it is converted to a template;
2. installing `register-dns-server.sh` under `/usr/local/sbin/` on the CoreDNS server;
3. creating the expected static and dynamic zone files;
4. configuring CoreDNS to load the parent zone files;
5. providing the Cloud-Init configuration as template-side or Proxmox custom user-data;
6. configuring the registration account, SSH key authorization, and scoped sudo rule separately.

The sanitized Proxmox configuration example shows the template metadata observed in the live environment. It does not include a `cicustom` entry because the inspected templates stored the first-boot configuration inside the guest image rather than referencing the published YAML directly.

## Security Boundary

The live design uses:

- a dedicated registration account;
- per-template SSH keys;
- a passwordless sudo rule limited to the server-side registration command;
- server-side argument validation;
- a managed-subnet restriction for PTR updates.

These controls reduce the privileges required by the registration client.

The SSH account itself was not fully hardened in the inspected environment. The remaining gaps are documented in [Known Limitations](known-limitations.md).

## Validation Scope

Five genuine template configurations were inspected:

- RHEL 9
- RHEL 8
- Ubuntu 24.04
- Ubuntu 22.04
- Rocky Linux 9

RHEL 9 and RHEL 8 clones were also booted and inspected directly.

See [Validation](validation.md) for the exact coverage.

## Operational Boundaries

The implementation is intentionally described as first-boot automation rather than lifecycle management.

It does not currently provide:

- continuous DHCP-to-DNS reconciliation;
- automatic removal of PTR records for previous addresses;
- automatic record removal when a VM is deleted;
- automatic dynamic-to-static promotion;
- comprehensive SSH account hardening.

See [Known Limitations](known-limitations.md).
