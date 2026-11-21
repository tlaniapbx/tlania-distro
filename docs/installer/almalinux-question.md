# Draft: question to AlmaLinux about the installer image (U2)

Status: DRAFT, not sent. The user sends it (plan item U2) to help@almalinux.org, attaching the
screenshots listed at the end. Written in English; a Spanish summary for the user is at the bottom.

---

Subject: Trademark question: a derivative PBX distribution that remasters the AlmaLinux OS 10 boot ISO

Hello,

We are preparing Tlania, a free software telephony (PBX) distribution based on the Issabel
project (Asterisk + a PHP web interface). Tlania is installed on top of unmodified AlmaLinux OS 10
packages. We read the AlmaLinux OS Trademark Usage Policy
(https://almalinux.org/p/the-almalinux-os-trademark-usage-policy) and would like to confirm that our
installer media is acceptable before we publish it.

What we ship:

1. All operating system packages are the unmodified, signed AlmaLinux OS 10 packages
   (`almalinux-release`, `almalinux-logos`, kernel, shim, grub2, anaconda). We do not rebuild them,
   so Secure Boot keeps working. Tlania adds its own packages (`tlania-release`, `tlania`,
   `tlania-branding`) from its own signed repository.
2. The installation ISO is the official AlmaLinux OS 10.3 boot ISO remastered with `mkksiso`
   (lorax): we add a kickstart, an offline repository with the Tlania packages and their
   dependencies (from AlmaLinux BaseOS/AppStream/CRB and EPEL), and change the boot menu titles to
   "Install Tlania 1.0". The installer image (`images/install.img`) itself is not modified.
3. Optionally, an Anaconda updates image (`inst.updates`) that only replaces `/.buildstamp`
   (`Product=Tlania`) and adds an Anaconda profile, so that the installer header reads
   "TLANIA 1.0 INSTALLATION" instead of "ALMALINUX 10.3 INSTALLATION".
4. Our documentation and the installed system state: "Tlania se distribuye con paquetes de
   AlmaLinux OS 10; Tlania no es AlmaLinux OS ni está respaldada por la AlmaLinux OS Foundation."
   ("Tlania is distributed with AlmaLinux OS 10 packages; Tlania is not AlmaLinux OS and is not
   endorsed by the AlmaLinux OS Foundation.")

The installer runs in text mode by default. In graphical mode the stock Anaconda image displays the
AlmaLinux logo in its sidebar (screenshots attached), because that artwork is part of the
unmodified installer image.

Our questions:

a) Is distributing a remastered AlmaLinux OS boot ISO as described (installer image unmodified,
   AlmaLinux artwork visible in the graphical installer, our own name in the boot menu and in the
   installer header) acceptable under the trademark policy?
b) If the AlmaLinux logo must not appear on media that carries another product name, is it
   enough to boot the installer in text mode only, or would you prefer that we replace the
   installer artwork (sidebar/topbar images) through the updates image?
c) Is "Tlania 1.0 (based on AlmaLinux OS 10)" an acceptable description on our download page
   and boot menu?

Thank you for AlmaLinux OS.

Evert, Tlania project (https://github.com/tlaniapbx/tlania-distro)

Attachments (from the T9.2 prototype, see `docs/installer/prototypes.md`):
- stock graphical installer, welcome and hub screens
- graphical installer with `Product=Tlania` (updates image)
- text-mode installer header, stock and with `Product=Tlania`

---

Resumen para el usuario: se pregunta a AlmaLinux si podemos publicar la ISO de arranque
remasterizada (imagen del instalador sin modificar, logo de AlmaLinux visible en modo gráfico,
"Tlania" en el menú y en la cabecera del instalador), si basta con el modo texto o prefieren que
sustituyamos los logos del instalador, y si "Tlania 1.0 (basada en AlmaLinux OS 10)" es una
descripción aceptable.
