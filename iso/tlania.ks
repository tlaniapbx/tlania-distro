# Tlania 0.1.0 alpha (proof of concept, not for production) installer kickstart (T9.5), embedded in the ISO by iso/build-iso.sh (mkksiso --ks).
#
# Partial kickstart: the installer still asks for the disk, network and host name, root password
# (or an administrator user) and offers the time zone, language and keyboard below as defaults.
# The display mode comes from the boot menu (inst.text by default, "Install Tlania 0.1.0 alpha
# (graphical)" as second entry), so there is no "text"/"graphical" command here.
# Everything is installed from the media repository the ISO carries (no network needed):
# AlmaLinux OS 10.3 packages, EPEL 10 packages and the Tlania packages (group tlania).
# EL10 Anaconda: no %anaconda section, no pwpolicy, no VNC.
#
# Unattended installs (lab, automated test iso/test-install.sh): attach a disk or USB stick with
# the file system label TLANIAKS holding tlania-extra.ks; %pre copies it to /tmp/tlania-extra.ks
# and it is included below (it may set the disk, passwords, reboot/poweroff and add its own
# %post sections; /run/tlania-ks keeps the stick mounted for them). Without such a stick the
# include is empty and nothing changes.

lang es_MX.UTF-8 --addsupport=en_US.UTF-8
keyboard --vckeymap=latam --xlayouts='latam','us'
timezone America/Mexico_City --utc
selinux --enforcing
# Filtered from the first boot on; the first boot replaces firewalld with the Tlania firewall
# (T2.6). Ports as the baseline firewall: SSH, web, SIP (UDP/TCP/TLS), IAX2, RTP.
firewall --enabled --ssh --service=http,https,sip,sips --port=4569:udp,10000-20000:udp
services --enabled=sshd,chronyd,httpd,php-fpm,mariadb,asterisk,postfix,prosody,cyrus-imapd,fail2ban
url --url=file:///run/install/repo/tlania

%include /tmp/tlania-extra.ks

%pre --log=/tmp/tlania-pre.log
: > /tmp/tlania-extra.ks
dev=$(blkid -L TLANIAKS 2>/dev/null || true)
if [ -n "$dev" ]; then
    mkdir -p /run/tlania-ks
    if mount -o ro "$dev" /run/tlania-ks && [ -f /run/tlania-ks/tlania-extra.ks ]; then
        cp /run/tlania-ks/tlania-extra.ks /tmp/tlania-extra.ks
        echo "tlania: unattended fragment from $dev"
    fi
fi
%end

%packages
@^minimal-environment
@tlania
# BEGIN pinned-packages (copy of iso/lists/pinned-packages.list)
php8.4
php8.4-cli
php8.4-common
php8.4-fpm
php8.4-gd
php8.4-mbstring
php8.4-mysqlnd
php8.4-pdo
php8.4-process
php8.4-soap
php8.4-xml
php8.4-opcache
php-pear
mariadb11.8-server
mariadb11.8
# END pinned-packages
%end

%post --log=/root/tlania-install.log
# Only the steps docs/baseline/vm-2026-11/install-steps-map.md assigns to the kickstart. No
# secrets here: the passwords are set by the first boot (dialogs or answers file).
set -x
# PHP: keep AppStream PHP 8.4. A by-name install of an extension (dnf install php-bcmath) would
# otherwise pick the 8.3 build and offer to replace the whole 8.4 stack (T9.3). One pattern
# only: a comma list did not exclude.
if ! grep -q '^excludepkgs=php\*-8\.3\.\*$' /etc/dnf/dnf.conf; then
    sed -i '/^\[main\]/a excludepkgs=php*-8.3.*' /etc/dnf/dnf.conf
fi
grep -n '^excludepkgs=' /etc/dnf/dnf.conf
# CRB: development packages some PBX tools need (install-steps-map row 3); repo file edit only,
# works offline.
sed -i '/^\[crb\]/,/^\[/ s/^enabled=0/enabled=1/' /etc/yum.repos.d/almalinux-crb.repo
grep -A6 '^\[crb\]' /etc/yum.repos.d/almalinux-crb.repo | grep '^enabled='
# The media repository is an installer source only ("url" is not written to the system).
ls /etc/yum.repos.d/
php -v | head -1
rpm -qa | wc -l
%end
