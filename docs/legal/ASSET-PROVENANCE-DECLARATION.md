# Asset provenance declaration (to be completed by the owner)

Status: TEMPLATE prepared on 2026-11-28. Every field is blank on purpose: the facts below can only be given by the owner (Evert Daniel Romero Garrido). Nothing here was invented or inferred. When completed and signed it is evidence for counsel (`LEGAL-REVIEW-DOSSIER.md`, R-011, R-012, R-013) and the basis for choosing the license of each asset. It is not legal advice, and a completed declaration does not by itself establish that the assets are cleared.

Guidance: answer "unknown" where you do not know; an honest "unknown" is more useful than a guess. Attach or point to evidence (files, receipts, screenshots) where asked. Do not paste credentials, tokens or private account data; give the date and the location where the evidence is stored.

What is known from the repositories (so you do not need to restate it):

- The README logo `docs/images/tlania-logo.webp` (SHA-256 `ae5d289f23d2e44ade63734de1ff6013ea76ee1ea92d1e365821e388b980a651`) and the greca band `docs/images/cenefa-greca-escalonada-01.webp` (SHA-256 `74a7097a48e393cc84b8adacfdbd3aa4c3de0bb71c56256c9b8e82f0d65a6925`, full value in `reports/license-audit/media-inventory.csv`) are identical in 23 repositories (`MEDIA-LICENSE-COMPLIANCE.md`, MED-01).
- Mascot, greca and logo images in the framework themes: `tlania-framework/framework/html/themes/{tania,tania2,tania3}/images/tania/` (for example `tania-avatar.webp`, `tania-hero.webp`, `tania-greca-band.png`, `tania-mark.png`).
- Vector marks and rasters: `tlania-release/src/branding/` (`tlania-mark.svg`, `tlania-wordmark.svg`, `tlania-wordmark-light.svg`, `tlania-spinner.svg`, `render.sh` and the PNG/ICO it generates), declared GPL-3.0-or-later (`tlania-release/debian/copyright:12-15`, `tlania-release/src/branding-README.md:3-4`); the same SVGs are copied into framework themes where `tlania-framework/NOTICE:17-19` says "license of this repository" (MED-10).
- The repositories record no author, tool, date, master file or AI-use statement for the mascot and greca art (`tlania-framework/THIRD_PARTY.md:57-62`).

## Part 1. Visual assets (MED-01, MED-10)

Copy this block once per asset family: (A) Tania mascot images, (B) greca art and dividers, (C) Tlania logo, mark and wordmark, (D) README images, (E) module icons composed by you (the Font Awesome derived icons have their own attribution in `ATTRIBUTION.md`; state only the original parts), (F) other.

Family: [A / B / C / D / E / F]

| Question | Answer (owner) | Guidance |
|---|---|---|
| Files covered (paths or globs) | | List exact paths; the inventory is `reports/license-audit/media-inventory.csv`. |
| Author or authors (names, or "me") | | Natural persons who created the work. If a commissioned artist or a collaborator took part, give name and the agreement (written? date?). |
| Is the author the owner, an employee, a freelancer, a community contributor? | | If not the owner, say whether the rights were assigned or licensed to the project, in writing, and where that document is. |
| Creation date (first version) and later revisions | | Year and month is enough; git commits `ce79b22` and `9df0ecd` only show who committed the files. |
| Tools used (software, plugins, fonts, stock libraries) | | Name and version where known. |
| Was generative AI used at any stage (concept, image generation, upscaling, fill, vectorization, text-to-image reference)? | [yes / no / partly / unknown] | If yes: which tool and version, the account plan, the date, the terms of service version at that date, the prompts, and whether you provided reference images of your own. |
| If AI was used: what do the tool's terms say about ownership and commercial use of the output? | | Quote the clause and give the date you read it, or "not checked". Counsel will advise on what rights exist in AI-assisted output; do not state a legal conclusion here. |
| Source files (master PSD/AI/SVG/Blender/other) and where they are | | Path or storage location. Without masters, say so. |
| Third-party elements inside the work (stock images, textures, fonts, icons, reference photos, other characters) | | For each: name, source, license and proof. Font Awesome Free silhouettes are CC-BY-4.0 and recorded in `ATTRIBUTION.md`; say if any other element exists. |
| Does the work depict or resemble an existing character, person or brand? | | If a real person's face or voice is imitated, say so. |
| Is any part inherited from Issabel, Elastix or FreePBX artwork? | | If yes, the origin must be kept as it is; say which files. |
| Evidence available (links, receipts, chat logs, files) | | List with dates; do not attach secrets. |

License the owner chooses to grant for this family (tick one; counsel and the brand policy may change the effect):

- [ ] GPL-3.0-or-later, like the code. Consequence: anyone may copy, modify and redistribute the art under the GPL; the brand policy (`TRADEMARK-POLICY-DRAFT.md`) is then the only control over use of the name and mascot; the GPL grant cannot be limited to non-commercial or to unmodified use.
- [ ] CC-BY-SA-4.0. Consequence: attribution and share-alike for derivative art; the license is not designed for software; compatibility with the GPL is not assumed.
- [ ] CC-BY-4.0. Consequence: attribution only; derivatives may be relicensed.
- [ ] All rights reserved, with permission on request (see `TRADEMARK-POLICY-DRAFT.md`, section 5). Consequence: the art would have to be removed from, or separately marked in, the GPL packages and from the ISO if no permission grant is written; the repositories say "original work under the license of the repository" today, which would change.
- [ ] Other (describe): ____________________
- [ ] Not decided; counsel to advise.

Statement of authorship (owner to sign if it is true; do not sign something you cannot support): "I declare that the facts above are true to the best of my knowledge. Name: ______ Date: ______ Signature: ______"

Note for the owner: the assets in `tlania-release/src/branding/` and in the framework themes should end up with one license, not two (MED-10); the choice here decides which one.

## Part 2. Spanish voice set `tlania-sounds-es-mx` (MED-03, MED-04, R-013, F04)

What the repositories already say (for reference, not as proof): `tlania-sounds-es-mx/debian/copyright:11-22` (CC-BY-SA-3.0, ElevenLabs model `eleven_v4`, "paid plan whose terms grant commercial use and redistribution", "confirmed by the project owner, 2026-11-23"); `tlania-sounds-es-mx/README.md:71-75,94-95` ("a partir de una voz propia del proyecto"); `tlania-sounds-es-mx/debian/control:23,39` says "recorded with the voice of Tania" while other files say "generated"; the generator is `~/github/APBX/scripts/generar_voces.py`; the release `v1.0.0` is private (`sources/get-orig.sh:20`).

### 2.1 Account and plan

| Question | Answer (owner) | Guidance |
|---|---|---|
| Name of the ElevenLabs account holder (person or company) | | The account that generated the audio. |
| Plan name and tier at generation time | | For example the plan shown on the invoice; "free" plans normally differ in commercial-use terms, so state it exactly. |
| Subscription start date and end date (if ended) | | From the invoice or account page. |
| Dates on which the audio was generated | | Range; the inventories are `~/github/APBX/voces-es/inventario-core-24.csv` and `inventario-extra-24.csv`. |
| Was the plan active on every generation date? | [yes / no / unknown] | A gap matters if terms differ by plan. |
| Evidence stored (invoice, screenshot of plan page, email) and location | | Store a copy in a private place and name it here. |

### 2.2 Terms in force

| Question | Answer (owner) | Guidance |
|---|---|---|
| Version or date of the Terms of Service in force at generation | | Save a dated copy (PDF or web archive). The repositories contain none. |
| Version or date of any separate commercial or content terms or voice-use policy | | |
| Do those terms allow commercial use of the generated audio? Quote the clause | | |
| Do they allow redistribution and sublicensing of the audio to third parties? Quote the clause | | |
| Do they allow licensing the output under CC-BY-SA-3.0, including share-alike and the right of recipients to redistribute and make derivatives? | [yes / no / unclear] | CC-BY-SA lets every recipient copy, adapt and redistribute, even commercially. Say what the terms permit; counsel decides what that means. |
| Is attribution to the service required, restricted or forbidden? | | |
| Do the terms limit using the output to train other models, or require a disclosure that the audio is AI-generated? | | |
| Who is the party that the terms make responsible for the content? | | |

### 2.3 Voice origin and consent

| Question | Answer (owner) | Guidance |
|---|---|---|
| Voice origin | [stock/library voice, designed voice, instant voice clone, professional voice clone, other] | The voice id used by the generator is recorded in `~/github/APBX/scripts/generar_voces.py`; the origin of that id in the ElevenLabs account is what is asked here. |
| If a library voice: name of the voice and the license of the voice library entry | | Library voices can carry their own terms. |
| If a clone: whose voice was cloned? | | Name the person. |
| If a clone: written consent of that person (date, scope: commercial use, redistribution, open-license release, AI voice) and where it is stored | | Without written consent, say "none". |
| If a clone: did the person agree that the output may be licensed under CC-BY-SA-3.0 to the public? | | |
| If a professional clone: verification record of the service (voice captcha, consent recording) | | |
| Is the voice intended to represent the fictional character Tania, and is any real person identifiable from it? | | |
| Voice likeness policy: may others use the voice of Tania in new audio? | | Tie to `TRADEMARK-POLICY-DRAFT.md` section 5, item 3. |

### 2.4 Text sources

| Question | Answer (owner) | Guidance |
|---|---|---|
| Asterisk core and extra English prompt texts used as the basis (version) | | The repository pins `asterisk-core-sounds-en-gsm-1.6.1` in `tlania-asterisk/sources/tlania-asterisk.sha256`; confirm which texts were adapted. These texts and recordings are CC-BY-SA-3.0 (Sangoma). |
| Spanish reference text used for 527 core rows (`texto_es_referencia` column) | | Name the source (for example the official Asterisk Spanish prompts), its license, and whether you may adapt it. If it is the upstream Spanish sounds set, record its credits. |
| Who translated or adapted the remaining texts (you, a contributor, a machine translation tool) | | If a machine tool or AI was used for translation, name it. |
| Were any recordings of the original Asterisk prompts used as audio (not just text)? | [yes / no] | The 21 tones and silences are copied unchanged from the upstream Spanish core sounds (`debian/copyright:23-30`). |
| Credit list of original recordists or translators that CC-BY-SA requires you to keep | | Link to the upstream credits files. |

### 2.5 Delivered audio and hash list

Eight release assets are pinned in `tlania-sounds-es-mx/sources/tlania-sounds-es-mx.sha256` (core and extra, formats gsm, ulaw, alaw, g722). The owner confirms below that the hashes are the audio that was actually generated, and adds hashes of the masters and of any other format that was delivered (for example `sln16` and `wav` tarballs exist in `~/github/APBX/dist/` and are not in the pinned list).

| Asset | SHA-256 recorded in the repository | Confirmed by owner (yes/no, date) | Master (mp3/wav) hash and location |
|---|---|---|---|
| apbx-core-sounds-es-gsm-current.tar.gz | e1e3a9fa3fb2abae0ee40ff4de13f2aa488494efa7c89e05841491e073f4cd3e | | |
| apbx-core-sounds-es-ulaw-current.tar.gz | 3c119761d51f84df704135aac1e09c7421b362648cc89a5d275a34b0372f47a8 | | |
| apbx-core-sounds-es-alaw-current.tar.gz | 5f72f23c6822d4b9ebfcaadf83f16eef4a3f219b1d2e57f1f8ca5674862ef117 | | |
| apbx-core-sounds-es-g722-current.tar.gz | cfa1be802442dec6bfcda44e82193de7f62f3a591b5aaa283467c6c04bb00aca | | |
| apbx-extra-sounds-es-gsm-current.tar.gz | ca6553f7959db26c2f549b3159f7bb0ed99f619016db88bb6ec3b6cf1bf69e31 | | |
| apbx-extra-sounds-es-ulaw-current.tar.gz | 196c4189f62a266a2f8484dc07506bd5966148142ed6c4609c70064aae50b10f | | |
| apbx-extra-sounds-es-alaw-current.tar.gz | f71d395f37c219fa21e229eecb9b6d0feb7cfa80c3efdc41beda25d7a3683166 | | |
| apbx-extra-sounds-es-g722-current.tar.gz | df51c0c1594ad2a5c956845a5c9dacd9df2ac69446f96441272b0443723d9f06 | | |
| Per-file hash list (598 core + 1,344 extra prompts, per format) | not in the repository | | Produce with `sha256sum` over the extracted audio and store the list with the evidence. |

A prior audit compared the local GSM tarballs in `~/github/APBX/dist/` with the pinned core and extra GSM hashes and found them equal (`MEDIA-LICENSE-COMPLIANCE.md` section 5.1); the other six pinned hashes were not compared there.

### 2.6 Owner's license decision for the audio

- [ ] Keep CC-BY-SA-3.0 as declared (requires 2.2 and 2.3 to support it).
- [ ] Another license permitted by the service terms: ____________________
- [ ] Withdraw the set from the ISO until the evidence exists.
- [ ] Not decided; counsel to advise.

Declaration (owner): "The answers in Part 2 are true to the best of my knowledge and the evidence listed exists. Name: ______ Date: ______ Signature: ______"

## Part 3. Where the answers go

After the declaration is complete and counsel has commented, the parent maintainer of the legal documents records the result in `docs/legal/PROVENANCE.md`, adds `REUSE.toml` entries or `.license` sidecars for the assets (never by editing media bytes, `HEADER-STANDARD.md`), corrects `debian/copyright` of the affected repositories and updates `LEGAL-RISKS.md` (R-011, R-012, R-013).
