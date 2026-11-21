# Phase 8 — Release package, signing key, dnf repository, release pipeline
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S5, S11, S12, D1, D10, D11 · Route: inline · Depends on: Phase 7 (T8.1-T8.3 can start after Phase 1)

Objective: `dnf install tlania` works on any AlmaLinux 10 from a signed public repository, with sources published.

## Entry criteria
- [ ] Repos `tlania-release`, `tlania-repo` exist (T1.4)

## Tasks

### T8.1 `tlania-release` packages
Risk: item 5 · Spec `tlania-release.spec` (noarch)
- [ ] `tlania-release`: `/etc/tlania-release` ("Tlania 1.0"), `/etc/yum.repos.d/tlania.repo` (`[tlania]` enabled, `gpgcheck=1`, `repo_gpgcheck=1`, `gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-Tlania`; `[tlania-source]` and `[tlania-testing]` disabled), the public key, `/etc/issue.d/tlania.issue`, `/etc/motd.d/tlania`, dnf var `tlaniarelease`
- [ ] Does NOT provide `system-release`/`redhat-release`; `/etc/os-release` untouched (D1) — asserted by test
- [ ] `Requires: epel-release`; Remi: `Requires: remi-release` (resolvable from the ISO repo or installed first by netinstall)
- [ ] `tlania` meta package: requires the 20 components + `tlania-asterisk`; replaces the phantom `issabel` package queried by framework (spec:275 → `rpm -q tlania`)
- [ ] `tlania-branding`: assets of T6.6
- [ ] `comps-tlania.xml`: group `tlania` (mandatory: `tlania-distro`, `tlania-release`)
- [ ] Verify: `rpmlint`; clean container: local repo + EPEL + Remi → `dnf install tlania` resolves and installs
Evidence:

### T8.2 Signing key
Risk: item 2 · Specs: D11
- [ ] Temporary `GNUPGHOME` under `mktemp -d` (outside any worktree): primary RSA-4096 certify-only, expiry 5 years; signing subkey RSA-4096, expiry 2 years; digest SHA-512; UID "Tlania Release Signing Key <address chosen by the user>"
- [ ] `sq inspect` on AlmaLinux 10: no SHA-1 anywhere; `rpmkeys --import` accepts it
- [ ] Public key → `tlania-release`; fingerprint → README, release notes, netinstall script (pinned)
- [ ] Secret subkey + passphrase → GitHub Actions secrets of `tlania` (environment `release`, required reviewer = the user)
- [ ] Primary secret key + revocation certificate handed to the user (U5); temporary home shredded
- [ ] Rotation procedure written (`docs/release/key-rotation.md`)
- [ ] Verify: test RPM signed in CI, `rpm -K` OK on a clean AlmaLinux 10 container with only the public key
Evidence:

### T8.3 Repository layout and hosting
Specs: D10
- [ ] `tlania-repo` `gh-pages`: `el10/x86_64/` (RPMs + repodata + `repomd.xml.asc` + comps), `el10/SRPMS/`, `el10/testing/x86_64/`, `RPM-GPG-KEY-Tlania`, `index.html` with instructions
- [ ] Size check against Pages limits (1 GB site, 100 MB per file): RPM sizes measured (sounds packages are the risk); if over → RPM files on GitHub Releases with repodata `xml:base`/location pointing there, or U6 hosting
- [ ] Verify: `dnf --repofrompath` from another network installs with `gpgcheck=1 repo_gpgcheck=1`
Evidence:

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
