# Phase 16 — APT repository, keyring, release packages, release workflow
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S4, S11, S14 · Route: inline · Depends on: T13.3 S-KEY; packages from Phase 15 (T16.1-T16.3 may start after Phase 13)

Objective: Tlania packages reach a machine through a signed APT repository with a testing channel (D21 kept: the alpha lives only in testing), the trust anchor is a keyring package with `Signed-By`, and one workflow builds, signs and publishes. Replaces Phase 8 (dnf repo), whose key work is reused.

Reused from Phase 8: the signing key (primary A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A, signing subkey, secrets in the `release` environment of tlania-distro) if S-KEY confirms it; the key-rotation document; the `tlania-branding` artwork; the banners.

## Ported and new (read from tlania-release at `el10-final` and tlania-distro `main`)

| From the EL10 line | Becomes | Kind |
|---|---|---|
| `tlania-release.spec` (3 binaries: `tlania-release`, `tlania`, `tlania-branding`) | `debian/` in tlania-release, one native source package, 4 binaries (+ `tlania-archive-keyring`) | ported |
| `src/RPM-GPG-KEY-Tlania` (armored public key) | `src/tlania-archive-keyring.asc` (same bytes, `git mv`), dearmored at build | ported |
| `src/tlania.repo` (3 sections, testing enabled) | `src/tlania.sources` (deb822, 3 stanzas) | rewritten |
| `src/tlania.issue`, `src/tlania.motd` | same files; the AlmaLinux sentence replaced by the D23 sentence | ported |
| `src/branding/**`, `src/branding-README.md`, `render.sh` (not installed) | unchanged | ported |
| `tests/rpm_test.sh` (identity, payload, repo fields, key, meta list, branding sizes) | `tests/deb_test.sh` on `dpkg-deb` output | ported |
| `tests/expected-meta-requires.txt` (still the pre-rename `issabel-*` names + `/bin/sh`) | `tests/expected-meta-depends.txt` with the D24 Debian names | ported |
| `.github/ci/build.sh`, `.github/workflows/build.yml` (rpmbuild + rpmlint + gitleaks) | the shared `deb13.yml`/`deb13.sh` of T13.4; gitleaks job kept | replaced |
| `docs/release/key-rotation.md`, `docs/release/repository.md` | rewritten sections for APT; key table, custody and compromise sections kept | ported |
| `src/90-tlania.preset` + `%pre`/`%posttrans` of `tlania`; `/etc/dnf/vars/tlaniarelease`; `Requires: epel-release`; `comps/comps-tlania.xml`; per-package `rpmsign`; `repomd.xml.asc` | nothing: units are enabled by each package's `deb-systemd-helper` (T15.1), the metapackage replaces the comps group, APT trusts the signed `InRelease` (packages are not signed one by one) | dropped |
| — | `src/tlania.pref`, `src/tlania.origins`, the update-policy drop-ins (T16.4), `repo/` (aptly config + scripts + tests) and `.github/workflows/release.yml` in tlania-distro (T8.4 was never written; tlania-distro has no workflow today), SBOM | new |

## Entry criteria
- [ ] S-KEY result recorded (T13.3)
- [ ] `tlania/deb-build:13` image exists with aptly, gnupg, sqv, lintian (T13.2) and the CI skeleton `deb13.yml`/`deb13.sh` is green on the pilot (T13.4)

## Execution units (D39)
Two units can be written in parallel after the entry criteria; they touch different repositories. The parent owns git, the shared CI skeleton and every decision recorded in the index.

| Unit | Tasks | Allowed edit surfaces | Invariants the writer must be told |
|---|---|---|---|
| A (tlania-release) | T16.1, files and tests of T16.4 | `debian/**`, `src/**`, `tests/**`, `README.md`, `.github/ci/deps`, `.github/ci/asroot`, removal of `tlania-release.spec`, `.github/ci/build.sh`, `.github/workflows/build.yml` | key fingerprint and file names below are contracts (T14.1 reads `/etc/tlania-release`, T14.2 flips `Enabled:` per stanza found by its `Suites:` value, T17.1/T17.4 install the keyring, T15.6 package gate); never ship or edit a file owned by a Debian package (D23, D26); no private key material in the tree; `deb13.*` is synced by the parent, not edited here |
| B (tlania-distro) | T16.2, T16.3, docs of T16.4, T16.5 | `repo/**`, `.github/workflows/release.yml`, `docs/release/repository.md`, `docs/release/key-rotation.md`, `docs/release/updates.md`, `iso/sbom.sh`, `iso/sources-list.sh`, `iso/tests/sbom_test.sh` | tests sign only with a throwaway key generated inside the test (`mktemp -d` GNUPGHOME outside the worktree); the real key appears only as a fingerprint; suite names, `Origin`, `Label` and the keyring path are the same strings unit A pins; no lab address in any file |

Verification: T16.1 (item 5) and T16.3 (item 2) are named high-risk; one independent verifier runs at the end of the phase over both units (signing-key handling in the workflow, trust files on a clean system), after each unit's own tests. Seam check after the batch: T16.2 Verify (keyring + sources from unit A against the tree published by unit B).

## Tasks

### T16.1 `tlania-release` as Debian packages
Risk: item 5 (delivery: trust anchor and package source of every install; also item 3, the file names are read by T14.1/T14.2/T17) · Specs: S4, S8, D23, D24, D35 · repo tlania-release (branch `debian13`)

Packaging frame
- [ ] RED observed: `tests/deb_test.sh` written first from `tests/rpm_test.sh` (same `ok`/`bad` helpers, `dpkg-deb -f`, `dpkg-deb -c`, `dpkg-deb -x` into `mktemp -d`; argument = directory with the `.deb` files, default `ci-out/`) fails because no `.deb` exists
- [ ] `debian/control`, `rules`, `changelog`, `copyright` (DEP-5 from `LICENSE`/`NOTICE`), `source/format` = `3.0 (native)`, `debhelper-compat (= 13)`, `Rules-Requires-Root: no`; source `tlania-release`, four binaries, all `Architecture: all`; version `0.1.0~alpha1` (assumption: the Debian spelling of the RPM `0.1.0-0.1.alpha1`, sorts before `0.1.0`; the product version lives only here, D24)
- [ ] `tlania-release.spec`, `.github/ci/build.sh` and `.github/workflows/build.yml` removed from `debian13`; the repo uses the T13.4 skeleton (`.github/ci/deps`: `gnupg`), gitleaks job kept with the same pinned version and checksum check

`tlania-archive-keyring`
- [ ] `tlania-archive-keyring`: `/usr/share/keyrings/tlania-archive-keyring.pgp` (binary OpenPGP, public key only) — built in `override_dh_auto_build` with `gpg --dearmor < src/tlania-archive-keyring.asc` (Build-Depends `gnupg`), mode 0644, not a conffile, no maintainer script, nothing under `/etc/apt/trusted.gpg.d`
- [ ] Tests (ported from the key block of `rpm_test.sh`): file is binary (no `BEGIN PGP` line), `gpg --show-keys --with-colons` prints primary fingerprint `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A` (or the new one if S-KEY rejected the key — then the same commit updates the pin here, in `key-rotation.md` and the README), no secret-key packet (`gpg --list-packets` shows no `secret key packet`), the package ships exactly that one file plus `/usr/share/doc`
- [ ] Confirm in `debian:13` that apt 3.0 accepts a binary `.pgp` keyring holding a certify-only primary + signing subkey in `Signed-By:` (part of S-KEY; if it needs `.gpg` or armored `.asc`, the file name changes here and in T17 before anything is published)

`tlania-release`
- [ ] `tlania-release`: `/etc/apt/sources.list.d/tlania.sources` (deb822: suites `tlania-13-testing` enabled, `tlania-13` present and `Enabled: no`, `Signed-By` the keyring, source entries disabled), `/etc/apt/preferences.d/tlania` (origin pin; forky pinned -1 until supported), `/etc/tlania-release`, issue/motd, `/etc/dpkg/origins/tlania` (`Parent: Debian`); `/etc/os-release` untouched (D23: unmodified Debian underneath)
- [ ] `src/tlania.sources`, three stanzas in this order, each with `URIs: <base>/debian`, `Components: main`, `Signed-By: /usr/share/keyrings/tlania-archive-keyring.pgp`: (1) `Types: deb`, `Suites: tlania-13-testing`, `Architectures: amd64`, `Enabled: yes`; (2) `Types: deb`, `Suites: tlania-13`, `Architectures: amd64`, `Enabled: no`; (3) `Types: deb-src`, `Suites: tlania-13-testing`, `Enabled: no`. `<base>` = `https://tlaniapbx.github.io/tlania-repo` until T16.2 records the hosting decision (one constant in `deb_test.sh`); header comment carries the fingerprint and the D21 sentence, as `tlania.repo` did
- [ ] `src/tlania.pref` → `/etc/apt/preferences.d/tlania`: stanza `Package: *` / `Pin: release o=Tlania` / `Pin-Priority: 600` (assumption: 600 as observed in the FreePBX 17 repository, above Debian's 500 so `tlania-asterisk` wins over any `asterisk` candidate) and stanza `Package: *` / `Pin: release n=forky` / `Pin-Priority: -1`
- [ ] `src/tlania.origins` → `/etc/dpkg/origins/tlania`: `Vendor: Tlania`, `Vendor-URL:` and `Bugs:` pointing at the tlania-distro repository and its issue tracker, `Parent: Debian`; `/etc/dpkg/origins/default` (owned by `base-files`) is neither shipped nor diverted
- [ ] `/etc/tlania-release` = `Tlania 0.1.0 alpha` (byte-identical to the EL10 line: contract of T14.1), generated in `debian/rules` from the changelog version so the two cannot drift
- [ ] Banners: `/etc/issue.d/tlania.issue` unchanged; motd text keeps "Tlania 0.1.0 alpha … Prueba de concepto: no apta para producción" and replaces the AlmaLinux lines with the D23 sentence verbatim ("Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian.")
- [ ] Confirm in the docker base `tlania/base:deb13` which path Debian shows at login: `/etc/motd.d/tlania` (pam_motd) or a script in `/etc/update-motd.d/`, and that agetty prints `/etc/issue.d/*.issue`; ship the one observed on console and ssh logins; `/etc/issue` and `/etc/motd` of `base-files` stay untouched
- [ ] `Depends: tlania-archive-keyring`; no dependency on any release/OS-identity package; no `Provides`/`Conflicts`/`Replaces` at all
- [ ] Channel switch survives upgrades: with `Enabled:` flipped locally (what the T14.2 helper does), an upgrade to a higher `tlania-release` whose shipped `tlania.sources` differs keeps the admin's values and asks nothing under `DEBIAN_FRONTEND=noninteractive`; if plain dpkg conffile handling prompts, the file is managed with `ucf` (decision recorded in Evidence)

`tlania` metapackage
- [ ] `tlania` metapackage: Depends on the component set (the list of `tests/expected-meta-requires.txt` mapped to Debian names), Recommends optional pieces (roundcube, spamassassin, certbot, DAHDI not included)
- [ ] `tests/expected-meta-depends.txt` (one name per line, sorted) = `tlania-release (= ${binary:Version})`, `tlania-branding (= ${binary:Version})`, `tlania-archive-keyring`, `tlania-asterisk`, `tlania-framework`, `tlania-firstboot`, `tlania-config-helpers`, `tlaniapbx`, `tlania-pbx`, `tlania-system`, `tlania-security`, `tlania-email-admin`, `tlania-reports`, `tlania-agenda`, `tlania-endpointconfig2`, `tlania-my-extension`, `tlania-extras`, `tlania-storage`, `tlania-geoip`, `tlania-packetbl`, `tlania-portknock`, `tlania-prosody-auth`, `tlania-control-panel`; `/bin/sh` dropped (no maintainer script); `tlania-framework-themes-extra` kept only if T15.2 still builds that binary (confirm against the Phase 15 binary list before the seam install)
- [ ] The metapackage ships no file except `/usr/share/doc/tlania/`, has no maintainer script (the EL `%pre`/`%posttrans` preset marker is not ported) and no dependency on `tlania-dahdi-dkms`/`tlania-asterisk-dahdi` (D33)
- [ ] Confirm `roundcube`, `spamassassin` and `certbot` exist under those names in trixie (`apt-cache policy` in `debian:13`); a missing name is removed from Recommends, never guessed

`tlania-branding`
- [ ] `tlania-branding`: unchanged content under `/usr/share/tlania/branding/`
- [ ] `debian/tlania-branding.install` lists the 18 artwork files + `README.md`; the branding block of `rpm_test.sh` is ported unchanged in logic (five SVG/ICO names, mark 32-512 px, wordmark dark/light 32/64/128 px at 4:1, PDF logo 600x150, e-mail logo 240x60, ICO header, self-contained SVG, no other product name and no `<text>`), the product-name grep extended with `debian`

Tests
- [ ] Tests: ported `rpm_test.sh` → `deb_test.sh` (sources file fields, key fingerprint, no Debian word in product names, banners say "Tlania 0.1.0 alpha … prueba de concepto")
- [ ] `deb_test.sh` identity block (port of the D1 block): no binary ships `/etc/os-release`, `/usr/lib/os-release`, `/etc/debian_version`, `/etc/issue`, `/etc/motd`, `/etc/dpkg/origins/default`, any `/etc/apt/trusted.gpg.d/*` or `/etc/apt/sources.list`; `Package`, `Description` and `Vendor` values contain no "Debian" (the D23 sentence in the motd and long description is the one allowed place)
- [ ] `deb_test.sh` sources block: a small deb822 reader (awk, stanza selected by `Suites:`) asserts every field above, exactly three stanzas, every stanza has `Signed-By`, no `Trusted:` or `Allow-Insecure` field anywhere; pin block asserts the two stanzas and their priorities
- [ ] `tests/apt_integration_test.sh` (root, listed in `.github/ci/asroot`, runs in the CI `debian:13` container; local `file:` repositories built with `apt-ftparchive` and a throwaway key swapped in for the keyring): install → `apt-get update` exits 0 with no warning line, `apt-cache policy` shows 600 for `o=Tlania` and -1 for a fixture suite with `Codename: forky`; re-install same version = no change; remove → `tlania.sources` and the pin stay (conffiles), `apt-get update` still exits 0; purge → both files gone and `apt-get update` exits 0 with Debian sources only; `dpkg-vendor --vendor tlania --query Parent` prints `Debian`; `dpkg-vendor --query Vendor` still prints `Debian`
- [ ] lintian on the four `.deb` and the `.dsc`: no error; each override in `debian/*.lintian-overrides` has a reason; the package gate `no_issabel_deb.sh` (T15.6) passes on them when it exists
- [ ] `README.md` (Spanish) rewritten for Debian: package table (4 packages), channels table (testing enabled, stable and source disabled — the current README has the enabled column inverted), key block, how to build and test in `debian:13`
- [ ] Verify: in `tlania/deb-build:13`, `dpkg-buildpackage -us -uc` then `bash tests/deb_test.sh ci-out` → `0 failed`; `bash tests/apt_integration_test.sh` in a `debian:13` container → `0 failed`; CI `deb13` green on the pushed commit
Evidence:

### T16.2 Repository layout and tool
Risk: item 5 · Specs: D35, D36 · repo tlania-distro (`repo/`)
- [ ] aptly (in the `tlania/deb-build:13` image): local repos per suite, snapshot per publication, `Origin: Tlania`, `Label: Tlania`, components `main`, architectures `amd64 all source`; `InRelease` + `Release.gpg` signed with the subkey, SHA-512
- [ ] RED observed: `repo/tests/publish_test.sh` (runs in `tlania/deb-build:13`; builds two tiny native fixture packages with `.dsc`, generates a throwaway RSA-4096 key with the `gpg.conf` digest lines of `key-rotation.md`) fails because `repo/publish.sh` does not exist
- [ ] `repo/aptly.conf`: `rootDir` and one `FileSystemPublishEndpoints` entry taken from the environment of the caller (nothing under the worktree), `gpgProvider: gpg`, `architectures: ["amd64"]`
- [ ] `repo/publish.sh <channel> <snapshot-name> <dir-with-artifacts>` runs, in order: `aptly repo create -distribution=tlania-13-testing -component=main tlania-13-testing` (first run only) → `aptly repo add tlania-13-testing <dir>` (`.deb` and `.dsc`) → `aptly snapshot create <name> from repo tlania-13-testing` → first publication `aptly publish snapshot -distribution=tlania-13-testing -origin=Tlania -label=Tlania -architectures=amd64,source -gpg-key=<subkey fingerprint>! -batch -passphrase-file=<file> <name> filesystem:<endpoint>:debian`, later ones `aptly publish switch tlania-13-testing filesystem:<endpoint>:debian <name>`; `--skip-signing` does not exist as an option of the script
- [ ] Confirm how aptly 1.6.1 lists `Architecture: all` packages (inside `binary-amd64/Packages` or a separate `binary-all`) and write the observed `Architectures:` line of `Release` into the test and into `repository.md`
- [ ] Promotion and rollback: `publish.sh promote <name>` publishes the same snapshot under `-distribution=tlania-13` (copy, no rebuild; not used for the alpha, D21); `publish.sh rollback <previous-name>` = `aptly publish switch` to the previous snapshot; `tlania-13` is published once as an empty signed suite so the disabled stanza is valid when an admin enables it
- [ ] State between runs (assumption, aptly keeps a local database): a run rebuilds the local repo from the `pool/` of the published tree plus the new artifacts, so earlier versions stay installable (`apt install pkg=<old>`) and no database is kept in CI; the snapshot name and the sha256 of every published file go to `release-manifest.txt`, signed (carried from T8.4)
- [ ] Published tree: `/index.html` (Spanish: add-the-repository steps, fingerprint), `/tlania-archive-keyring.asc`, `/tlania-archive-keyring.pgp` + `.sha256` (bootstrap input of the netinstall, T17.4), `/debian/dists/{tlania-13-testing,tlania-13}/…`, `/debian/pool/main/…`
- [ ] `publish_test.sh` asserts on the result: `Release` has `Origin: Tlania`, `Label: Tlania`, `Suite`/`Codename: tlania-13-testing`, `Components: main`, a `SHA512:` block; `InRelease` and `Release.gpg` exist and `gpg --list-packets` shows `digest algo 10` on both; `gpgv`/`sqv` with only the public key accepts them; source index lists the fixture `.dsc`; second publication keeps the first version in `pool/`; rollback restores the previous `Packages`; an unknown channel name or a missing key exits non-zero and publishes nothing (tree unchanged, compared by checksum list)
- [ ] Client test in a clean `debian:13` container over local HTTP (ported from the Phase 8 local trial): `apt-get update` exits 0; one byte changed in `InRelease` → update fails with a signature error and nothing installs; `Release` replaced without re-signing → fails; a keyring holding a different key → fails
- [ ] Hosting measured, not assumed: size of the published tree with Asterisk + sounds + sources; GitHub Pages of `tlania-repo` (`/debian/`) if under the 1 GB limit with margin, else the fallback of D36 (SourceForge file release tree, as chosen for the ISO) — decision logged with the measured number
- [ ] Measurement recorded as a table (per directory `du -sb`, total, five largest files, files over 100 MB, releases that fit) with the rule carried from the EL10 size budget (assumption on "margin": Pages while two retained releases stay under 800 MB and no file reaches 100 MB); the EL10 tree measured 146 MB without component sources and is not evidence for the Debian tree
- [ ] `docs/release/repository.md` rewritten for APT (client setup by hand, channel switch, verification)
- [ ] `repository.md` sections: layout, the exact `publish.sh` calls, client setup by hand (download keyring `.deb`, check its sha256 and the fingerprint, install it, install `tlania-release`), channel switch (`Enabled:` per stanza, the GUI helper of T14.2), verifying a download (`apt-get download` + `Release` chain), promotion and rollback, the measured size budget; the EL10 text stays readable at tag `el10-final`
- [ ] Verify: a clean trixie container with only the keyring + sources installs `tlania` from the published testing suite (local HTTP server first, then the real host after T20.6)
Evidence:

### T16.3 Signing in CI
Risk: item 2 · Specs: D35, S13 · repo tlania-distro (`.github/workflows/release.yml`, `repo/collect.sh`)
- [ ] Release workflow in tlania-distro: collects the `.deb`/`.dsc` artifacts of the tagged commits, verifies their checksums against the component CI runs, imports the signing subkey into a throwaway GNUPGHOME, publishes the aptly snapshot, shreds the key material; `permissions: contents: read` + the minimal write scope for the publish step; actions pinned to commit SHAs
- [ ] RED observed: `repo/tests/collect_test.sh` (fixture artifact directories + a fixture `SHA256SUMS` per component) fails before `repo/collect.sh` exists; cases: all checksums match → exit 0 and one flat output directory; one file altered, one file missing, one unexpected extra `.deb`, a version lower than the one already in the pool → each exits non-zero naming the file
- [ ] Workflow inputs (`workflow_dispatch` only): `tag` (one tag name present on the 21 code repositories), `channel` (`testing`; `stable` refused while the product version carries `alpha`, D21), `dry_run` (default true: publishes to a directory uploaded as an artifact, never to the host)
- [ ] Job 1 `collect` (no secrets, `contents: read`): for each repository resolve `tag` to a commit, require a green `deb13` run on that exact commit, download its artifact, run `repo/collect.sh`; confirm first how the workflow reads artifacts of sibling private repositories (the existing read-only deploy keys only clone) and record the chosen credential and its scope in `repository.md` — the token never reaches job 2
- [ ] Job 2 `publish` (`environment: release`, container `tlania/deb-build:13` pinned by digest): `GNUPGHOME=$(mktemp -d)` with the three SHA-512 `gpg.conf` lines of `key-rotation.md`; `TLANIA_SIGNING_KEY` imported from the secret through stdin (never written to the workspace, never echoed; `set +x`); passphrase file inside that directory, mode 0600; `repo/publish.sh testing <tag> <dir>`; a final step with `if: always()` runs `gpgconf --kill all` and removes the directory; the write scope (pushing the tree to `tlania-repo`, or the D36 fallback upload) is granted to the last step only
- [ ] The workflow fails before signing when: `gpg --list-secret-keys` shows the primary secret key present (must be `sec#`), the subkey fingerprint differs from the one pinned in the workflow, or the subkey expires in less than 90 days (the rotation lead time of `key-rotation.md`)
- [ ] Hygiene test `repo/tests/workflow_test.sh` (static, no network): every `uses:` is a 40-hex SHA (the SHAs already reviewed in tlania-release `build.yml` for `actions/checkout` and `actions/upload-artifact` are reused), top-level `permissions: contents: read`, no `pull_request`/`push` trigger, secrets referenced only in job `publish`, no `--skip-signing`, no `set -x` in a step that has secrets, the cleanup step has `if: always()`
- [ ] Required reviewer on environment `release`: refused by the plan of private repositories (T8.2 evidence); added at T20.6 when the repositories go public — until then every non-dry run is started by the user or with the user's explicit OK
- [ ] `apt-get update` with sqv on trixie accepts the result (the S-KEY check as a permanent test)
- [ ] That check is the last step of job `publish` in dry-run and real runs: clean `debian:13` container, only `tlania-archive-keyring` + `tlania-release` from the run's artifacts, tree served over local HTTP, `apt-get update` exit 0 with no `W:`/`E:` line, `apt-get install -y tlania-branding` exit 0
- [ ] Key rotation procedure updated: new keyring package version shipped before expiry, both keys trusted during the overlap
- [ ] `docs/release/key-rotation.md`: key table, custody, compromise and primary-extension sections kept; "Using the subkey" rewritten for `publish.sh` (no `rpmsign`, no `.rpmmacros`); routine rotation rewritten: add the new subkey → build `tlania-archive-keyring` holding the updated certificate (for a new primary: both certificates concatenated) → publish it signed with the old subkey → wait the overlap (assumption: at least one published release and 30 days) → switch the CI secret → sign with the new subkey; pins to update listed (`deb_test.sh`, `tlania.sources` comment, README, workflow, netinstall checksum)
- [ ] `repo/tests/rotation_test.sh` with two throwaway keys: keyring A+B accepts `InRelease` signed by A and by B; keyring A rejects B; a keyring whose signing subkey is expired is rejected by `apt-get update` (this is the failure the lead time prevents)
- [ ] Verify: `workflow_dispatch` with `dry_run=true` on a tag of the pilot repositories is green, its artifact tree passes `publish_test.sh` assertions, and the job log contains neither the passphrase nor a `BEGIN PGP PRIVATE` line (grep of the downloaded log = 0 matches)
Evidence:

### T16.4 Update policy on installed systems
Risk: item 5 · Specs: D26, D33 · repos tlania-release (files, tests), tlania-distro (doc)
- [ ] `unattended-upgrades`: Debian-Security origin only, no automatic reboot, `linux-image*` excluded when `tlania-dahdi-dkms` is installed; Tlania-origin updates are applied from the GUI/`apt` by the admin
- [ ] RED observed: `tests/update_policy_test.sh` (root, `.github/ci/asroot`, CI `debian:13` container with `unattended-upgrades` and `needrestart` installed) fails before the files exist
- [ ] `tlania-release` ships `/etc/apt/apt.conf.d/52tlania-unattended-upgrades` (sorted after the stock `50unattended-upgrades`, which is not edited): `#clear Unattended-Upgrade::Origins-Pattern;` then one pattern `origin=Debian,codename=${distro_codename}-security,label=Debian-Security`; `Unattended-Upgrade::Automatic-Reboot "false";`; `APT::Periodic::Update-Package-Lists "1";` and `APT::Periodic::Unattended-Upgrade "1";`
- [ ] Kernel exclusion as a file of the package that needs it: `/etc/apt/apt.conf.d/53tlania-dahdi-kernel` (`Unattended-Upgrade::Package-Blacklist { "linux-image"; "linux-headers"; };`) is shipped by `tlania-dahdi-dkms`, so it exists exactly when that package is installed; the snippet and its test fixture are written here and handed to the owner of that package (see Notes)
- [ ] `tlania` metapackage `Depends: unattended-upgrades, needrestart` (assumption: the policy must hold on every install, including the netinstall path where d-i did not select them); the list in `expected-meta-depends.txt` updated in the same commit
- [ ] Test cases: `apt-config dump` exits 0 and shows exactly one `Unattended-Upgrade::Origins-Pattern::` entry (the security one), `Automatic-Reboot "false"`; no entry contains `Tlania` or the plain `label=Debian` pattern; with the DAHDI snippet present the dump lists both blacklist entries, without it none; `unattended-upgrade --dry-run -d` exits 0 and its log names only the security origin and (with the snippet) the blacklist; remove of `tlania-release` keeps the conffile, purge deletes it and the stock behaviour returns
- [ ] `needrestart` noninteractive, Asterisk excluded from automatic restarts (calls are not dropped by an upgrade)
- [ ] `tlania-release` ships `/etc/needrestart/conf.d/50-tlania.conf` (stock `needrestart.conf` not edited): automatic restart mode without prompts, kernel and microcode hints non-interactive, `asterisk.service` overridden to "never restart"; confirm the option names against needrestart 3.11 in `debian:13` (`perl -c` on the file exits 0, `needrestart -b` exits 0)
- [ ] Effect test in `tlania/base:deb13` (systemd as PID 1): two stub services, one named `asterisk.service`, both running a binary that is then replaced; a noninteractive `apt-get install --reinstall` of any package triggers needrestart: the other stub's `ActiveEnterTimestamp` changes, the one of `asterisk.service` does not, and no prompt blocks with stdin closed
- [ ] `docs/release/updates.md`: channels, how a fix reaches testing, what "alpha" means for updates
- [ ] `updates.md` content: Debian updates are never held back except the kernel with DAHDI; security updates install unattended, nothing reboots by itself; Tlania packages change only when the admin updates (GUI page of T14.2 or `apt`); path of a fix (commit → tag → release workflow → `tlania-13-testing`); `tlania-13` stays empty during the alpha (D21); no upgrade path is promised between alpha builds beyond `apt full-upgrade`; when to restart Asterisk by hand; how to pin a previous version (`apt install pkg=<version>`, versions kept in the pool)
- [ ] Tests: config files parse (`apt-config dump`), the exclusion is effective in a container dry run
- [ ] Verify: `bash tests/update_policy_test.sh` in the CI container → `0 failed`; on the seam system of T15.5 `apt-config dump | grep -c 'Origins-Pattern::'` prints `1` and `systemctl show -p ActiveEnterTimestamp asterisk` is unchanged after `apt-get -y upgrade` of a non-Tlania package
Evidence:

### T16.5 Source availability and SBOM
Risk: none (documentation and generated lists; licence compliance is reviewed in T20.3/T20.5) · Specs: S4, S11, A7 · repo tlania-distro · the ISO boxes close after T17.1 produces `packages.tsv`
- [ ] Source packages (`.dsc` + tarballs) published in the same suite; `apt-get source tlania-framework` works
- [ ] `publish_test.sh` case: with the `deb-src` stanza switched to `Enabled: yes`, `apt-get source --download-only <fixture>` exits 0 and the sha256 of the downloaded tarball equals the one in `Sources`; `collect.sh` refuses a component that delivers a `.deb` without its `.dsc`
- [ ] Every Tlania binary in `Packages` has its `Source` present in `Sources` at the same version (one loop in `publish_test.sh`; 0 orphans) — the port of "SRPM for every Tlania binary" (T8.6)
- [ ] For the ISO: list of every binary with its source package and origin (Debian vs Tlania), `SOURCES.md`; written offer text for `LEGAL.md`
- [ ] `iso/sources-list.sh packages.tsv` → `SOURCES.md` (columns binary, version, source package, source version, origin; Debian rows point at the Debian source archive and snapshot service for that exact version, Tlania rows at the suite and the tagged repository); the written-offer paragraph (three years, from the publisher, GPLv2 §3 route as planned in T8.6) delivered as text for T20.3, not edited into `LEGAL.md` here
- [ ] SBOM generated from the ISO package list (SPDX or CycloneDX) as a release artifact
- [ ] `iso/sbom.sh packages.tsv` → `tlania-0.1.0-alpha.1-amd64.spdx.json`; confirm first whether trixie packages a generator or validator (if none, the script writes SPDX 2.3 JSON itself from the list); RED observed with `iso/tests/sbom_test.sh` on a fixture `packages.tsv`: valid JSON, one package entry per row, name/version/sha256/supplier filled, document name and creation time deterministic under `SOURCE_DATE_EPOCH`
- [ ] Verify: for 5 random rows of `SOURCES.md` (at least one Tlania, four Debian) the source is fetched by following the document and its checksum matches; `apt-get source tlania-framework` from the published testing suite exits 0; the SBOM row count equals `packages.tsv`
Evidence:

## Exit gate
- [ ] Signed testing suite installable in a clean trixie container
- [ ] Release workflow dry run green (publishing to a local target)
- [ ] Update policy files tested
- [ ] Independent verifier report on T16.1 + T16.3 with no open blocker; gentle-ai assess recorded per work-unit commit (T16.1 escalated item 5, T16.3 item 2)

## Rollback
Unpublished until T20.6: delete the snapshot. After publication a bad package is superseded by a higher version, never removed in place. A bad publication is undone with `publish.sh rollback <previous snapshot>` (the previous `InRelease` is signed again, clients see the older index); a wrong `tlania.sources` or pin is fixed by a higher `tlania-release`; a leaked subkey follows the compromise section of `key-rotation.md`. On `debian13` of tlania-release the EL files remain at tag `el10-final`.

## Notes for the parent
Resolved by the parent on 2026-11-21 as decisions D40-D47 in the index (they win where a note and the outline disagree); notes not covered there stay open for the task they name.
- tlania-release at `el10-final` still lists the pre-rename `issabel-*` names in the spec and in `tests/expected-meta-requires.txt`: the Debian list is a mapping, not a copy; `tlania-framework-themes-extra` depends on Phase 15's binary list.
- The kernel exclusion "when `tlania-dahdi-dkms` is installed" cannot be conditional in a static file of `tlania-release`: planned as a drop-in shipped by `tlania-dahdi-dkms` (Phase 15 / D33 owner). Phase 15 has no box for it.
- needrestart only covers restarts caused by other packages. An upgrade of `tlania-asterisk` itself drops calls unless its packaging avoids the stop/restart on upgrade; T15.1 does not state it.
- T16.3 needs a credential to read CI artifacts of sibling private repositories (deploy keys only clone); after T20.6 none is needed. Alternative: the workflow rebuilds from the tags instead of collecting.
- The index lists independent verifiers for T15.3, W1, T18.6 and T19.8 only; T16.1/T16.3 name items 5/2, so this file plans one verifier at the phase end.
- aptly keeps a local database; with no persistent runner the plan rebuilds it from the published pool each run. A persistent copy (lab builder) is the alternative if that proves fragile.
- `unattended-upgrades` and `needrestart` as `Depends` of `tlania`, pin priority 600, version `0.1.0~alpha1` and the 800 MB margin are assumptions marked in the tasks.
