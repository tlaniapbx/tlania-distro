# ISO written source offer and source-gap plan (DRAFT for counsel review)

Status: DRAFT prepared on 2026-11-28. It is not in force, has not been reviewed by counsel and is not legal advice. It proposes text and an engineering plan to close the gaps G1..G8 of `ISO-LICENSE-COMPLIANCE.md` (risks R-015 and R-026 of `LEGAL-RISKS.md`). No build script, test or ISO was changed or built for this draft; section 6 lists the changes that would be needed, with file and function, so the owner can authorize them.

Facts below come from files opened on 2026-11-28 in `~/github/Tlania/tlania-distro/` (paths are relative to that directory). Anything not derivable from the repositories is `NOASSERTION` or "to be provided by the owner".

## 1. What exists today

| Item | Evidence |
|---|---|
| Written offer (Spanish) in the repository only | `LEGAL.md:121-145`, offer text at `LEGAL.md:135-145`: valid "at least three years" from the last distribution, "at a cost not exceeding the cost of physically performing the distribution", request through the issue tracker of `https://github.com/tlaniapbx/tlania-distro`, and a pointer to the places listed in `SOURCES.md` |
| Files at the top level of the ISO | `iso/build-iso.sh:425`: `/tlania /LICENSE /NOTICE /SOURCES.md /packages.tsv /netinst-packages.tsv` (plus `/LAB-ONLY.txt` for lab builds); copies at `iso/build-iso.sh:422-424` |
| `SOURCES.md` generator | `iso/sources-list.sh` (header comment `:9-15`: the written offer "is not part of this file"); Debian rows link to sources.debian.org and snapshot.debian.org (`:50-60`); text in Spanish only |
| Archive snapshot note in `SOURCES.md` | `sources_archive_note()` in `iso/lib/iso-build.sh:143-159` |
| `packages.tsv` columns | name, version, origin (`debian`, `debian-security`, `tlania`), sha256 of the `.deb`, source package, source version (`iso/sbom.sh:6-8`; produced by `deb_row()` in `iso/lib/iso-build.sh:335-345`, which reads the `Source:` field of each `.deb`) |
| `netinst-packages.tsv` columns | name, version, architecture only (`packages_rows()` `iso/lib/iso-build.sh:521-537`, `netinst_list()` `:547-563`) |
| Debian sources of the build | trixie and trixie-security, components `main non-free-firmware`, from snapshot.debian.org at the build stamp (`debian_sources()` `iso/lib/iso-build.sh:132-141`, `debian_uri()` `:122-125`) |
| SBOM licenses | `licenseConcluded`, `licenseDeclared`, `copyrightText` all NOASSERTION (`iso/sbom.sh:74-76`) |
| Non-free-firmware on the ISO | netinst carries `/firmware`; microcode listed explicitly at `iso/packages/installer-extras.list:38-39`, rationale at `:9-10` |
| Tests that pin the layout | `iso/tests/iso_layout_test.sh:58-61` (list of added files), `iso/tests/sbom_test.sh`, `iso/tests/closure_test.sh` |

## 2. Draft written-offer text (English, to be paired with the existing Spanish text)

Bracketed items are decisions for the owner or counsel. Counsel should confirm that this wording satisfies GPLv2 section 3 and GPLv3 section 6 for the way the ISO is distributed (download, physical media, commercial or not), and whether a single offer can cover both.

> **Written offer of source code**
>
> This disc image (Tlania [version], file [ISO file name], SHA-256 [value]) contains programs licensed under the GNU General Public License, the GNU Lesser General Public License and other licenses that require the distributor to provide the corresponding source code. Most of these programs are unmodified Debian 13 ("trixie") packages; the Tlania packages are listed in `packages.tsv` with origin `tlania`.
>
> For at least [three years] after the last date on which this version of Tlania is distributed [counsel: confirm duration, and whether "for as long as the product is supported" is needed for GPLv3 6(b)], the Tlania project will give any third party who asks, for a charge no greater than the cost of physically performing source distribution [counsel: confirm wording for commercial distribution; GPLv2 section 3(c) is limited to non-commercial distribution], a complete machine-readable copy of the corresponding source code of every program on this disc that is licensed under a license that requires it, on a medium customarily used for software interchange. The source corresponds to the exact package versions listed in `/packages.tsv` and `/netinst-packages.tsv` on this disc.
>
> To ask: open an issue at https://github.com/tlaniapbx/tlania-distro stating the name and version of this image, or write to tlaniapbx@gmail.com [owner: confirm the address to publish]. Postal address for physical requests: [to be provided by the owner].
>
> The same source can be obtained at no charge: for Debian packages from snapshot.debian.org at the build timestamp [value, from `SOURCES.md` section "Archivo de Debian"], and, for Tlania packages, from the `tlania-13-testing` suite (`deb-src`) and from the git repositories at tag [tag] listed in `SOURCES.md`. [Counsel: state whether this offer stands alone or only complements the retained source set of section 4.]
>
> Tlania is not Debian and is not endorsed by the Debian project. Licenses of each program are in `/usr/share/doc/<package>/copyright` of the installed system and in the packages on this disc.

Spanish counterpart: reuse the text of `LEGAL.md:135-145`, aligned to the same facts, shown under the English text in every location of section 3.

## 3. Where the offer text must live (proposed)

| Location | Purpose | How |
|---|---|---|
| `/LEGAL/WRITTEN-OFFER.txt` on the ISO (English plus Spanish) | Offer travels with the binaries | New file staged in `do_iso()` of `iso/build-iso.sh` and added to `top=(...)` (`:425`) |
| `/LEGAL/SOURCES.md` copy or section inside `/SOURCES.md` | One place for the mapping and the offer | `iso/sources-list.sh` END block, new heading before "## Paquetes" |
| Installer | The person installing sees where the offer is | Option A: a message in the installer text of the preseed (`iso/preseed/preseed.cfg`, `iso/preseed/debconf-product.cfg` are the files that carry answers; whether d-i can show a free-text notice is not verified here); option B: the file path printed on the boot menu text (`iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg`) |
| Installed system | Recipient of the installed system keeps the offer | Install `WRITTEN-OFFER.txt` under `/usr/share/doc/tlania-release/` through the `tlania-release` package (the package that installs `/etc/tlania-release` and the login message, `LEGAL.md:100-119`), or from `iso/late/in-target.sh` |
| Repository and release page | Public copy | `LEGAL.md` section "Oferta de código fuente" (exists), release notes |

## 4. Source mapping per package (what the offer points to)

Input: `packages.tsv` (one row per binary: name, version, origin, sha256, source, source version) and `netinst-packages.tsv`. Output rows (extend `SOURCES.md`):

| Origin | Source package files for `<src>` at `<srcver>` | Where | Notes |
|---|---|---|---|
| `debian` | `<src>_<srcver>.dsc`, `.orig.tar.*`, `.debian.tar.*` (or `.diff.gz`) | snapshot.debian.org at the build stamp: `https://snapshot.debian.org/archive/debian/<stamp>/pool/main/<prefix>/<src>/` (path scheme is the Debian pool layout; verify with network before relying on it); `apt-get source <src>=<srcver>` with a `deb-src` line for the same snapshot | `iso/sources-list.sh:56-58` already links sources.debian.org and snapshot.debian.org per package |
| `debian-security` | same, security archive | `https://snapshot.debian.org/archive/debian-security/<stamp>/pool/updates/main/<prefix>/<src>/` (verify) | `debian_uri()` builds the binary URIs for `debian-security` at the stamp |
| `tlania` | `.dsc` and tarballs | suite `tlania-13-testing` (`deb-src` in `Enabled: no` by default, `docs/release/repository.md:251` per the audit) and git tag `TLANIA_TAG` per repository | `iso/sources-list.sh:50-52` |
| netinst content (`/firmware`, udebs) | same as Debian rows | needs the source column in `netinst-packages.tsv` (gap G4) | the netinst is Debian's official image, verified against `SHA512SUMS.sign` (`verify_netinst()`, `iso/lib/iso-build.sh:58`) |

Exact versions: the version strings are those of the pinned build manifest `packages.tsv` generated at build time. No real release `packages.tsv` is stored in the repository (gap G8; only the 36-row spike `iso/deb13/packages.tsv`), so no per-package version table can be produced here: to be provided by the owner after a release build. The Asterisk 24 pinned sources are known: `asterisk-24.0.0.tar.gz`, `pjproject-2.17.tar.bz2`, `asterisk-core-sounds-en-gsm-1.6.1.tar.gz`, `asterisk-moh-opsound-wav-2.03.tar.gz` with SHA-256 in `tlania-asterisk/sources/tlania-asterisk.sha256`.

### 4.1 What a source ISO or source tarball set would contain

Per release, retained for at least the offer period:

1. For every distinct (`source`, `source version`) of `packages.tsv` and `netinst-packages.tsv` with a Debian origin: the `.dsc` file and every file it lists (orig and debian tarballs), downloaded from the same snapshot stamp and checked against the `.dsc` hashes, which are signed through the archive's Sources index.
2. For Tlania sources: the `.dsc` and tarballs from the suite, plus `git archive` tarballs of each repository at `TLANIA_TAG`.
3. The `Sources` index entries (or `Sources.xz`) used, and the snapshot stamp, so that the set can be verified later.
4. `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`, the SPDX SBOM, `build.log`, and `WRITTEN-OFFER.txt`.
5. A manifest `SHA256SUMS` of all of the above, signed with the release key.
6. Optionally a second ISO (source ISO) holding items 1 to 5, so physical-media recipients can get it; or a download area with the same tree.

Size and hosting of this set are not estimated here (no build): to be provided by the owner after a release build.

## 5. Inventory of non-free-firmware and notices (R-026, G5, G6, G7)

Fields to collect per package at build time (rows for `non-free-firmware` packages named in `packages.tsv`, `installer-extras.list` and the netinst `/firmware` tree):

| Field | Source |
|---|---|
| package, version, architecture | `packages.tsv` / `netinst-packages.tsv` |
| component (`main`, `non-free-firmware`) | Packages index `Section` or archive path |
| source package and version | `Source:` field |
| license(s) as stated | `/usr/share/doc/<package>/copyright` inside the `.deb` (DEP-5 `License:` lines); copy the text, do not paraphrase |
| redistribution terms | quoted from that copyright file (for example conditions on redistribution in binary form, no modification, notice retention); counsel reads the quoted text |
| copyright file present and unmodified (yes/no) | closure check of section 6 |
| firmware file list | `dpkg-deb -c` of the `.deb` (the blobs have no corresponding source; say so) |
| notes | microcode (`intel-microcode`, `amd64-microcode`) are named in `iso/packages/installer-extras.list:38-39`; other firmware packages: NOASSERTION until a build exists |

Result: a file `/LEGAL/NONFREE-FIRMWARE.txt` (generated), referenced from the written offer and from `LEGAL.md`. Whether `contrib` or `non-free` packages enter by Recommends cannot be excluded without a built `packages.tsv`: NOASSERTION (`ISO-LICENSE-COMPLIANCE.md` section 2); the same inventory should record the `component` of every row to settle it.

## 6. Changes needed in `iso/` (not made)

| # | File and function | Change | Closes |
|---|---|---|---|
| 1 | `iso/build-iso.sh`, `do_iso()` (`:405-`) | stage `LEGAL/WRITTEN-OFFER.txt` (from a new source file in `iso/` or generated from a template with version, ISO name, SHA, stamp) into `$st`; add `/LEGAL` to `top=(...)` at `:425` | G2 |
| 2 | `iso/build-iso.sh`, header comment (`:81-82`) and the final copy block (`:571-575`) | document and copy the new files to the output directory next to `SOURCES.md` | G2 |
| 3 | `iso/sources-list.sh`, END block (`:36-70`) | add a section "Oferta escrita / Written offer" and a pointer to `/LEGAL/WRITTEN-OFFER.txt`; add English headings next to Spanish (G9); update the header comment (`:14-15`) that says the offer is not part of the file | G2, G9 |
| 4 | `iso/lib/iso-build.sh`, `packages_rows()` (`:521-537`) and `netinst_list()` (`:547-563`) | emit the `Source:` and source version columns for netinst packages (parse `Source:` in the awk block; default to the package name) | G4 |
| 5 | `iso/sources-list.sh` | accept `netinst-packages.tsv` rows with the new columns and emit them (separate section "netinst / firmware") | G4 |
| 6 | new function in `iso/lib/iso-build.sh` (for example `source_set()`), called from `do_pool_check`/`do_iso` in `iso/build-iso.sh` | download the `.dsc` and files for every distinct source of `packages.tsv` from the snapshot stamp, verify, and write the manifest of section 4.1; optional `--no-source-set` flag for development builds | G1, G3 |
| 7 | new function in `iso/lib/iso-build.sh` (for example `firmware_inventory()`) | read `/usr/share/doc/*/copyright` from the `.deb`s in the closure and write `/LEGAL/NONFREE-FIRMWARE.txt` per section 5 | G5 |
| 8 | `iso/lib/iso-build.sh`, near `check_closure()` (`:363-391`) | new check: every `.deb` of the closure ships `usr/share/doc/<pkg>/copyright`; fail naming the package; also confirm no `dpkg.cfg` `path-exclude` removes documentation in the installed target (`iso/late/in-target.sh`, `iso/preseed/preseed.cfg`) | G7 |
| 9 | `iso/sbom.sh` (`:74-76`) | fill `licenseDeclared` and `copyrightText` from the copyright files only where machine-readable and unambiguous; otherwise keep NOASSERTION; `iso/tests/sbom_test.sh` expects the current output and would need updating | G6 |
| 10 | `iso/tests/iso_layout_test.sh` (`:58-61`) | add `LEGAL/WRITTEN-OFFER.txt` (and any other new file) to the list of added files; add a content check that the offer names the ISO | G2 |
| 11 | new test under `iso/tests/` | pin the source-set manifest and the copyright-file check | G1, G3, G7 |
| 12 | `iso/late/in-target.sh` or the `tlania-release` package (`../tlania-release/debian/`) | install the offer under `/usr/share/doc/tlania-release/` in the installed system | G2 |
| 13 | `iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg` or installer text | mention the offer file in the boot menu text; any installer-visible text must be verified in d-i first | G2 |

Not an `iso/` change but needed: repository policy items of `SOURCE-DISTRIBUTION-POLICY.md` section 4 (retention for three years, `deb-src` default for the Tlania suite) and the English text of `LEGAL.md`.

Constraints when these changes are made (so that the ISO remains the one the audit describes): the netinst boot chain and files stay byte-identical except the three replaced files (`iso/build-iso.sh`, `iso/tests/iso_layout_test.sh:50-52` pins this); adding a top-level directory changes `md5sum.txt` only through the existing `md5sum_update` step.

## 7. Questions this draft leaves to counsel and the owner

1. Is an offer plus links to a third-party archive (snapshot.debian.org) enough, or must the project retain the source itself (section 4.1)?
2. Duration and wording of the offer; GPLv2 3(c) and GPLv3 6(b) differences; commercial distribution.
3. Does equivalent network access (GPLv3 6(d)) apply to the download of the ISO, and what must the directions say?
4. Redistribution terms of the firmware packages once inventoried (section 5), and the `/firmware` tree of the netinst.
5. LGPL relinking information for libraries in the closure.
6. Language: Spanish plus English text, and which text prevails.
7. The wording of the independence statement against Debian (`NOTICE:8-9`) versus the statement proposed in `TRADEMARK-POLICY-DRAFT.md`.
8. Owner inputs: contact address, postal address if any, retention location and cost, who signs the offer.
