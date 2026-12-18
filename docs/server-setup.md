# Server Setup Documentation

## 1. Virtual Machine Specifications

- Virtual machine name: `devops-vm`
- Virtualization software: UTM 4.6.5
- Operating system: Ubuntu Server 24.04.5 LTS
- Architecture: ARM64
- CPU: 2 cores
- RAM: 2048 MB
- Disk: 25 GB, dynamically allocated
- Hostname: `devops-vm`
- Host-only IP address: `192.168.128.2`

## 2. Network Interfaces

The virtual machine uses two network interfaces:

| Interface | Network type | IP address | Purpose |
|---|---|---|---|
| `enp0s1` | Shared Network (NAT) | `10.0.2.15/24` | Internet access |
| `enp0s2` | Host-only | `192.168.128.2/24` | Communication between Mac and VM |

The Mac host-only address is `192.168.128.1`.

The hostname `devops.local` is mapped to `192.168.128.2`
in the macOS `/etc/hosts` file.

The Ubuntu `/etc/hosts` file maps
`127.0.1.1` to `devops-vm.devops.local` and `devops-vm`.

## 3. Port Forwarding

UTM uses port forwarding for SSH access through the NAT interface.

- Protocol: TCP
- Host address: `127.0.0.1`
- Host port: `2222`
- Guest address: `10.0.2.15`
- Guest port: `2222`

SSH is configured to listen on port `2222`.

## 4. Accounts, Groups and Authentication

The VM has the following accounts:

- `student` — initial administrative account.
- `devops` — dedicated account for administration.

The `devops` account belongs to the `sudo` group.

SSH authentication uses an Ed25519 public key.

The private key is stored on the macOS host at:

`~/.ssh/devops_vm`

The public key is installed in:

`/home/devops/.ssh/authorized_keys`

SSH directory permissions:

- `.ssh`: `700`
- `authorized_keys`: `600`

Root SSH login and password authentication are disabled.

## 5. SSH Configuration

SSH server configuration is stored in:

`/etc/ssh/sshd_config.d/99-hardening.conf`

Security settings:

| Setting | Value |
|---|---|
| Port | `2222` |
| PermitRootLogin | `no` |
| PasswordAuthentication | `no` |
| PubkeyAuthentication | `yes` |
| PermitEmptyPasswords | `no` |
| MaxAuthTries | `3` |
| LoginGraceTime | `30` |
| AllowUsers | `devops` |
| X11Forwarding | `no` |
| ClientAliveInterval | `300` |
| ClientAliveCountMax | `2` |

The SSH configuration is validated with `sshd -t`.

## 6. Firewall Policy and Rules

The VM uses UFW.

Default policies:

- Incoming traffic: `deny`
- Outgoing traffic: `allow`
- Routed traffic: `deny`

Configured incoming rules:

| Port | Protocol | Action | Purpose |
|---|---|---|---|
| 80 | TCP | ALLOW | HTTP |
| 443 | TCP | ALLOW | HTTPS |
| 2222 | TCP | LIMIT | SSH with rate limiting |

The firewall blocks unapproved incoming connections.

UFW logs blocked traffic, which can be inspected in `/var/log/ufw.log`.

## 7. VM Snapshots

The following snapshots are required:

- `01-clean-install` — initial Ubuntu Server installation.
- `02-keys-configured` — SSH key authentication configured.
- `03-ssh-hardened` — SSH security settings applied.

Snapshots provide restore points for the virtual machine.

## 8. Ansible Project

The Ansible project is located in the `ansible/` directory.

The macOS host acts as the control node, and the Ubuntu VM is the managed node.

Inventory files:

- `inventory/bootstrap.ini` — initial configuration using `student`.
- `inventory/prod.ini` — regular configuration using `devops`.

The main playbook is `ansible/site.yml`.

Additional playbooks:

- `verify.yml` — read-only configuration and application checks.

## 9. Application Deployment

The application image is stored in GitHub Container Registry:

`ghcr.io/kadr1a/devops-ci-app`

The application is deployed in a Docker container named `devops-ci-app`.

- Container port: `5000`
- Host binding: `127.0.0.1:5000`
- Public HTTP access: port `80` through Nginx
- Health endpoint: `/health`
