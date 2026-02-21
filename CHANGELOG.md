# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0] - 2026-02-21

Initial open-source release.

### Added
- MIT LICENSE file
- CHANGELOG.md following Keep a Changelog format
- GitHub Actions CI/CD pipeline (`.github/workflows/lint.yml`, `.github/workflows/molecule.yml`)
- Molecule testing framework with Docker driver (Rocky Linux 9 + Ubuntu 22.04)
- `.yamllint` configuration file with Ansible-compatible rules
- `requirements.yml` with collection version constraints
- Check mode support for domain join and SELinux tasks (automatically skipped during `--check` runs)
- Block/rescue/always error handling for domain join with diagnostics
- Block/rescue error handling for AD group creation with safe logging
- `# {{ ansible_managed }}` header in all templates
- OS-specific `linux_joindomain_krb5_pkinit_anchors` variable for CA bundle paths
- Configurable sudoers via `linux_joindomain_sudoers_entries` list variable
- Dynamic LDAP filter generation in `sssd.conf.j2` with configurable variables
- Input validation with `assert` task for required variables
- Comprehensive tags on all tasks
- `no_log: true` on domain join and AD group creation tasks
- Reboot-only access group support
- SSH key authentication from AD attribute `altSecurityIdentities`
- Host-specific AD group creation via delegation to Windows management node
- Configuration backup before changes
- Dynamic DNS updates via SSSD
- SELinux context management (RHEL)
- PAM configuration for automatic home directory creation
- Sudoers management for AD groups
- Kerberos configuration
- SSSD and realmd-based domain join
