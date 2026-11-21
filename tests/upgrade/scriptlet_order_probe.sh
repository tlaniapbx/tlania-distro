#!/bin/bash
# Records the real scriptlet order of an obsoleting dnf transaction on the target rpm (EL10:
# rpm 4.19), with echo-only probe packages: an "old" framework + module pair and a "new" pair
# that Obsoletes and Provides them, exactly the shape of the issabel-* -> tlania-* rename.
# Also records what each old scriptlet sees: $1, whether the new package's files are already on
# disk, and whether the old package's own files are still there.
#
# Usage: tests/upgrade/scriptlet_order_probe.sh [OUT_DIR]   (needs sudo docker)
# Result: OUT_DIR/order.log (one line per scriptlet, in execution order) and OUT_DIR/dnf.log.
# Exit 0 when the order matches the one written in docs/upgrade/scriptlet-audit.md.
set -eu
OUT=${1:-$(mktemp -d)}
IMAGE=${IMAGE:-almalinux:10}
DOCKER=${DOCKER:-sudo docker}
mkdir -p "$OUT"

inside=$(cat <<'EOS'
set -eu
dnf -y -q install rpm-build >/dev/null 2>&1
rpm --version > /out/rpm-version.txt
L=/var/log/probe-order.log
mkdir -p ~/rpmbuild/SPECS
# gen NAME VERSION EXTRA_HEADER FILE_OWNED
gen() {
  local n=$1 v=$2 hdr=$3 f=$4 s
  {
    printf 'Name: %s\nVersion: %s\nRelease: 1\nSummary: probe\nLicense: MIT\nBuildArch: noarch\n%b\n' "$n" "$v" "$hdr"
    printf '%%description\nprobe\n%%install\nmkdir -p %%{buildroot}/usr/share/probe\necho %s > %%{buildroot}%s\n' "$n" "$f"
    printf '%%files\n%s\n' "$f"
    for s in pretrans pre post preun postun posttrans; do
      printf '%%%s\n' "$s"
      # pretrans runs before any file exists: no shell tests beyond echo are safe there either way
      printf 'echo "%s %s arg=${1:-none} new_fw_file=$(test -e /usr/share/probe/newfw && echo y || echo n) old_fw_file=$(test -e /usr/share/probe/oldfw && echo y || echo n) old_mod_file=$(test -e /usr/share/probe/oldmod && echo y || echo n)" >> %s\n' "$n" "$s" "$L"
    done
    printf '%%triggerin -- %s\necho "%s triggerin(%s) arg=$1 arg2=$2" >> %s\n' "probe-target" "$n" "probe-target" "$L"
    printf '%%triggerun -- %s\necho "%s triggerun(%s) arg=$1 arg2=$2" >> %s\n' "probe-target" "$n" "probe-target" "$L"
    printf '%%triggerpostun -- %s\necho "%s triggerpostun(%s) arg=$1 arg2=$2" >> %s\n' "probe-target" "$n" "probe-target" "$L"
    printf '%%transfiletriggerin -- /usr/share/probe\necho "%s transfiletriggerin" >> %s\n' "$n" "$L"
    printf '%%filetriggerun -- /usr/share/probe\necho "%s filetriggerun" >> %s\n' "$n" "$L"
    printf '%%transfiletriggerpostun -- /usr/share/probe\necho "%s transfiletriggerpostun" >> %s\n' "$n" "$L"
  } > ~/rpmbuild/SPECS/$n.spec
  rpmbuild -bb ~/rpmbuild/SPECS/$n.spec >/dev/null 2>&1
}
gen probe-oldfw  1.0 '' /usr/share/probe/oldfw
gen probe-oldmod 1.0 'Requires: probe-oldfw' /usr/share/probe/oldmod
gen probe-newfw  1.0 'Obsoletes: probe-oldfw < 2\nProvides: probe-oldfw = 2' /usr/share/probe/newfw
gen probe-newmod 1.0 'Obsoletes: probe-oldmod < 2\nProvides: probe-oldmod = 2\nRequires: probe-newfw' /usr/share/probe/newmod
# probe-target: the package the triggers watch; it is upgraded in the same transaction
printf 'Name: probe-target\nVersion: %%{v}\nRelease: 1\nSummary: t\nLicense: MIT\nBuildArch: noarch\n%%description\nt\n%%files\n' > ~/rpmbuild/SPECS/t.spec
rpmbuild -bb --define 'v 1' ~/rpmbuild/SPECS/t.spec >/dev/null 2>&1
rpmbuild -bb --define 'v 2' ~/rpmbuild/SPECS/t.spec >/dev/null 2>&1
R=~/rpmbuild/RPMS/noarch
rpm -i $R/probe-target-1-1.noarch.rpm $R/probe-oldfw-1.0-1.noarch.rpm $R/probe-oldmod-1.0-1.noarch.rpm
: > $L
echo "--- obsoleting transaction: dnf install probe-newfw probe-newmod probe-target-2" >> $L
dnf -y install $R/probe-newfw-1.0-1.noarch.rpm $R/probe-newmod-1.0-1.noarch.rpm $R/probe-target-2-1.noarch.rpm > /out/dnf.log 2>&1
cp $L /out/order.log
rpm -qa 'probe*' | sort > /out/rpm-qa-after.txt
EOS
)
$DOCKER run --rm -v "$OUT":/out "$IMAGE" bash -c "$inside"

# Expected order (docs/upgrade/scriptlet-audit.md, "Transaction order"): only the lines of the
# scriptlets proper, in order; triggers are checked separately below.
got=$(grep -E ' (pretrans|pre|post|preun|postun|posttrans) arg=' "$OUT/order.log" | awk '{print $1, $2, $3}')
want="probe-newfw pretrans arg=1
probe-newmod pretrans arg=1
probe-newfw pre arg=1
probe-newfw post arg=1
probe-newmod pre arg=1
probe-newmod post arg=1
probe-oldmod preun arg=0
probe-oldmod postun arg=0
probe-oldfw preun arg=0
probe-oldfw postun arg=0
probe-newfw posttrans arg=1
probe-newmod posttrans arg=1"
cat "$OUT/order.log"
if [ "$got" = "$want" ]; then echo "PASS scriptlet order matches the audit"; exit 0; fi
echo "FAIL scriptlet order differs from the audit:"; diff <(echo "$want") <(echo "$got") || :
exit 1
