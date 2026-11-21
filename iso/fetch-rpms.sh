#!/bin/bash
# fetch-rpms.sh: collects the Tlania-built RPMs that go on the ISO into one directory (T9.4 input).
#
#   GH_TOKEN=... iso/fetch-rpms.sh OUTDIR
#
# For every repository in iso/lists/rpm-sources.list it downloads the artifact
# rpms-<repo>-<sha> of the newest successful "EL10 build and tests" run on main (GitHub Actions)
# and keeps its binary RPMs (no SRPMs, no debuginfo/debugsource); a "min=<sha>" column refuses a
# run whose commit does not contain that commit. tlania-asterisk is not built by CI yet: its RPMs
# come from ASTERISK_DIR (default /home/desarrollo/tlania-lab/build-asterisk/out-rel2), only
# release ASTERISK_RELEASE (default 2).
# Result: OUTDIR/rpms/*.rpm and OUTDIR/inputs.tsv (source, run id, commit, file) for the ISO
# package list. Needs gh (authenticated for the private repositories) and unzip-free gh download.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
out=${1:?usage: fetch-rpms.sh OUTDIR}
owner=${GH_OWNER:-tlaniapbx}
asterisk_dir=${ASTERISK_DIR:-/home/desarrollo/tlania-lab/build-asterisk/out-rel2}
asterisk_rel=${ASTERISK_RELEASE:-2}
workflow=${CI_WORKFLOW:-EL10 build and tests}

mkdir -p "$out/rpms" "$out/artifacts"
rm -f "$out"/rpms/*.rpm
printf 'source\trun\tcommit\tfile\n' > "$out/inputs.tsv"

keep_binary() { # copy the binary RPMs of $1 into rpms/, record them with source $2 run $3 sha $4
    local f n
    while IFS= read -r -d '' f; do
        n=$(basename "$f")
        case $n in *.src.rpm|*-debuginfo-*|*-debugsource-*) continue ;; esac
        cp -p "$f" "$out/rpms/"
        printf '%s\t%s\t%s\t%s\n' "$2" "$3" "$4" "$n" >> "$out/inputs.tsv"
    done < <(find "$1" -name '*.rpm' -print0 | sort -z)
}

while read -r repo extra; do
    case $repo in ''|'#'*) continue ;; esac
    min=${extra#min=}; [ "$min" = "$extra" ] && min=
    run=$(gh run list -R "$owner/$repo" -b main -w "$workflow" -s success -L 1 \
        --json databaseId,headSha --jq '.[0] | "\(.databaseId) \(.headSha)"')
    if [ -z "$run" ] || [ "$run" = "null null" ]; then echo "fetch-rpms: no successful run for $repo" >&2; exit 1; fi
    id=${run% *}; sha=${run#* }
    if [ -n "$min" ]; then
        st=$(gh api "repos/$owner/$repo/compare/$min...$sha" --jq .status)
        case $st in ahead|identical) ;; *) echo "fetch-rpms: $repo run $id ($sha) does not contain $min ($st)" >&2; exit 1 ;; esac
    fi
    dest="$out/artifacts/$repo"
    rm -rf "$dest"; mkdir -p "$dest"
    gh run download "$id" -R "$owner/$repo" -n "rpms-$repo-$sha" -D "$dest"
    keep_binary "$dest" "$repo" "$id" "$sha"
    echo "fetch-rpms: $repo run $id ${sha:0:7}"
done < "$here/lists/rpm-sources.list"

ls "$asterisk_dir"/tlania-asterisk-*-"$asterisk_rel".el10.*.rpm >/dev/null \
    || { echo "fetch-rpms: no tlania-asterisk release $asterisk_rel in $asterisk_dir" >&2; exit 1; }
tmp=$(mktemp -d)
cp -p "$asterisk_dir"/tlania-asterisk-*-"$asterisk_rel".el10.*.rpm "$tmp/"
rm -f "$tmp"/tlania-asterisk-devel-*
keep_binary "$tmp" tlania-asterisk local "$asterisk_dir"
rm -rf "$tmp"
echo "fetch-rpms: $(find "$out/rpms" -name '*.rpm' | wc -l) RPMs in $out/rpms"
