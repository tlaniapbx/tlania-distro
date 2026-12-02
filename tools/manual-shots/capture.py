# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Browser side of tools/manual-shots: Playwright driving the system Chromium.

Playwright for Python is used with the Chromium that the system provides (executable_path), so no
browser is downloaded. The password is read from a file and typed into the login form; it is never
printed, logged or written to a spec or a sidecar.
"""
import io
from pathlib import Path

from PIL import Image

import annotate

VIEWPORT = {"width": 1366, "height": 900}

# Rewrites the page before the picture so addresses and secrets never reach the pixels: IPv4, MAC
# addresses, long digit runs (phone numbers) in text nodes and in input values, and the length of any
# password field. Returns how many replacements it made.
REDACT_JS = r"""() => {
  const rules = [
    [/\b(?:\d{1,3}\.){3}\d{1,3}\b/g, 'x.x.x.x'],
    [/\b[0-9a-f]{2}(?:[:-][0-9a-f]{2}){5}\b/gi, 'xx:xx:xx:xx:xx:xx'],
    [/\b\d{10,}\b/g, '##########'],
  ];
  let count = 0;
  const fix = (s) => {
    let out = s;
    for (const [re, rep] of rules) {
      out = out.replace(re, () => { count++; return rep; });
    }
    return out;
  };
  const walker = document.createTreeWalker(document.body || document, NodeFilter.SHOW_TEXT);
  const nodes = [];
  while (walker.nextNode()) nodes.push(walker.currentNode);
  for (const n of nodes) {
    const p = n.parentElement;
    if (p && /^(SCRIPT|STYLE|NOSCRIPT)$/.test(p.tagName)) continue;
    const t = fix(n.nodeValue);
    if (t !== n.nodeValue) n.nodeValue = t;
  }
  for (const el of document.querySelectorAll('input, textarea')) {
    if (el.type === 'password') {
      if (el.value) { el.value = '••••••••'; count++; }
      continue;
    }
    if (el.value) {
      const v = fix(el.value);
      if (v !== el.value) el.value = v;
    }
  }
  return count;
}"""


class LoginError(Exception):
    pass


class CheckError(Exception):
    pass


class Session:
    def __init__(self, base, user, pw_file, chromium="/usr/bin/chromium"):
        self.base = base.rstrip("/")
        self.user = user
        self.pw_file = Path(pw_file)
        self.chromium = chromium

    def __enter__(self):
        from playwright.sync_api import sync_playwright
        self._pw = sync_playwright().start()
        self.browser = self._pw.chromium.launch(executable_path=self.chromium, headless=True,
                                                args=["--no-sandbox", "--force-device-scale-factor=1"])
        self.context = self.browser.new_context(viewport=VIEWPORT, ignore_https_errors=True,
                                                locale="es-MX", device_scale_factor=1)
        self.page = self.context.new_page()
        self.login()
        return self

    def __exit__(self, *exc):
        self.browser.close()
        self._pw.stop()

    def login(self):
        secret = self.pw_file.read_text(encoding="utf-8").rstrip("\r\n")
        self.page.goto(self.base + "/", wait_until="load")
        if self.page.locator("#input_user").count() == 0:
            return  # already in
        self.page.fill("#input_user", self.user)
        self.page.fill("#input_pass", secret)
        self.page.click("button[name=submit_login]")
        self.page.wait_for_load_state("load")
        if self.page.locator("#input_user").count() > 0:
            raise LoginError("login failed: the form was shown again after sending the credentials")

    # ---- one page -------------------------------------------------------------------------
    def _scope(self, spec):
        frame = spec.get("frame")
        return self.page.frame_locator(frame) if frame else self.page

    def prepare(self, spec):
        """Open the page, wait, run the actions and redact. Returns the number of redactions."""
        self.page.goto(self.base + spec["url"], wait_until="load")
        wait = spec.get("wait") or {}
        scope = self._scope(spec)
        if spec.get("frame_goto"):
            # open another page inside the iframe (the PBX modules live in an iframe of the main page)
            handle = self.page.locator(spec["frame"]).first
            handle.wait_for(state="attached", timeout=15000)
            inner = handle.element_handle().content_frame()
            inner.goto(self.base + spec["frame_goto"], wait_until="load")
        if wait.get("selector"):
            scope.locator(wait["selector"]).first.wait_for(state="visible", timeout=int(wait.get("timeout", 15000)))
        else:
            try:
                self.page.wait_for_load_state(wait.get("state", "networkidle"), timeout=8000)
            except Exception:  # noqa: BLE001  a long poll is fine, the picture is taken anyway
                pass
        for action in spec["actions"]:
            (kind, arg), = action.items()
            if kind == "click":
                scope.locator(arg).first.click()
            elif kind == "fill":
                scope.locator(arg[0]).first.fill(str(arg[1]))
            elif kind == "select":
                scope.locator(arg[0]).first.select_option(str(arg[1]))
            elif kind == "press":
                self.page.keyboard.press(arg)
            elif kind == "wait_ms":
                self.page.wait_for_timeout(int(arg))
            elif kind == "scroll_to":
                scope.locator(arg).first.scroll_into_view_if_needed()
        self.page.wait_for_timeout(200)
        count = 0
        for fr in self.page.frames:
            try:
                count += int(fr.evaluate(REDACT_JS))
            except Exception:  # noqa: BLE001  a detached or cross-origin frame has nothing to redact
                pass
        return count

    def _bbox(self, spec, selector, full_page):
        loc = self._scope(spec).locator(selector)
        n = loc.count()
        if n == 0:
            raise CheckError(f"selector not found: {selector}")
        el = loc.first
        if not el.is_visible():
            raise CheckError(f"selector is not visible: {selector}")
        box = el.bounding_box()
        if not box:
            raise CheckError(f"selector has no box: {selector}")
        x, y, w, h = box["x"], box["y"], box["width"], box["height"]
        if full_page:
            sx, sy = self.page.evaluate("[window.scrollX, window.scrollY]")
            x, y = x + sx, y + sy
        elif x < 0 or y < 0 or x + w > VIEWPORT["width"] + 1 or y + h > VIEWPORT["height"] + 1:
            raise CheckError(f"selector is outside the viewport (use full_page or scroll_to): {selector}")
        return (x, y, w, h)

    def resolve(self, spec):
        """Boxes and masks of the page as pixel rectangles; raises CheckError listing every problem."""
        full = bool(spec.get("full_page"))
        problems, boxes, masks = [], [], []
        for b in spec["boxes"]:
            try:
                boxes.append({"selector": b["selector"], "label": b.get("label", ""),
                              "box": self._bbox(spec, b["selector"], full)})
            except CheckError as exc:
                problems.append(str(exc))
        for m in spec["masks"]:
            try:
                if m.get("selector"):
                    box = self._bbox_any(spec, m["selector"], full)
                else:
                    box = tuple(m["region"])
                masks.append((box, m.get("mode", "fill")))
            except CheckError as exc:
                problems.append(str(exc))
        if problems:
            raise CheckError("; ".join(problems))
        return boxes, masks

    def _bbox_any(self, spec, selector, full):
        """A mask may sit partly outside the viewport: only existence and a box are required."""
        loc = self._scope(spec).locator(selector)
        if loc.count() == 0:
            raise CheckError(f"selector not found: {selector}")
        box = loc.first.bounding_box()
        if not box:
            raise CheckError(f"selector has no box: {selector}")
        x, y = box["x"], box["y"]
        if full:
            sx, sy = self.page.evaluate("[window.scrollX, window.scrollY]")
            x, y = x + sx, y + sy
        return (x, y, box["width"], box["height"])

    def check(self, spec):
        self.prepare(spec)
        self.resolve(spec)

    def capture(self, spec, out_dir):
        redactions = self.prepare(spec)
        boxes, masks = self.resolve(spec)
        shot = self.page.screenshot(full_page=bool(spec.get("full_page")), type="png")
        img = Image.open(io.BytesIO(shot)).convert("RGB")
        for box, mode in masks:
            img = annotate.apply_mask(img, box, mode)
        img = annotate.draw_boxes(img, [b["box"] for b in boxes])
        out_dir = Path(out_dir)
        png = out_dir / spec["area"] / f"{spec['id']}.png"
        annotate.save_clean(img, png)
        side = annotate.sidecar(spec["id"], spec["area"], spec["title"], boxes, redactions, img.size)
        side["url"] = spec["url"]
        if spec.get("menu"):
            side["menu"] = spec["menu"]
        if spec.get("frame_goto"):
            side["frame_goto"] = spec["frame_goto"]
        import json
        png.with_suffix(".json").write_text(json.dumps(side, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        return png
