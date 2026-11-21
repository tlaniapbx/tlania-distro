# Manual install procedure → future owner (T0.3)

Source: `issabelPBX/docs/modernization/install-el10/00..12` and `selinux.md` (2026-11-20). One row per command block; blocks that only show program output or an error message are listed as "output" (no command, no owner needed). Owners: **pkg** (package scriptlet, named), **release** (`tlania-release`, T8.1), **ks** (kickstart `%post` / netinstall, T9.x), **firstboot** (T2.6), **docs** (lab network or verification only, stays in the manual), **gone** (not needed by design).

| # | Block (file:line) | What it does | Owner | Task |
|---|---|---|---|---|
| 1 | 00-servidor.md:18 | check OS, SELinux, firewalld, repos, reach Remi/asterisk.org | docs (pre-install check) — the ISO is offline, so the reachability lines are netinstall-only | T11 manual |
| 2 | 00-servidor.md:31 | `mkdir /root/issabel-install` | gone (no work dir with RPMs) | — |
| 3 | 01-repositorios.md:3 | epel-release, crb, remi-release, `module enable php:remi-8.5` | release (EPEL + CRB repo files, Requires `epel-release`) + ks (`dnf config-manager --set-enabled crb`); PHP: AppStream `php8.4-*` packages installed by ks/netinstall (D9 revised), Remi not configured | T8.1, T9.3 |
| 4 | 01-repositorios.md:15 | verify repolist/module | docs | — |
| 5 | 01-repositorios.md:28 | output of the pjproject download failure | output | — |
| 6 | 01-repositorios.md:46,55 | diagnose IPv6 without Internet | docs (lab network) | — |
| 7 | 01-repositorios.md:63 | `gai.conf` IPv4 precedence, remove empty tarball | docs (lab network; class d in handmade.md) | — |
| 8 | 02-asterisk.md:7 | build deps, download + sha256 Asterisk 24.0.0, pjproject prefetch, configure/menuselect, `make install` | pkg `tlania-asterisk` (`%build` with the same configure/menuselect; tarballs in the SRPM, D8) | T2.1 |
| 9 | 02-asterisk.md:38 | `make samples`, `make install-logrotate`, `asterisk` user, `chown`, `/etc/systemd/system/asterisk.service` | pkg `tlania-asterisk`: `%config(noreplace)` samples, logrotate file fixed (T0.5), sysusers.d `asterisk` uid/gid 990 (also framework today), `%attr` ownership, unit in `/usr/lib/systemd/system` | T2.1, T2.3 |
| 10 | 02-asterisk.md:79 | output: ASTdb fails without labels | output | — |
| 11 | 02-asterisk.md:89 | `restorecon -R` Asterisk dirs | pkg `tlania-asterisk` `%post` (`restorecon` of its paths; rpm sets labels for packaged files) | T2.1 |
| 12 | 02-asterisk.md:97 | `systemctl enable --now asterisk`, version/modules check | pkg `%systemd_post` + preset (`tlania-release` ships `90-tlania.preset`); check → T2.2 module diff | T2.1, T8.1 |
| 13 | 03-rpms.md:11,27 | `git archive` + `rpmbuild` of the 19 components | gone on the server (CI builds, T1.6 / T8.4) | T8.4 |
| 14 | 03-rpms.md:49,59 | output: build warnings / result list | output | — |
| 15 | 04-base.md:10 | install `mariadb11.8-server`, `enable --now mariadb` | pkg framework `Requires(pre): mariadb-server-any` (exists, framework.spec:27) + `systemctl enable mariadb` (spec:242) ; ks package list pins `mariadb11.8-server` | T2.5, T9.4 |
| 16 | 04-base.md:21 | `dnf install` framework, firstboot, config_helpers | ks package group / meta-package `tlania` (T8.1) | T8.1, T9.4 |
| 17 | 04-base.md:43 | `systemctl enable --now php-fpm httpd` | pkg framework (`systemctl enable`) + preset | T2.5 |
| 18 | 04-base.md:51,58 | output: Smarty 500 and AVC | output | — |
| 19 | 04-base.md:69 | `semanage permissive -a httpd_t/asterisk_t` (debug only) | gone (selinux.md: no permissive domain in the final state) | — |
| 20 | 05-issabelpbx.md:6 | check asterisk+mariadb active, `dnf install issabelPBX` | ks / meta-package; `install_amp` itself is the `%posttrans`/firstboot step | T2.5 |
| 21 | 05-issabelpbx.md:14 | output of install_amp | output | — |
| 22 | 05-issabelpbx.md:31 | verify `/installamp` marker, enabled modules, dialplan | test in T2.5 verify / T9.8 | T2.5 |
| 23 | 06-contrasenas.md:15 | generate MariaDB/admin passwords, `issabel-admin-passwords --cli init` | firstboot (interactive or answers file, T2.6) | T2.6 |
| 24 | 06-contrasenas.md:26 | output | output | — |
| 25 | 06-contrasenas.md:39 | web login check, password hash check | test (T9.8 install test, T10) | T9.8 |
| 26 | 07-modulos.md:15,24 | output + check no Issabel EL8 repo files | gone (tlania-release ships only the Tlania repo; T3 removes Issabel repo code) | T3.x, T8.1 |
| 27 | 07-modulos.md:33 | `dnf install` of the 15 module RPMs in order | meta-package `tlania` (Requires every component) + ks; order handled by Requires(pre)/(post) | T8.1, T2.7 |
| 28 | 07-modulos.md:57 | output: pages 83/83 | test | T10 |
| 29 | 08-reinicio.md:6 | reboot, check every service active | test (T9.8, T10); services enabled by packages + preset | T8.1 |
| 30 | 08-reinicio.md:21,31 | output: firstboot SIGHUP fixed | output | — |
| 31 | 10-firewall.md:7,15 | output: no web from outside while firewalld runs | output | — |
| 32 | 10-firewall.md:28 | read default firewall rules | docs | — |
| 33 | 10-firewall.md:42 | activate the Issabel firewall from the GUI (disables firewalld) | firstboot (activate the product firewall in the same step as passwords, so the box is never open) or ks (`firewall --disabled` + enable `issabel-firewall`) — decided in T2.6 | T2.6 |
| 34 | 10-firewall.md:51 | verify firewalld inactive, `table inet issabel` | test | T9.8 |
| 35 | 11-troncal-gxw410x.md (all) | lab trunk to the GXW4104 | docs (lab; trunk `gw160` and `trunk2` are class d) | — |
| 36 | 12-pruebas-modulos.md (all) | functional batteries | test (T10) | T10 |
| 37 | selinux.md:27 | `semodule -i issabel.cil`, `bin_t` php-fpm/asterisk, restorecon | pkg framework `%post` (already, spec:327-339) | — |
| 38 | selinux.md:71,83 | verify enforcing, no permissive, labels, test call | test | T10 |
| 39 | selinux.md:95 | debug commands | docs | — |

Rows without owner: 0. Rows owned by a package scriptlet and their Phase 2 task: 8, 9, 11, 12 → T2.1/T2.3; 15, 17, 20, 22 → T2.5; 23, 33 → T2.6; 37 → already packaged.

Gaps found while mapping (added to Phase 2):
- Row 3 / D9: PHP 8.4 AppStream stream enable belongs to the kickstart and to netinstall instructions (T9.3), not to a package.
- Row 33: activating the Issabel firewall is a manual GUI step today; on a fresh ISO install the box must not stay without firewall. Owner: firstboot (T2.6).
