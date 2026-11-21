# ENV-docker — Debian 13 docker environments (T13.2, docker part)

## Status
**DONE (2026-11-21).** Steps 1-7 executed on the dev machine; all observed outputs below. Follow-ups kept at the end for Phases 14-15.

| Item | State |
|---|---|
| `tlania/deb-build:13` image | built (already present, verified: `b8f98b3b2404`, 1.2 GB) |
| hello `.deb` builds, lintian-clean | **proven** (`dpkg-buildpackage` + `lintian --info`: 0 errors, 0 warnings, no output at all) |
| `tlania/base:deb13` built and booted | **proven** (`compose up`, container `tl13-base-1`) |
| systemd `running`, no failed units | **proven** (first boot, no extra masking needed beyond the Dockerfile's list) |
| hello `.deb` installs in the base container and runs | **proven** (`tlania-hello ok on Debian 13.7`) |
| healthz | **proven** (`ok php=8.4.28 user=asterisk`) |

Next commands (executed, from `tlania-distro/docker`; `OUT=$(mktemp -d); chmod 777 $OUT`):
1. `sudo docker images | grep tlania/deb-build` — present
2. `sudo docker run --rm -v "$PWD/deb-build/hello:/src/tlania-hello:ro" -v "$OUT:/out" tlania/deb-build:13 sh -c 'cp -a /src/tlania-hello /tmp/b && cd /tmp/b && dpkg-buildpackage -us -uc -b && lintian --info ../*.changes && cp ../*.deb /out/'` — clean
3. `sudo docker build -t tlania/base:deb13 base-deb13` — success
4. `sudo docker compose -f base-deb13/compose.yaml up -d` — `tl13-base-1` up, ports 127.0.0.1:39080/39443 only
5. `sudo docker exec tl13-base-1 systemctl is-system-running --wait` — `running`
6. `sudo docker cp $OUT/tlania-hello_5.0.0.1_all.deb tl13-base-1:/tmp/ && ... apt-get install` — **see gotcha below; use `/root/`, not `/tmp/`**
7. `curl -s http://127.0.0.1:39080/healthz.php` — `ok php=8.4.28 user=asterisk` (before S-WEB; afterwards the framework's `tlania.conf` redirects all http → https on the **same** port, so from the host use `curl -sk https://127.0.0.1:39443/healthz.php` — same body)

**Gotcha (docker cp vs tmpfs):** `docker cp <file> container:/tmp/` reports success but the file is invisible: `docker cp` writes to the image layer, and `/tmp` is a tmpfs mount in this container (compose `tmpfs: [/run, /run/lock, /tmp]`), so the copy is shadowed. Copy to `/root/` (or any non-tmpfs path) and `apt-get install -y /root/tlania-hello_5.0.0.1_all.deb`.

## Question
Can the Tlania `.deb` toolchain and a systemd test base be built from unmodified Debian 13 packages only (D23), with drop-ins only (D26)?

## Method and observed output

### Package availability (proven earlier)
```
$ sudo docker pull -q debian:13 && sudo docker image inspect debian:13 --format '{{index .RepoDigests 0}}'
debian@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6
dh-php: 5.10            piuparts: 1.6.0          aptly: 1.6.1+ds1-3
xorriso: 1.5.6-1.2+b1   shellcheck: 0.10.0-1     debhelper: 13.24.2
lintian: 2.122.0+deb13u1
php8.4-cli / php8.4-fpm: 8.4.28-1~deb13u1
apache2: 2.4.71-1~deb13u1
mariadb-server: 1:11.8.9+ds-0+deb13u1
odbc-mariadb: 3.1.15-5  libapache2-mod-fcgid: 1:2.3.9-4
/etc/debian_version: 13.7
Server Version: 29.9.3 / Storage Driver: overlayfs / Cgroup Driver: systemd / Cgroup Version: 2
```

### hello package (step 2, trimmed)
```
dpkg-buildpackage: info: source package tlania-hello / version 5.0.0.1
dpkg-deb: building package 'tlania-hello' in '../tlania-hello_5.0.0.1_all.deb'.
dpkg-buildpackage: info: binary-only upload (no source included)
(lintian --info: no output, exit 0 → 0 errors, 0 warnings)
-rw-r--r-- 2016 tlania-hello_5.0.0.1_all.deb
```

### base image + boot (steps 3-5)
```
Successfully built f1d90f10506d / Successfully tagged tlania/base:deb13
tl13-base-1  Up  127.0.0.1:39080->80/tcp, 127.0.0.1:39443->443/tcp
$ sudo docker exec tl13-base-1 systemctl is-system-running --wait
running            (rc=0; systemctl --failed: empty)
```
The Dockerfile's masked list (apt/dpkg timers, getty, console-getty, logind) was sufficient: no unit failed, nothing extra to mask.

### policy-rc.d (design verified both ways)
During `docker build` no service start was attempted by any postinst (build completed; mariadb not running in a layer). In the running container `systemctl is-active mariadb apache2 php8.4-fpm cron` → all `active`, and the hello `.deb` installed cleanly (services already startable). `ls -l /sbin/pidof` note: see S-DB hypothesis 7.

### hello install + healthz (steps 6-7)
```
Setting up tlania-hello (5.0.0.1) ...
tlania-hello ok on Debian 13.7
$ curl -s http://127.0.0.1:39080/healthz.php
ok php=8.4.28 user=asterisk
$ ps -o user,args -C php-fpm8.4 -C apache2
root     php-fpm: master process (/etc/php/8.4/fpm/php-fpm.conf)
root     /usr/sbin/apache2 -k start
www-data /usr/sbin/apache2 -k start
www-data /usr/sbin/apache2 -k start
asterisk php-fpm: pool tlania
asterisk php-fpm: pool tlania
```

### FPM repeated-pool merge (design question, measured)
`pool.d/zz-tlania-www-off.conf` re-opening `[www]` **is merged into the stock pool** (FPM keeps one `[www]`, last value wins):
```
$ php-fpm8.4 -tt 2>&1 | grep -A6 'NOTICE: \[www\]'
NOTICE: [www]
NOTICE:  user = www-data
NOTICE:  listen = /run/php/php8.4-fpm-www-disabled.sock
NOTICE:  listen.owner = root
NOTICE:  listen.mode = 0600
NOTICE:  pm = ondemand
NOTICE:  pm.max_children = 1
```
`ps` shows zero `pool www` workers — only `pool tlania` (asterisk). Alternative 1 (own global FPM config) is **not** needed.

## Design (verified, one amendment)
- **deb-build**, **policy-rc.d**, **systemd as PID 1**, **asterisk user**, **php-fpm pool**, **sessions**, **Apache**: all as written; behavior confirmed by the outputs above.
- **Disabling the stock `www` pool**: confirmed working via the `zz-` repeated-section merge (see measurement above). No fallback needed.
- Amendment: `docker cp` into `/tmp` is shadowed by the tmpfs mount (gotcha above); use `/root/` for file hand-off into this container.

## Result
**Established.** `tlania/deb-build:13` builds a lintian-clean `.deb`; `tlania/base:deb13` boots systemd `running` (0 failed units) with Apache (www-data) + php-fpm pool `tlania` (asterisk) + MariaDB 11.8; the hello `.deb` installs and runs inside the running base container; healthz answers `ok php=8.4.28 user=asterisk`. Everything comes from Debian's own archive, drop-ins only.

## Decision
**D26 confirmed** (drop-ins only was enough for the whole base image: pool.d, mods-available, conf-available — no conffile of another package touched). **D28 partially confirmed here** (Apache www-data + pool asterisk serve PHP; the full app-level proof is S-WEB). No decision changed.

## Follow-ups for Phases 14-15
- Merge `docker/deb-build/README.md` into `docker/README.md`; add `deb-build` / `base-deb13` targets to `docker/Makefile` (outside this worker's edit surface).
- `packages@tlania.invalid` in the hello changelog is a placeholder maintainer address — replace with the project's real one when the real packages name it.
- Scratch dirs of this run (outside the repo): `/tmp/gp187EQ9/gasq0ocW/tmp.kHhL1LhIPa` (hello `.deb`), `/tmp/gp187EQ9/gasq0ocW/tmp.qCarwTn1Mq` (rsync copies), `/tmp/sweb-*` (curl artifacts).
