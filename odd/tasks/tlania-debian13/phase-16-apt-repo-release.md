# Phase 16 — APT repository, keyring, release packages, release workflow
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S4, S11, S14 · Route: inline · Depends on: T13.3 S-KEY; packages from Phase 15 (T16.1-T16.3 may start after Phase 13)

Objective: Tlania packages reach a machine through a signed APT repository with a testing channel (D21 kept: the alpha lives only in testing), the trust anchor is a keyring package with `Signed-By`, and one workflow builds, signs and publishes. Replaces Phase 8 (dnf repo), whose key work is reused.

Reused from Phase 8: the signing key (primary A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A, signing subkey, secrets in the `release` environment of tlania-distro) if S-KEY confirms it; the key-rotation document; the `tlania-branding` artwork; the banners.

## Entry criteria
- [ ] S-KEY result recorded (T13.3)

## Tasks

### T16.1 `tlania-release` as Debian packages
Risk: item 5 · repo tlania-release (branch `debian13`)
- [ ] `tlania-archive-keyring`: `/usr/share/keyrings/tlania-archive-keyring.pgp` (binary OpenPGP, public key only)
- [ ] `tlania-release`: `/etc/apt/sources.list.d/tlania.sources` (deb822: suites `tlania-13-testing` enabled, `tlania-13` present and `Enabled: no`, `Signed-By` the keyring, source entries disabled), `/etc/apt/preferences.d/tlania` (origin pin; forky pinned -1 until supported), `/etc/tlania-release`, issue/motd, `/etc/dpkg/origins/tlania` (`Parent: Debian`); `/etc/os-release` untouched (D23: unmodified Debian underneath)
- [ ] `tlania` metapackage: Depends on the component set (the list of `tests/expected-meta-requires.txt` mapped to Debian names), Recommends optional pieces (roundcube, spamassassin, certbot, DAHDI not included)
- [ ] `tlania-branding`: unchanged content under `/usr/share/tlania/branding/`
- [ ] Tests: ported `rpm_test.sh` → `deb_test.sh` (sources file fields, key fingerprint, no Debian word in product names, banners say "Tlania 0.1.0 alpha … prueba de concepto")
Evidence:

### T16.2 Repository layout and tool
- [ ] aptly (in the `tlania/deb-build:13` image): local repos per suite, snapshot per publication, `Origin: Tlania`, `Label: Tlania`, components `main`, architectures `amd64 all source`; `InRelease` + `Release.gpg` signed with the subkey, SHA-512
- [ ] Hosting measured, not assumed: size of the published tree with Asterisk + sounds + sources; GitHub Pages of `tlania-repo` (`/debian/`) if under the 1 GB limit with margin, else the fallback of D36 (SourceForge file release tree, as chosen for the ISO) — decision logged with the measured number
- [ ] `docs/release/repository.md` rewritten for APT (client setup by hand, channel switch, verification)
- [ ] Verify: a clean trixie container with only the keyring + sources installs `tlania` from the published testing suite (local HTTP server first, then the real host after T20.6)
Evidence:

### T16.3 Signing in CI
Risk: item 2
- [ ] Release workflow in tlania-distro: collects the `.deb`/`.dsc` artifacts of the tagged commits, verifies their checksums against the component CI runs, imports the signing subkey into a throwaway GNUPGHOME, publishes the aptly snapshot, shreds the key material; `permissions: contents: read` + the minimal write scope for the publish step; actions pinned to commit SHAs
- [ ] `apt-get update` with sqv on trixie accepts the result (the S-KEY check as a permanent test)
- [ ] Key rotation procedure updated: new keyring package version shipped before expiry, both keys trusted during the overlap
Evidence:

### T16.4 Update policy on installed systems
- [ ] `unattended-upgrades`: Debian-Security origin only, no automatic reboot, `linux-image*` excluded when `tlania-dahdi-dkms` is installed; Tlania-origin updates are applied from the GUI/`apt` by the admin
- [ ] `needrestart` noninteractive, Asterisk excluded from automatic restarts (calls are not dropped by an upgrade)
- [ ] `docs/release/updates.md`: channels, how a fix reaches testing, what "alpha" means for updates
- [ ] Tests: config files parse (`apt-config dump`), the exclusion is effective in a container dry run
Evidence:

### T16.5 Source availability and SBOM
- [ ] Source packages (`.dsc` + tarballs) published in the same suite; `apt-get source tlania-framework` works
- [ ] For the ISO: list of every binary with its source package and origin (Debian vs Tlania), `SOURCES.md`; written offer text for `LEGAL.md`
- [ ] SBOM generated from the ISO package list (SPDX or CycloneDX) as a release artifact
Evidence:

## Exit gate
- [ ] Signed testing suite installable in a clean trixie container
- [ ] Release workflow dry run green (publishing to a local target)
- [ ] Update policy files tested

## Rollback
Unpublished until T20.6: delete the snapshot. After publication a bad package is superseded by a higher version, never removed in place.
