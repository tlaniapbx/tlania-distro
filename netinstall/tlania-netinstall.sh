#!/bin/bash
# tlania-netinstall.sh: turns an installed AlmaLinux OS 10 x86_64 system into Tlania 0.1.0 alpha over the
# network (T9.7), with the same result as the ISO (iso/tlania.ks).
#
#   tlania-netinstall.sh [--yes] [--reboot] [--repo URL] [--key-url URL] [--no-repo-gpgcheck]
#
#   --yes               no questions (automation); a system that does not look clean is still
#                       refused unless --yes is given
#   --reboot            reboot at the end, so the first boot (passwords, firewall) starts
#   --repo URL          Tlania package repository (default: the official one); with another URL
#                       the official repository definition of tlania-release is disabled and a
#                       file tlania-netinstall.repo pointing to URL stays
#   --key-url URL       where the release key is downloaded (default: the root of the official
#                       site); it is imported only if its fingerprint is the pinned one
#   --no-repo-gpgcheck  do not require a signed repomd.xml (test mirrors); packages are still
#                       checked against the Tlania key
#
# What it does: checks the system (AlmaLinux 10, x86_64, root; SELinux is reported, never
# changed); imports the Tlania release key only when its fingerprint is the pinned one;
# enables EPEL 10 and CRB; installs tlania-release, the group tlania and AppStream PHP 8.4
# (php8.4-* by name, D9; Remi is never configured), pins PHP 8.4 (dnf excludepkgs); enables the
# services and firewall ports of the ISO install. Safe to run again: every step checks first.
# The web passwords are not set here: the first boot asks for them on the console after the
# reboot (or reads its answers file).
set -euo pipefail
PATH=/usr/sbin:/usr/bin:/sbin:/bin

TLANIA_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
OFFICIAL_REPO=https://tlaniapbx.github.io/tlania-repo/el10/x86_64/
KEY_URL=https://tlaniapbx.github.io/tlania-repo/RPM-GPG-KEY-Tlania
REPO_FILE=/etc/yum.repos.d/tlania-netinstall.repo
LOG=/var/log/tlania-netinstall.log
# BEGIN pinned-packages (copy of iso/lists/pinned-packages.list)
PINNED_PACKAGES=(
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
)
# END pinned-packages
SERVICES=(sshd chronyd httpd php-fpm mariadb asterisk postfix prosody cyrus-imapd fail2ban)

yes=0 reboot=0 repo=$OFFICIAL_REPO repo_gpgcheck=1
while [ $# -gt 0 ]; do
    case $1 in
        --yes) yes=1 ;;
        --reboot) reboot=1 ;;
        --repo) repo=${2:?--repo needs a URL}; shift ;;
        --key-url) KEY_URL=${2:?--key-url needs a URL}; shift ;;
        --no-repo-gpgcheck) repo_gpgcheck=0 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "tlania-netinstall: unknown option $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done

say() { echo "tlania-netinstall: $*" | tee -a "$LOG"; }
die() { say "ERROR: $*"; exit 1; }
confirm() { # QUESTION: yes with --yes, else ask on the terminal
    [ $yes = 1 ] && return 0
    [ -t 0 ] || die "$1 -- run with --yes to continue without a terminal"
    local a; read -r -p "$1 [yes/NO] " a; [ "$a" = yes ]
}

# ------------------------------------------------------------------ preconditions
[ "$(id -u)" = 0 ] || { echo "tlania-netinstall: run as root" >&2; exit 1; }
touch "$LOG"; chmod 600 "$LOG"
say "start $(date -Is), repository $repo"
[ -r /etc/os-release ] || die "no /etc/os-release"
os_id=$(. /etc/os-release; echo "${ID:-}"); os_ver=$(. /etc/os-release; echo "${VERSION_ID:-}")
{ [ "$os_id" = almalinux ] && [ "${os_ver%%.*}" = 10 ]; } || die "AlmaLinux OS 10 required (found ${os_id:-?} ${os_ver:-?})"
[ "$(uname -m)" = x86_64 ] || die "x86_64 required (found $(uname -m))"
say "system: AlmaLinux $os_ver x86_64, SELinux $(getenforce 2>/dev/null || echo unknown) (kept as it is)"
[ "$(getenforce 2>/dev/null)" = Enforcing ] || say "WARNING: SELinux is not enforcing; Tlania is tested enforcing"

already=0; rpm -q tlania >/dev/null 2>&1 && already=1
if [ $already = 0 ]; then
    # a clean system: no web server, database, PBX or third-party PHP repository of its own
    dirty=()
    for p in httpd mariadb-server mysql-server asterisk php-cli php-common nginx; do
        rpm -q "$p" >/dev/null 2>&1 && dirty+=("package $p")
    done
    [ -n "$(ls -A /var/lib/mysql 2>/dev/null)" ] && dirty+=("/var/lib/mysql not empty")
    [ -d /etc/asterisk ] && dirty+=("/etc/asterisk exists")
    ls /etc/yum.repos.d/remi*.repo >/dev/null 2>&1 && dirty+=("Remi repositories configured (Tlania installs AppStream PHP 8.4)")
    if [ ${#dirty[@]} -gt 0 ]; then
        say "WARNING: this system is not clean: ${dirty[*]}"
        say "Tlania replaces the web server, database and PBX configuration."
        confirm "Continue anyway?" || die "stopped by the user"
    else
        confirm "Install Tlania on this system?" || die "stopped by the user"
    fi
else
    say "Tlania is already installed: checking every step again"
fi

# ------------------------------------------------------------------ release key and repository
keyfile=/etc/pki/rpm-gpg/RPM-GPG-KEY-Tlania
if ! rpm -q gpg-pubkey --qf '%{PACKAGER}\n' 2>/dev/null | grep -q 'Tlania' || [ ! -f "$keyfile" ]; then
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    curl -fsSL -o "$tmp/key" "$KEY_URL" || die "cannot download $KEY_URL"
    fpr=$(gpg --batch --with-colons --import-options show-only --import "$tmp/key" 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}')
    [ "$fpr" = "$TLANIA_FPR" ] || die "release key fingerprint is ${fpr:-none}, expected $TLANIA_FPR: not imported"
    install -D -m 0644 "$tmp/key" "$keyfile"
    rpm --import "$keyfile"
    say "release key $TLANIA_FPR imported"
else
    say "release key already present"
fi

if [ "$repo" != "$OFFICIAL_REPO" ] || ! rpm -q tlania-release >/dev/null 2>&1; then
    cat > "$REPO_FILE.new" <<EOF
# Written by tlania-netinstall.sh: Tlania packages from $repo
[tlania-netinstall]
name=Tlania (netinstall source)
baseurl=$repo
enabled=1
gpgcheck=1
repo_gpgcheck=$repo_gpgcheck
gpgkey=file://$keyfile
EOF
    mv "$REPO_FILE.new" "$REPO_FILE"
fi

# ------------------------------------------------------------------ EPEL, CRB, PHP pin
rpm -q epel-release >/dev/null 2>&1 || { say "installing epel-release"; dnf -y install epel-release >> "$LOG" 2>&1; }
if ! dnf repolist --enabled 2>/dev/null | grep -q '^crb\b'; then
    say "enabling CRB"
    dnf config-manager --set-enabled crb >> "$LOG" 2>&1 \
        || sed -i '/^\[crb\]/,/^\[/ s/^enabled=0/enabled=1/' /etc/yum.repos.d/almalinux-crb.repo
fi
if ! grep -q '^excludepkgs=php\*-8\.3\.\*$' /etc/dnf/dnf.conf; then
    say "pinning AppStream PHP 8.4 (excludepkgs=php*-8.3.* in /etc/dnf/dnf.conf)"
    sed -i '/^\[main\]/a excludepkgs=php*-8.3.*' /etc/dnf/dnf.conf
fi

# ------------------------------------------------------------------ packages
if ! rpm -q tlania-release >/dev/null 2>&1; then
    say "installing tlania-release"
    dnf -y install tlania-release >> "$LOG" 2>&1 || die "dnf install tlania-release failed (see $LOG)"
fi
if [ "$repo" = "$OFFICIAL_REPO" ]; then
    rm -f "$REPO_FILE"
elif dnf repolist --enabled 2>/dev/null | grep -q '^tlania '; then
    say "using $repo instead of the official repository: repository 'tlania' disabled"
    dnf config-manager --save --setopt=tlania.enabled=0 >> "$LOG" 2>&1
fi
say "installing the tlania group and PHP 8.4 (this takes a while)"
if ! dnf -y install @tlania "${PINNED_PACKAGES[@]}" >> "$LOG" 2>&1; then
    grep -q "No match for group\|Module or Group 'tlania' is not available" "$LOG" || die "dnf install failed (see $LOG)"
    say "the repository has no group data: installing the tlania meta package"
    dnf -y install tlania "${PINNED_PACKAGES[@]}" >> "$LOG" 2>&1 || die "dnf install failed (see $LOG)"
fi
rpm -q tlania >/dev/null || die "package tlania not installed"
php -v | head -1 | grep -q '^PHP 8\.4\.' || die "PHP is not 8.4: $(php -v | head -1)"

# ------------------------------------------------------------------ services and firewall (as the ISO)
for s in "${SERVICES[@]}"; do
    systemctl -q is-enabled "$s" 2>/dev/null || systemctl -q enable "$s" >> "$LOG" 2>&1 || say "WARNING: cannot enable $s"
done
if systemctl -q is-active firewalld; then
    for s in ssh http https sip sips; do firewall-cmd -q --permanent --add-service="$s"; done
    for p in 4569/udp 10000-20000/udp; do firewall-cmd -q --permanent --add-port="$p"; done
    firewall-cmd -q --reload
    say "firewalld: ssh, http, https, sip, sips, 4569/udp, 10000-20000/udp open until the first boot loads the Tlania firewall"
fi

say "done: $(rpm -q tlania), $(php -v | head -1 | cut -d' ' -f1-2), $(rpm -qa | wc -l) RPMs"
say "next: reboot; the first boot asks for the MariaDB and web admin passwords on the console"
if [ $reboot = 1 ]; then say "rebooting"; systemctl reboot; fi
