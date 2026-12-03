<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# tlania-alpha4: rebuild the ISO as 0.1.0 alpha.4 from main, test everything in the lab, illustrated PBX manual
Objective: an alpha.4 ISO built from main of the 22 repositories plus the web interface repairs, installed and fully tested on lab VM 205 (TDM410 with a real line), and a detailed illustrated training manual in PDF, PBX first.
Branches: `release/alpha4` in the 22 code repositories (lab clones) and in tlania-distro; manual on tlania-distro `docs/manual-alpha4`. Delivery: the user authorized pushing fixes ("súbelos al repositorio"). Runner: `.github/ci/deb13.sh` per repository, tlania-distro `lab/tests/*.sh`, `tests/**`.

## Specs

- S1 User, 2026-12-02: "revisa los repositorios e actualizaro ahora quiero que con eso regeneres la iso alpha 4 y la prueves en el laboratorio".
- S2 User, 2026-12-03: "cuando acabe la pruevas instalndola en la vm 205 ya tiene tarjeta con linea para pruevas marca al <number given in chat>". The number stays out of every repository file.
- S3 User: "prueva todos los modulos documenta tomando imagenes y poniendo recuadros rojos numerados explicando todo el funcionaiento si hay fallos reparalos y suvelos al repositorio prueva todo a detalle y genera un manual super detallado con imgenes y crea lo en pdf con un buen formato"; "prueva todo lo del sistema en especial el pbx".
- S4 User: "corre todas las pruevas de todo si encuentras errores corrige y suve al repositorio y mientras corres pruevas ve tomando capturas y has un manual super detallado principalmente del pbx de todas sus obciones señala con recuadro rojo las opciones y ponles numero para abajoponer la explicacion relacionada con esos numeros el manual generaen pdf conservando graficos de tlamia y con todas las capturas usa un estilo de capacitacion para usuarios no demaciado tecnico".
- S5 User: "si pasa nien la instalacion reinstala y empiesa el manual desde la instalacion para tambien tener capturas de la instalacion se puede hacer desde el web de proxmox"; "mejora el plan y ejecutalo sin preguntar".
- S6 Constraint found: the apt pool is append-only, so every source package gets a new version (native: last component +1; Debian revision +1; tlania-release `0.1.0~alpha4`).

## Tasks

- [x] T1 (S1, S6) Clone the 22 repositories at official/main, bump versions, build with deb13.sh. Route: inline. — 22/22 green after giving each build a copy of every sibling, `--privileged` (unshare test) and the sounds release assets.
- [x] T2 (S3) Merge the 10 web interface repair branches (6 repositories), rebuild those packages (+1 version). Route: inline. — one conflict (translated CSS comment) resolved; email_admin `e3_modules_test.php` expected the old EL10 notice: updated.
- [x] T3 (S1) Signed local apt tree `rc2-alpha4` and ISO `tlania-0.1.0-alpha.4-amd64.iso` (sha256 d2f4f4e6…3a46, signed sums). Route: inline.
- [x] T4 (S5) Why the first install "failed": the attended driver ran without Spanish OCR data and stalled silently. Fix with test (`lab/tests/qemu_iso_attended_ocr_test.sh`, RED then GREEN); color copy of every screen for the manual. Route: inline.
- [x] T5 (S1, S3, S4) Attended install on VM 205 (install3), then all suites (pages, funca, funcb, battery), card checks; fix failures with tests. Route: inline. — install GREEN (2013 s, web login 552 s, no forbidden question). pages 84/0; func-a 361/2 then, after 739cfa1 (test dates in the C locale: 'dic' is not read by strtotime), 356/0 with 1 intended skip; func-b 459/0; real-server battery 187/0/1, all 11 stages 0. Card: TDM410P detected, 4 FXO modules, span OK; IRQ shared with the USB tablet gave 'unable to service card' errors: gone with `--tablet 0` (and 4 cores).
- [ ] T6 (S2) PSTN call through the FXO line of the TDM410 to the number given by the user. Route: inline. — blocked: all four FXO ports report no line voltage (RED alarm, `/proc/dahdi/1`), so chan_dahdi refuses to dial; needs the line cable on a port of the card.
- [x] T7 (S5) Clean reinstall of VM 205; installer and first boot screens in color. — install4 GREEN, 105 color screens (driver c9ab532); UI language es on the clean system (the GUI suites set en while they run and restore it).
- [x] T8 (S3, S4) Capture every web option (PBX first) with numbered red boxes on the clean system. — form_tour.py: 75 PBX pages, 804 numbered fields with the product's help text, Tlania theme; console_boxes.py for 16 installer and 6 first boot screens; 159/164 reference figures recaptured (5 need test data and keep their alpha.3 picture). Demo extension 101 «Recepción» created on the lab VM to show Aplicar cambios.
- [x] T9 (S4) Training-style manual, PDF with the Tlania theme and every capture. — docs/capacitacion (13 chapters; PBX chapters written by five parallel writers from the capture records, each list checked against its picture), Tlania-capacitacion.pdf 173 pages, 145 figures, fonts embedded, no addresses; tools/manual-pdf cover options with tests (22/22); license gate 0 new violations.
- [x] T10 Push the fixes and the branches; record evidence. — 2026-12-03, fast-forwards only (`~/tlania-lab/push-alpha4.sh`): main of the 22 code repositories (version bumps, the 10 repair branches, the email_admin test) and tlania-distro b61feeb after the full distro suite 83/0/4; GitHub Actions green on every pushed main (Deb13 build and tests ×22; distro and license-compliance). The ISO and the apt tree stay local (not published).

## Risk

Risk: item 5 (release artifacts) and item 6 for the manual tooling; the release is not published (lab only) unless the user asks.

## Log

- L1 (2026-12-02) User: "revisa los repositorios e actualizaro ahora quiero que con eso regeneres la iso alpha 4 y la prueves en el laboratorio".
- L2 (2026-12-03) Plan improved (S5): tests run on install3 first; a second clean install gives the installer screenshots (the driver's console capture is what the Proxmox web console shows) and a clean system for the web captures, so test data never appears in the manual.
- L3 (2026-12-03) Findings for the next ISO (not fixed here): the first boot password dialogs are in English; the installer boot splash shows the Debian 13 artwork, not Tlania's; the four FXO ports of the lab card have no line voltage (cable), so the PSTN call stays pending.
- L4 (2026-12-03) main of tlania-distro moved by 54 documentation commits during the work; merged without conflicts. ShellCheck flagged intended `ok || bad` patterns in the new OCR test and in three manual tests that had never run in GitHub CI; directives added like the other tests.
