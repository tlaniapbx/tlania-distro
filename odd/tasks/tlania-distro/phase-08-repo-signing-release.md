# Phase 8 — Release package, signing key, dnf repository, release pipeline
> **SUPERSEDED 2026-11-21 by D22 (base Debian 13): replaced by phase 16. Kept as the record of the EL10/RPM line (tag `el10-final`); unchecked boxes below are not pending work.**
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S5, S11, S12, D1, D10, D11 · Route: inline · Depends on: Phase 7 (T8.1-T8.3 can start after Phase 1)

Objective: `dnf install tlania` works on any AlmaLinux 10 from a signed public repository, with sources published.

## Entry criteria
- [x] Repos `tlania-release`, `tlania-repo` exist (T1.4)

## Tasks

### T8.1 `tlania-release` packages
Risk: item 5 · Spec `tlania-release.spec` (noarch)
- [x] `tlania-release`: `/etc/tlania-release` ("Tlania 0.1.0 alpha"), `/etc/yum.repos.d/tlania.repo` (`[tlania]` enabled, `gpgcheck=1`, `repo_gpgcheck=1`, `gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-Tlania`; `[tlania-source]` and `[tlania-testing]` disabled), the public key, `/etc/issue.d/tlania.issue`, `/etc/motd.d/tlania`, dnf var `tlaniarelease`
- [x] Does NOT provide `system-release`/`redhat-release`; `/etc/os-release` untouched (D1) — asserted by test
- [x] `Requires: epel-release`; Remi: `Requires: remi-release` (resolvable from the ISO repo or installed first by netinstall)
- [x] `tlania` meta package: requires the 20 components + `tlania-asterisk`; replaces the phantom `issabel` package queried by framework (spec:275 → `rpm -q tlania`)
- [x] `tlania-branding`: assets of T6.6
- [x] `comps-tlania.xml`: group `tlania` (mandatory: `tlania-distro`, `tlania-release`)
- [ ] Verify: `rpmlint`; clean container: local repo + EPEL + Remi → `dnf install tlania` resolves and installs
Evidence: tlania-release 8421b22 (pushed): tlania-release (Requires epel-release only — no remi-release, D9 revised; no system-release Provides, no os-release file: asserted), meta `tlania` (20 components incl. themes-extra + tlania-asterisk/release/branding, one Requires per line), tlania-branding skeleton; comps `tlania-distro/comps/comps-tlania.xml`; rpm_test 45/0, rpmlint 0 errors. Verify box open: `dnf install tlania` fails: issabel-geoip Requires GeoIP / libGeoIP.so.1, absent from AlmaLinux 10 + EPEL 10 (on the VM they come from Remi) — decision pending with T2.7. The other 22 requirements resolve (663 packages, PHP 8.4.27 AppStream, no Remi). framework.spec:275 phantom `issabel` query left for Phase 6.

### T8.2 Signing key
Risk: item 2 · Specs: D11
- [x] Temporary `GNUPGHOME` under `mktemp -d` (outside any worktree): primary RSA-4096 certify-only, expiry 5 years; signing subkey RSA-4096, expiry 2 years; digest SHA-512; UID "Tlania Release Signing Key <address chosen by the user>"
- [x] `sq inspect` on AlmaLinux 10: no SHA-1 anywhere; `rpmkeys --import` accepts it
- [x] Public key → `tlania-release`; fingerprint → README, release notes, netinstall script (pinned)
- [x] Secret subkey + passphrase → GitHub Actions secrets of `tlania` (environment `release`, required reviewer = the user)
- [ ] Primary secret key + revocation certificate handed to the user (U5); temporary home shredded
- [x] Rotation procedure written (`docs/release/key-rotation.md`)
- [ ] Verify: test RPM signed in CI, `rpm -K` OK on a clean AlmaLinux 10 container with only the public key
Evidence: primary A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A (RSA-4096 certify, 2031-11-20), signing subkey F612 2142 67D8 87A1 4FCB 03FA 8FB5 7350 DD0C F4F7 (RSA-4096, 2028-11-20); UID without e-mail; files in `/home/desarrollo/tlania-lab/keys/signing/` (0700/0600) for the user to move offline (U5); temp GNUPGHOME shredded. `sq inspect` no SHA-1, all signatures SHA512 (needs `digest-algo SHA512` in gpg.conf: GnuPG defaults to SHA-256); `rpm -K` 30/30 OK in a clean container with only the public key. Secrets TLANIA_SIGNING_KEY/TLANIA_SIGNING_PASSPHRASE in environment `release` of tlania-distro — required reviewer refused on the free plan for private repos: add at T11.6. Rotation doc `docs/release/key-rotation.md`. CI signing proof belongs to T8.4.

### T8.3 Repository layout and hosting
Specs: D10
- [x] `tlania-repo` `gh-pages`: `el10/x86_64/` (RPMs + repodata + `repomd.xml.asc` + comps), `el10/SRPMS/`, `el10/testing/x86_64/`, `RPM-GPG-KEY-Tlania`, `index.html` with instructions
- [x] Size check against Pages limits (1 GB site, 100 MB per file): RPM sizes measured (sounds packages are the risk); if over → RPM files on GitHub Releases with repodata `xml:base`/location pointing there, or U6 hosting
- [ ] Verify: `dnf --repofrompath` from another network installs with `gpgcheck=1 repo_gpgcheck=1`
Evidence: local signed tree (29 RPMs, repodata + comps, repomd.xml.asc, key, index.html es), 146 MB, largest file 53.7 MB (Asterisk SRPM): fits Pages (≈220 MB per release with all SRPMs). dnf over local HTTP with gpgcheck=1 repo_gpgcheck=1: tlania-release and tlania-asterisk install; tampered repomd → "Bad PGP signature". Write-up `docs/release/repository.md`. Publishing (gh-pages) after T11.6.

### T8.4 Release workflow
Risk: item 5 · `tlania-distro/.github/workflows/release.yml`, container `almalinux:10` (digest pinned)
- [ ] Inputs: tag set (one tag name across repos) and channel (`testing`/`stable`)
- [ ] Build all component RPMs + SRPMs, `tlania-asterisk` (cached by source hash), `tlania-release`; run every repo test suite; package gate
- [ ] `rpmsign --addsign` → `createrepo_c -g comps-tlania.xml` → detached signature of `repomd.xml`
- [ ] `release-manifest.txt` (every NEVRA + sha256 of inputs), signed
- [ ] Publish to `testing`; promotion to `stable` is a separate manual job (copy, no rebuild)
- [ ] Keep previous release RPMs for `dnf downgrade`
- [ ] Verify: dry run to `testing`; two runs of the same tags → same NEVRA list
Evidence:

### T8.5 Update policy
- [ ] `docs/release/updates.md`: version scheme (Tlania X.Y = AlmaLinux 10 minor it was validated on), testing → stable promotion rule, security fix path, how AlmaLinux/EPEL/Remi updates reach servers (not held back; documented risk), optional `dnf-automatic` security-only config shipped disabled
- [ ] `dnf versionlock`/exclude guidance for Asterisk (only from `tlania`)
Evidence:

### T8.6 Source availability
Specs: S4, S11
- [ ] SRPM for every Tlania binary in `el10/SRPMS`
- [ ] For AlmaLinux/EPEL/Remi binaries on the ISO: `SOURCES.md` on the ISO and site pointing to their public source repos per package origin, plus a written offer valid 3 years (GPLv2 §3 route) from the publisher
- [ ] Verify: for 5 random ISO packages the source can actually be fetched by following `SOURCES.md`
Evidence:

## Exit gate
- [ ] Signed repo live in `testing` with rc1
- [ ] Clean AlmaLinux 10.3 + `tlania-release` → `dnf install tlania` works with signature checks on
- [ ] Key custody confirmed by the user

## Rollback
Remove the published tree (repo is not announced yet); revoke and regenerate the key if exposed.
