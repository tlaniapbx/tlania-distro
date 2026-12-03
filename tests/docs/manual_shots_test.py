# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""manual_shots_test.py: tools/manual-shots (T1 of odd/tasks/tlania-manual-ui.md).

The pure image tests (boxes, masks, metadata) need Pillow only. The capture tests drive Chromium with
Playwright against a static fixture served on 127.0.0.1; they are skipped, with a message, when
Playwright or Chromium is not available (MANUAL_SHOTS_CHROMIUM, default /usr/bin/chromium).
Run: <python with Pillow, PyYAML, Playwright> -I tests/docs/manual_shots_test.py
"""
import hashlib
import json
import os
import secrets
import struct
import subprocess
import sys
import tempfile
import threading
import unittest
import zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / "tools" / "manual-shots"
sys.path.insert(0, str(TOOL))

from PIL import Image  # noqa: E402

CHROMIUM = os.environ.get("MANUAL_SHOTS_CHROMIUM", "/usr/bin/chromium")
try:
    import playwright  # noqa: F401
    HAVE_BROWSER = os.path.exists(CHROMIUM)
except ImportError:
    HAVE_BROWSER = False

PASSWORD = "fx-" + secrets.token_hex(8)  # random per run: no password-like literal in the repository


def chunks(path):
    data = Path(path).read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos, out = 8, []
    while pos < len(data):
        n, typ = struct.unpack(">I4s", data[pos:pos + 8])
        out.append(typ.decode("ascii"))
        pos += 12 + n
    return out


def red(px):
    return px[0] >= 200 and px[1] <= 60 and px[2] <= 60


class AnnotateTests(unittest.TestCase):
    def setUp(self):
        import annotate
        self.a = annotate

    def test_boxes_are_numbered_in_order_with_red_frame_and_badge(self):
        img = Image.new("RGB", (400, 300), "white")
        out = self.a.draw_boxes(img, [(10, 40, 100, 50), (200, 120, 80, 60)])
        # frame pixel on the left edge of box 1, interior untouched
        self.assertTrue(red(out.getpixel((10, 65))))
        self.assertEqual(out.getpixel((60, 65)), (255, 255, 255))
        # badge of box 1 is at its top-left corner, badge of box 2 at its own corner
        for (x, y) in ((10, 40), (200, 120)):
            region = [out.getpixel((x + dx, y + dy)) for dx in range(0, 18) for dy in range(-26, 16)]
            self.assertGreater(sum(1 for p in region if red(p)), 60, f"no red badge near {x},{y}")
            self.assertGreater(sum(1 for p in region if p[0] > 235 and p[1] > 235 and p[2] > 235), 8,
                               f"no white numeral near {x},{y}")
        self.assertEqual(img.getpixel((10, 65)), (255, 255, 255), "the input image must not be modified")

    def test_badge_sits_above_the_box_when_there_is_room_and_inside_when_not(self):
        img = Image.new("RGB", (400, 300), "white")
        out = self.a.draw_boxes(img, [(10, 60, 100, 50), (200, 5, 80, 60)])
        # room above: the badge is outside the box, so the pixel just inside the frame stays white
        self.assertTrue(red(out.getpixel((15, 50))), "badge of box 1 should sit above its top-left corner")
        self.assertEqual(out.getpixel((20, 75)), (255, 255, 255), "the content under box 1 must stay visible")
        # no room above (box 2 starts at y=5): the badge falls back inside the box
        self.assertTrue(red(out.getpixel((205, 10))), "badge of box 2 should sit inside the top-left corner")

    def test_a_box_smaller_than_the_frame_does_not_crash(self):
        # a radio button or a hidden-ish control can be 1 or 2 pixels wide: the frame must shrink, not raise
        img = Image.new("RGB", (300, 200), (20, 20, 20))
        out = self.a.draw_boxes(img, [(50, 50, 2, 2), (100, 100, 1, 1), (150, 150, 0, 10)])
        self.assertEqual(out.size, (300, 200))

    def test_tiny_boxes_still_get_a_frame_and_a_badge(self):
        """A checkbox or an icon can be only a few pixels wide: the frame must not make Pillow raise."""
        img = Image.new("RGB", (300, 200), (30, 40, 50))
        out = self.a.draw_boxes(img, [(50, 60, 3, 3), (100, 80, 0, 0), (150, 90, 5, 40)])
        red = self.a.RED
        for cx, cy in ((51, 61), (100, 80), (152, 110)):
            near = [out.getpixel((x, y)) for x in range(cx - 6, cx + 7) for y in range(cy - 6, cy + 7)
                    if 0 <= x < 300 and 0 <= y < 200]
            self.assertIn(red, near, "a red frame pixel is expected near (%d, %d)" % (cx, cy))

    def test_numerals_differ_between_boxes(self):
        img = Image.new("RGB", (400, 300), "white")
        out = self.a.draw_boxes(img, [(10, 40, 100, 50), (10, 140, 100, 50)])
        def badge(y):
            return [out.getpixel((10 + dx, y + dy)) for dx in range(0, 20) for dy in range(-24, 0)]
        self.assertNotEqual(badge(40), badge(140), "badge 1 and badge 2 must show different numerals")

    def test_fill_mask_is_uniform_and_leaves_the_rest(self):
        img = Image.new("RGB", (200, 100), "white")
        for x in range(200):
            for y in range(100):
                img.putpixel((x, y), (x % 256, y % 256, 90))
        out = self.a.apply_mask(img, (20, 20, 60, 30), "fill")
        vals = {out.getpixel((x, y)) for x in range(20, 80) for y in range(20, 50)}
        self.assertEqual(len(vals), 1)
        self.assertEqual(out.getpixel((10, 10)), img.getpixel((10, 10)))
        self.assertEqual(out.getpixel((150, 80)), img.getpixel((150, 80)))

    def test_blur_mask_changes_the_region(self):
        img = Image.new("RGB", (200, 100), "white")
        for x in range(0, 200, 4):
            for y in range(100):
                img.putpixel((x, y), (0, 0, 0))
        out = self.a.apply_mask(img, (20, 20, 80, 40), "blur")
        before = [img.getpixel((x, 30)) for x in range(20, 100)]
        after = [out.getpixel((x, 30)) for x in range(20, 100)]
        self.assertLess(len(set(after)) , len(set(before)) + 80)
        self.assertNotEqual(before, after)
        self.assertEqual(out.getpixel((150, 30)), img.getpixel((150, 30)))

    def test_save_clean_drops_every_metadata_chunk(self):
        from PIL.PngImagePlugin import PngInfo
        img = Image.new("RGB", (30, 30), "white")
        meta = PngInfo()
        meta.add_text("Software", "secret-tool")
        meta.add_itxt("Comment", "secret-comment")
        with tempfile.TemporaryDirectory() as d:
            dirty = Path(d) / "dirty.png"
            img.save(dirty, pnginfo=meta, exif=Image.Exif())
            self.assertTrue({"tEXt", "iTXt"} & set(chunks(dirty)))
            clean = Path(d) / "clean.png"
            self.a.save_clean(img, clean)
            names = set(chunks(clean))
            self.assertFalse(names & {"tEXt", "iTXt", "zTXt", "eXIf", "tIME", "pHYs", "iCCP"}, names)
            self.assertIn("IDAT", names)
            self.assertNotIn(b"secret", clean.read_bytes())

    def test_sidecar_records_numbers_selectors_and_labels(self):
        boxes = [{"selector": "#a", "label": "Guardar", "box": (1, 2, 3, 4)},
                 {"selector": "#b", "label": "Cancelar", "box": (5, 6, 7, 8)}]
        side = self.a.sidecar("02-demo", "area", "Demo", boxes, redactions=3, size=(1366, 900))
        self.assertEqual([b["number"] for b in side["boxes"]], [1, 2])
        self.assertEqual(side["boxes"][1]["label"], "Cancelar")
        self.assertEqual(side["boxes"][0]["box"], [1, 2, 3, 4])
        self.assertEqual(side["redactions"], 3)
        self.assertEqual(side["image"], "area/02-demo.png")


FIXTURE_HOME = """<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Inicio de prueba</title>
<style>body{margin:0;font:14px sans-serif;height:1500px}
#btn-save{position:absolute;left:100px;top:200px;width:150px;height:40px}
#btn-toggle{position:absolute;left:400px;top:200px;width:120px;height:40px}
#panel{position:absolute;left:600px;top:300px;width:200px;height:80px;background:#cde;display:none}
#secret-area{position:absolute;left:100px;top:400px;width:300px;height:60px;background:linear-gradient(90deg,#f00,#00f)}
#hidden{display:none}
#low{position:absolute;left:100px;top:1200px;width:100px;height:30px}
#texts{position:absolute;left:100px;top:100px}</style></head><body>
<div id="texts"><span id="ip">Gateway 192.0.2.77</span> <span id="mac">00:11:22:33:44:55</span>
<span id="tel">1234567890</span></div>
<button id="btn-save">Guardar</button><button id="btn-toggle" onclick="document.getElementById('panel').style.display='block'">Mostrar</button>
<div id="panel">Panel abierto</div><div id="secret-area">cadena secreta</div><div id="hidden">oculto</div>
<input id="pw" type="password" value="hunter2-visible" style="position:absolute;left:100px;top:300px">
<input id="host-in" type="text" value="203.0.113.9" style="position:absolute;left:300px;top:300px">
<button id="low">Abajo</button></body></html>"""

FIXTURE_OUTER = """<!doctype html><html><head><meta charset="utf-8"><title>Marco</title></head><body style="margin:0">
<div style="height:60px">barra</div><iframe name="myframe" id="myframe" src="/inner.html?x=1" style="position:absolute;left:50px;top:80px;width:900px;height:500px;border:0"></iframe></body></html>"""
FIXTURE_INNER = """<!doctype html><html><head><meta charset="utf-8"><title>Interior</title></head><body style="margin:0">
<h1 id="inner-title" style="position:absolute;left:20px;top:30px">Interior %s</h1><button id="inner-btn" style="position:absolute;left:40px;top:100px;width:120px;height:30px">Dentro</button></body></html>"""

FIXTURE_LOGIN = """<!doctype html><html><head><meta charset="utf-8"><title>Ingreso</title></head><body>
<form method="post" action="/login"><input type="text" name="input_user" id="input_user">
<input type="password" name="input_pass" id="input_pass"><button type="submit" name="submit_login">Entrar</button></form></body></html>"""


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, body, ctype="text/html; charset=utf-8", headers=()):
        data = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        for k, v in headers:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        authed = "sid=ok" in (self.headers.get("Cookie") or "")
        if self.path.startswith("/outer.html"):
            self._send(200, FIXTURE_OUTER if authed else FIXTURE_LOGIN)
        elif self.path.startswith("/inner.html"):
            self._send(200, FIXTURE_INNER % ("dos" if "x=2" in self.path else "uno") if authed else FIXTURE_LOGIN)
        elif self.path.startswith("/home.html") or self.path == "/":
            self._send(200, FIXTURE_HOME if authed else FIXTURE_LOGIN)
        else:
            self._send(404, "no")

    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n).decode()
        from urllib.parse import parse_qs
        f = parse_qs(body)
        ok = f.get("input_user") == ["admin"] and f.get("input_pass") == [PASSWORD]
        if ok:
            self._send(302, "", headers=[("Location", "/home.html"), ("Set-Cookie", "sid=ok; Path=/")])
        else:
            self._send(200, FIXTURE_LOGIN)


@unittest.skipUnless(HAVE_BROWSER, "Playwright or Chromium not available: capture tests skipped")
class CaptureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.srv = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        cls.port = cls.srv.server_address[1]
        threading.Thread(target=cls.srv.serve_forever, daemon=True).start()
        cls.tmp = tempfile.TemporaryDirectory()
        cls.pwfile = Path(cls.tmp.name) / "pw.txt"
        cls.pwfile.write_text(PASSWORD)

    @classmethod
    def tearDownClass(cls):
        cls.srv.shutdown()
        cls.tmp.cleanup()

    def run_tool(self, args, pwfile=None, base=None):
        env = dict(os.environ)
        env["MANUAL_SHOTS_URL"] = base or f"http://127.0.0.1:{self.port}"
        env["MANUAL_SHOTS_PW_FILE"] = str(pwfile or self.pwfile)
        env["MANUAL_SHOTS_CHROMIUM"] = CHROMIUM
        return subprocess.run([sys.executable, "-I", str(TOOL / "shots.py")] + args, env=env,
                              capture_output=True, text=True, timeout=120)

    def spec(self, d, name, body):
        p = Path(d) / name
        p.write_text(json.dumps(body))
        return str(p)

    def base_spec(self, **kw):
        s = {"id": "01-demo", "area": "demo", "title": "Demo", "url": "/home.html",
             "wait": {"selector": "#btn-save"},
             "boxes": [{"selector": "#btn-save", "label": "Guardar los cambios"},
                       {"selector": "#btn-toggle", "label": "Mostrar el panel"}]}
        s.update(kw)
        return s

    def test_check_fails_on_missing_and_hidden_selectors_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as d:
            sp = self.spec(d, "a.json", self.base_spec(boxes=[
                {"selector": "#nope", "label": "x"}, {"selector": "#hidden", "label": "y"},
                {"selector": "#btn-save", "label": "ok"}]))
            r = self.run_tool(["check", sp, "--out", d + "/out"])
            self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
            self.assertIn("#nope", r.stdout + r.stderr)
            self.assertIn("#hidden", r.stdout + r.stderr)
            self.assertFalse(Path(d, "out").exists())

    def test_check_passes_on_a_good_spec(self):
        with tempfile.TemporaryDirectory() as d:
            r = self.run_tool(["check", self.spec(d, "a.json", self.base_spec())])
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_capture_geometry_numbering_and_sidecar(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            r = self.run_tool(["capture", self.spec(d, "a.json", self.base_spec()), "--out", str(out)])
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            png, js = out / "demo" / "01-demo.png", out / "demo" / "01-demo.json"
            img = Image.open(png).convert("RGB")
            self.assertEqual(img.size, (1366, 900), "viewport only, no browser chrome")
            side = json.loads(js.read_text())
            self.assertEqual([b["number"] for b in side["boxes"]], [1, 2])
            self.assertEqual([b["label"] for b in side["boxes"]], ["Guardar los cambios", "Mostrar el panel"])
            b1 = side["boxes"][0]["box"]
            self.assertLessEqual(abs(b1[0] - 100) + abs(b1[1] - 200) + abs(b1[2] - 150) + abs(b1[3] - 40), 4)
            # red frame on the left edge of box 1 and badge pixels at its corner
            self.assertTrue(red(img.getpixel((100, 225))))
            badge = [img.getpixel((100 + dx, 200 + dy)) for dx in range(18) for dy in range(-26, 0)]
            self.assertGreater(sum(1 for p in badge if red(p)), 60)
            self.assertEqual(side["image"], "demo/01-demo.png")

    def test_png_has_no_metadata_chunks(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            self.run_tool(["capture", self.spec(d, "a.json", self.base_spec()), "--out", str(out)])
            names = set(chunks(out / "demo" / "01-demo.png"))
            self.assertFalse(names & {"tEXt", "iTXt", "zTXt", "eXIf", "tIME", "iCCP"}, names)

    def test_selector_mask_is_uniform_and_text_redaction_counts(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            sp = self.spec(d, "a.json", self.base_spec(masks=[{"selector": "#secret-area", "mode": "fill"}]))
            r = self.run_tool(["capture", sp, "--out", str(out)])
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            img = Image.open(out / "demo" / "01-demo.png").convert("RGB")
            vals = {img.getpixel((x, y)) for x in range(110, 390, 7) for y in range(410, 450, 5)}
            self.assertEqual(len(vals), 1, "masked area must be one color")
            side = json.loads((out / "demo" / "01-demo.json").read_text())
            self.assertGreaterEqual(side["redactions"], 5, side)  # ip, mac, phone, input ip, password
            blob = (out / "demo" / "01-demo.json").read_text()
            for secret in ("192.0.2.77", "00:11:22:33:44:55", "1234567890", "203.0.113.9", "hunter2", PASSWORD):
                self.assertNotIn(secret, blob)

    def test_redaction_rewrites_the_page_before_the_picture(self):
        import capture
        self.assertTrue(hasattr(capture, "REDACT_JS"))
        for needle in ("password", "\\d{1,3}", "[0-9a-f]{2}"):
            self.assertIn(needle, capture.REDACT_JS)

    def test_actions_run_before_the_capture(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            sp = self.spec(d, "a.json", self.base_spec(
                actions=[{"click": "#btn-toggle"}, {"wait_ms": 100}],
                boxes=[{"selector": "#panel", "label": "Panel"}]))
            r = self.run_tool(["capture", sp, "--out", str(out)])
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            side = json.loads((out / "demo" / "01-demo.json").read_text())
            self.assertEqual(side["boxes"][0]["box"][:2], [600, 300])

    def test_below_the_fold_needs_full_page(self):
        with tempfile.TemporaryDirectory() as d:
            sp = self.spec(d, "a.json", self.base_spec(boxes=[{"selector": "#low", "label": "Abajo"}]))
            r = self.run_tool(["check", sp])
            self.assertEqual(r.returncode, 1)
            self.assertIn("viewport", (r.stdout + r.stderr).lower())
            sp2 = self.spec(d, "b.json", self.base_spec(full_page=True, boxes=[{"selector": "#low", "label": "Abajo"}]))
            out = Path(d) / "out"
            r2 = self.run_tool(["capture", sp2, "--out", str(out)])
            self.assertEqual(r2.returncode, 0, r2.stdout + r2.stderr)
            img = Image.open(out / "demo" / "01-demo.png")
            self.assertGreater(img.size[1], 1400)
            side = json.loads((out / "demo" / "01-demo.json").read_text())
            self.assertEqual(side["boxes"][0]["box"][:2], [100, 1200])

    def test_wrong_password_fails_without_printing_it(self):
        with tempfile.TemporaryDirectory() as d:
            bad = Path(d) / "bad.txt"
            wrong = "wrong-" + secrets.token_hex(4)
            bad.write_text(wrong)
            r = self.run_tool(["check", self.spec(d, "a.json", self.base_spec())], pwfile=bad)
            self.assertNotEqual(r.returncode, 0)
            text = r.stdout + r.stderr
            self.assertIn("login", text.lower())
            self.assertNotIn(wrong, text)
            self.assertNotIn(PASSWORD, text)

    def test_boxes_inside_an_iframe_use_page_coordinates_and_frame_goto_opens_another_page(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            sp = self.spec(d, "a.json", self.base_spec(
                url="/outer.html", wait={"selector": "#inner-btn"}, frame="iframe#myframe",
                frame_goto="/inner.html?x=2",
                boxes=[{"selector": "#inner-btn", "label": "Dentro del marco"}]))
            r = self.run_tool(["capture", sp, "--out", str(out)])
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            side = json.loads((out / "demo" / "01-demo.json").read_text())
            self.assertEqual(side["boxes"][0]["box"][:2], [90, 180])  # frame at 50,80 + button at 40,100
            self.assertEqual(side["frame_goto"], "/inner.html?x=2")
            img = Image.open(out / "demo" / "01-demo.png").convert("RGB")
            self.assertTrue(red(img.getpixel((90, 205))))

    def test_no_url_or_secret_is_written_to_the_sidecar(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            self.run_tool(["capture", self.spec(d, "a.json", self.base_spec()), "--out", str(out)])
            blob = (out / "demo" / "01-demo.json").read_text()
            self.assertNotIn("127.0.0.1", blob)
            self.assertNotIn(str(self.port), blob)
            self.assertIn("/home.html", blob)


class MapTests(unittest.TestCase):
    def test_owner_scan_maps_menu_ids_and_pbx_displays(self):
        import owners
        with tempfile.TemporaryDirectory() as d:
            w = Path(d)
            (w / "tlania-system" / "modules" / "backup_restore").mkdir(parents=True)
            (w / "tlania-framework" / "framework" / "html" / "modules" / "language").mkdir(parents=True)
            (w / "tlania-system" / "menu.xml").write_text('<menu><menuitem menuid="network" Name="Red"/><menuitem menuid="backup_restore"/></menu>')
            (w / "tlaniaPBX" / "framework" / "amp_conf" / "htdocs" / "admin").mkdir(parents=True)
            (w / "tlaniaPBX" / "ivr").mkdir(parents=True)
            (w / "tlaniaPBX" / "ivr" / "module.xml").write_text(
                "<module><rawname>ivr</rawname><menuitems><ivr>IVR</ivr><ivr_extra>X</ivr_extra>"
                "<ivr_attr needsenginedb=\"yes\" category=\"Applications\">Y</ivr_attr></menuitems></module>")
            got = owners.scan(w)
            self.assertEqual(got["menu"]["backup_restore"], ["tlania-system"])
            self.assertEqual(got["menu"]["language"], ["tlania-framework"])
            self.assertEqual(got["pbx"]["ivr"], "tlaniaPBX/ivr")
            self.assertEqual(got["pbx"]["ivr_extra"], "tlaniaPBX/ivr")
            self.assertEqual(got["pbx"]["ivr_attr"], "tlaniaPBX/ivr")
            self.assertEqual(got["menu"]["network"], ["tlania-system"])
            self.assertEqual(got["menu"]["backup_restore"], ["tlania-system"])
            self.assertEqual(got["pbx"]["modules"], "tlaniaPBX/framework")
            self.assertEqual(got["pbx"]["index"], "tlaniaPBX/framework")

    def test_mapdoc_renders_paths_only_and_flags_pages_to_check(self):
        import mapdoc
        crawl = {"generated": "2026-12-02",
                 "tree": [{"name": "Sistema", "head": "index.php?menu=sysdash",
                           "groups": [{"eyebrow": None, "links": [{"name": "Dashboard", "href": "index.php?menu=sysdash"}]}]}],
                 "pages": [{"href": "index.php?menu=sysdash", "menu": "sysdash", "status": 200, "heading": "Dashboard",
                            "forms": 1, "tables": 2, "inputs": 3, "iframes": 0, "php_errors": [], "js_errors": [], "ms": 900}],
                 "pbx_modules": [{"display": "sipsettings", "href": "admin/config.php?display=sipsettings",
                                  "link_text": "Configuracion SIP", "heading": "", "forms": 0, "tables": 0, "inputs": 0,
                                  "php_errors": [], "js_errors": [], "ms": 700}]}
        data = mapdoc.build(crawl, {"sysdash": "Panel principal."}, {"menu": {"sysdash": ["tlania-system"]}, "pbx": {}},
                            {"sipsettings": "Opciones SIP."})
        md = mapdoc.render(data)
        self.assertIn("index.php?menu=sysdash", md)
        self.assertIn("tlania-system", md)
        self.assertIn("Panel principal.", md)
        self.assertIn("config.php?display=sipsettings", md)
        self.assertIn("A revisar", md)
        self.assertNotIn("http", md)
        self.assertEqual(data["counts"], {"menus": 1, "pages": 1, "pbx_modules": 1})


if __name__ == "__main__":
    unittest.main(verbosity=2)
