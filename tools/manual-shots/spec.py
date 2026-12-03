# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Page specs of tools/manual-shots: one JSON or YAML file per page.

Fields: id (file stem, "NN-slug"), area (folder), title, url (path on the site, no host),
menu (informative path), wait ({selector} or {state}), actions, frame (selector of an iframe), frame_goto
(a path to open inside that iframe before the picture), full_page,
boxes ([{selector, label}]), masks ([{selector|region, mode}]), viewport is fixed by the tool.
Actions: {click: sel}, {fill: [sel, text]}, {select: [sel, value]}, {press: key}, {wait_ms: n}, {scroll_to: sel}.
"""
import json
import re
from pathlib import Path

ID_RE = re.compile(r"^[0-9]{2}-[a-z0-9][a-z0-9-]*$")
AREA_RE = re.compile(r"^[a-z0-9][a-z0-9-]*$")
ACTIONS = {"click", "fill", "select", "press", "wait_ms", "scroll_to"}


class SpecError(Exception):
    pass


def load(path):
    path = Path(path)
    text = path.read_text(encoding="utf-8")
    if path.suffix == ".json":
        data = json.loads(text)
    else:
        try:
            import yaml
        except ImportError as exc:  # pragma: no cover
            raise SpecError(f"{path.name}: PyYAML is needed for YAML specs") from exc
        data = yaml.safe_load(text)
    return validate(data, path.name)


def validate(data, name="spec"):
    if not isinstance(data, dict):
        raise SpecError(f"{name}: a spec is a mapping")
    for key in ("id", "area", "url"):
        if not data.get(key):
            raise SpecError(f"{name}: missing {key}")
    if not ID_RE.match(data["id"]):
        raise SpecError(f"{name}: id {data['id']!r} must look like 02-dashboard")
    if not AREA_RE.match(data["area"]):
        raise SpecError(f"{name}: area {data['area']!r} must be lowercase letters, digits and dashes")
    if "://" in data["url"] or not data["url"].startswith("/"):
        raise SpecError(f"{name}: url must be a path starting with / (no host)")
    spec = dict(data)
    spec.setdefault("title", data["id"])
    spec["boxes"] = list(data.get("boxes") or [])
    spec["masks"] = list(data.get("masks") or [])
    spec["actions"] = list(data.get("actions") or [])
    if spec.get("frame_goto") and not spec.get("frame"):
        raise SpecError(f"{name}: frame_goto needs frame")
    if spec.get("frame_goto") and not str(spec["frame_goto"]).startswith("/"):
        raise SpecError(f"{name}: frame_goto must be a path starting with / (no host)")
    for b in spec["boxes"]:
        if not isinstance(b, dict) or not b.get("selector"):
            raise SpecError(f"{name}: every box needs a selector")
    for m in spec["masks"]:
        if not isinstance(m, dict) or not (m.get("selector") or m.get("region")):
            raise SpecError(f"{name}: every mask needs a selector or a region")
        if m.get("mode", "fill") not in ("fill", "blur"):
            raise SpecError(f"{name}: mask mode must be fill or blur")
    for a in spec["actions"]:
        if not isinstance(a, dict) or len(a) != 1 or next(iter(a)) not in ACTIONS:
            raise SpecError(f"{name}: an action is one of {sorted(ACTIONS)}")
    return spec
