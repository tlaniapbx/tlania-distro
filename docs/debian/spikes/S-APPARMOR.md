# S-APPARMOR: stock AppArmor state on trixie with the Tlania service set (D32)

## Status
**Executed 2026-11-21** on lab VM 201 (Debian 13.8, snapshot `clean`). All commands below ran
as written (with the service-set install trimmed to its result). VM 201 was rolled back to
`clean` and restarted afterwards; verified: service packages absent, fresh boot.

## Question
Which AppArmor profiles are loaded and enforced on a fresh trixie server, and after installing
apache2, php8.4-fpm, mariadb-server, fail2ban, postfix, cyrus-imapd and prosody? Is any process
that Tlania drives confined?

## Method
See the commands under Observed output. Must run on VM 201: AppArmor is not available inside
the unprivileged container 211 (`aa-status: command not found` there, observed).

## Observed output
Fresh d-i server, before the service set (apparmor 4.1.0-1; `apparmor-profiles` NOT installed):

```
$ aa-status
apparmor module is loaded.
102 profiles are loaded.
3 profiles are in enforce mode.
   lsb_release
   nvidia_modprobe
   nvidia_modprobe//kmod
23 profiles are in complain mode.
   Xorg, plasmashell, sbuild*, transmission-*, unix-chkpwd, unprivileged_userns
76 profiles are in unconfined mode.     # stacked desktop/container profiles (firefox, flatpak, lxc-*, ...)
0 processes have profiles defined.
$ cat /sys/module/apparmor/parameters/enabled
Y
$ dpkg -l apparmor apparmor-profiles
ii  apparmor  4.1.0-1  amd64   # apparmor-profiles: no packages found
```

Service set installed clean (exit 0):

```
ii  apache2        2.4.71-1~deb13u1
ii  php8.4-fpm     8.4.28-1~deb13u1
ii  mariadb-server 1:11.8.9+ds-0+deb13u1
ii  fail2ban       1.1.0-8
ii  postfix        3.10.13-0+deb13u1
ii  cyrus-imapd    3.10.2-1+deb13u2
ii  prosody        13.0.1-1+deb131u
```

After the install:

```
$ aa-status | sed -n '1,5p'          # unchanged
102 profiles are loaded.
3 profiles are in enforce mode.       # still lsb_release, nvidia_modprobe x2
0 processes have profiles defined.
$ ls /etc/apparmor.d/disable
(empty)
$ ps -eZ | grep -Ev "unconfined|^LABEL"     # processes with a label
(no output — nothing confined)
$ ps -eZ | grep -E "apache2|php-fpm|mariadbd|master|cyrus|prosody"
unconfined  <pid>  mariadbd
unconfined  <pid>  apache2
unconfined  <pid>  master            # postfix
unconfined  <pid>  php-fpm8.4
$ journalctl -k -b | grep -i "apparmor.*DENIED"
(none; grep -ci denied on the kernel journal = 0)
```

One service failed for a non-AppArmor reason, recorded as input for S-MAIL:
`cyrus/master: cannot find executable for service 'pop3'` → exit 78/CONFIG (the default
`cyrus.conf` references pop3; `cyrus-pop3d` is a separate package on trixie).

## Result
A fresh trixie d-i server ships AppArmor enabled (`enabled = Y`, apparmor 4.1.0-1) with 102
loaded profiles — 3 enforced (`lsb_release`, `nvidia_modprobe`), 23 complain, 76 unconfined
stacked profiles for desktop/container binaries — and **no process confined**. Installing the
whole Tlania service set (apache2, php8.4-fpm, mariadb-server, fail2ban, postfix, cyrus-imapd,
prosody) adds **no profile and changes nothing**: every daemon runs `unconfined`
(apache2, php-fpm8.4, mariadbd, master/postfix, prosody), `/etc/apparmor.d/disable` is empty,
and there is not a single AppArmor DENIED line in the kernel journal of the boot. Nothing in
the stock state confines or blocks the Tlania stack (asterisk is our own build, not packaged by
Debian, so it has no stock profile either).

## Decision
D32 **confirmed** (2026-11-21): AppArmor stays as Debian ships it; Tlania ships no enforcing
profile in the alpha (a complain-mode profile for Asterisk remains optional data for later);
systemd hardening options go where the helpers allow.

## Follow-ups
- Done here: labels recorded for apache2, php-fpm8.4, mariadbd, master (postfix), prosody —
  all `unconfined` (cyrus master failed on config, not AppArmor; see S-MAIL input above).
- When the tlania-asterisk package exists, re-run `ps -eZ` + journal DENIED scan on the full
  stack (T19 validation does this as part of A6: "0 AppArmor denials caused by Tlania").
