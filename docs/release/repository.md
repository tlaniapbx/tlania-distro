# Tlania dnf repository: layout, signing and size budget

Decision D10 of the Tlania plan, task T8.3. Published on GitHub Pages of `tlaniapbx/tlania-repo`
once the repositories are public (T11.6; Pages is not available for private repositories on the
free plan). Until then the tree is built and tested locally.

## Layout

```
/                          index.html (Spanish instructions), RPM-GPG-KEY-Tlania
/el10/x86_64/              signed RPMs, repodata/ (comps-tlania.xml merged), repodata/repomd.xml.asc
/el10/SRPMS/               signed SRPMs, repodata/, repodata/repomd.xml.asc
/el10/testing/x86_64/      testing channel, same structure (empty until T8.4 publishes rc builds)
```

`tlania-release` points `[tlania]`, `[tlania-source]` and `[tlania-testing]` at these three
directories, all with `gpgcheck=1` and `repo_gpgcheck=1`. Debuginfo/debugsource RPMs are not
published (17.6 MB for Asterisk alone); a `debug/` directory can be added later.

## Build steps (what T8.4 automates)

Inside `almalinux:10` with `rpm-sign createrepo_c gnupg2` (EPEL enabled), the signing subkey
imported into a throwaway `GNUPGHOME` whose `gpg.conf` sets `digest-algo SHA512` (otherwise GnuPG
signs with SHA-256), see `key-rotation.md`:

1. `rpmsign --define "_gpg_name <subkey-fpr>!" --addsign el10/x86_64/*.rpm el10/SRPMS/*.rpm`
2. `createrepo_c -g comps-tlania.xml el10/x86_64` (`comps/comps-tlania.xml` in tlania-distro:
   group `tlania`, mandatory `tlania` and `tlania-release`); `createrepo_c el10/SRPMS`,
   `createrepo_c el10/testing/x86_64`
3. `gpg --local-user <subkey-fpr>! --detach-sign --armor repodata/repomd.xml` in each directory

## Local trial (2026-11-21)

Tree: tlania-release 1.0-1 (3 RPMs + SRPM), tlania-asterisk 24.0.0-1 (6 RPMs + SRPM, no debug),
the 20 component RPMs from the last green `main` CI runs (2026-11-21 08:53-08:54 UTC).

| Check | Result |
|---|---|
| `rpm -K` of all 30 RPMs/SRPMs, container with only `RPM-GPG-KEY-Tlania` imported | 30 × `digests signatures OK`; header signature `RSA/SHA512 ... Key ID 8fb57350dd0cf4f7` |
| `sq packet dump` of the key and of the three `repomd.xml.asc` | every signature `Hash algo: SHA512` |
| `dnf --repofrompath ... gpgcheck=1 repo_gpgcheck=1 install tlania-release` (tree served by `python3 -m http.server` on 127.0.0.1, container `--network host`) | imports key 0x9BC99E1A (fingerprint shown), installs `tlania-release` + `epel-release`; `/etc/os-release` still owned by `almalinux-release` |
| then `dnf install tlania-asterisk` (CRB + EPEL enabled) | installs (spandsp, uriparser from EPEL) |
| tampered `repomd.xml` (one comment added) | `repomd.xml GPG signature verification error: Bad PGP signature`, nothing installed |
| `dnf install tlania` | **fails**: `issabel-geoip` requires `GeoIP` / `libGeoIP.so.1()(64bit)`, which neither AlmaLinux 10 nor EPEL 10 provide; see the T8.1 evidence |
| `dnf install` of the 22 other meta requirements (CRB + EPEL, no Remi) | resolves 663 packages, runs the transaction; 24 `issabel*`/`tlania*` packages installed, PHP from AppStream (`php8.4-cli`, `php8.4-fpm` 8.4.27), 0 Remi packages; dnf then hung after the last scriptlet in the non-systemd container (killed after ~15 min; not reproduced on systemd, to recheck in the QEMU install T9.8) |

## Size budget (GitHub Pages: 1 GB per site, 100 MB per file)

| Part | Size |
|---|---|
| `el10/x86_64` (29 RPMs + repodata) | 92.4 MB |
| `el10/SRPMS` (2 SRPMs) | 53.8 MB |
| Whole tree measured | 146.2 MB |
| Largest files | tlania-asterisk SRPM 53.7 MB, issabelPBX 23.4 MB, tlania-asterisk-moh 14.4 MB, issabel-pbx 12.5 MB |
| Files over 100 MB | none |

Component SRPMs were not in the CI artifacts; they are about the size of their noarch RPMs
(~70 MB together), so one complete release is about 215-220 MB. Pages therefore holds about four
releases (T8.4 keeps previous releases for `dnf downgrade`): prune to the current and previous
release in `stable` and the last rc in `testing`, or move SRPMs to GitHub Releases (U6) when the
site passes ~800 MB. No single file is near the 100 MB limit; the Asterisk SRPM is the largest and
grows only with the upstream tarballs.
