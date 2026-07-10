# Proxmox Linux Template Automation

Sanitized Bash, Cloud-Init, Proxmox, and CoreDNS examples for reusable
Linux templates and first-boot DNS registration.

## Why I Built This

This project started when I joined NXLog and needed my own lab
environment for testing, troubleshooting, and reproducing technical
issues.

I built a Proxmox-based homelab where I could create Linux and Windows
virtual machines, test different configurations, and better understand
the types of environments I was supporting.

As the lab grew, I started creating more virtual machines for different
tests and troubleshooting scenarios. Over time, I noticed I was
repeating the same setup work whenever I needed a new system.

Instead of continuing with manual configuration, I started looking at
ways to make the process more repeatable. This led to building reusable
Proxmox templates and automating parts of the first-boot configuration
using Cloud-Init, Bash, SSH, and CoreDNS.

This repository documents that evolution from a manual troubleshooting
environment into a more repeatable way of managing infrastructure.

## Overview

This repository contains sanitized examples demonstrating:

-   building reusable Linux templates in Proxmox;
-   applying first-boot configuration through Cloud-Init;
-   configuring guest DNS;
-   registering hostnames and IPv4 addresses in CoreDNS;
-   separating static and automation-managed DNS records.

The repository intentionally focuses on first-boot automation. It is not
a complete VM lifecycle-management platform or continuous DNS
synchronization system.

## Repository Structure

``` text
.
├── scripts/
│   ├── configure-guest-dns.sh
│   ├── register-dns-client.sh
│   └── register-dns-server.sh
│
├── examples/
│   ├── cloud-init/
│   ├── coredns/
│   └── proxmox/
│
├── tests/
│   └── test-register-dns-server.sh
│
└── docs/
    ├── architecture-and-workflow.md
    ├── validation.md
    └── known-limitations.md
```

## Workflow

``` text
Proxmox template
      |
      v
Linux VM clone
      |
      v
Cloud-Init first boot
      |
      +--> Configure DNS
      |
      +--> Register hostname and IP address
      |
      v
CoreDNS A/PTR update
```

## Validation

The workflow was validated against five Proxmox template configurations
in the source homelab environment.

Direct clone testing was performed on RHEL 9 and RHEL 8 systems.

Detailed validation scope and known limitations:

-   [Validation](docs/validation.md)
-   [Known Limitations](docs/known-limitations.md)

## Technologies

-   Proxmox VE
-   Cloud-Init / NoCloud
-   CoreDNS
-   Linux
-   Bash
-   SSH
-   NetworkManager
-   QEMU guest agent

## Security and Sanitization

The public repository removes:

-   private keys and credentials;
-   internal addresses and hostnames;
-   storage identifiers;
-   proprietary software bootstrap logic;
-   internal endpoints.

The examples use documentation addresses (`192.0.2.0/24`) and the
example domain `example.internal`.
