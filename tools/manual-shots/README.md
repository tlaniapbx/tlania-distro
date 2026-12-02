<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# manual-shots

Screenshots of the Tlania web interface for the illustrated manual: one spec per page, red numbered boxes over the elements the text explains, masks, and a JSON record next to each picture. It belongs to T1 of `odd/tasks/tlania-manual-ui.md`.

## Browser choice

Playwright for Python drives the Chromium that the system provides (`executable_path=/usr/bin/chromium`); no browser is downloaded. `python -I` ignores user site-packages, so the lab uses a virtual environment outside the repository: `python3 -m venv ~/tlania-lab/venv-shots && ~/tlania-lab/venv-shots/bin/pip install playwright pyyaml pillow`.

## Use

```sh
export MANUAL_SHOTS_URL=https://<host>            # site address (never written to a file)
export MANUAL_SHOTS_PW_FILE=<file with the admin password>
PY=~/tlania-lab/venv-shots/bin/python
$PY -I tools/manual-shots/shots.py check   tools/manual-shots/specs/<area>/*.json   # selectors exist and are visible
$PY -I tools/manual-shots/shots.py capture tools/manual-shots/specs/<area>/*.json   # writes docs/manual/img/ui/<area>/
$PY -I tools/manual-shots/shots.py crawl   --json <file>                            # menu map, only GET navigation
bash tests/docs/manual_shots_test.sh
```

## Spec (JSON or YAML)

```json
{"id": "02-dashboard", "area": "sistema", "title": "Dashboard", "url": "/index.php?menu=sysdash",
 "wait": {"selector": ".tl-dash"},
 "actions": [{"click": "#some-tab"}, {"wait_ms": 300}],
 "boxes": [{"selector": "#save", "label": "Guarda los cambios"}],
 "masks": [{"selector": ".serial", "mode": "fill"}, {"region": [10, 10, 200, 40], "mode": "blur"}],
 "full_page": false}
```

- `id` is `NN-slug`; the picture is `docs/manual/img/ui/<area>/<id>.png` and the record `<id>.json`.
- `url` is a path, never a host. The PBX pages live in an iframe: use `"url": "/index.php?menu=pbxadmin", "frame": "iframe#myframe", "frame_goto": "/admin/config.php?display=extensions"` and write the selectors as seen inside the frame.
- Boxes are numbered in the order of the list; the red badge sits as high above the top-left corner of the box as the picture allows (inside it only when the box touches the top of the picture). Add the numbered explanation to the manual page in that same order.
- Actions: `click`, `fill [selector, text]`, `select [selector, value]`, `press`, `wait_ms`, `scroll_to`. Never submit a form that places a call or changes the system without a snapshot.
- The viewport is fixed at 1366x900; an element outside it needs `full_page` or `scroll_to`.

## Privacy

Before the picture is taken the page is rewritten: IPv4 addresses, MAC addresses and runs of 10 or more digits (phone numbers) in text and in field values become `x.x.x.x`, `xx:xx:xx:xx:xx:xx` and `##########`, and password fields show a fixed number of dots. Masks add solid or mosaic rectangles over what the rules cannot know (serial numbers, names). Pictures are saved without any PNG text chunk, EXIF, time or color profile. The record holds paths only.
