#!/bin/bash
# shellcheck disable=SC2015  # pass/ko always return 0
# Test of tools/legal/coherence.py: builds a tiny workspace (tlania-distro with
# docs/baseline/licenses.md and two fake repositories with debian/copyright, NOTICE and
# THIRD_PARTY.md), checks that the clean fixture has 0 discrepancies, then plants three
# errors and checks that each one is reported.
# Usage: tools/legal/coherence_test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
script="$here/coherence.py"
ws=$(mktemp -d)
trap 'rm -rf "$ws"' EXIT
fail=0
pass() { echo "PASS: $1"; }
ko() { echo "FAIL: $1"; fail=1; }

d23='Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not
endorsed by the Debian project.'

mkdir -p "$ws/tlania-distro/docs/baseline"
cat > "$ws/tlania-distro/docs/baseline/licenses.md" <<'EOF'
# Licenses

| Repo | SPDX for the spec | debian/copyright | Notes |
|---|---|---|---|
| a | `GPL-3.0-or-later` | `tlania-a` · `GPL-3.0-or-later` | |
| b | `GPL-2.0-only` | `tlania-b` · `GPL-2.0-only` | |
EOF

# tlania-a: GPL-3.0-or-later with one vendored MIT file
a="$ws/tlania-a"
mkdir -p "$a/debian" "$a/js" "$a/lib"
echo 'x' > "$a/js/lib.min.js"
echo 'x' > "$a/lib/helper.php"
echo 'x' > "$a/main.php"
printf 'tlania-a\n\n%s\n\nLicense: GPL-3.0-or-later\n' "$d23" > "$a/NOTICE"
cat > "$a/debian/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: tlania-a

Files: *
Copyright: 2026 Example
License: GPL-3.0-or-later

Files: js/lib.min.js
Copyright: 2020 Lib Author
License: Expat

Files: lib/helper.php
Copyright: 2010 Helper Author
License: LicenseRef-Helper-unstated
Comment: The header only points to a URL; no license text is shipped.

License: GPL-3.0-or-later
 On Debian systems, the complete text of the GNU General Public License
 version 3 can be found in /usr/share/common-licenses/GPL-3.

License: Expat
 Permission is hereby granted, free of charge, to any person obtaining a copy.

License: LicenseRef-Helper-unstated
 The author did not state a license text; the header only points to a URL.
EOF
cat > "$a/THIRD_PARTY.md" <<'EOF'
# Third-party components

| Component | Version | License | Path |
|---|---|---|---|
| Lib | 1.0 | MIT (header) | `js/lib.min.js` |
| Helper | not stated | NOASSERTION (header only points to a URL) | `lib/helper.php` |
EOF

# tlania-b: GPL-2.0-only, nothing vendored
b="$ws/tlania-b"
mkdir -p "$b/debian" "$b/src"
echo 'x' > "$b/src/main.php"
printf 'tlania-b\n\n%s\n\nLicense: GPL-2.0-only\n' "$d23" > "$b/NOTICE"
cat > "$b/debian/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: tlania-b

Files: *
Copyright: 2026 Example
License: GPL-2.0-only

License: GPL-2.0-only
 On Debian systems, the complete text of the GNU General Public License
 version 2 can be found in /usr/share/common-licenses/GPL-2.
EOF

out=$(python3 "$script" "$ws" 2>&1); rc=$?
if [ $rc -eq 0 ] && grep -q 'repos=2 thirdparty_paths=2 discrepancies=0' <<<"$out"; then
    pass "clean fixture: 0 discrepancies, exit 0"
else
    ko "clean fixture: rc=$rc, output: $out"
fi

# Planted error 1: tlania-a drops the Files stanza of its vendored MIT file.
python3 - "$a/debian/copyright" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
s = s.replace('Files: js/lib.min.js\nCopyright: 2020 Lib Author\nLicense: Expat\n\n', '')
open(p, 'w').write(s)
EOF
# Planted error 2: tlania-b NOTICE loses the D23 sentence.
printf 'tlania-b\n\nLicense: GPL-2.0-only\n' > "$b/NOTICE"
# Planted error 3: tlania-b debian/copyright names a path that does not exist.
printf '\nFiles: gone/*\nCopyright: 2020 Someone\nLicense: GPL-2.0-only\n' >> "$b/debian/copyright"

out=$(python3 "$script" "$ws" 2>&1); rc=$?
[ $rc -eq 1 ] && pass "planted errors: exit 1" || ko "planted errors: exit $rc (want 1)"
grep -q 'DISCREPANCY tlania-a: THIRD_PARTY.md path "js/lib.min.js" (Lib) not covered by a specific Files stanza' <<<"$out" \
    && pass "uncovered THIRD_PARTY.md path reported" || ko "uncovered THIRD_PARTY.md path not reported: $out"
grep -q 'DISCREPANCY tlania-b: NOTICE lacks the D23 sentence' <<<"$out" \
    && pass "missing D23 sentence reported" || ko "missing D23 sentence not reported: $out"
grep -q 'DISCREPANCY tlania-b: Files pattern "gone/\*" matches no file' <<<"$out" \
    && pass "stale Files pattern reported" || ko "stale Files pattern not reported: $out"
grep -q 'discrepancies=3$' <<<"$out" && pass "exactly 3 discrepancies" || ko "want 3 discrepancies: $out"

python3 "$script" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && pass "no argument: usage, exit 2" || ko "no argument: exit $rc (want 2)"

[ $fail -eq 0 ] && echo "ALL PASS" || exit 1
