<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Tlania web interface: full test, repairs and illustrated manual (HTML and PDF)

Objective: test every function of the Tlania web front end on the lab VM 205 (the DAHDI ISO installed with the TDM410), repair what fails, and write a detailed manual in Spanish with annotated screenshots (numbered red boxes) and a description of every function, published as Markdown and as a PDF that keeps the Tlania look. Whatever cannot be repaired now is documented so the next ISO fixes it.
Branch: `docs/manual-ui` (tlania-distro, from release/alpha3-dahdi). Fixes go to branches `fix/ui-<topic>` of the repository that owns the code (tlaniaPBX, framework, ...), never to main, never pushed to main. Test bed: VM 205 only (range 200-249), web as `admin`, address from `qm guest cmd 205 network-get-interfaces` through `source ~/tlania-lab/pve.env`, password in `~/tlania-lab/d13/runs/dahdi/pve-vm205-card/pw.txt` (never copied into a file of a repository).

## Specs

- S1 "has una prueva completa funciones del frond end": every menu, page and function of the web front end is exercised once and the result recorded (works, works with a note, fails).
- S2 "saca imagenes": a screenshot of every page and of the important states (forms, dialogs, results, errors).
- S3 "imagens marcando con cudros rojos numerados": the images used in the manual carry red numbered boxes over the elements that the text explains.
- S4 "en el manual la espiccion de las funciones": next to each image, a numbered list that describes each marked element and what the function does; the numbers match the boxes.
- S5 "ve reparando y documentndo": failures are repaired when the fix is clear and contained (a branch per repository, with a test, in the next ISO), and every failure is recorded with its status.
- S6 "si algo falla documentalo par repara en la proxima iso": every failure that is not repaired goes to a failures register (`docs/manual/ui/FALLAS.md`) with the page, the steps, the observed and expected result, the evidence image, the suspected cause (file and line when known) and the proposed fix.
- S7 "completa el manual en pdf consnservando la temaica de tlania": the manual is also built as a PDF that keeps the Tlania theme (colors, logo and typography taken from the Tlania web theme, cover, table of contents, page numbers, the same numbering of figures). The PDF is produced from the same Markdown by a script in the repository, not by hand.
- S8 Safety and privacy: PSTN=0 (no real calls; trunks are only created and shown, never registered against a real provider); the test works on VM 205 and takes a disk-only snapshot of the VM first (named `pre-ui-test`, without memory state, made with the lab tooling) so it can be rolled back; no lab address, host name, password, token, phone number or personal name may appear in a screenshot or in a repository file: mask them in the image before saving and remove image metadata (PNG text chunks, EXIF); screenshots show the page content only, not the browser address bar.
- S9 Language and format: the manual is in Spanish (neutral), the figures are numbered `Figura N`, boxes are red with white numerals, a fixed viewport (1366x900) so the pictures are comparable.
- S10 Gates that must still pass: `tools/audit-personal-data.sh` (images included), `tools/license-audit/ci/check.py`, `tools/active-tip-gate.sh`, `tests/docs/manual_trace_test.sh`, REUSE annotations for the new images, fonts and CSS (license of every font and of the logo recorded).

## Tasks

- [ ] T1 (S2, S3, S8, S9) Harness in `tools/manual-shots/`: login, fixed viewport, page capture (Playwright or the Chrome DevTools protocol with `/usr/bin/chromium`; Pillow is installed), a spec file per page (title, URL or menu path, elements to mark with selector, label text), annotation (red numbered boxes from element bounding boxes), masking, metadata stripping, output to `docs/manual/img/ui/`. Test with a local fixture page. Route: delegated (one agent, foundation).
- [x] T2 (S7, S9, S10) PDF pipeline `tools/manual-pdf/` and `make`-style script: reads `docs/manual/*.md` and `docs/manual/ui/*.md`, builds `docs/manual/Tlania-manual.pdf` with the Tlania theme (take colors, logo and fonts from the web theme in the framework repository, `framework/html/themes/`; record their licenses). Cover, table of contents, page numbers, figures. Route: delegated (same agent as T1 or a second one in parallel; disjoint files).
- [ ] T3 (S1) Map the whole menu of the front end (login, dashboard, PBX configuration, every module page, system, reports, security, users, email, backup, network, language, themes, help) into `docs/manual/ui/map.md` with the URL or menu path of each page.
- [ ] T4 (S1-S6) Test and document, by area (units run in parallel only when their edit surfaces are disjoint): (a) session, dashboard, menu, language, themes; (b) PBX: extensions, users, devices, trunks, inbound and outbound routes, IVR, ring groups, queues, time conditions, conferences, voicemail, recordings, announcements, feature codes, paging, parking, call forwarding, DISA, misc destinations and applications, CallerID, blacklist; (c) system: network, hardware (DAHDI, TDM410), date and time, users and groups, backup and restore, updates, firewall, fail2ban, portknock, AppArmor, email, certificates; (d) reports and tools: CDR, call recordings, asterisk logs, CLI, file editor, module admin, endpoint configuration, agenda, extra modules.
- [ ] T5 (S5, S6) Repair loop for each failure: reproduce, write the test first when a runnable test exists, fix in the owning repository on `fix/ui-<topic>`, re-test on VM 205 (copy the fixed file to the VM only for the check; the source of truth is the repository), update `FALLAS.md` status (fixed, open, not reproducible).
- [ ] T6 (S4, S3) Write the manual pages `docs/manual/ui/NN-<area>.md`, each with figures and the numbered explanation; update `docs/manual/README.md`, `TRACE.md` and the index.
- [ ] T7 (S7) Build the PDF with all pages and check it (page count, bookmarks, images present, fonts embedded, text extractable, no address or secret in the text layer).
- [ ] T8 (S10) Gates and commit by slices (conventional commits, English artifacts, no AI attribution); images and PDF need REUSE entries.
- [ ] T9 Report: what works, what was repaired (with branches), what is open (`FALLAS.md`), size of the manual, what the user must decide (merge of the fix branches, which repositories to push).

## Risk

Risk: item 6 for the repairs (a regression in a form the tests do not cover) and item 2 for the screenshots (a leaked address or secret cannot be taken back once public). Mitigation: tests first, mask and metadata strip as code with a test, and the privacy audit on the images before any commit.

## Log

- L1 (2026-12-02) User: "has una prueva completa funciones del frond end saca imagenes ve reparando y documentndo aprecech par hacer un manual detallado con imagens marcando con cudros rojos numerados y en el manual la espiccion de las funciones si algo falla documentalo par repara en la proxima iso y compñ".
- L2 (2026-12-02) User, same turn: "completa el manual en pdf consnservando la temaica de tlania".
- L3 (2026-12-02) T2 done by the PDF agent and checked by the parent: `bash tools/manual-pdf/build.sh --check` builds `docs/manual/Tlania-manual.pdf` (WeasyPrint 70 + python-markdown in a cached venv; Tlania theme from tania3 tokens, Inter/Space Grotesk/IBM Plex Mono under OFL-1.1, light logotype on the dark cover, mascot not used because it has no per-asset license). Observed: 55 pages, 781 KB, fonts embedded, 0 private addresses in the text layer, `tests/manual-pdf/manual_pdf_test.sh` 17 passed 0 failed. Commits c489a98, 91780cd, 9015cd6. Open: README of the manual should mention the PDF; the PDF must be rebuilt when docs/manual/ui pages arrive; first build needs network for the venv; `__pycache__` of tools/manual-shots must be ignored before committing that tool.
