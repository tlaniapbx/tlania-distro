# ISO license compliance audit (read-only inventory)

Scope: the Tlania installation ISO (`iso/build-iso.sh`, `iso/lib/iso-build.sh`, `iso/sources-list.sh`, `iso/sbom.sh`), the `tlania-release` repository, and the installer, release and Debian documentation (`docs/installer`, `docs/release`, `docs/debian`). Task T7, spec S11 of `odd/tasks/tlania-license-compliance.md`.

This is a technical inventory. It is not a legal certification of compliance (S12). Fields that could not be derived from the repositories are `NOASSERTION`. No ISO was built for this audit, so no real `packages.tsv` of a release exists in the tree (only the spike `iso/deb13/packages.tsv`, 36 rows, and test fixtures under `tests/*/fixtures`).

Companion files: `docs/legal/SOURCE-DISTRIBUTION-POLICY.md`, `reports/license-audit/iso-packages.csv`.

## 1. How the ISO is built

| Aspect | Evidence | Finding |
|---|---|---|
| Base | `iso/README.md:9-12`, `iso/build-iso.sh:76-79` | The official Debian 13 netinst is remastered with `xorriso -boot_image any replay`. Boot chain, kernel and initrd stay byte-identical; only `boot/grub/grub.cfg`, `isolinux/isolinux.cfg` and `md5sum.txt` are replaced. Netinst checked against Debian's `SHA512SUMS.sign` with a pinned CD key. |
| Added content | `iso/build-iso.sh:400-431` | `/tlania/tlania-pool.tar` (Tlania binaries), `/tlania/debian-pool.tar` (frozen Debian closure), keyring, preseed, `LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`, `netinst-packages.tsv`. |
| Package sources | `iso/lib/iso-build.sh:123-135`, `iso/build-iso.sh:68` | Debian `trixie` and `trixie-security`, components `main non-free-firmware`, from snapshot.debian.org at `--snapshot` (live deb.debian.org only for development builds). Any origin other than `debian`, `debian-security`, `tlania` stops the build. Each `.deb` is compared with the sha256 of the signed index (`iso/lib/iso-build.sh:340-360`). Debian packages are therefore unmodified. |
| Tlania packages | `repo/components.list:4-25`, `../tlania-release/debian/control:39-68` | 22 source repositories; the `tlania` metapackage depends on the components, plus `unattended-upgrades`, `needrestart`; Recommends `roundcube`, `spamassassin`, `certbot`. |
| Install-time additions | `iso/packages/installer-extras.list:12-39`, `installer-alternatives.list` | kernel, GRUB/shim chain, LVM, sudo, guest agents, `intel-microcode`, `amd64-microcode`; alternative: `grub-pc`. |
| Metadata shipped | `iso/sources-list.sh`, `iso/sbom.sh` | `SOURCES.md` (Spanish; one row per binary with source package and links) and an SPDX 2.3 SBOM with `licenseConcluded`, `licenseDeclared`, `copyrightText` all `NOASSERTION` (`iso/sbom.sh:74-76`). |

## 2. Package origin inventory

Per-package rows are in `reports/license-audit/iso-packages.csv` (45 rows). The full Debian closure is not enumerable without a build, so Debian rows are grouped (named packages from `installer-extras.list`, firmware, netinst) and everything else is one aggregate row.

| Origin | Count | License basis | Source availability |
|---|---|---|---|
| Tlania repository (`tlania`) | 22 source repos, binaries per `packages.tsv` | `debian/copyright` per repo (`docs/baseline/licenses.md:20-48`) | `.dsc` + tarballs in suite `tlania-13-testing`; git tag `TLANIA_TAG` (`iso/sources-list.sh:34-38`) |
| Debian archive, main (`debian`, `debian-security`) | NOASSERTION (build-time) | Debian copyright file of each package | Third-party: sources.debian.org / snapshot.debian.org; written offer (`LEGAL.md:135-143`) |
| Debian `non-free-firmware` | NOASSERTION; at least `intel-microcode`, `amd64-microcode` named in `installer-extras.list:38-39` | Proprietary redistributable licenses per package | Debian source packages only; blobs have no corresponding source |
| Debian netinst content (`/firmware`, udebs) | listed in `netinst-packages.tsv` (name, version, architecture) | NOASSERTION | Not mapped to source packages by Tlania tooling |

Non-free status: the ISO does include non-free-firmware (apt sources enable it, microcode is listed explicitly, the netinst carries `/firmware`; `iso/packages/installer-extras.list:9-10`). It does not enable `contrib` or `non-free`; `docs/debian/packaging-guide.md:334,417` records `libttspico-utils` (non-free) only as `Suggests`, and the closure is limited to `main` and `non-free-firmware`. Whether `contrib`/`non-free` packages enter through recommends cannot be excluded without a built `packages.tsv`: NOASSERTION.

No non-redistributable Tlania component remains: `LEGAL.md:96-110` lists Neon theme, IRANSans, GSAP, amCharts 4, `jqueryTooltip.js` and FreePlay Music as removed or replaced (not re-verified in this task).

## 3. Obligations by license family (as applied to the ISO)

| Family | Where | Obligation | State |
|---|---|---|---|
| GPL-2.0 (Debian base, Asterisk, Issabel modules) | many | Provide corresponding source with the binaries or a valid written offer (GPLv2 s3); keep notices | Written offer exists (`LEGAL.md:135-143`); no source on the ISO. See policy gaps G1-G3 |
| GPL-3.0 (Tlania code, some Debian) | many | s6: source on the medium, or written offer for physical media (6b), or equivalent network access (6d) | Same as above; the 6(d) condition (equally convenient access, clear directions) is untested |
| LGPL (libraries in the Debian closure) | NOASSERTION | Source offer, allow relinking, keep notices | Covered only by the same written offer |
| AGPL-3.0 (5 tlaniaPBX modules) | `LEGAL.md:73-80` | s13 network source offer | Footer link in the admin UI (`tlaniaPBX/.../footer_content.php:32`, per `LEGAL.md`); not part of ISO-level obligation |
| CC-BY-SA-3.0 (Asterisk sounds, MOH, es-MX voice) | `tlania-asterisk`, `tlania-sounds-es-mx` | Attribution, license link, share-alike on adaptations | `debian/copyright` carries it; ElevenLabs terms unverified |
| Permissive (BSD, MIT, ISC, Expat, TU-Berlin) | Asterisk components, vendored libs | Keep notice text in copies | `THIRD_PARTY.md` + `debian/copyright` per repo |
| Non-free firmware | Debian `non-free-firmware` | Vendor license terms (redistribution without modification, notice) | Not inventoried; see G5 |
| Trademarks | `NOTICE:8-9`, `LEGAL.md:112-135` | Do not imply Debian/Asterisk endorsement | See section 5 |

## 4. Modifications and patches

- Debian packages: none (sha256 checked against the signed index). Netinst: only three files replaced.
- Tlania components: derived from Issabel/Elastix/FreePBX; modifications are the Debian 13 / PHP 8.5 port and rebrand; originals kept in headers and git history (`LEGAL.md`).
- Asterisk: upstream tarballs unchanged (`tlania-asterisk/sources/tlania-asterisk.sha256`); a single quilt patch, `debian/patches/reproducible-build-h.patch` (`build_tools/make_build_h`, author Evert Daniel Romero Garrido, `Forwarded: not-needed`); bundled pjproject patched by Asterisk's own `third-party/apply_patches` (`debian/rules:48-52`).

## 5. Copyright files, trademark and independence

- `/usr/share/doc/*/copyright`: no `path-exclude`, `dpkg.cfg` or build step in `iso/`, `docs/installer` or `lab/` removes documentation, so the Debian files are expected to be installed as shipped. Not verified on an installed system by this audit (NOASSERTION until a closure check is added). Tlania packages ship their own `debian/copyright` (DEP-5), all with the wrong-email issue tracked in S4.
- Independence statement: present in `NOTICE:8-9` ("Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not endorsed by the Debian project."), in the generated `SOURCES.md` header (`iso/sources-list.sh`), in `LEGAL.md`, and in the login message `/etc/motd.d/tlania` (`LEGAL.md` table). The requested wording "an independent distribution based on Debian" is not used verbatim; the existing wording is equivalent in effect. Whether to align wording is a decision for the owner.
- Debian trademark: boot menus carry "Tlania 0.1.0 alpha" only; the Debian installer shows Debian's own branding as distributed. `/etc/os-release` untouched. `dpkg` origin `Vendor: Tlania`, `Parent: Debian`.
- Asterisk trademark: Sangoma US Inc.; `tlania-asterisk/debian/copyright` states it. No Asterisk logo shipped.

## 6. Asterisk 24 pinned build source

`tlania-asterisk/sources/tlania-asterisk.sha256` pins: `asterisk-24.0.0.tar.gz` (`ece42a75...da1af9`), `pjproject-2.17.tar.bz2` (`04b2eb1f...3a112b7`), `asterisk-core-sounds-en-gsm-1.6.1.tar.gz` (`d79c3d20...a24f2d`), `asterisk-moh-opsound-wav-2.03.tar.gz` (`449fb810...cb538`). `sources/get-orig.sh` verifies with `sha256sum --check --strict` before anything is written; format `3.0 (quilt)`. Downloads come from downloads.asterisk.org and github.com/asterisk/third-party. Source of the package is available as `.dsc` in the Tlania suite. DAHDI package builds against Debian `dahdi-source` (GPL); kernel drivers are not shipped.

## 7. Gaps and items for legal review

| ID | Gap | Evidence |
|---|---|---|
| G1 | The ISO carries no source code; GPL source for ~all Debian binaries depends on the written offer plus third-party sites (snapshot/sources.debian.org). Linking to upstream does not by itself satisfy GPL; only the written offer does, and its validity (3 years, GPLv2 3(b), 3(c) is non-commercial only) needs counsel | `LEGAL.md:135-143`, `iso/sources-list.sh:9-10` |
| G2 | Written offer is in `LEGAL.md` (repo, Spanish), not inside the ISO; the ISO carries `LICENSE`, `NOTICE`, `SOURCES.md` only. `SOURCES.md` has no offer text (`iso/sources-list.sh:10`) | `iso/build-iso.sh:418-421`, `iso/sources-list.sh:10` |
| G3 | No source ISO / `deb-src` bundle for Debian packages; `deb-src` for Tlania is `Enabled: no` by default | `docs/release/repository.md:251` |
| G4 | `netinst-packages.tsv` has name, version, architecture but no source package; `SOURCES.md` covers only `packages.tsv`, so netinst packages and `/firmware` have no source mapping | `iso/lib/iso-build.sh:541-558`, `iso/build-iso.sh:421` |
| G5 | Non-free-firmware (microcode, `/firmware`) is redistributed without a license inventory or notice in `LEGAL.md` | `iso/lib/iso-build.sh:131-133`, `iso/packages/installer-extras.list:38-39` |
| G6 | SBOM declares all licenses `NOASSERTION`; no per-package license inventory of the Debian closure is produced | `iso/sbom.sh:74-76` |
| G7 | Preservation of `/usr/share/doc/*/copyright` is assumed, not tested | no test in `iso/tests/` |
| G8 | Release `packages.tsv` / `SOURCES.md` / SPDX are built artifacts not stored in the repo; this audit could not enumerate real packages | `iso/deb13/packages.tsv` is a spike |
| G9 | `SOURCES.md` and `LEGAL.md` are Spanish only; English summary exists in `LEGAL.md` | `LEGAL.md:3-30` |
| G10 | License contradictions (class M) inherited from T0: packetbl, sounds-es-mx, tlaniaPBX core/callforward, several READMEs | `odd/tasks/tlania-license-compliance.md` L5 |
| G11 | ElevenLabs voice rights are asserted by the owner only; no contract evidence in the repo | `tlania-sounds-es-mx/debian/copyright` |

Needs legal review: G1 (offer sufficiency, 6(d) equivalent access), G5 (non-free firmware terms), G11, Asterisk linking exception vs OpenSSL in Debian 13, AGPL network source offer for the five modules, and wording of the Debian independence statement.
