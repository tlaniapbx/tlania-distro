#!/usr/bin/python3
"""Write one "renamed" stub spec per installed Issabel component package (D5 shape).

tlania-<x> (issabelPBX -> tlaniaPBX), same Version, Release + 1,
Obsoletes: <old> < V-R(new), Provides: <old> = V-R(new), no scriptlets, no payload:
every path of the old package is listed as %ghost, so rpm keeps the old files on disk when it
erases the old package (a path still owned by an installed package is never removed). What
changes in the obsoleting transaction is then only what the OLD scriptlets do, which is the
hazard of D16. Usage: make_stub_specs.py SPECDIR (inside the RED container, as root).
"""
import os
import re
import stat
import subprocess
import sys

specdir = sys.argv[1]
os.makedirs(specdir, exist_ok=True)
names = subprocess.run(
    ["rpm", "-qa", "--qf", "%{NAME}\n", "issabel*", "issabelPBX"],
    check=True, capture_output=True, text=True).stdout.split()
GLOB = re.compile(r'[*?\[\]{}"\\\s%]')
total_skipped = 0
for old in sorted(set(names)):
    if old.endswith(("-debuginfo", "-debugsource")):
        continue
    q = subprocess.run(["rpm", "-q", "--qf", "%{VERSION}\t%{RELEASE}\n", old],
                       check=True, capture_output=True, text=True).stdout.split("\n")[0]
    ver, rel = q.split("\t")
    m = re.match(r"^(\d+)(.*)$", rel)
    newrel = f"{int(m.group(1)) + 1}{m.group(2)}"
    new = "tlaniaPBX" if old == "issabelPBX" else "tlania-" + old[len("issabel-"):]
    out = subprocess.run(
        ["rpm", "-q", "--qf", "[%{FILEMODES}\t%{FILELINKTOS}\t%{FILENAMES}\n]", old],
        check=True, capture_output=True, text=True).stdout
    entries, skipped = [], 0
    for line in out.splitlines():
        if not line.strip() or line.startswith("(contains no files)"):
            continue
        mode, link, path = line.split("\t", 2)
        if GLOB.search(path):
            skipped += 1
            continue
        mode = int(mode)
        kind = "d" if stat.S_ISDIR(mode) else ("l" if stat.S_ISLNK(mode) else "f")
        entries.append((kind, path, link))
    total_skipped += skipped
    manifest = os.path.join(specdir, new + ".manifest")
    with open(manifest, "w") as fh:
        for kind, path, link in entries:
            fh.write(f"{kind}\t{path}\t{link}\n")
    files = []
    for kind, path, _ in entries:
        files.append(("%dir %ghost " if kind == "d" else "%ghost ") + path)
    spec = f"""%global debug_package %{{nil}}
%global __os_install_post %{{nil}}
%global _build_id_links none
Name: {new}
Version: {ver}
Release: {newrel}
Summary: RED stub: renamed {old} without bridge (T7.1)
License: GPL-2.0-or-later
BuildArch: noarch
AutoReqProv: no
Obsoletes: {old} < {ver}-{newrel}
Provides: {old} = {ver}-{newrel}
%description
Test stub for the T7.1 RED reproduction; {skipped} paths with glob characters not ghosted.
%install
python3 - %{{buildroot}} {manifest} <<'EOF'
import os, sys
root, man = sys.argv[1], sys.argv[2]
for line in open(man):
    kind, path, link = line.rstrip("\\n").split("\\t")
    p = root + path
    if kind == "d":
        os.makedirs(p, exist_ok=True)
    else:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        if kind == "l":
            if not os.path.lexists(p):
                os.symlink(link or "/dev/null", p)
        elif not os.path.exists(p):
            open(p, "w").close()
EOF
%files
""" + "\n".join(files) + "\n"
    with open(os.path.join(specdir, new + ".spec"), "w") as fh:
        fh.write(spec)
    print(f"{old} {ver}-{rel} -> {new} {ver}-{newrel}: {len(entries)} ghost paths, {skipped} skipped")
print(f"paths not ghosted (glob or space characters): {total_skipped}")
