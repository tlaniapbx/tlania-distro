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

Two kinds of difference, found by unpacking and comparing the packages (the first on `tlania-asterisk`, the second on
`tlania-asterisk-dev` and `tlania-asterisk-dahdi`; the T19.8 verifier repeated both comparisons).

**A. Non-hermetic build: the from-zero builder detects optional libraries that the package does not declare.**

The from-zero builder had `libss7-dev`, `libopenr2-dev`, `libnewt-dev`, `libopus-dev` and `libresample-dev` installed
(`build-env.txt`); the CI image did not. `tlania-asterisk/debian/control` neither requires nor disables them, so
`configure` turns them on only on the from-zero build:

- `tlania-asterisk-dev`: `usr/include/asterisk/autoconfig.h` defines `HAVE_NEWT`, `HAVE_OPENR2`, `HAVE_OPUS`,
  `HAVE_RESAMPLE` and `HAVE_SS7` in the from-zero build and leaves them undefined in the CI build.
- `tlania-asterisk-dahdi`: `chan_dahdi.so` is 555672 bytes in CI and 679240 in the from-zero build (it links
  `libss7.so.2.0` and `libopenr2.so.3`), `app_flash.so`, `codec_dahdi.so` and `res_timing_dahdi.so` differ in 24 bytes
  (cause B), and the package `Depends` gains `libopenr2-3 (>= 1.3.2)` and `libss7-2.0 (>= 2.0.0)`, which the CI package
  does not have. Neither library is on the ISO package table, so installing that optional package offline from the disc
  cannot be satisfied (known limit; the package is not in the `tlania` metapackage).
- This is a real difference in content and not a reproducibility artefact. It is documented here, not fixed in rc2:
  fixing it changes a package and starts a new release candidate (see the follow-up).

**B. Build-order artefacts, no change in code or data.**

1. **ELF files** (312 `.so` modules plus `asterisk`, `rasterisk`, `astcanary`, `libasteriskssl.so.1`). The code, the data
   and the GNU build ID are identical. Only 24 bytes differ per file, in the `.gnu_debugaltlink` section (the 20-byte
   build ID of the shared `dwz` debug file) and in the CRC-32 of `.gnu_debuglink`. The shared `dwz` file is built from all
   binaries of the package at once, so its identity depends on the processing order. `DEBIAN/md5sums` differs because
   of this.
2. **`core-en_US.xml`** (two copies, `documentation/` and `static-http/`). The documentation generator emits the modules
   in filesystem order, so the same content appears in a different order.

| Package | Arch | Cause |
|---|---|---|
| `tlania-asterisk` | amd64 | B: `.gnu_debugaltlink` and `.gnu_debuglink` of every ELF file (1); module order in `core-en_US.xml` (2). File list and ELF `NEEDED` sets are identical |
| `tlania-asterisk-dev` | amd64 | A: `autoconfig.h` defines five optional-library macros only in the from-zero build |
| `tlania-asterisk-dahdi` | amd64 | A: `chan_dahdi.so` links libss7 and libopenr2 and the package gains two `Depends` (verified file by file); B for the other modules |
| `tlania-asterisk-dbgsym` | amd64 | B: carries the debug files that the `dwz` multifile (1) rewrites; not opened file by file |
| `tlania-asterisk-dahdi-dbgsym` | amd64 | B and A: debug files of the modules above; not opened file by file |

`lab/compare-rc.sh` counts a package as explained when its name has a table row, so exit code 0 only means that every
difference has a row; this document is what says whether the explanation is true.

## Follow-up

- Make the build hermetic: either list `libss7-dev`, `libopenr2-dev`, `libnewt-dev`, `libopus-dev` and `libresample-dev`
  as Build-Depends (and add the runtime libraries to the ISO) or disable those features in `debian/rules`. Either one
  changes `tlania-asterisk` and therefore needs a new release candidate; it is a decision for after 0.1.0 alpha unless
  the DAHDI package is promoted.
- Bit-for-bit reproducibility (cause B) needs `dwz` without a shared multifile (or a stable input order) and a sorted
  documentation generator. It is not needed for the alpha.
