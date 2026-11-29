<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# From-zero reproducibility of `tlania-0.1.0-alpha.3-rc2`

`lab/compare-rc.sh` compares the packages of a from-zero build (T19.1b) with the pool built by CI
for the same tag. A package counts as explained when a table row below starts with its name.

## Result

- Compared: `from-zero-run-1` and `from-zero-run-2` against the CI pool `rc2/gitea-ci/release/ci-pool`.
- 38 packages, same names, architectures and versions on both sides; 33 have equal sha256.
- 5 differ in bytes. All 5 belong to `tlania-asterisk` 24.0.0-11. Both runs give the same table.
- The CI pool used here comes from the local Gitea runner, not from GitHub Actions (see `docs/release/known-limits-0.1.0-alpha.3.md`).

## Differences explained

Observed on `tlania-asterisk_24.0.0-11_amd64.deb` (480 files on both sides, 318 files differ):

1. **ELF files (312 `.so` modules plus `asterisk`, `rasterisk`, `astcanary`, `libasteriskssl.so.1`).** The code, the
   data and the GNU build ID are identical. Only 24 bytes differ per file, all in the `.gnu_debugaltlink`
   section (the 20-byte build ID of the shared `dwz` debug file) and in the CRC-32 of `.gnu_debuglink`.
   The shared `dwz` file is produced from all binaries of the package at once, so its identity depends on the
   order in which they are processed and changes between builds. `DEBIAN/md5sums` differs because of this.
2. **`core-en_US.xml` (two copies, under `documentation/` and `static-http/`).** The Asterisk documentation
   generator emits the modules in filesystem order, so the same content appears in a different order.

No difference in executable code, configuration, scripts or maintainer scripts was found.

| Package | Arch | Cause |
|---|---|---|
| `tlania-asterisk` | amd64 | `.gnu_debugaltlink` and `.gnu_debuglink` of every ELF file (1); module order in `core-en_US.xml` (2) |
| `tlania-asterisk-dev` | amd64 | same `dwz` multifile identity (1) |
| `tlania-asterisk-dahdi` | amd64 | same `dwz` multifile identity (1) |
| `tlania-asterisk-dbgsym` | amd64 | carries the debug files that the `dwz` multifile (1) rewrites |
| `tlania-asterisk-dahdi-dbgsym` | amd64 | carries the debug files that the `dwz` multifile (1) rewrites |

The causes of `-dev`, `-dahdi` and the two `-dbgsym` packages are inferred from the same build step; only
`tlania-asterisk` was opened and compared file by file.

## Follow-up

Making the build bit-for-bit reproducible needs `dwz` without a shared multifile (or a stable input order)
and a sorted documentation generator. Neither is needed for the alpha: names, versions and contents match.
