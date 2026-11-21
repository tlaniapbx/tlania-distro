# S-MAIL: Cyrus IMAP 3.10 + sasl2-bin + postfix-lmdb on trixie (D30)

## Status
**Done (2026-11-21, CT 211, Debian 13 LXC).** Two earlier attempts failed (evidence:
`~/tlania-lab/d13/spike-logs/s-mail-1.log`, `s-mail-2-failure.log`); this run starts from the
`clean` snapshot, fixes the root cause, and completes the full round trip (create → deliver →
read back). The CT was rolled back to `clean` and left running afterwards; every change made
inside it is listed under Method. Test passwords were throwaway and are redacted here.

## Question
Does the Tlania mail stack run on trixie — Cyrus IMAP 3.10 with accounts in the SASL database,
delivery from the local postfix over LMTP, and a webmail reading `localhost:143` — with the
paths of the inventory §3 (`/etc/sasldb2`, `/var/spool/cyrus`, `/var/lib/cyrus`)? What breaks,
what config does the port need, and does D30 (Cyrus stays; no switch to Dovecot) hold?

## Method
Product behaviour read from the code (branch `debian13`, tlania-email_admin):
- `setup/usr/lib/tlania-email/imapd.settings` — keyed edits to `/etc/imapd.conf`:
  `admins: cyrus`, `virtdomains: yes`, `servername`/`defaultdomain: example.com`,
  `unixhierarchysep: yes`, `altnamespace: yes`, `sasl_pwcheck_method: auxprop`,
  `sasl_auxprop_plugin: sasldb`, `sasl_sasldb_path: /etc/sasl2/sasldb2`, `allowplaintext: yes`.
- `setup/usr/lib/tlania-email/postfix-main.settings` — `virtual_transport = lmtp:unix:/run/cyrus/socket/lmtp`,
  virtual domains/maps kept by the `email_account` helper; `tlania-email-config` applies both
  settings files in place, comments out the cyrus `http(s)` services in `/etc/cyrus.conf` and
  adds a `submission` service to `master.cf`.
- `setup/usr/share/tlania/privileged/email_account:181,215` — accounts via
  `saslpasswd2 -p -c <user>`; sasldb expected at `/etc/sasl2/sasldb2` (EL default path),
  readable by the `mail` group.
- `setup/usr/lib/tlania-email/tlania-webmail-config` — Roundcube: `imap_host localhost:143`,
  `smtp_host localhost:25`, DB `roundcubedb`, files under `/etc/roundcubemail` (EPEL paths,
  group `apache`), fail2ban jail `roundcube-auth` on the webmail login log.

Executed in CT 211 as root (ssh via `lab_guest_ssh "$CT211_IP"`, helpers from
`docs/proxmox-lab.md`; every change listed):
1. `apt-get update` (the snapshot's package lists were stale: every fetch 404'd).
2. `apt-get install -y cyrus-imapd cyrus-admin sasl2-bin` → start the stock unit (RED).
3. `apt-get install -y cyrus-pop3d cyrus-nntpd cyrus-caldav postfix-lmdb` → restart (GREEN).
4. Keyed edits to `/etc/imapd.conf` (same algorithm as `imapd.settings`; backup
   `/etc/imapd.conf.spike-orig`): set `admins: cyrus`, `virtdomains: yes`,
   `servername: example.com`, `defaultdomain: example.com`, `unixhierarchysep: yes`,
   `altnamespace: yes`, `sasl_auxprop_plugin: sasldb` (`sasl_pwcheck_method: auxprop` is the
   trixie default). NOT set: `sasl_sasldb_path` (trixie default is `/etc/sasldb2`, see Result),
   the `autocreate_*`/`anysievefolder` keys (the box asks for an explicit mailbox create).
5. `echo <pw> | saslpasswd2 -c -p -u example.com cyrus` (admin) and the same for `spike`
   (test user); `systemctl restart cyrus-imapd`; mailbox via
   `cyradm -u cyrus -w <throwaway> --auth PLAIN localhost` → `cm user/spike`.
6. Postfix (same semantics as `postfix-main.settings`): `postconf -e
   virtual_mailbox_domains=example.com virtual_mailbox_maps=lmdb:/etc/postfix/vmailbox
   virtual_transport=lmtp:unix:/run/cyrus/socket/lmtp`; `spike@example.com OK` in the vmailbox
   map, `postmap lmdb:`; `adduser postfix mail`; one field of the `lmtp` line in
   `/etc/postfix/master.cf` changed `y`→`n` (backup `master.cf.spike-orig`); deliver with
   `sendmail -f root@example.com spike@example.com`.
7. Read back with python3 `imaplib` on `127.0.0.1:143` exactly as the webmail does.
8. Journal/log source checks; `apt-cache policy roundcube` + package listing for the webmail.

## Observed output
Root cause of the earlier failures (`s-mail-2-failure.log`, reproduced):
- Debian splits the Cyrus daemons into packages. `cyrus-imapd` 3.10.2-1+deb13u2 `Depends:
  cyrus-common (= …)` and `Recommends: rsync` only. `cyrus-common` ships `/etc/cyrus.conf`
  starting `imap`, `pop3`, `nntp`, `http`, `lmtpunix`, `sieve`, `notify`, but only `imapd`,
  `lmtpd`, `timsieved` … come with `cyrus-imapd`: `pop3d` is in **cyrus-pop3d**, `nntpd` in
  **cyrus-nntpd**, `httpd` in **cyrus-caldav**.
- With only the base set installed, `/usr/sbin/cyrmaster -C /etc/imapd.conf` (the stock
  `cyrus-imapd.service`) dies in a restart loop:
  ```
  cyrus/master[…]: cannot find executable for service 'pop3'
  systemd[1]: cyrus-imapd.service: Main process exited, code=exited, status=78/CONFIG
  ```
- After `apt-get install -y cyrus-pop3d cyrus-nntpd cyrus-caldav`: `active`, and
  `ss -ltnp` shows 143 (imap), 110 (pop3), 119 (nntp), 8008 (http/dav) plus the unix sockets
  `/run/cyrus/socket/lmtp` and `…/notify` (dir `drwxr-x--- cyrus:mail`).

Versions: cyrus-{common,imapd,admin,pop3d,nntpd,caldav} 3.10.2-1+deb13u2, sasl2-bin +
libsasl2-modules 2.1.28+dfsg1-9, postfix + postfix-lmdb 3.10.13-0+deb13u1.

SASL (inventory §3 paths): `sasldblistusers2` → `cyrus@example.com: userPassword`,
`spike@example.com: userPassword`; `/etc/sasldb2` is `-rw-rw---- root:sasl` and there is **no**
`/etc/sasl2` directory on trixie (`saslpasswd2` writes `/etc/sasldb2` by default — unlike EL,
where the default is `/etc/sasl2/sasldb2`). The `cyrus` user is in groups `mail,sasl`, so it
reads the db without the product's `root:mail 0640` chown.

Mailbox: `cyradm … cm user/spike` then `lam user/spike` → `spike lrswipkxtecdan`.

Delivery — RED with the stock Debian `lmtp` service (chrooted):
```
lmtp      unix  -       -       y       -       -       lmtp            # stock master.cf
postfix/lmtp[…]: to=<spike@example.com>, relay=none, dsn=4.4.1, status=deferred
  (connect to tl13-ct211.localdomain[/run/cyrus/socket/lmtp]: No such file or directory)
```
(the chroot makes postfix look under `/var/spool/postfix`, where the socket does not exist;
the socket dir being `750 cyrus:mail` is why postfix was added to group `mail`).
GREEN after the one-field `y`→`n` edit and `postqueue -f`:
```
postfix/lmtp[…]: to=<spike@example.com>, relay=tl13-ct211.localdomain[/run/cyrus/socket/lmtp],
  delay=14, dsn=2.1.5, status=sent (250 2.1.5 Success SESSIONID=<cyrus-…>)
```

Spool and metadata paths (inventory §3): the message is
`/var/spool/cyrus/mail/uuid/o/r/oraux4ol3tu7dxiype9efjuw/1.` (full RFC822, `Received: … by
example.com (Cyrus 3.10.2-Debian-3.10.2-1+deb13u2) with LMTPA`) next to `cyrus.header`,
`cyrus.index`, `cyrus.cache`; metadata in `/var/lib/cyrus/` (`mailboxes.db`, `deliver.db`,
`annotations.db`, `db/`, `db.backup1/2`). **Fact: Cyrus 3.10 stores mailbox directories under
`/var/spool/cyrus/mail/uuid/<h>/<hh>/<uniqueid>/`** — unique-id paths, not `user/<name>`
directories, even with the trixie default `hashimapspool: true` (no `mailbox_uniqueid_paths`
key appears in `/etc/imapd.conf`).

Read back (webmail path, PLAIN on localhost:143, `allowplaintext: yes` is the trixie default):
```python
m = imaplib.IMAP4("127.0.0.1", 143)
m.login("spike@example.com", "<throwaway>")   # OK ... User logged in
m.select("INBOX")                             # OK [b'1']
m.search(None, "ALL")                         # OK [b'1']
m.fetch(b"1", "(RFC822.TEXT)")                # OK ['S-MAIL body: hello from postfix lmtp']
```

Logging fact: no rsyslog on trixie (`dpkg-query: no packages found matching rsyslog`);
`/var/log/mail.log`, `/var/log/maillog` and `/var/log/auth.log` do not exist. Postfix
(`journalctl -u postfix`, tags `postfix/lmtp`, `postfix/smtpd`, …) and Cyrus
(`journalctl -u cyrus-imapd`, tags `cyrus/imap`, … via `syslog_prefix: cyrus`) log only to the
journal. `tlania-email_admin/setup/usr/share/tlania/email/postfix_stats.php` (hourly cron of
the email_stats module) parses `/var/log/maillog` and its rotations — on trixie that file never
exists, so it would count 0 connections (input for S-F2B/D31: source must become the journal).

Webmail package on trixie: `roundcube` / `roundcube-core` / `roundcube-mysql`
**1.6.21+dfsg-0+deb13u1**. Debian paths from the package listing: config `/etc/roundcube/`
(13 files, `config.inc.php`), code `/usr/share/roundcube/`, own log dir `/var/log/roundcube/`,
Apache alias `/roundcube` via its own conf. Roundcube 1.6 uses the `imap_host`/`smtp_host`
config keys that `tlania-webmail-config` writes — but the script's EPEL targets differ:
`/usr/share/roundcubemail`, `/etc/roundcubemail`, `/var/log/roundcubemail`, group `apache`,
`usermod -a -G apache asterisk`.

## Result
- The stock `cyrus-imapd.service` fails (exit 78/CONFIG) unless every daemon named in
  `/etc/cyrus.conf` has its binary: on trixie that means `cyrus-pop3d` (+ `cyrus-nntpd`,
  `cyrus-caldav`, or those services disabled — `tlania-email-config` already comments out the
  cyrus `http(s)` services; the nntp line needs the same decision).
- With the package set installed, the whole stack works with **no source change**: mailbox
  created with `cyradm`, delivered by postfix over `lmtp:unix:/run/cyrus/socket/lmtp`
  (the socket path the product already configures — Debian's default equals EL10's here),
  read back over IMAP as user@domain with PLAIN.
- Port deltas to carry into T14/T15 (all config-level):
  1. packages: `cyrus-imapd` + `cyrus-pop3d` (+ nntpd/caldav or service edits) + `cyrus-admin`
     + `sasl2-bin` + `postfix-lmdb` + `roundcube` (+ `roundcube-mysql`);
  2. postfix `master.cf`: the Debian `lmtp` service is chrooted (`y`) — must run unchrooted
     for the LMTP socket, and postfix must be in group `mail` to traverse `/run/cyrus/socket`
     (the `submission` service `tlania-email-config` appends is already `n`);
  3. sasldb path: Debian default is `/etc/sasldb2` (no `/etc/sasl2`); pick one side — set
     `sasl_sasldb_path: /etc/sasldb2` in `imapd.settings` + update the `email_account`
     helper/`emailHelper` path, or keep `/etc/sasl2/sasldb2` and pass `-f` to `saslpasswd2`;
  4. spool layout is unique-id based (`…/mail/uuid/…`): `backupengine` (walks `/var/spool/imap`
     user dirs) and anything assuming `user/<name>` paths must be adapted;
  5. webmail: `tlania-webmail-config` needs the Debian paths (`RC_DIR=/usr/share/roundcube`,
     `RC_ETC=/etc/roundcube`, `RC_LOG=/var/log/roundcube` overrides already exist), group
     `www-data` instead of `apache`, and an `/mail/` alias in `apache2/conf-available`
     (Debian's own conf aliases `/roundcube`);
  6. mail statistics / fail2ban sources become the journal (see S-F2B, D31).
- POP3: the daemon listens on 110 after `cyrus-pop3d`; only the IMAP path was exercised
  end-to-end (that is what the webmail uses).
- Lab note: the CT snapshot's apt lists go stale against the mirror (every fetch 404 until
  `apt-get update`); spike runs from `clean` must update first.

## Decision
**D30 confirmed.** Mail stays Cyrus IMAP (3.10 in trixie) + Postfix + sasl2-bin for the alpha;
no Dovecot migration needed. The PHP IMAP extension is confirmed unnecessary (webmail =
Roundcube 1.6.21 from Debian, IMAP over localhost:143). The six port deltas above are config
work for T14, not reasons to change the stack.

## Follow-ups
- T14 (email paths): implement deltas 2–6 (master.cf chroot + mail group, sasldb path choice,
  uuid spool paths in `backupengine`, roundcube paths/group/alias, journal log sources).
- Decide whether Tlania ships/depends on `cyrus-nntpd` and `cyrus-caldav` or comments those
  services out of `/etc/cyrus.conf` (the http ones already are, for the Apache port conflict).
- S-F2B/D31: define the mail-statistics replacement (journal query for `postfix/smtpd`
  connect lines) and the fail2ban jail backends on the journal.
- `postfix_stats.php` reads `/var/log/maillog` — retarget or drop with D31's rsyslog decision.
- Re-run this round trip inside the packaged install (T15.2 seam install) — the spike ran on
  hand-applied config in a throwaway CT.
