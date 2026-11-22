# S-AST: Asterisk 24 builds and boots on trixie x86-64-v1 (D27, D8)

## Status
**DONE (2026-11-21).** Asterisk **24.0.0** built in a throwaway `debian:13` container
(`ast-spike-build`, GCC 14.2.0, OpenSSL 3.5.9, bundled pjproject 2.17.0, D8 menuselect line,
`BUILD_NATIVE` off) and proven on a local QEMU guest with `-cpu qemu64`: `asterisk -V`,
10 s `asterisk -cvvv` console run, `core stop gracefully`, 311 modules loaded, 0 illegal
instructions. `tlania/*` images and containers were not touched (own throwaway container
only, removed afterwards). Scratch: `/home/desarrollo/tlania-lab/d13/ast-spike/`
(`dl`, `src`, `logs`, `img`, `guest`, `ast-img.tar.gz`; 2.1 GB, kept as evidence).

| Item | State |
|---|---|
| Latest 24.x on 2026-11-21 | 24.0.0 (sha256 verified against the GitHub release asset) |
| Builds on trixie, GCC 14 / OpenSSL 3.5 | **proven** (`make` ≈ 80 s at `-j12`) |
| Bundled pjproject | **proven** (2.17.0, fetched at configure time, built as `libasteriskpj.so.2`) |
| D8 module list (menuselect) | **proven** (all 7 named modules built; diff = `BUILD_NATIVE` + sounds only) |
| No native CPU tuning | **proven** (0 × `-march=native`/`-mtune=native` in the full build log) |
| Starts on x86-64-v1 (`-cpu qemu64`) | **proven** under `-accel tcg` (independent rerun, see below); the first KVM run only masked CPUID and proved nothing on its own |
| Module directory (D27) | **confirmed**: `/usr/lib/asterisk/modules` (no multiarch) |

## Question
Does the latest Asterisk 24.x (with GCC 14/OpenSSL 3.5 from trixie, bundled pjproject, the
D8 module list via menuselect, and no native CPU tuning) build on Debian 13, and does the
resulting binary start on an x86-64-v1 CPU (`-cpu qemu64`)? Which module/config directory
layout must D27 state, and does the D8 menuselect selection survive trixie unchanged?

## Method
- Version chosen: latest 24.x published on 2026-11-21 = **24.0.0**
  (`downloads.asterisk.org/pub/telephony/asterisk/asterisk-24.0.0.tar.gz`; sha256
  `ece42a75bc965180007c56b03f2fd1dc8484eb84fc4cddc090db0ee5d5da1af9`, equal to the GitHub
  release asset of tag `24.0.0`; the site publishes no `.sha1`/`.md5` anymore, only `.asc`).
- Throwaway container: `sudo docker run -d --name ast-spike-build
  -v /home/desarrollo/tlania-lab/d13/ast-spike:/work debian:13` (the existing `tlania/*`
  images and `tl13-base-1` untouched); build deps via `apt-get install -y
  --no-install-recommends` (research §3 list; exact versions below).
- Configure and menuselect exactly as the `tlania-asterisk` RPM spec (D8), with the EL-only
  `--libdir=/usr/lib64` dropped (Debian default `/usr/lib`):
  `./configure --with-pjproject-bundled --with-jansson-bundled=no` →
  `make menuselect.makeopts` → `menuselect/menuselect --disable BUILD_NATIVE --enable
  app_confbridge --enable app_mixmonitor --enable res_fax --enable res_fax_spandsp --enable
  cdr_adaptive_odbc --enable res_odbc --enable func_odbc --disable-category
  MENUSELECT_CORE_SOUNDS --disable-category MENUSELECT_MOH --disable-category
  MENUSELECT_EXTRA_SOUNDS menuselect.makeopts` → `make -j12 NOISY_BUILD=1` →
  `make install DESTDIR=/work/img` + `make samples DESTDIR=/work/img`.
- Boot test: throwaway local QEMU guest, one-off command (`lab/qemu-deb13.sh` did not exist
  yet): `qemu-system-x86_64 -machine q35 -accel kvm -cpu qemu64 -m 1024 -smp 2 -display
  none -serial file:… -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22123-:22 …` with the Debian
  13 `genericcloud` qcow2 (sha512 from `cloud.debian.org` verified) as backing image plus a
  NoCloud seed (throwaway user `spike`, lab SSH key). Install prefix (`ast-img.tar.gz`,
  60 MB) copied in over SSH and extracted at `/`; runtime libraries installed from trixie
  packages. Then `asterisk -V`, a `asterisk -cvvv` console run fed `core stop gracefully`
  after 10 s through a FIFO, and CLI checks.
- Instruction-set proof: a `-cpu qemu64` run under **TCG** is primary (only TCG enforces the
  CPU model; KVM merely masks CPUID, see the control below); secondary: `objdump -d` of the binary, all 314 modules and
  `libasteriskpj.so.2`, scanned for v2/v3-only mnemonics.

## Observed output

### Toolchain (container, debian:13 = trixie)
```
gcc (Debian 14.2.0-19) 14.2.0
PKG libssl-dev:amd64  3.5.9-1~deb13u1        PKG libjansson-dev  2.14-2+b3
PKG libspandsp-dev:amd64 0.0.6+dfsg-2.2      PKG unixodbc-dev    2.3.12-2+deb13u1
PKG libpri-dev 1.6.0-2                       PKG libncurses-dev  6.5+20250216-2
```
Configure tail: `configure: OS type : linux-gnu`, `Host CPU : x86_64`.

### Bundled pjproject
The 24.0.0 release tarball does **not** contain `third-party/pjproject/`; the first
configure run failed with `configure: error: A download utility (wget, curl, or fetch) is
required to download bundled pjproject`. After installing `curl`+`wget`, configure fetched
pjproject **2.17.0** (`third-party/pjproject/source/pjlib/include/pj/config.h`:
`PJ_VERSION_NUM_MAJOR 2 / MINOR 17 / REV 0`) from
`raw.githubusercontent.com/asterisk/third-party/master/pjproject/…` (per its Makefile) and
built it into an **Asterisk-owned shared library** installed as `/usr/lib/libasteriskpj.so.2`
(+ `libasteriskssl.so.1`) — not a static link and not a system pjproject dependency.

### menuselect: D8 list vs result
`make menuselect.makeopts` (defaults) vs after the D8 line — the only changes:
```
- MENUSELECT_CFLAGS=BUILD_NATIVE OPTIONAL_API
+ MENUSELECT_CFLAGS=OPTIONAL_API            ← BUILD_NATIVE is ON by default; the explicit --disable is REQUIRED
- MENUSELECT_CORE_SOUNDS=CORE-SOUNDS-EN-GSM
- MENUSELECT_MOH=MOH-OPSOUND-WAV
+ (both cleared: sounds not part of the binary build; D8 ships them as subpackages)
```
Deltas: **no module of the D8 set was pruned**. All 7 explicitly enabled modules were
already default-enabled once their deps are present (the `--enable`s are no-ops with the
research §3 dep list installed, exactly like on the alma10 VM):
`app_confbridge.so app_mixmonitor.so res_fax.so res_fax_spandsp.so cdr_adaptive_odbc.so
res_odbc.so func_odbc.so` — all built. Modules that stayed off are all in
`MENUSELECT_DEPSFAILED` (missing optional libs, none in D8): `chan_dahdi`/`app_flash`/
`codec_dahdi` (no dahdi headers — D33 optional, expected), `chan_console`, `chan_mobile`,
`app_jack`, `func_curl`/`res_curl`/`res_config_curl`, `func_speex`/`codec_speex`,
`cdr/cel_{pgsql,radius,tds,beanstalkd}`, `res_config_{ldap,pgsql}`, `res_xmpp`, `pbx_lua`,
`format_ogg_vorbis`/`format_ogg_speex`, `codec_{opus,silk,siren7,siren14,g729a}`,
`res_snmp`, `res_corosync`, `res_ari_mailboxes`, calendar/resource extras, and the test
suite (not selected). 209 modules built in the classic dirs, **314 installed**.

### Build
`grep -c -- "-march=native\|-mtune=native" make.log` → **0** (full `NOISY_BUILD` command
log). Result:
```
+--------- Asterisk Build Complete ---------+
+ Asterisk has successfully been built, and +
+ can be installed by running:  make install +
+-------------------------------------------+
```
Wall time ≈ 80 s at `make -j12` (28-core shared host).

### Install layout (`make install DESTDIR` + `make samples DESTDIR`, 144 MB)
```
/usr/sbin/asterisk
/usr/lib/asterisk/modules/          314 modules (.so)
/usr/lib/libasteriskpj.so.2 -> libasteriskpj.so (+ libasteriskssl.so.1)   ← plain /usr/lib, no multiarch
/etc/asterisk/                      106 sample config files (incl. asterisk.conf, modules.conf, pjsip.conf)
/var/lib/asterisk/  agi-bin documentation firmware images keys moh phoneprov rest-api scripts sounds static-http
/var/spool/asterisk/ dictate meetme monitor recording system tmp voicemail
/var/log/asterisk/  cdr-csv cdr-custom cel-custom
```
`make samples` works under `DESTDIR`; sample `asterisk.conf` sets all directory options.

### qemu64 guest (Debian 13 genericcloud 13.7, KVM: CPUID masked only, not a v1 proof)
```
$ grep -m1 flags /proc/cpuinfo
flags: fpu de pse tsc msr pae mce cx8 apic sep mtrr pge mca cmov pat pse36 clflush mmx
fxsr sse sse2 ht syscall nx lm constant_tsc nopl xtopology cpuid tsc_known_freq …
                                            ← CPUID ends at sse2, but under KVM the host CPU still executes SSE4.2/POPCNT
$ /usr/sbin/asterisk -V
Asterisk 24.0.0
```
Console run (`asterisk -cvvv`, `core stop gracefully` after 10 s via FIFO, exit 0):
```
Asterisk 24.0.0, Copyright (C) 1999 - 2025, Sangoma Technologies Corporation and others.
…
Asterisk Ready.
…
Waiting for inactivity to perform halt...
    -- Unregistering FAX module type 'Spandsp'
Asterisk cleanly ending (0).
Executing last minute cleanups
```
No `SIGILL`/illegal instruction/segfault anywhere in the console log. Daemon round:
```
$ asterisk -rx "core show version"
Asterisk 24.0.0 built by root @ fa743d19672c on a x86_64 running Linux on 2026-11-21 23:52:19 UTC
$ asterisk -rx "core show settings" | grep -iE "director"
  Configuration directory:     /etc/asterisk
  Module directory:            /usr/lib/asterisk/modules
  Spool directory:             /var/spool/asterisk
  Log directory:               /var/log/asterisk
  Run/Sockets directory:       /var/run/asterisk
  VarLib/Data directory:       /var/lib/asterisk
$ asterisk -rx "module show like ."
311 modules loaded            ← 314 installed; res_hep, res_hep_pjsip, res_hep_rtcp do not autoload (standard upstream behaviour: explicit load only)
```

### objdump spot-check (secondary proof)
Disassembly of `/usr/sbin/asterisk` + all 314 modules + `libasteriskpj.so.2`:
1,845,573 instructions scanned; word-bounded scan for v2/v3-only mnemonics
(SSE3 `haddp*|lddqu`, SSSE3 `phadd*|pshufb|palignr|pabs*`, SSE4.1 `pmulld|pmaxsb|pextrb|ptest|packusdw`,
SSE4.2 `crc32|pcmpgtq`, `popcnt|lzcnt|movbe`, AES/PCLMUL/RDRAND, AVX `v*`): **0 hits**.
(The only pattern matches were SSE2-baseline `pextrw`/`pmaxsw` — v1-legal — and `call
crc32@plt`, the *zlib function call*, not the SSE4.2 instruction.)

### KVM vs TCG control and independent TCG run (supervisor review, 2026-11-21)
The first guest above ran with `-accel kvm`. KVM only hides feature flags from CPUID; the
host CPU still executes the instructions. Control: a static probe executing `popcnt` and
`crc32` on two `-cpu qemu64` guests:
```
accel=kvm -cpu qemu64: cpuinfo: no popcnt/sse4_2   -> probe exit=0 (v2 instructions EXECUTED)
accel=tcg -cpu qemu64: cpuinfo: no popcnt/sse4_2   -> Illegal instruction, exit=132
```
So the KVM run is not a v1 proof. The same `ast-img.tar.gz`
(sha256 `f06f6a12316bebbecd56bc32924926ca9f3d8abc08f2ddbadc5d5c4adfb7d9f5`) was rerun under
`-accel tcg -cpu qemu64` (2 vCPU, 2 GB, same runtime package set):
```
$ /usr/sbin/asterisk -V
Asterisk 24.0.0
$ asterisk -rx "core waitfullybooted"; asterisk -rx "core show uptime"
System uptime: 9 seconds
$ asterisk -rx "module show" | tail -1
327 modules loaded
$ asterisk -rx "module show like pjsip" | tail -1 ; asterisk -rx "module show like codec" | tail -1
50 modules loaded
11 modules loaded
$ asterisk -rx "core stop gracefully"
Asterisk cleanly ending (0).
$ dmesg | grep -iE "invalid opcode|traps:"     -> none
$ grep -iE "illegal|sigill|segfault" ast-fg.log -> none
```
(`module show` and `module show like .` count differently: 327 vs 311 in the first run.)
Independent static scan: 318 ELF files of the tree (binary, modules, libraries), 0 with
SSSE3/SSE4/POPCNT/CRC32/MOVBE/BMI/AVX mnemonics; positive control on the probe: 5042 hits.
Evidence and scripts: `~/tlania-lab/d13/supervisor/` (`S-AST-tcg-evidence.md`,
`ast-tcg-run.sh`, `probe.c`). `lab/qemu-deb13.sh` now defaults to TCG for this reason.

### Guest runtime dependencies (Debian packages, same suite)
`libedit2 libjansson4 libsqlite3-0 libuuid1 libssl3t64 libsrtp2-1 libspandsp2t64 libtiff6
libcodec2-1.2 libunbound8 liburiparser1 libodbc2 libevent-2.1-7t64 libltdl7 libnss3
libnspr4 libtinfo6` (+ base libs). Derived mechanically: `ldd` of the binary and every
module, sonames mapped to packages on the same distro.

## Result
**Established.** The latest 24.x (24.0.0) builds on Debian 13 trixie with GCC 14.2.0 and
OpenSSL 3.5.9, bundled pjproject 2.17.0, and the D8 menuselect line, in about 80 s at
`-j12`; nothing of the D8 module set was pruned; the binary carries no host tuning
(`BUILD_NATIVE` explicitly disabled; zero `-march=native`); and the built tree starts,
loads 311 modules and shuts down cleanly on an emulated x86-64-v1 CPU (`-accel tcg -cpu qemu64`), corroborated by two independent
instruction-level scans of all shipped objects.

## Decision
- **D27 CONFIRMED**, with the concrete layout to state: modules
  `/usr/lib/asterisk/modules`, configs `/etc/asterisk`, spool `/var/spool/asterisk`,
  logs `/var/log/asterisk`, runtime `/var/run/asterisk`, varlib `/var/lib/asterisk`,
  cache `/var/cache/asterisk`; binary `/usr/sbin/asterisk`. No multiarch
  (`/usr/lib/x86_64-linux-gnu`) path is used by upstream's own install, and nothing
  (third-party co-installation, multiarch foreign builds) requires it for Tlania.
- **D8 CONFIRMED on trixie**: the spec's configure/menuselect block ports verbatim except
  `--libdir=/usr/lib64` (EL-only). Two refinements: (1) `BUILD_NATIVE` is **on by
  default** upstream, so the explicit `--disable BUILD_NATIVE` is mandatory, not cosmetic;
  (2) the bundled pjproject is downloaded at configure time (not in the tarball) and is
  installed as Asterisk-owned `libasteriskpj.so.2` in `/usr/lib` — the `.deb` must ship
  it (no system `libpjproject` dependency created).

## Follow-ups
- T15/D41 packaging: the asterisk orig tarball alone is not buildable offline — vendor the
  pinned pjproject 2.17.0 tarball as a second orig (as D41 already plans) and keep the
  checksum; sounds remain outside the binary build (subpackages).
- T15 packaging: consider `--disable-build-details` — the binary embeds builder user,
  hostname/container id and timestamp (`built by root @ fa743d19672c …`), which hurts
  reproducibility (cosmetic here, no CPU-tuning effect; the TCG `qemu64` run proves that).
- T15 packaging: add `libxslt1-dev` to Build-Depends if the full XML documentation should
  be embedded (console warned `XSLT support not found`); harmless for runtime.
- T15: check `modules.conf` handling for `res_hep*` (built, not autoloaded — expected).
- The remaining D8/D27 packaging pieces (systemd unit, sysusers.d `asterisk`, tmpfiles.d
  for `/run/asterisk`, `Provides/Conflicts/Replaces: asterisk`) were not part of this spike.
- Scratch kept as evidence (2.1 GB): `/home/desarrollo/tlania-lab/d13/ast-spike/`
  (`dl/` tarball + qcow2, `src/` build tree, `logs/` full build/install logs,
  `img/` DESTDIR tree, `ast-img.tar.gz`, `guest/` overlay + serial log). The parent may
  prune it once the spike is reviewed; the throwaway container `ast-spike-build` and the
  QEMU guest were already removed (other workers' containers untouched).
