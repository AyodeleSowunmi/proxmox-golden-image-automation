# Proxmox Linux Template Automation

Sanitized Bash, Cloud-Init, Proxmox, and CoreDNS examples for reusable Linux templates and first-boot DNS registration.

## Overview

This repository documents and exposes a focused homelab workflow for:

- building reusable Linux templates in Proxmox;
- applying first-boot configuration through Cloud-Init;
- configuring guest DNS;
- registering a hostname and current IPv4 address in CoreDNS;
- separating static and automation-written DNS records;
- recording validation coverage and implementation limitations.

The repository is intentionally limited in scope. It is not a complete virtual machine lifecycle-management platform or a continuous DNS synchronization service.

## Repository Contents

### Implementation

- [`scripts/configure-guest-dns.sh`](scripts/configure-guest-dns.sh)

  NetworkManager-based guest DNS configuration used by the directly inspected RHEL clones.

- [`scripts/register-dns-client.sh`](scripts/register-dns-client.sh)

  First-boot client that discovers the default-route interface and current IPv4 address, then submits registration over SSH.

- [`scripts/register-dns-server.sh`](scripts/register-dns-server.sh)

  Server-side registration logic for validating input and updating CoreDNS A and PTR records.

- [`tests/test-register-dns-server.sh`](tests/test-register-dns-server.sh)

  Lightweight Linux test covering record updates, input validation, managed-subnet restrictions, and the documented stale-PTR behavior.

### Configuration Examples

- [Cloud-Init first-boot orchestration](examples/cloud-init/first-boot.yaml)
- [Sanitized Proxmox template configuration](examples/proxmox/template-config.txt)
- [CoreDNS configuration and zone examples](examples/coredns/)

### Documentation

- [Architecture and Workflow](docs/architecture-and-workflow.md)
- [Validation](docs/validation.md)
- [Known Limitations](docs/known-limitations.md)
- [Case Study: Migrating from `.local` to `.internal`](docs/case-study-local-domain-migration.md)

## Core Workflow

```text
Proxmox template
      |
      | clone
      v
Linux virtual machine
      |
      | Cloud-Init / NoCloud
      v
Configure guest DNS
      |
      v
Register hostname and IPv4 address over SSH
      |
      v
Validate and update CoreDNS A/PTR records
```

Registration is deliberately non-fatal. A DNS registration failure does not prevent the instance from completing its first boot.

## Validation Summary

The workflow was validated against five Proxmox template configurations in the source homelab environment:

- RHEL 9
- RHEL 8
- Ubuntu 24.04
- Ubuntu 22.04
- Rocky Linux 9

RHEL 9 and RHEL 8 clones were also booted and inspected directly. Both completed Cloud-Init through the NoCloud datasource without reported errors and used the expected DNS configuration.

The repository documents the validation scope and results using sanitized examples rather than publishing environment-specific command output.

See [Validation](docs/validation.md) for the exact coverage.

## Known Boundaries

The current implementation:

- performs registration during the first Cloud-Init run;
- does not continuously reconcile DHCP and DNS;
- does not automatically remove a PTR record associated with a previous address;
- does not automatically remove records when a VM is deleted;
- uses a dedicated registration account and narrow sudo rule, but does not claim complete SSH account hardening.

See [Known Limitations](docs/known-limitations.md).

## Technologies

- Proxmox VE
- Cloud-Init / NoCloud
- CoreDNS
- Linux
- Bash
- SSH
- DHCP
- DNS
- NetworkManager
- QEMU guest agent

## Security and Sanitization

The public examples replace or omit:

- private keys and credentials;
- internal hostnames and addresses;
- storage identifiers;
- UUIDs and MAC addresses;
- proprietary software repositories;
- enrollment tokens;
- internal endpoints;
- vendor-specific bootstrap implementation.

The example addresses use the documentation subnet `192.0.2.0/24` and the example domain `example.internal`.

## Project Scope

This repository focuses on inspectable evidence for first-boot Linux template automation and DNS registration.

Environment-specific software bootstrap logic, PKI implementation, and broader homelab services are intentionally kept outside this repository.
