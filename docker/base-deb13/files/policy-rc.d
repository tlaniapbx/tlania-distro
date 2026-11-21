#!/bin/sh
# Tlania test image: policy for invoke-rc.d / deb-systemd-invoke (see
# /usr/share/doc/init-system-helpers/README.policy-rc.d.gz).
# During `docker build` there is no init system: deny every service action
# (101), so a postinst never starts a daemon inside a build layer.
# In a running container systemd is PID 1 (/run/systemd/system exists):
# allow (0), so installing a .deb there behaves as on a real Debian machine.
[ -d /run/systemd/system ] || exit 101
exit 0
