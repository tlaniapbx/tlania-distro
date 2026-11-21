#!/bin/bash
# Headless-Chromium crawl of every Issabel GUI menu (see crawl.js).
# Usage: DOCKER="sudo docker" gui_browser_test.sh [container] [base-url] [--strict] [--only id1,id2]
#   container  default issabel-dev-pbx-1 (base https://127.0.0.1:18443);
#              issabel-runtime-pbx-1 defaults to https://127.0.0.1:28543
#   ISSABEL_ADMIN_PW  admin password (default: documented dev password)
#   BROWSER_OUT       output dir (default: docker/tests/browser/out)
#   BROWSER_LABEL     report basename (default: <container>-<timestamp>)
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
D=${DOCKER:-docker}
C=${1:-issabel-dev-pbx-1}; [ $# -gt 0 ] && shift
case ${1:-} in http*) BASE=$1; shift ;; *)
    case $C in issabel-runtime-pbx-1) BASE=https://127.0.0.1:28543 ;; *) BASE=https://127.0.0.1:18443 ;; esac ;;
esac
export ISSABEL_ADMIN_PW=${ISSABEL_ADMIN_PW:-IssabelDev.2026}
OUT=${BROWSER_OUT:-$here/out}
LABEL=${BROWSER_LABEL:-$C-$(date +%Y%m%dT%H%M%S)}
[ -d "$here/node_modules/playwright-core" ] || (cd "$here" && PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci --no-audit --no-fund >/dev/null) || exit 2
mkdir -p "$OUT"
menus=$(mktemp)
trap 'rm -f "$menus"' EXIT
$D exec "$C" sqlite3 -separator $'\t' /var/www/db/menu.db \
    "SELECT id, IdParent, Link, Type FROM menu ORDER BY IdParent, order_no, id" > "$menus" || { echo "FATAL: cannot read menu.db in $C"; exit 2; }
echo "container=$C base=$BASE menus=$(wc -l < "$menus") at $(date -Is)"
node "$here/crawl.js" --base "$BASE" --menus "$menus" --out "$OUT" --label "$LABEL" "$@"
