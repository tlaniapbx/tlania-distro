# Installer overlay

`updates/` is packed by `iso/build-iso.sh` into the Anaconda updates image (`inst.updates`):

- `.buildstamp`: product name shown by the installer (`Product=Tlania`). `Version` must stay the
  AlmaLinux minor (10.3): the installer's dnf uses it as `$releasever` (T9.2). `@UUID@` and
  `@LORAX@` are filled in at build time.
- `etc/anaconda/profile.d/tlania.conf`: the `tlania` profile (`inst.profile=tlania`).

Installer artwork (sidebar/topbar pixmaps) is added only with `build-iso.sh --brand-artwork DIR`
(off by default, D2, pending AlmaLinux's answer U2). DIR is a tree merged on top of `updates/`,
e.g. `DIR/usr/share/anaconda/pixmaps/{sidebar-logo,sidebar-bg,topbar-bg}.png`.
