# Tlania brand-use policy (DRAFT, not in force)

Status: DRAFT prepared on 2026-11-28 for the project owner to approve or edit. It is not in force, has not been reviewed by counsel and must not be published as a rule until the owner approves it. It is not legal advice. Qualified counsel should review it before publication. No trademark registration is assumed: nothing here says the names or the logo are registered, and the policy does not create trademark rights that do not exist; it states how the project asks others to use its names and artwork.

Risk references: R-011 and R-012 in `LEGAL-RISKS.md`; MED-01, MED-02 and MED-10 in `MEDIA-LICENSE-COMPLIANCE.md`.

Fields in square brackets are decisions for the owner.

## 1. What this policy covers

The names and artwork of the project:

- the name **Tlania** and the name **Tlania PBX**;
- **Tania**, the VTuber mascot of the project (her image, avatars, name and, if the owner so decides, her voice);
- the Tlania **logo**, mark and wordmark (for example the files in `tlania-release/src/branding/`, and the README logo `docs/images/tlania-logo.webp`).

## 2. What the open source licenses grant and what they do not

- The source code is published under the licenses stated in each repository (`LICENSE`, `NOTICE`, file headers). Those licenses (for example the GNU General Public License) grant rights to use, copy, modify and redistribute the code. They do not say that a modified program may be called Tlania.
- The GNU General Public License text itself says it does not grant trademark rights (GPL-3.0, section 7, "Additional Terms", paragraph on declining to grant rights under trademark law for use of some trade names, trademarks, or service marks; and GPL-2.0 does not license marks either). Counsel should confirm the exact wording to cite.
- The licenses of the code do not automatically cover the name, the logo or the Tania mascot. Today the repositories contain two statements about the logo files: `tlania-release/debian/copyright:12-15` declares GPL-3.0-or-later for the SVG marks, while `tlania-framework/NOTICE:17-19` says the artwork is under the license of that repository (MED-10). The mascot and the greca art have no recorded provenance or license (MED-01). [Owner decision: the grant for logo, mascot and art is chosen in `ASSET-PROVENANCE-DECLARATION.md`; section 4 below depends on it.]
- Third-party names are not Tlania's to license: Debian, Asterisk, Issabel, Elastix, FreePBX, PaloSanto and others belong to their holders (`LEGAL.md:100-119`).

## 3. Independence statement

Tlania PBX is an independent open source project based on Issabel 5. It is not affiliated with, sponsored by or endorsed by Issabel Foundation, PaloSanto Solutions, FreePBX, Sangoma, Debian or the other upstream projects.

[Owner decision: whether this sentence replaces or sits next to the current wording in `NOTICE:8-9` of tlania-distro ("Tlania is not Debian and is not endorsed by the Debian project").]

## 4. Permitted uses (no permission needed)

Subject to counsel review and to the license chosen for the artwork:

1. Factual references: writing "Tlania PBX" to say that you use, install, support, review or compare the software, in articles, documentation, issues, talks and videos, so long as the text does not suggest official status.
2. Distributing unmodified packages or the unmodified ISO exactly as the project publishes them, with the original names, notices and licenses kept, and with a statement of where the official release is.
3. Community mentions: forum posts, social media, user groups and meetups that say they are about Tlania PBX.
4. Keeping the notices that the licenses require (copyright holders, attribution, the Issabel/Elastix/FreePBX lineage in `NOTICE`). Removing them is not allowed by the licenses regardless of this policy.
5. Using the logo exactly as published, only to refer to the project, without altering it. [Owner decision: allowed, or only after the artwork license is settled.]

## 5. Uses that need written permission

1. A modified build, fork or derivative distribution that is called Tlania or Tlania PBX, or uses the logo or Tania in a way that could be taken for the project's own release. Unmodified redistribution (section 4.2) is the exception. A modified distribution should be renamed and should remove the logo and the mascot, unless permission is given. [Owner decision.]
2. Commercial products or services (hosting, support, appliances, resale) whose name, packaging or marketing implies that Tlania, its maintainer or the project sponsors, certifies or endorses them.
3. Use of Tania (image, name, character or voice) in advertising, merchandise, other characters or other media, or in new voice or audio generated to sound like her. [Owner decision: voice and likeness are separate from the image; see the voice-origin questions in `ASSET-PROVENANCE-DECLARATION.md`.]
4. Registering or using a domain, account, package name, repository or app-store listing that contains Tlania or Tania in a way that suggests it is the official one.
5. Any use that suggests an affiliation with Debian, Sangoma/Asterisk, Issabel, PaloSanto or FreePBX.

## 6. Conditions that apply to permitted and permitted-by-request uses

- Do not suggest endorsement or affiliation; use the independence statement of section 3 where the context could confuse readers.
- Do not use the marks in a way that is misleading, disparaging or unlawful.
- Modified versions must say clearly that they are modified and must not present themselves as the official release.
- The project may withdraw a permission in writing. [Owner decision: add a period to correct a violation, and a statement of how disputes are handled; counsel to advise on jurisdiction and wording.]

## 7. How to ask for permission

Write to tlaniapbx@gmail.com with: who you are; the product or project name you want to use; how the name, logo or Tania would appear (screenshots or mockups help); the audience and whether it is commercial; the duration. The owner answers in writing; silence is not permission. [Owner decision: response time target, and whether to publish granted permissions.]

## 8. Changes and review

This draft is to be reviewed by counsel before publication. It assumes no registered trademark: if the owner later registers any mark, the policy should be revised and the registration noted. When approved, the text should go to `LEGAL.md` (section "Marcas") and be linked from the README, and the date of approval should be recorded here.

Approval record (owner to complete): approved by [name], date [date], version [number].
