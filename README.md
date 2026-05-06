# linux-mac-hardening

Practical implementation of Mandatory Access Control (MAC) on Linux — AppArmor profile for Nginx isolation and SELinux Multi-Level Security (MLS) policy for hierarchical data classification.

> Developed as part of OS Security coursework  and extended into a reusable hardening toolkit.

## Overview

Discretionary Access Control (DAC) — the standard Unix permission model — lets process owners decide who can access their files. This is insufficient for environments requiring strict isolation: a compromised process running as root can access anything its owner can.

**Mandatory Access Control** solves this by enforcing system-wide policies that even root cannot override. This project implements two complementary MAC systems:

- **AppArmor** — path-based MAC that confines individual applications to a whitelist of allowed operations
- **SELinux MLS** — label-based MAC that enforces hierarchical sensitivity levels across the entire system

## Architecture

```
linux-mac-hardening/
├── apparmor/
│   ├── setup.sh          # Installs AppArmor, loads and enforces Nginx profile
│   └── nginx-profile     # Security profile: whitelists Nginx file/capability 
├── selinux/
│   ├── setup.sh          # Switches SELinux policy from targeted to MLS
│   └── mls-users.sh      # Creates users with s0/s1 sensitivity levels
└── README.md

```

## AppArmor — Nginx Isolation

AppArmor confines Nginx to only the resources it legitimately needs. Even if Nginx is exploited, the attacker cannot read `/etc/shadow`, access home directories, or write outside designated log/temp paths.

### Key restrictions in the profile

| Resource | Permission | Reason |
|---|---|---|
| `/etc/nginx/**` | read | Configuration files |
| `/var/log/nginx/**` | read/write | Log files |
| `/var/www/html/**` | read only | Web root — no writes |
| `/etc/shadow` | **deny** | Prevent credential theft |
| `/root/**` | **deny** | No access to root home |
| `/home/**` | **deny** | No access to user homes |

### Usage

```bash
# Run as root on Debian/Ubuntu
sudo bash apparmor/setup.sh
```

The script installs AppArmor utilities, loads the profile in **complain mode** first (logs violations without blocking), then optionally switches to **enforce mode**.

To manually switch modes:
```bash
aa-complain /usr/sbin/nginx   # log only
aa-enforce  /usr/sbin/nginx   # block violations
aa-status                     # check current mode
```

Monitor violations:
```bash
journalctl -f | grep apparmor
```

## SELinux — Multi-Level Security (MLS)

SELinux MLS implements the Bell-LaPadula model: subjects and objects are assigned sensitivity labels, and the kernel enforces that lower-clearance users cannot read higher-sensitivity data — regardless of Unix permissions.

### Sensitivity levels used

| User | SELinux Role | MLS Level | Can read |
|---|---|---|---|
| `user_low` | `staff_u` | `s0` | Only `s0` files |
| `user_high` | `staff_u` | `s0-s1` | `s0` and `s1` files |

### Usage

**Step 1** — Switch to MLS policy (requires reboot):
```bash
# Run as root on CentOS/RHEL
sudo bash selinux/setup.sh
```

**Step 2** — After reboot, create MLS users:
```bash
sudo bash selinux/mls-users.sh
```

**Step 3** — Verify isolation:
```bash
# As user_low — this will be DENIED in enforce mode
cat /home/user_high/high_secret.txt

# Check audit log
ausearch -m avc -ts recent
```

## AppArmor vs SELinux

| | AppArmor | SELinux MLS |
|---|---|---|
| Model | Path-based (per application) | Label-based (system-wide) |
| Complexity | Low — human-readable profiles | High — requires policy expertise |
| Best for | Isolating specific services | Government/military classification |
| Distro | Debian, Ubuntu | RHEL, CentOS, Fedora |
| Overhead | Minimal | Moderate |

**Key insight**: AppArmor is optimal for quickly isolating individual services (e.g., confining a web server after deployment). SELinux MLS is designed for environments requiring strict data classification — where the confidentiality level of every file and process must be tracked and enforced by the kernel.

## Requirements

- AppArmor: Debian/Ubuntu, kernel 4.15+, root access
- SELinux MLS: CentOS/RHEL 8+, root access, VM recommended (MLS disables GUI)

## License

MIT
