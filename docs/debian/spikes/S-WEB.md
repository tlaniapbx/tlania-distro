# S-WEB — Apache as www-data + php-fpm pool `tlania` as asterisk (D28)

## Status
**DONE (2026-11-21).** Method executed in `tl13-base-1` (after ENV-docker steps 1-5) with rsync copies of `tlania-framework`/`tlania-firstboot` (branch `debian13`); the repos stayed untouched. `s-web-install.sh` ran clean on the first attempt (`tlania-admin-passwords` rc=1 on missing `saslpasswd2` — expected without the mail stack, tolerated by the script). All checks 1-10 measured; D28 confirmed. One install-time finding recorded below (Debian's `/var/www/html/index.html`).

## Question
With Apache as `www-data` and PHP in the pool `tlania` as `asterisk` (drop-ins only): does the framework login render, can admin log in, does a module page load, do sessions, a file upload and a `sudo` helper call work? What does Apache need to read that asterisk owns? Is `User asterisk` in a conf-enabled file a viable alternative?

## Method (executed, exact checks)
1. Login page: `curl -sk -c jar https://127.0.0.1:39443/ | grep -c input_user`
2. Login: `curl -sk -b jar -c jar -d 'input_user=admin&input_pass=<admin-pw>&submit_login=Submit' https://127.0.0.1:39443/index.php -o /dev/null -w '%{http_code}\n'` (field names confirmed in `themes/tania3/_common/login.tpl`: `input_user`, `input_pass`, `submit_login`)
3. Module page: `curl -sk -b jar 'https://127.0.0.1:39443/index.php?menu=userlist' | grep -ci 'userlist\|admin'`
4. Sessions: `sudo docker exec tl13-base-1 ls -l /var/lib/php/session-asterisk`
5. Upload: throwaway `/var/www/html/_spike_upload.php` doing `move_uploaded_file` to `/var/www/backup`, `curl -sk -F f=@/tmp/sweb-upload.txt ...`
6. sudo helper: `sudo docker exec -u asterisk tl13-base-1 /usr/bin/tlania-helper applychanges` and the same from PHP through the pool (`exec()` in a throwaway script); `sudo -l -U asterisk`
7. Apache readability: `sudo docker exec -u www-data tl13-base-1 find /var/www/html \( -type f ! -readable -o -type d ! -executable \) | head`
8. Process owners: `ps -eo user,args | grep -E 'apache2|php-fpm'`
9. Alternative: `printf 'User asterisk\nGroup asterisk\n' > conf-available/zz-user.conf; a2enconf zz-user; apache2ctl -t; systemctl restart apache2` → observe, then revert.
10. SSE: drop-in present (`ProxySet flushpackets=auto`), plus a streaming probe (`text/event-stream`, one event per second, arrival timestamps).

## Observed output (checks 1-10)
Install: `s-web-install.sh 'tl13spikeMysql!' 'tl13spikeAdmin!'` (throwaway passwords) → `visudo: parsed OK`, confs enabled, `Syntax OK`, `s-web-install: done` (rc=0). Side effect measured: the script's real `tlania-admin-passwords --cli init` ran the `GRANT USAGE` root statement and left root password-only (S-DB H1 reproduced in practice).

**Finding (had to fix before check 1):** `/` served the *Apache2 Debian Default Page*. Debian's apache2 ships `/var/www/html/index.html`, and `dir.conf`'s `DirectoryIndex index.html ...` wins over the appended `index.php index.html` of our conf. `GET /index.php` worked (200). Fix applied in the container: `rm /var/www/html/index.html` (a plain file, not a conffile). Phase 15 must ship the same guarantee (e.g. the package removes/overrides the stock `index.html`); recorded under Follow-ups.

1. Login page: `grep -c input_user` → **2** (renders).
2. Login POST: **302** → `loc=https://127.0.0.1:39443/index.php`; following it with the jar renders the panel (36 menu/panel matches); session cookie persisted.
3. Module page (`menu=userlist`): **11** matches of `userlist|admin` (renders as the logged-in admin).
4. Sessions: `drwxrwx--- root asterisk /var/lib/php/session-asterisk`; files `asterisk asterisk -rw------- sess_*` (written by the pool).
5. Upload: `upload_tmp_dir=(empty) ulsize=1024M` → `stored sweb-upload.txt`; `/var/www/backup/sweb-upload.txt` owned **asterisk:asterisk**. Note: with an empty `upload_tmp_dir` PHP uses `/tmp`, a tmpfs (50% RAM) in this container — against `upload_max_filesize = 1024M`; Phase 14/15 should set a disk-backed `upload_tmp_dir`.
6. sudo helper:
   - `sudo -l -U asterisk` → `NOPASSWD: /sbin/shutdown`, the `/sbin/service ^generic-cloexec ...$` regex rule (sudo 1.9.16 parses and matches it), `/sbin/service tlaniadialer ...`, `NOPASSWD: /usr/sbin/tlania-helper`.
   - From the CLI as asterisk: `/usr/bin/tlania-helper applychanges` → `/usr/bin/tlania-helper: 2: [: unexpected operator` then **rc=0** — the dash bashism fires (finding below) but the wrapper still execs `close-on-exec.pl sudo -u root /usr/sbin/tlania-helper`; silent rc=0 proves elevation (the dispatcher prints `Helper script must be invoked as root!` and fails if sudo did not elevate; `applychanges` is a no-op without amportal).
   - From PHP through the pool: `php_user=asterisk rc=0` + the same one bashism line — works from the web too.
7. Apache readability: `find` as www-data → **empty** (no unreadable file, no non-executable dir in `/var/www/html`).
8. Process owners: `root apache2 (master)`, `www-data apache2` ×2, `root php-fpm (master)`, `asterisk php-fpm: pool tlania` ×2 — no `pool www` workers (ENV-docker merge).
9. Alternative `User asterisk`: `apache2ctl -t` → `Syntax OK` (last `User` wins), apache restarts `active`, workers become `asterisk` — **but every `.php` returns 503**: Apache-as-asterisk cannot connect to `/run/php/tlania-fpm.sock` (`listen.owner www-data`, mode 0660; asterisk is not in group www-data). Reverted (`a2disconf zz-user`, restart): workers back to `www-data`, healthz `ok php=8.4.28 user=asterisk`, login page 200. The alternative would additionally need socket-ACL changes and re-verification of every www-data assumption — rejected.
10. SSE: `conf-enabled/tlania-php-fpm.conf` → `SetHandler "proxy:unix:/run/php/tlania-fpm.sock|fcgi://localhost"`, `<Proxy> ProxySet flushpackets=auto`; `apache2ctl -M` shows `proxy_fcgi`, `setenvif`, `rewrite`, **`access_compat`** (the `order deny,allow` .htaccess files are honored). Streaming probe (`header('Content-Type: text/event-stream')`, `while (ob_get_level()>0) ob_end_clean();`, `echo "data: tick$i\n\n"; flush(); sleep(1);`): arrival timestamps **13.111 / 14.112 / 15.112** — one event per second, progressive delivery through the proxy. (Probe note: without popping PHP's output buffers first, `flush()` alone delivers everything at script end — the SSE endpoints already use the correct idiom; and a probe that loops `ob_flush()` without popping can spin an FPM worker forever, `request_terminate_timeout = 0` in this pool.)

## Findings from reading the code [read], now measured
- `/var/www/html` tree world-readable: **confirmed** (check 7 empty); `/etc/tlania.conf` `asterisk:asterisk 0600` observed after install; `/var/www/db` outside the docroot, unreadable by Apache.
- `.htaccess` needs `mod_access_compat` + `mod_rewrite`: **confirmed loaded**, rules active (`tlania-htaccess.conf` enabled).
- `User asterisk` alternative conflicts: **measured** — not just a stylistic conflict; it 503s the whole PHP stack (check 9).
- `/usr/bin/tlania-helper` `==` bashism under dash: **confirmed** (both CLI and pool); the TERM fix-up is lost but the exec still happens. Fix `==` → `=` in Phase 14.
- sudoers `/sbin/service` + regex rule: **works** on trixie (sudo 1.9.16; `sudo -l` lists every rule intact).
- `posix`/`pcntl` in php8.4-cli: **present** (`php -m`).
- `tlania-dbprocess` client names and `/sbin/pidof`: see S-DB (H6 OK, H7 fix needed).
- New (not in the read list): Debian ships `/var/www/html/index.html`, which shadows `index.php` at `/` (finding above); `tlania-admin-passwords --cli init` breaks root socket auth on trixie (S-DB H1).

## Result
**Established.** With drop-ins only (pool.d, mods-available, conf-available — no conffile of another package edited) the framework runs under the D28 stack: login renders and admin authenticates, a module page loads, sessions land in `/var/lib/php/session-asterisk` owned by asterisk, uploads written by the pool as asterisk, the sudo helper chain elevates from the CLI and from PHP, Apache reads every static file as www-data, and SSE streams progressively (`flushpackets=auto`). The `User asterisk` alternative is rejected on measurement (503 via the 0660 www-data socket). Two follow-up defects found (stock `index.html`, helper `==` bashism) plus the S-DB items; none blocks D28.

## Decision
**D28 confirmed**: Apache `www-data` + php-fpm pool `tlania` as `asterisk` behind `proxy_fcgi`, stock `www` pool neutralised by the `zz-` drop-in — exactly as written, no fallback needed. **D26 confirmed** for this surface (drop-ins only sufficed).

## Follow-ups for Phases 14-15
- Phase 14 (T14.1): `/usr/bin/tlania-helper` `==` → `=`; `/sbin/pidof` → `pidof`; the S-DB root-statement and ODBC fixes.
- Phase 15 (tlania-framework package): ensure `/` serves the app, not Debian's stock `index.html` (the package must remove or override `/var/www/html/index.html`); consider a disk-backed `upload_tmp_dir` in the ini drop-in; the pool/ini/Apache drop-ins in `docker/base-deb13/files/` are the proven starting point.
- Control-panel SSE end-to-end with the real panel code remains part of the phase task (outside this worker's brief); this spike proved the transport.
