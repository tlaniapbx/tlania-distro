# S-F2B: fail2ban 1.1 defaults on trixie, journal backend, nftables action (D31)

## Status
**Executed 2026-11-21** on lab VM 201 (Debian 13.8, snapshot `clean`). All commands below ran
as written; bans were simulated with documentation addresses 192.0.2.10/192.0.2.11 only. VM 201
was rolled back to `clean` and restarted afterwards; verified: `fail2ban` absent, no nftables
tables.

## Question
Backend of the sshd jail on trixie; do `/var/log/auth.log` and `/var/log/mail.log` exist without
rsyslog; does a ban stay local to the guest; does the nftables action work in a custom table?

## Method
See the commands under Observed output. A real ban test from the dev machine is safe only
against the guest: fail2ban actions run inside the guest's own netfilter, the Proxmox host
firewall is not involved (`firewall=0` on `net0`). The dev machine would still lose SSH to
VM 201 for `bantime`; the simulated ban avoids that and is the recommended form.

## Observed output
`apt-get install -y fail2ban nftables` → fail2ban 1.1.0-8, python3-systemd 235-1+b6,
**rsyslog not installed** (dependency of nothing).

```
$ dpkg -l fail2ban rsyslog python3-systemd | tail -3
ii  fail2ban        1.1.0-8      all
dpkg-query: no packages found matching rsyslog
ii  python3-systemd 235-1+b6     amd64
$ ls -la /var/log/auth.log /var/log/mail.log
ls: cannot access '/var/log/auth.log': No such file or directory
ls: cannot access '/var/log/mail.log': No such file or directory
$ fail2ban-client status
Jail list:    sshd
$ fail2ban-client get sshd journalmatch
Current match filter:
_SYSTEMD_UNIT=ssh.service + _COMM=sshd
$ fail2ban-client get sshd actions
The jail sshd has the following actions:
nftables
$ cat /etc/fail2ban/jail.d/defaults-debian.conf
[DEFAULT]
banaction = nftables
banaction_allports = nftables[type=allports]

[sshd]
backend = systemd
journalmatch = _SYSTEMD_UNIT=ssh.service + _COMM=sshd
enabled = true
```

Note: `fail2ban-client get sshd backend` prints `Invalid command (no get action or not yet
implemented)` on 1.1.0 — the backend is proven by `defaults-debian.conf` (`backend = systemd`)
and `journalmatch`.

Simulated ban (documentation address, guest-local only):

```
$ fail2ban-client set sshd banip 192.0.2.10
1
$ fail2ban-client status sshd
|- Currently banned: 1
   `- Banned IP list: 192.0.2.10
$ nft list ruleset
table inet f2b-table {
	set addr-set-sshd {
		type ipv4_addr
		elements = { 192.0.2.10 }
	}
	chain f2b-chain {
		type filter hook input priority filter - 1; policy accept;
		tcp dport 22 ip saddr @addr-set-sshd reject with icmp port-unreachable
	}
}
```

Custom table with the nftables action (`nft add table inet tl13test`, drop-in
`/etc/fail2ban/jail.d/tl13test.local` = `[sshd]\nbanaction = nftables[type=multiport,
table=tl13test]`, `systemctl restart fail2ban`):

```
$ fail2ban-client set sshd banip 192.0.2.11
1
$ nft list table inet tl13test
table inet tl13test {
	set addr-set-sshd {
		type ipv4_addr
		elements = { 192.0.2.10, 192.0.2.11 }
	}
	chain f2b-chain {
		type filter hook input priority filter - 1; policy accept;
		tcp dport 22 ip saddr @addr-set-sshd reject with icmp port-unreachable
	}
}
```

Gotcha observed: a `fail2ban-client` call in the same second as `systemctl restart fail2ban`
errors with `Failed to access socket path: /var/run/fail2ban/fail2ban.sock` — the server needs
a moment after restart ("Server ready" in the journal); retry after a few seconds.

## Result
The sshd jail on trixie runs on the **systemd journal backend** (`[sshd] backend = systemd` in
`/etc/fail2ban/jail.d/defaults-debian.conf`; journalmatch `_SYSTEMD_UNIT=ssh.service +
_COMM=sshd`; `get <jail> backend` is not an implemented client command on 1.1.0). Without
rsyslog, `/var/log/auth.log` and `/var/log/mail.log` do **not** exist — mail statistics that
read `mail.log` still need rsyslog exactly as D31 says. A ban stays local to the guest: it
creates `table inet f2b-table` (set `addr-set-sshd`, chain `f2b-chain`, input hook priority
filter-1, reject tcp/22) inside the guest's own netfilter; the Proxmox host firewall is not
involved. The nftables action works in a custom table: `banaction =
nftables[type=multiport, table=tl13test]` in a `jail.d` drop-in puts the set and chain in
`table inet tl13test` — the shape the future `nftables-tlania` action will use. Bonus fact:
bans persist across a fail2ban restart (the sqlite database re-bans into the current table:
192.0.2.10 reappeared in `tl13test` after the restart).

## Decision
D31 **confirmed** (2026-11-21): fail2ban with Debian defaults (journal backend for sshd,
nftables banaction), Tlania jails as their own `jail.d` files on their own logs; rsyslog stays
a dependency only while the mail statistics read `mail.log`, which this spike shows is the
correct condition (no mail.log without rsyslog).

## Follow-ups
- Test the product action `nftables-tlania` (tlania-security) against `table inet tlania`
  once the package exists (same `table=` parameter shape proven here).
- The Tlania jail drop-ins go to `jail.d` (D26 drop-in rule); remember the restart-then-wait
  behaviour when scripting `fail2ban-client` right after `systemctl restart fail2ban`.
