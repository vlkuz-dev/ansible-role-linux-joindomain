# ansible-role-linux-joindomain

Ansible role for automatically joining Linux servers to an Active Directory domain using SSSD and realmd.

**Supported OS:** RHEL, AlmaLinux, Rocky Linux, Oracle Linux, CentOS, Debian, Ubuntu

**Minimum Ansible version:** 2.14

## What this role does

### Package installation
- Installs packages: `realmd`, `sssd`, `sssd-tools`, `sssd-ad`, `adcli`, `krb5`, `samba-common`
- Installs dependencies for automatic home directory creation (`oddjob`, `pam_mkhomedir`)

### Domain join
- Configures Kerberos (`/etc/krb5.conf`)
- Joins the server to AD in the specified OU via `realm join`
- Error handling: on failure, gathers diagnostics (realm list, DNS check) and outputs an informative message

### SSSD configuration
- Configures SSSD (`/etc/sssd/sssd.conf`) for AD authentication
- Filters access by AD groups (only members of allowed groups can log in)
- Enables SSH public key retrieval from AD attribute `altSecurityIdentities`
- Configures Dynamic DNS updates (every 12 hours)
- Caches credentials for offline access

### User filtering
Allows login only for members of AD groups from the `linux_joindomain_allowed_ad_groups` list. Defaults:
- `LINUX_ADMINS` - general Linux administrators
- `LINUX_SECURITY_ADMINS` - security administrators
- `LINUX_<hostname>_ADMINS` - per-host admin group (created automatically)

### AD group management
- Creates host-specific AD group `LINUX_<hostname>_ADMINS` via SSH delegation to a Windows management node
- Creates `LINUX_<hostname>_REBOOT` group for reboot-only access (when enabled)
- Error handling: on failure, logs a message without exposing credentials

### Sudoers configuration
Creates sudo rules in `/etc/sudoers.d/admins` from the `linux_joindomain_sudoers_entries` list. Defaults (lowercase for SSSD compatibility):
- `%linux_security_admins` - full sudo with password
- `%linux_admins` - full sudo without password (NOPASSWD)
- `%linux_<hostname>_admins` - full sudo for host-specific group
- `local` - local admin with full sudo

When `linux_joindomain_configure_reboot_group: true`:
- `%linux_<hostname>_reboot` - restricted to `/usr/sbin/reboot` only

Custom rules can be added via `linux_joindomain_sudoers_custom_rules`.

### PAM and NSS
- Configures PAM for automatic home directory creation on first login
- Updates `/etc/nsswitch.conf` for SSSD integration
- **RHEL/AlmaLinux**: uses `pam_oddjob_mkhomedir.so` and `oddjobd` service
- **Debian/Ubuntu**: uses `pam_mkhomedir.so`

### Configuration backup
- Backs up configs before changes to `/root/ad_join_backup_<timestamp>/`:
  - `/etc/krb5.conf`
  - `/etc/sssd/sssd.conf`
  - `/etc/nsswitch.conf`

### SELinux (RHEL only)
- Disables SELinux (permissive mode) for SSSD compatibility

## Quick Start

### 1. Install the role

```yaml
# requirements.yml
- name: vlkuz_dev.linux_joindomain
  src: https://github.com/vlkuz-dev/ansible-role-linux-joindomain.git
  version: main
```

```bash
ansible-galaxy install -r requirements.yml
```

### 2. Create a vault with credentials

```bash
ansible-vault create vault.yml
```

```yaml
# vault.yml
linux_joindomain_username: "domain_admin"
linux_joindomain_password: "SecurePassword123"
linux_joindomain_ad_manage_user: "ad_manager"
linux_joindomain_ad_manage_password: "SecurePassword456"
```

### 3. Create a playbook

```yaml
# playbook.yml
- hosts: linux_servers
  become: true
  roles:
    - vlkuz_dev.linux_joindomain
```

### 4. Run

```bash
ansible-playbook -i inventory playbook.yml -e "@vault.yml"
```

### 5. Dry run (check mode)

The role supports `--check` for safe testing:

```bash
ansible-playbook -i inventory playbook.yml -e "@vault.yml" --check
```

## Role Variables

### Credentials

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_username` | `""` | AD account for domain join |
| `linux_joindomain_password` | `""` | AD account password |
| `linux_joindomain_ad_manage_user` | `""` | AD account for group management |
| `linux_joindomain_ad_manage_password` | `""` | AD group management password |

### Domain configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_domain_name` | `example.com` | AD domain name |
| `linux_joindomain_target_ou` | `OU=Linux,OU=Servers,DC=example,DC=com` | OU for computer account placement |
| `linux_joindomain_ad_manage_node` | `""` | Windows management node for AD delegation |
| `linux_joindomain_domain_controller` | `""` | Specific DC to use (auto-discovered if empty) |

### Behavior control

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_configure_sudoers` | `true` | Create sudoers rules |
| `linux_joindomain_configure_reboot_group` | `true` | Create reboot-only access group |
| `linux_joindomain_configure_dns` | `false` | Configure DNS via NetworkManager |
| `linux_joindomain_backup_configs` | `true` | Back up configs before changes |
| `linux_joindomain_reboot_after_join` | `false` | Reboot after domain join |
| `linux_joindomain_dnf_disable_extra_repos` | `false` | Disable external repos during package install (RHEL) |

### User filtering

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_allowed_ad_groups` | `[LINUX_ADMINS, LINUX_SECURITY_ADMINS, LINUX_<hostname>_ADMINS]` | AD groups for LDAP user filter |
| `linux_joindomain_ldap_base_dn` | `DC=example,DC=com` | Base DN for LDAP queries |
| `linux_joindomain_ldap_groups_ou` | `OU=Groups` | OU for group searches |

### Sudoers

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_sudoers_entries` | see below | Sudoers rules (lowercase for SSSD) |
| `linux_joindomain_sudoers_custom_rules` | not defined | Additional custom sudoers rules |
| `linux_joindomain_reboot_allowed_commands` | `[/usr/sbin/reboot]` | Commands for reboot group |

Default `linux_joindomain_sudoers_entries`:
```yaml
linux_joindomain_sudoers_entries:
  - "%linux_security_admins ALL=(ALL) ALL"
  - "%linux_admins ALL=(ALL) NOPASSWD: ALL"
  - "local ALL=(ALL) ALL"
  - "%linux_{{ inventory_hostname | lower }}_admins ALL=(ALL) ALL"
```

### Network

| Variable | Default | Description |
|----------|---------|-------------|
| `linux_joindomain_network_interface` | auto-detected | Network interface (auto-detected by default) |
| `linux_joindomain_dns_search_domains` | `[<domain_name>]` | DNS search domains |

See `defaults/main.yml` for the complete list of variables.

## Tags

The role supports selective execution via tags:

```bash
# Install packages only
ansible-playbook playbook.yml --tags install

# Everything except domain join
ansible-playbook playbook.yml --skip-tags join

# SSSD configuration only
ansible-playbook playbook.yml --tags sssd
```

Available tags: `install`, `packages`, `configure`, `backup`, `join`, `sssd`, `kerberos`, `pam`, `sudoers`, `ad_group`, `services`, `network`, `selinux`, `test`, `reboot`, `validate`, `always`.

## AWX / Ansible Tower

### Custom Credential Type

**Input Configuration:**
```yaml
fields:
  - id: linux_joindomain_username
    type: string
    label: Linux Join Username
  - id: linux_joindomain_password
    type: string
    label: Linux Join Password
    secret: true
  - id: ad_manage_user
    type: string
    label: AD Manage Username
  - id: ad_manage_password
    type: string
    label: AD Manage Password
    secret: true
```

**Injector Configuration:**
```yaml
extra_vars:
  linux_joindomain_username: '{{ linux_joindomain_username }}'
  linux_joindomain_password: '{{ linux_joindomain_password }}'
  linux_joindomain_ad_manage_user: '{{ ad_manage_user }}'
  linux_joindomain_ad_manage_password: '{{ ad_manage_password }}'
```

## Dependencies

**Required collections** (see `requirements.yml`):
- `community.general` >= 5.0.0
- `ansible.posix` >= 1.4.0
- `microsoft.ad` >= 1.0.0

## Testing

### Molecule (Docker)

The role includes Molecule tests with the Docker driver on Rocky Linux 9 and Ubuntu 22.04:

```bash
# Full test cycle
molecule test

# Step-by-step testing (for development)
molecule create        # Create containers
molecule converge      # Apply role
molecule verify        # Run assertions
molecule destroy       # Clean up
```

### Linting

```bash
ansible-lint           # Check Ansible best practices
yamllint .             # Check YAML formatting
```

### CI/CD

The repository uses GitHub Actions for automated testing:
- `lint.yml` - yamllint + ansible-lint on push and PR
- `molecule.yml` - molecule test with Docker-in-Docker on push and PR

## License

MIT

## Author

[vlkuz-dev](https://github.com/vlkuz-dev)
