#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""shots.py: spec-driven screenshots of the Tlania web interface for the illustrated manual.

  <python with Pillow, PyYAML and Playwright> -I tools/manual-shots/shots.py check   SPEC...
  <python ...> -I tools/manual-shots/shots.py capture SPEC... [--out DIR]
  <python ...> -I tools/manual-shots/shots.py crawl   --json FILE

Environment (nothing about the site is stored in a repository file):
  MANUAL_SHOTS_URL      base address of the site, for example https://host
  MANUAL_SHOTS_PW_FILE  file that holds the admin password (one line); never printed
  MANUAL_SHOTS_USER     user, default admin
  MANUAL_SHOTS_CHROMIUM browser, default /usr/bin/chromium
`check` opens every page and fails when a selector is missing, hidden or outside the picture; it writes
nothing. `capture` writes docs/manual/img/ui/<area>/<id>.png and <id>.json (default --out).
Exit: 0 ok, 1 a spec or selector problem, 2 usage or login error.
"""
import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import spec as specmod  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = ROOT / "docs" / "manual" / "img" / "ui"


def env_or_die(name):
    value = os.environ.get(name)
    if not value:
        print(f"shots: {name} is not set", file=sys.stderr)
        sys.exit(2)
    return value


def main(argv=None):
    ap = argparse.ArgumentParser(prog="shots.py", description=__doc__.split("\n\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    for name in ("check", "capture"):
        p = sub.add_parser(name)
        p.add_argument("specs", nargs="+")
        p.add_argument("--out", default=str(DEFAULT_OUT))
    pc = sub.add_parser("crawl")
    pc.add_argument("--json", required=True, help="where to write the menu map (JSON)")
    args = ap.parse_args(argv)

    base = env_or_die("MANUAL_SHOTS_URL")
    pw_file = env_or_die("MANUAL_SHOTS_PW_FILE")
    user = os.environ.get("MANUAL_SHOTS_USER", "admin")
    chromium = os.environ.get("MANUAL_SHOTS_CHROMIUM", "/usr/bin/chromium")

    import capture  # imported late: it needs Playwright

    specs, bad = [], 0
    if args.cmd in ("check", "capture"):
        for path in args.specs:
            try:
                specs.append(specmod.load(path))
            except (specmod.SpecError, OSError, ValueError) as exc:
                print(f"FAIL {path}: {exc}")
                bad += 1
        if bad:
            return 1
    try:
        with capture.Session(base, user, pw_file, chromium) as s:
            if args.cmd == "crawl":
                import crawl
                return crawl.run(s, args.json)
            for sp in specs:
                try:
                    if args.cmd == "check":
                        s.check(sp)
                        print(f"OK   {sp['id']}")
                    else:
                        png = s.capture(sp, args.out)
                        print(f"OK   {sp['id']} -> {png.relative_to(Path(args.out)) if Path(args.out) in png.parents else png}")
                except Exception as exc:  # noqa: BLE001  CheckError or a browser timeout: report it, go on
                    first = str(exc).splitlines()[0] if str(exc) else type(exc).__name__
                    print(f"FAIL {sp['id']}: {first}")
                    bad += 1
    except capture.LoginError as exc:
        print(f"shots: {exc}", file=sys.stderr)
        return 2
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
