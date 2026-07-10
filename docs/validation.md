# Validation

This document separates verified template configuration from direct guest validation.

The examples in this repository are sanitized. Environment-specific identifiers, addresses, storage names, SSH keys, and UUIDs have been replaced.

## Validation Matrix

| Target | Genuine Proxmox template | Cloud-Init metadata inspected | Existing clone inherits metadata | Clone boot inspected | Cloud-Init completed without errors | Guest DNS inspected |
|---|---:|---:|---:|---:|---:|---:|
| RHEL 9 | Yes | Yes | Yes | Yes | Yes | Yes |
| RHEL 8 | Yes | Yes | Yes | Yes | Yes | Yes |
| Ubuntu 24.04 | Yes | Yes | Yes | No | No | No |
| Ubuntu 22.04 | Yes | Yes | Yes | No | No | No |
| Rocky Linux 9 | Yes | Yes | Yes | No | No | No |

## Proxmox Template Checks

The five inspected templates contained:

- `template: 1`
- a Cloud-Init drive
- `ipconfig0: ip=dhcp`
- a configured DNS server
- a configured search domain
- QEMU guest-agent enablement
- a Linux guest type
- a reusable base disk

See [the sanitized Proxmox configuration example](../examples/proxmox/template-config.txt).

## Direct Clone Validation

RHEL 9 and RHEL 8 clones were booted and inspected directly.

Both clones:

- received an IPv4 address through DHCP;
- used the expected fully qualified hostname;
- reported `DataSourceNoCloud`;
- reported Cloud-Init status `done`;
- reported no Cloud-Init errors;
- used the configured DNS search domain;
- used the intended internal DNS server and fallback resolver.

## DNS Registration Validation

For the inspected RHEL clones:

- the client derived the interface from the default route;
- the client detected the current IPv4 address;
- registration submitted the short hostname and address over SSH;
- CoreDNS returned the registered forward record.

The tests also exposed limitations documented in [Known Limitations](known-limitations.md).

## Repository Test

[`tests/test-register-dns-server.sh`](../tests/test-register-dns-server.sh) provides a fixture-based Linux test for the sanitized server-side registration script.

It checks:

- hostname normalization;
- A-record updates;
- PTR creation for the submitted address;
- the documented stale-PTR behavior;
- rejection of invalid IPv4 addresses;
- rejection of invalid hostnames;
- rejection of addresses outside the managed subnet.

The test requires Linux utilities including `flock`. On unsupported systems such as the default macOS environment, it exits with a clear `SKIP` result rather than reporting a false failure.

## Not Counted as Validated

The following are intentionally excluded from the validation matrix:

- Debian 13, because the inspected system was not a genuine Proxmox template and had no Proxmox Cloud-Init metadata.
- SUSE Leap, because no current live validation evidence was collected.
- Optional vendor-specific software bootstrap, because its proprietary implementation is intentionally excluded from this public repository.
