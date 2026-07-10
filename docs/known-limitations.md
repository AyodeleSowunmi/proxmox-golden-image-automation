# Known Limitations

This project intentionally documents the current implementation as it exists rather than presenting it as a complete lifecycle-management system.

## First-Boot Registration

DNS registration is designed for the first Cloud-Init run.

It is not a continuous DNS synchronization service. If a virtual machine receives a different DHCP address later, the registration workflow does not run automatically.

## Stale PTR Records

The server-side registration script updates:

- the A record associated with the submitted hostname;
- the PTR record associated with the submitted IP address.

It does not remove a PTR record associated with a previous address.

For example, if a host moves from one DHCP address to another and registration runs again:

- the A record is updated to the new address;
- a PTR record is created or updated for the new address;
- the PTR record for the old address can remain.

This can result in more than one PTR record referring to the same hostname.

## Registration Is Non-Fatal

DNS registration failure does not fail the overall first-boot provisioning sequence.

This improves provisioning resilience when the DNS service is unavailable, but it also means a successfully booted instance may require later registration or troubleshooting.

## DHCP Is Not Reconciled Continuously

The workflow discovers the address assigned at registration time. It does not monitor DHCP lease changes or reconcile DNS records continuously.

## Manual Lifecycle Operations

Record promotion and decommissioning are separate administrative operations.

They are not automatically triggered by:

- virtual machine deletion;
- virtual machine shutdown;
- DHCP address changes;
- template cloning;
- instance renaming.

## SSH Trust Model

The client refreshes the registration server's `known_hosts` entry before connecting.

This avoids embedding a stale server host key in a reusable template, but automatically accepting the currently presented key does not provide the same server-identity assurance as a separately verified pinned key or SSH certificate authority.

## Registration Account Hardening

The live environment uses a dedicated registration account, per-template SSH keys, and a narrowly scoped passwordless sudo rule for the server-side registration command.

Additional SSH account restrictions are still possible, including:

- disabling password authentication for the account;
- disabling TTY allocation;
- disabling TCP forwarding;
- disabling X11 forwarding;
- restricting the account to a forced command.

These controls are not presented as already implemented.

## Public Repository Scope

Environment-specific and proprietary software bootstrap logic is intentionally excluded.

The public repository focuses on:

- Proxmox template configuration;
- Cloud-Init first-boot orchestration;
- guest DNS configuration;
- SSH-based DNS registration;
- CoreDNS zone organization;
- validation evidence and operational limitations.
