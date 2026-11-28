# Source distribution policy for the Tlania ISO

Status: description of what exists today plus the missing pieces. It is not legal advice and does not certify compliance. Unknown fields are `NOASSERTION`. Companion: `docs/legal/ISO-LICENSE-COMPLIANCE.md`, `reports/license-audit/iso-packages.csv`.

## 1. Principle

Linking to an upstream website does not by itself satisfy the GPL/LGPL. The distributor of a binary must (a) ship corresponding source with it, or (b) make a valid written offer (GPLv2 s3(b), GPLv3 s6(b)), or (c) for network distribution, offer equivalent access to the source from the same place (GPLv3 s6(d), GPLv2 s3 last paragraph). Source for the exact version distributed is required, not a later one.

## 2. What exists

| Mechanism | Covers | Evidence | Assessment |
|---|---|---|---|
| Source packages in the APT suite (`.dsc` + tarballs) | Tlania binaries | `docs/release/repository.md:274-289`; `repo/collect.sh` rejects a `.deb` without `.dsc` | Real source, same place as binaries; `deb-src` disabled by default (`repository.md:251`) |
| Git repositories at tag `TLANIA_TAG` | Tlania components | `iso/sources-list.sh:34-38`, `repo/components.list` | Supplementary |
| `SOURCES.md` on the ISO | Every row of `packages.tsv` | `iso/sources-list.sh` | Links only; Debian rows point to sources.debian.org and snapshot.debian.org at the exact version |
| `packages.tsv`, SPDX SBOM | Version identification | `iso/sbom.sh` | Identifies source package and version; licenses are NOASSERTION |
| Written offer, 3 years | Debian binaries on the ISO | `LEGAL.md:135-143` (Spanish text, references GPLv2 3(b)) | Present in the repository, not on the ISO or in `SOURCES.md` |
| Pinned Asterisk sources | `tlania-asterisk` | `tlania-asterisk/sources/tlania-asterisk.sha256`, `sources/get-orig.sh` | Orig tarballs unchanged and SHA-256 verified; one quilt patch |
| AGPL network offer | five tlaniaPBX modules | `LEGAL.md:73-80` | Runtime footer link, outside the ISO |

## 3. Obligations per license family

| Family | Required for the ISO | Currently met | Missing |
|---|---|---|---|
| GPL-2.0-only / -or-later | Corresponding source or valid offer; copy of license; notices | Offer text; license/notice files in packages | Offer not shipped on the ISO; no source medium (G1-G3) |
| GPL-3.0-or-later | Same, plus s6 conditions for the chosen method; no further restrictions | Same | Method (6b vs 6d) not documented |
| LGPL-2.1 / 3.0 | Source (as above), relink allowed, license text | Covered by the offer only | Not enumerated per package |
| AGPL-3.0 | Network users get source (s13) | Footer link in admin UI | Applies to modified modules only |
| Asterisk exception | Keep exception text; AMI/AGI/ARI statement | `tlania-asterisk/debian/copyright` | Review OpenSSL linking basis |
| CC-BY-SA-3.0 | Attribution, license URI, share-alike | `debian/copyright` | Credits files of sounds not audited |
| Permissive | Keep notices | `THIRD_PARTY.md`, `debian/copyright` | Debian-closure notices rely on Debian copyright files (G7) |
| Non-free firmware | Vendor terms | None recorded | Inventory and notices (G5) |

## 4. Policy (proposed, to be approved by the owner and counsel)

1. Every ISO release publishes, with the ISO and for at least three years after the last distribution of that version: `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`, the SPDX SBOM, and the build log naming the snapshot timestamp.
2. The written offer text is copied into the ISO root (for example `SOURCE-OFFER.txt`) and into `SOURCES.md`, in English with the Spanish text alongside. Currently only `LEGAL.md` has it.
3. For each release, a source bundle or mirror is retained for the exact Debian versions in `packages.tsv` (dsc, orig, debian tarballs, from the pinned snapshot) so the offer does not depend on snapshot.debian.org availability. This does not exist today. A source ISO or `deb-src` archive of the Debian closure is the usual equivalent.
4. `netinst-packages.tsv` gains a source package column so `SOURCES.md` covers the netinst content and `/firmware`.
5. `deb-src` for `tlania-13-testing` and `tlania-13` is documented as the primary Tlania source channel; consider enabling it by default.
6. Non-free-firmware packages are listed in a dedicated section of `SOURCES.md`/`LEGAL.md` with their license text paths.
7. A closure check verifies that `/usr/share/doc/<pkg>/copyright` exists for every installed package and that no dpkg `path-exclude` removes it.
8. Modified Tlania files keep original notices (S1, S5); Asterisk orig tarballs stay byte-identical with pinned SHA-256.

## 5. Gaps (summary; details and path:line in ISO-LICENSE-COMPLIANCE.md section 7)

G1 no source on ISO and dependence on third-party sites; G2 offer not on ISO; G3 no source bundle or `deb-src` for Debian closure; G4 netinst packages without source mapping; G5 non-free firmware not inventoried; G6 license data NOASSERTION in SBOM; G7 copyright file preservation untested; G8 no real release `packages.tsv` in the tree.

## 6. Items needing legal review

- Sufficiency of a link-plus-offer approach when the archive hosting the source is a third party.
- Duration and wording of the written offer; commercial distribution excludes GPLv2 3(c).
- Redistribution terms of `intel-microcode`, `amd64-microcode` and the netinst `/firmware` tree.
- Asterisk linking exception with OpenSSL from Debian; DAHDI module package.
- ElevenLabs commercial and redistribution terms for the es-MX voice set.
- Trademark wording: "Tlania is an independent distribution based on Debian, not endorsed by Debian" versus the current `NOTICE:8-9` wording.
