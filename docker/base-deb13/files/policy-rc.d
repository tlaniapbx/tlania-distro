#!/bin/sh
# Imagen de prueba de Tlania: política para invoke-rc.d / deb-systemd-invoke (véase
# /usr/share/doc/init-system-helpers/README.policy-rc.d.gz).
# Durante `docker build` no hay sistema init: se deniega toda acción sobre servicios
# (101), de modo que un postinst nunca inicie un demonio dentro de una capa de compilación.
# En un contenedor en ejecución systemd es PID 1 (existe /run/systemd/system):
# se permite (0), así que instalar un .deb allí se comporta como en una máquina Debian real.
[ -d /run/systemd/system ] || exit 101
exit 0
