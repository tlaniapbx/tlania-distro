#!/bin/bash
# PROTOTYPE: writes the prototype kickstart for one PHP case.
#   gen-ks.sh php84|meta OUT.ks
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
case $1 in
    php84) php="php8.4 php8.4-cli php8.4-common php8.4-fpm php8.4-gd php8.4-mbstring php8.4-mysqlnd php8.4-pdo php8.4-process php8.4-soap php8.4-xml php8.4-opcache" ;;
    meta) php="" ;;
    *) echo "usage: $0 php84|meta OUT.ks" >&2; exit 2 ;;
esac
php=${php// /$'\n'}
awk -v php="$php" '{ if ($0 == "@PHP@") { if (php != "") print php } else print }' "$here/proto.ks.in" > "$2"
