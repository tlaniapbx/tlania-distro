#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# go-public.sh: hace públicos los repositorios de Tlania (incluye la purga de Actions previa).
#
#   lab/go-public.sh --check         --token-file PATH [OPTIONS]   tabla de solo lectura; exit 1 ante un bloqueo
#   lab/go-public.sh --plan          --token-file PATH [OPTIONS]   las llamadas exactas a la API en orden (solo GET)
#   lab/go-public.sh --purge-actions --token-file PATH --i-understand [--confirm TEXT] [OPTIONS]
#   lab/go-public.sh --apply         --token-file PATH --i-understand [--confirm TEXT] [OPTIONS]
#
# Repositorios: github.com/tlaniapbx/<nombre> para tlania-distro y cada nombre de
# repo/components.list. Orden de cambio: tlania-framework, tlania-email_admin (los hermanos
# que leen otras ejecuciones de CI) -> los demás componentes en el orden de la lista -> tlania-asterisk, tlania-release ->
# tlania-distro -> tlania-repo (el árbol APT, creado aquí cuando falta). Nunca se escribe nada fuera de esa
# lista, tlania-repo y ese propietario.
#
# --check   por repositorio: visibilidad, rama por omisión, rama main, protección de rama en main,
#           secret scanning y push protection, permisos por omisión de los workflows de Actions, deploy
#           keys, nombres de secretos de Actions (solo nombres, nunca valores), ejecuciones de workflows y artefactos.
#           Bloqueos: repositorio ilegible o token sin administración; token que no es de tlaniapbx;
#           rama por omisión distinta de main; sin rama main; un repositorio privado que aún tiene
#           ejecuciones de workflows o artefactos (ejecute primero --purge-actions); TLANIA_REPO_DEPLOY_KEY como
#           secreto de repositorio de tlania-distro (debe ser un secreto de entorno del entorno
#           release únicamente: docs/release/repository.md).
#           Un repositorio privado de una cuenta gratuita no tiene protección de rama ni secret
#           scanning (la API responde HTTP 403 / security_and_analysis null): ambos se muestran como
#           n/a y --apply los establece justo después del cambio de ese repositorio, antes del siguiente.
#           tlania-repo se muestra aparte: "missing -> will be created" (no es un bloqueo), o su
#           visibilidad, rama main, origen de Pages, protección y ambos estados; "PENDING
#           (Pages/protection)" (no es un bloqueo) mientras falte main, Pages o la protección.
#           Bloqueos: no se puede leer (cualquier error HTTP salvo 404), no pertenece a tlaniapbx (propietario/nombre
#           que responde la API), es un fork, token sin administración, una rama distinta de main, Pages desde
#           algo que no sea main / o no compilado desde la rama (build_type legacy), contenido de
#           main fuera del árbol APT que escriben repo/publish.sh y release.yml (.nojekyll
#           debian index.html manifests release-manifest.txt[.asc]
#           tlania-archive-keyring.{asc,pgp,pgp.sha256}).
# --plan    --check, y luego cada escritura que haría --apply, en orden (no se ejecuta nada).
# --purge-actions  compuerta: --i-understand y el texto escrito "delete R runs and A artifacts in N
#           repositories". Lista de nuevo (en fresco) cada ejecución y artefacto, se rehúsa mientras una ejecución no esté
#           completada, descarga los que faltan en el archivo (registros de ejecución, artefactos; un
#           artefacto ya caducado en GitHub se registra como caducado), luego verifica que cada
#           id listado esté en MANIFEST.tsv (mismo repositorio y tipo) y que su archivo exista, no esté
#           vacío y tenga el tamaño y sha256 registrados; "expired" (sin archivo) se acepta solo para
#           un artefacto que el listado fresco reporta caducado. Una descarga vacía es un fallo. Cualquier
#           id no archivado rechaza toda la purga (no se elimina nada). Luego DELETE de artefactos y
#           ejecuciones, y lista de nuevo (ejecuciones nuevas desde el listado: vuelva a ejecutar).
# --apply   compuerta: --i-understand y el texto escrito "make N repositories public" (N cuenta
#           tlania-repo: 24). --check fresco
#           (ante cualquier bloqueo: no se cambia nada), y luego:
#             1. cada repositorio, mientras es privado: permisos por omisión de workflows de Actions en lectura
#                (contents: read), sin aprobación de pull requests por Actions;
#             2. en el orden de cambio, por repositorio: visibilidad pública; secret scanning y
#                push protection habilitados; protección en main (sin force push, sin eliminación,
#                incluidos los administradores); lectura de verificación; cualquier error se detiene antes del siguiente repositorio;
#             2b. tlania-repo, después de tlania-distro: se crea cuando falta (POST user/repos, público,
#                sin commit inicial: el despliegue first_release de release.yml lo necesita vacío) y se lee de
#                nuevo (propietario tlaniapbx, no es un fork, público), o se cambia cuando es privado; secret
#                scanning y push protection habilitados de inmediato; una vez que existe main (el primer
#                despliegue de versión la envió) GitHub Pages desde main / y la protección en main,
#                ambos leídos de nuevo. Antes de ese despliegue ambos esperan: una reejecución de --apply los establece, y
#                la línea final dice "tlania-repo PENDING (Pages/protection)" en lugar de "complete".
#                Su deploy key (la credencial de escritura del despliegue de versión) nunca se elimina;
#             3. cada repositorio: elimina cada deploy key y cada uno de los 8 secretos de Actions hermanos
#                (GP_SIBLING_SECRETS; nunca TLANIA_REPO_DEPLOY_KEY ni otro secreto; el CI entonces
#                clona los hermanos por HTTPS, su alternativa cuando la llave está vacía); lectura de verificación;
#             4. cada repositorio: `git -c credential.helper= clone --depth 1` anónimo (sin
#                credencial, sin configuración global ni de sistema de git) y HTTP 200 sin autenticación
#                (incluido tlania-repo; un clon vacío está bien).
#           Cada escritura se lee de nuevo (permisos de workflows, visibilidad, ambos estados, el
#           cuerpo de la protección, listas vacías de llaves y secretos); ante cualquier detención imprime
#           "already public: ...". Una reejecución continúa: el estado se lee de la API (un repositorio público, un
#           ajuste habilitado, una llave eliminada cuentan como hechos).
#
# Opciones:
#   --token-file PATH   token de tlaniapbx, modo 0600; se lee solo en GH_TOKEN de cada comando gh individual
#                       (nunca en argv, nunca se imprime; el inicio de sesión almacenado de gh nunca se usa).
#                       Token clásico: scope repo. Granular: propietario tlaniapbx, "All repositories"
#                       (crear tlania-repo lo necesita), Administration, Secrets, Actions y Pages
#                       lectura y escritura, Contents y Metadata lectura (docs/release/go-public.md)
#   --components FILE   lista de repositorios (por omisión repo/components.list de este tlania-distro); debe
#                       contener exactamente los 24 repositorios de código que este script conoce (incorporados)
#   --archive DIR       archivo de Actions (por omisión $HOME/tlania-actions-archive): MANIFEST.tsv
#                       "repo kind id name created_at size sha256", SHA256SUMS, <repo>/logs,
#                       <repo>/artifacts
#   --confirm TEXT      la confirmación escrita (de lo contrario una línea de stdin; una variable
#                       GP_CONFIRM heredada nunca la responde)
# Salida: 0 correcto; 1 bloqueo o paso fallido; 2 uso incorrecto o compuerta rechazada.
# Entorno: GOPUBLIC_NET_TIMEOUT (segundos por llamada de red, por omisión 120),
#   GOPUBLIC_CLONE_BASE / GOPUBLIC_WEB_BASE (por omisión https://github.com; solo pruebas).
set -euo pipefail

GP_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
GP_OWNER=tlaniapbx
GP_COMPONENTS=$GP_DIR/repo/components.list
GP_ARCHIVE=${HOME:-/nonexistent}/tlania-actions-archive
GP_TIMEOUT=${GOPUBLIC_NET_TIMEOUT:-120}
GP_CLONE_BASE=${GOPUBLIC_CLONE_BASE:-https://github.com}
GP_WEB_BASE=${GOPUBLIC_WEB_BASE:-https://github.com}
GP_TOKEN_FILE=''
# los únicos repositorios que este script puede leer o escribir: tlania-distro y los 24 repositorios de código
# de repo/components.list (2026-12-05, con tlania-acme y tlania-theme); el archivo --components debe listar exactamente esos 24
GP_KNOWN="tlania-distro tlania-framework tlania-firstboot tlania-config_helpers tlaniaPBX tlania-pbx
tlania-system tlania-security tlania-email_admin tlania-reports tlania-agenda tlania-endpointconfig2
tlania-my_extension tlania-extras tlania-storage tlania-geoip tlania-packetbl tlania-portknock
tlania-prosody-auth tlania-control-panel tlania-acme tlania-theme tlania-asterisk tlania-sounds-es-mx tlania-release"
# los secretos de Actions que elimina el paso 3: exactamente las 8 deploy keys hermanas de solo lectura del CI de componentes
# (deb13.yml; docs/release/u7-go-public.md O8). Never TLANIA_REPO_DEPLOY_KEY (release.yml's deploy
# escribe tlania-repo con ella) ni ningún otro secreto.
GP_SIBLING_SECRETS='TLANIA_FRAMEWORK_DEPLOY_KEY TLANIA_EMAIL_ADMIN_DEPLOY_KEY TLANIA_CONFIG_HELPERS_DEPLOY_KEY
TLANIA_SYSTEM_DEPLOY_KEY TLANIA_TLANIAPBX_DEPLOY_KEY TLANIA_PBX_DEPLOY_KEY TLANIA_REPORTS_DEPLOY_KEY
TLANIA_AGENDA_DEPLOY_KEY'
# el repositorio APT (GitHub Pages, docs/release/repository.md): su propio paso tras tlania-distro
GP_SITE=tlania-repo
# la raíz del árbol que escribe repo/publish.sh y a la que envía el despliegue de release.yml en su rama main
GP_SITE_ROOT='.nojekyll debian index.html manifests release-manifest.txt release-manifest.txt.asc
tlania-archive-keyring.asc tlania-archive-keyring.pgp tlania-archive-keyring.pgp.sha256'
# la confirmación solo se responde con --confirm o stdin, nunca con una variable heredada
unset GP_CONFIRM
# solo el GH_TOKEN por comando de abajo autentica gh; ningún token ambiental, ningún inicio de sesión almacenado
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
export GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1 GIT_TERMINAL_PROMPT=0 NO_COLOR=1
GP_TMP=$(mktemp -d)
trap 'rm -rf "$GP_TMP"' EXIT
export GH_CONFIG_DIR=$GP_TMP/gh
mkdir -p "$GH_CONFIG_DIR"

gp_usage() { sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; }
gp_die2() { printf 'go-public: %s\n' "$*" >&2; exit 2; }
gp_err() { printf 'go-public: %s\n' "$*" >&2; }
gp_say() { printf '%s\n' "$*"; }

# gp_api ARGS...: gh api con el token solo en su entorno
gp_api() { GH_TOKEN="$(cat "$GP_TOKEN_FILE")" timeout "$GP_TIMEOUT" gh api "$@"; }

# gp_get EP: GET; imprime el cuerpo; ante un fallo no imprime nada y registra el código HTTP (p. ej. 404) para gp_http
# (el código va a un archivo: gp_get suele ejecutarse en una sustitución de comandos; gp_http lo lee)
gp_get() {
    local out c
    : > "$GP_TMP/http$GP_SLOT"
    if out=$(gp_api "$1" 2> "$GP_TMP/err$GP_SLOT"); then printf '%s' "$out"; return 0; fi
    c=$(grep -oE 'HTTP [0-9]+' "$GP_TMP/err$GP_SLOT" | head -1 | cut -d' ' -f2 || true)
    printf '%s' "${c:-error}" > "$GP_TMP/http$GP_SLOT"
    return 1
}
gp_http() { cat "$GP_TMP/http$GP_SLOT"; }
GP_SLOT=

# gp_list EP KEY: cada página de un endpoint de lista como un solo arreglo JSON de elementos KEY
gp_list() { gp_api --paginate --slurp "$1" 2> "$GP_TMP/err" | jq -c "[.[].$2[]]"; }

# el orden de cambio; falla salvo que la lista contenga exactamente los 24 repositorios de código conocidos
gp_repos() {
    local all r known
    all=$(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$GP_COMPONENTS")
    known=$(tr -s ' \n' '\n' <<< "$GP_KNOWN" | grep -vx tlania-distro)
    if [ "$(sort <<< "$all")" != "$(sort <<< "$known")" ]; then
        gp_err "$GP_COMPONENTS must list exactly the 24 Tlania code repositories, once each (no tlania-distro, tlania-repo, Biografia or any other name)"
        return 1
    fi
    printf '%s\n' tlania-framework tlania-email_admin
    grep -vxE 'tlania-(framework|email_admin|asterisk|release|distro)' <<< "$all" || true
    printf '%s\n' tlania-asterisk tlania-release tlania-distro
}

# gp_write METHOD EP [ARGS...]: la única ruta de escritura; rechaza cualquier endpoint fuera de la lista
gp_write() {
    local m=$1 ep=$2 r; shift 2
    [[ $ep != *..* ]] || { gp_err "refusing $m $ep (..)"; return 1; }
    if [ "$ep" = user/repos ]; then
        # la única creación: tlania-repo, público, vacío
        [ "$m $*" = "POST -f name=$GP_SITE -F private=false -F auto_init=false" ] || { gp_err "refusing $m $ep $* (only the public creation of $GP_SITE)"; return 1; }
    elif [[ $ep =~ ^repos/$GP_OWNER/$GP_SITE(/.*)?$ ]]; then
        case "$m ${BASH_REMATCH[1]}" in
            "PATCH ")
                # solo el cambio a público y el cuerpo de security.json; nunca privado, archivado, un
                # renombrado, otra rama por omisión ni ningún otro cuerpo
                [ "$*" = "-f visibility=public" ] || [ "$*" = "--input $GP_TMP/security.json" ] ||
                    { gp_err "refusing $m $ep $* ($GP_SITE: only -f visibility=public or --input security.json)"; return 1; } ;;
            "POST /pages" | "PUT /branches/main/protection") ;;
            *) gp_err "refusing $m $ep ($GP_SITE: visibility, security, Pages and main protection only)"; return 1 ;;
        esac
    else
        [[ $ep =~ ^repos/$GP_OWNER/([A-Za-z0-9._-]+)(/|$) ]] || { gp_err "refusing $m $ep (owner)"; return 1; }
        r=${BASH_REMATCH[1]}
        grep -qxF -- "$r" <<< "$GP_ORDER" || { gp_err "refusing $m $ep (not in the list)"; return 1; }
        grep -qxF -- "$r" <<< "$(tr -s ' \n' '\n' <<< "$GP_KNOWN")" || { gp_err "refusing $m $ep (not a Tlania repository)"; return 1; }
    fi
    gp_say "+ gh api -X $m $ep${*:+ $*}"
    # GitHub bloquea un repositorio unos segundos tras cambiar su visibilidad: las llamadas de seguridad y protección
    # que siguen responden HTTP 403 "Repository has been locked". Es transitorio, así que se reintenta
    # (GP_LOCK_TRIES veces, con GP_LOCK_WAIT segundos de separación); cualquier otro error se detiene de inmediato.
    local try=1 max=${GP_LOCK_TRIES:-12}
    while :; do
        gp_api -X "$m" "$ep" "$@" > /dev/null 2> "$GP_TMP/err" && return 0
        if grep -qi 'has been locked' "$GP_TMP/err" && [ "$try" -lt "$max" ]; then
            gp_say "  repository locked by GitHub after the visibility change; retry $try of $((max - 1)) in ${GP_LOCK_WAIT:-15}s"
            sleep "${GP_LOCK_WAIT:-15}"
            try=$((try + 1))
            continue
        fi
        gp_err "$m $ep failed: $(head -c 300 "$GP_TMP/err")"
        return 1
    done
}

# gp_prot_ok < cuerpo de GET protection: "on" cuando los force push y las eliminaciones están desactivados y los administradores
# están incluidos, de lo contrario "weak"
gp_prot_ok() {
    jq -r 'if (.allow_force_pushes.enabled == false and .allow_deletions.enabled == false
        and .enforce_admins.enabled == true) then "on" else "weak" end'
}
# gp_wf_ok < cuerpo de GET workflow permissions: "read" solo sin aprobación de PR por Actions
gp_wf_ok() {
    jq -r 'if (.default_workflow_permissions == "read" and .can_approve_pull_request_reviews == false)
        then "read" else (.default_workflow_permissions + (if .can_approve_pull_request_reviews then "+approve" else "" end)) end'
}

declare -A VIS DEF MAINB PROT SS PP WFP KEYS SECS RUNS ARTS BLOCK
# gp_scan REPO: llena los arreglos de REPO (solo GET)
gp_scan() {
    local r=$1 ep=repos/$GP_OWNER/$1 j b='' adm
    VIS[$r]='?' DEF[$r]='?' MAINB[$r]='?' PROT[$r]='?' SS[$r]='?' PP[$r]='?' WFP[$r]='?'
    KEYS[$r]='' SECS[$r]='' RUNS[$r]='?' ARTS[$r]='?'
    if ! j=$(gp_get "$ep"); then BLOCK[$r]="cannot read the repository (HTTP $(gp_http))"; return 0; fi
    IFS=$'\t' read -r "VIS[$r]" "DEF[$r]" "SS[$r]" "PP[$r]" adm < <(jq -r '[.visibility, .default_branch,
        (.security_and_analysis.secret_scanning.status // "n/a"),
        (.security_and_analysis.secret_scanning_push_protection.status // "n/a"),
        (.permissions.admin // false | tostring)] | @tsv' <<< "$j")
    [ "$adm" = true ] || b+="token has no admin; "
    [ "${DEF[$r]}" = main ] || b+="default branch ${DEF[$r]}, not main; "
    if gp_get "$ep/branches/main" > /dev/null; then MAINB[$r]=yes; else MAINB[$r]=no; b+="no main branch; "; fi
    if j=$(gp_get "$ep/branches/main/protection"); then PROT[$r]=$(gp_prot_ok <<< "$j")
    elif [ "$(gp_http)" = 404 ]; then PROT[$r]=off
    elif [ "$(gp_http)" = 403 ] && [ "${VIS[$r]}" = private ]; then PROT[$r]=n/a
    else b+="cannot read branch protection (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/permissions/workflow"); then WFP[$r]=$(gp_wf_ok <<< "$j")
    else b+="cannot read workflow permissions (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/keys?per_page=100"); then KEYS[$r]=$(jq -r '.[] | "\(.id)\t\(.title)"' <<< "$j")
    else b+="cannot read deploy keys (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/secrets?per_page=100"); then SECS[$r]=$(jq -r '.secrets[].name' <<< "$j")
    else b+="cannot read secret names (HTTP $(gp_http)); "; fi
    if [ "$r" = tlania-distro ] && grep -qx TLANIA_REPO_DEPLOY_KEY <<< "${SECS[$r]}"; then
        b+="TLANIA_REPO_DEPLOY_KEY is a repository secret; it must be an environment secret of environment release only (docs/release/repository.md): create it there, delete the repository secret by hand, re-run; "
    fi
    if j=$(gp_get "$ep/actions/runs?per_page=1"); then RUNS[$r]=$(jq -r .total_count <<< "$j")
    else b+="cannot read runs (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/artifacts?per_page=1"); then ARTS[$r]=$(jq -r .total_count <<< "$j")
    else b+="cannot read artifacts (HTTP $(gp_http)); "; fi
    if [ "${VIS[$r]}" = private ] && { [ "${RUNS[$r]}" != 0 ] || [ "${ARTS[$r]}" != 0 ]; }; then
        b+="Actions not purged (${RUNS[$r]} runs, ${ARTS[$r]} artifacts; run --purge-actions); "
    fi
    BLOCK[$r]=${b%; }
}

# gp_scan_all: gp_scan de cada repositorio, GP_JOBS a la vez (cada uno en un subshell con sus propios
# archivos de error), resultados cargados de nuevo en los arreglos
GP_JOBS=${GOPUBLIC_JOBS:-6}
gp_scan_all() {
    local r i=0 a D=$GP_TMP/scan
    mkdir -p "$D"
    for r in $GP_ORDER; do
        (
            GP_SLOT=.$r; gp_scan "$r"
            for a in VIS DEF MAINB PROT SS PP WFP KEYS SECS RUNS ARTS BLOCK; do
                local -n arr=$a
                printf '%s[%q]=%q\n' "$a" "$r" "${arr[$r]}"
            done > "$D/$r.tmp" && mv "$D/$r.tmp" "$D/$r"
        ) &
        i=$((i + 1)); [ $((i % GP_JOBS)) != 0 ] || wait
    done
    wait
    for r in $GP_ORDER; do
        [ -r "$D/$r" ] || { BLOCK[$r]="scan failed"; continue; }
        # shellcheck disable=SC1090  # written just above by the scan subshell (printf %q)
        . "$D/$r"
    done
}

# gp_scan_site: tlania-repo (solo GET): S_STATE missing|present y sus ajustes; S_BLOCK
gp_scan_site() {
    local ep=repos/$GP_OWNER/$GP_SITE j b='' adm owner name fork def x
    S_STATE=missing S_VIS=- S_MAIN=- S_PAGES=- S_PROT=- S_SS=- S_PP=- S_BLOCK=''
    if ! j=$(gp_get "$ep"); then
        [ "$(gp_http)" = 404 ] || { S_STATE=unreadable; S_BLOCK="cannot read $GP_SITE (HTTP $(gp_http))"; }
        return 0
    fi
    S_STATE=present
    IFS=$'\t' read -r owner name fork S_VIS def S_SS S_PP adm < <(jq -r '[(.owner.login // "?"), (.name // "?"),
        (.fork // false | tostring), .visibility, .default_branch,
        (.security_and_analysis.secret_scanning.status // "n/a"),
        (.security_and_analysis.secret_scanning_push_protection.status // "n/a"),
        (.permissions.admin // false | tostring)] | @tsv' <<< "$j")
    [ "$owner/$name" = "$GP_OWNER/$GP_SITE" ] || b+="not owned by $GP_OWNER (the API answers $owner/$name); "
    [ "$fork" = false ] || b+="a fork; "
    [ "$adm" = true ] || b+="token has no admin; "
    if j=$(gp_get "$ep/branches?per_page=100"); then
        x=$(jq -r '.[].name' <<< "$j" | grep -vx main | tr '\n' ' ' || true)
        [ -z "$x" ] || b+="unexpected branches: ${x% }; "
        if jq -e 'any(.[]; .name == "main")' > /dev/null <<< "$j"; then S_MAIN=yes; else S_MAIN=no; fi
    else b+="cannot read branches (HTTP $(gp_http)); "; fi
    if [ "$S_MAIN" = yes ]; then
        [ "$def" = main ] || b+="default branch $def, not main; "
        if j=$(gp_get "$ep/contents?ref=main"); then
            x=$(jq -r '.[].name' <<< "$j" | grep -vxF -f <(tr -s ' \n' '\n' <<< "$GP_SITE_ROOT") | tr '\n' ' ' || true)
            [ -z "$x" ] || b+="unexpected content: ${x% }; "
            jq -e '([.[].name] | index("debian")) and ([.[].name] | index("release-manifest.txt"))' > /dev/null <<< "$j" ||
                b+="unexpected content: no APT tree (debian/, release-manifest.txt); "
        else b+="cannot read the content of main (HTTP $(gp_http)); "; fi
        if j=$(gp_get "$ep/branches/main/protection"); then S_PROT=$(gp_prot_ok <<< "$j")
        elif [ "$(gp_http)" = 404 ]; then S_PROT=off
        elif [ "$(gp_http)" = 403 ] && [ "$S_VIS" = private ]; then S_PROT=n/a
        else b+="cannot read branch protection (HTTP $(gp_http)); "; fi
    fi
    if j=$(gp_get "$ep/pages"); then
        S_PAGES=$(jq -r '"\(.source.branch) \(.source.path)"' <<< "$j")
        [ "$S_PAGES" = "main /" ] || b+="Pages source $S_PAGES, expected main /; "
        x=$(jq -r '.build_type // "none"' <<< "$j")
        [ "$x" = legacy ] || { b+="Pages build_type $x, expected legacy (built from the branch); "; S_PAGES="$S_PAGES ($x)"; }
    elif [ "$(gp_http)" = 404 ]; then S_PAGES=off
    else b+="cannot read Pages (HTTP $(gp_http)); "; fi
    S_BLOCK=${b%; }
}

# gp_site_pending: verdadero mientras tlania-repo carezca de main, Pages desde main / o la protección en main
# (antes del primer despliegue de versión; una reejecución de --apply tras él establece Pages y la protección)
gp_site_pending() { [ "$S_MAIN" != yes ] || [ "$S_PAGES" != "main /" ] || [ "$S_PROT" != on ]; }
GP_PENDING='PENDING (Pages/protection)'

gp_count() { [ -n "$1" ] && grep -c . <<< "$1" || echo 0; }
# gp_dksecs REPO: los nombres de secretos hermanos que tiene REPO (orden de GP_SIBLING_SECRETS); gp_sibsecs lee nombres de stdin
gp_sibsecs() { grep -xF -f <(tr -s ' \n' '\n' <<< "$GP_SIBLING_SECRETS") || true; }
gp_dksecs() { local n; for n in $GP_SIBLING_SECRETS; do grep -qxF -- "$n" <<< "${SECS[$1]}" && printf '%s\n' "$n"; done; return 0; }

# gp_check: quién es el token, luego cada repositorio; imprime la tabla; devuelve 1 ante un bloqueo
gp_check() {
    local r rc=0 login
    login=$(gp_get user | jq -r .login) || { gp_err "cannot read the token's user (HTTP $(gp_http))"; return 1; }
    [ "$login" = "$GP_OWNER" ] || { gp_err "the token belongs to '$login', not $GP_OWNER"; return 1; }
    gp_say "owner: $GP_OWNER (token user checked); source: GitHub API, fresh"
    printf '%-3s %-23s %-8s %-8s %-4s %-5s %-8s %-8s %-13s %-4s %-7s %-5s %-5s %s\n' '#' REPO VIS DEFAULT MAIN PROT SECSCAN PUSHPROT WFPERM KEYS SECRETS RUNS ARTS BLOCKERS
    local i=0
    gp_scan_all
    for r in $GP_ORDER; do
        i=$((i + 1))
        [ -z "${BLOCK[$r]}" ] || rc=1
        printf '%-3s %-23s %-8s %-8s %-4s %-5s %-8s %-8s %-13s %-4s %-7s %-5s %-5s %s\n' "$i" "$r" "${VIS[$r]}" \
            "${DEF[$r]}" "${MAINB[$r]}" "${PROT[$r]}" "${SS[$r]}" "${PP[$r]}" "${WFP[$r]}" \
            "$(gp_count "${KEYS[$r]}")" "$(gp_count "${SECS[$r]}")" "${RUNS[$r]}" "${ARTS[$r]}" \
            "${BLOCK[$r]:+BLOCKER: ${BLOCK[$r]}}"
    done
    gp_say "Actions secret names (names only):"
    for r in $GP_ORDER; do gp_say "  $r: $(tr '\n' ' ' <<< "${SECS[$r]}" | sed 's/ $//')"; done
    gp_scan_site
    [ -z "$S_BLOCK" ] || rc=1
    gp_say "APT repository (after tlania-distro; GitHub Pages from main /, the branch release.yml deploys to):"
    local pend=''
    [ -n "$S_BLOCK" ] || ! gp_site_pending || pend="  $GP_PENDING: re-run --apply after the first release deploy"
    case $S_STATE in
        unreadable) gp_say "  $GP_SITE: BLOCKER: $S_BLOCK" ;;
        missing) gp_say "  $GP_SITE: missing → will be created (public, empty until the first release deploy)$pend" ;;
        *) gp_say "  $GP_SITE: $S_VIS, main $S_MAIN, Pages $S_PAGES, protection $S_PROT, secret scanning $S_SS, push protection $S_PP${S_BLOCK:+  BLOCKER: $S_BLOCK}$pend" ;;
    esac
    if [ "$rc" = 0 ]; then gp_say "check: $i repositories and $GP_SITE, no blocker${pend:+; $GP_SITE $GP_PENDING}"; else gp_say "check: BLOCKED"; fi
    return "$rc"
}

GP_WF_JSON='{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}'
GP_SA_JSON='{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'
GP_PAGES_JSON='{"build_type":"legacy","source":{"branch":"main","path":"/"}}'
GP_PROT_JSON='{"required_status_checks":null,"enforce_admins":true,"required_pull_request_reviews":null,"restrictions":null,"allow_force_pushes":false,"allow_deletions":false}'

gp_plan() {
    local r ep id t n
    gp_say "# request bodies (--input files written by --apply):"
    gp_say "#   workflow.json   $GP_WF_JSON"
    gp_say "#   security.json   $GP_SA_JSON"
    gp_say "#   protection.json $GP_PROT_JSON"
    gp_say "#   pages.json      $GP_PAGES_JSON"
    gp_say "# 0. lab/go-public.sh --purge-actions (separate gate), then --apply re-runs --check (fresh)"
    gp_say "# 1. while private, every repository (Actions default permissions = contents: read)"
    for r in $GP_ORDER; do
        if [ "${WFP[$r]}" = read ]; then gp_say "#   $r: workflow permissions already read"
        else gp_say "gh api -X PUT repos/$GP_OWNER/$r/actions/permissions/workflow --input workflow.json"; fi
    done
    gp_say "# 2. switch, in this order; each repository read back before the next one"
    n=0
    for r in $GP_ORDER; do
        n=$((n + 1)); ep=repos/$GP_OWNER/$r
        gp_say "#   $n. $r"
        if [ "${VIS[$r]}" = public ]; then gp_say "#      already public"
        else gp_say "gh api -X PATCH $ep -f visibility=public"; fi
        if [ "${SS[$r]}" = enabled ] && [ "${PP[$r]}" = enabled ]; then gp_say "#      secret scanning and push protection already enabled"
        else gp_say "gh api -X PATCH $ep --input security.json"; fi
        if [ "${PROT[$r]}" = on ]; then gp_say "#      main already protected"
        else gp_say "gh api -X PUT $ep/branches/main/protection --input protection.json"; fi
        gp_say "gh api $ep   # visibility public, both statuses enabled"
        gp_say "gh api $ep/branches/main/protection"
    done
    ep=repos/$GP_OWNER/$GP_SITE
    gp_say "# 2b. $GP_SITE, after tlania-distro (APT tree; GitHub Pages from main /, the branch release.yml deploys to)"
    if [ "$S_STATE" = unreadable ]; then
        gp_say "#      $GP_SITE: BLOCKER: $S_BLOCK (--apply would refuse; nothing is planned for it)"
    elif [ "$S_STATE" = missing ]; then
        gp_say "#      $GP_SITE: missing → will be created (public, no initial commit: the first release deploy, first_release: true, needs it empty)"
        gp_say "gh api -X POST user/repos -f name=$GP_SITE -F private=false -F auto_init=false"
        gp_say "gh api $ep   # owner $GP_OWNER, name $GP_SITE, not a fork, public"
    elif [ "$S_VIS" = public ]; then gp_say "#      already public"
    else gp_say "gh api -X PATCH $ep -f visibility=public"; fi
    if [ "$S_SS" = enabled ] && [ "$S_PP" = enabled ]; then gp_say "#      secret scanning and push protection already enabled"
    else gp_say "gh api -X PATCH $ep --input security.json"; fi
    gp_say "gh api $ep   # visibility public, both statuses enabled"
    [ "$S_MAIN" = yes ] || gp_say "#      main absent until the first release deploy: the calls below run on the re-run of --apply after it"
    if [ "$S_STATE" = unreadable ]; then :
    elif [ "$S_PAGES" = "main /" ]; then gp_say "#      Pages already from main / (branch build, legacy)"
    else gp_say "gh api -X POST $ep/pages --input pages.json"; fi
    if [ "$S_STATE" = unreadable ]; then :
    elif [ "$S_PROT" = on ]; then gp_say "#      main already protected"
    else gp_say "gh api -X PUT $ep/branches/main/protection --input protection.json"; fi
    gp_say "gh api $ep/pages   # build_type legacy, source main /"
    gp_say "gh api $ep/branches/main/protection"
    gp_say "#      its deploy key stays (the release deploy writes with it): not part of step 3"
    gp_say "# 3. after every repository is public: deploy keys and the 8 sibling secrets ($(tr '\n' ' ' <<< "$GP_SIBLING_SECRETS" | sed 's/ $//'); never TLANIA_REPO_DEPLOY_KEY)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id t; do
            [ -z "$id" ] || gp_say "gh api -X DELETE $ep/keys/$id   # $t"
        done <<< "${KEYS[$r]}"
        for t in $(gp_dksecs "$r"); do gp_say "gh api -X DELETE $ep/actions/secrets/$t"; done
    done
    gp_say "#    then every repository: gh api .../keys = [] and none of the 8 sibling secrets"
    gp_say "# 4. anonymous checks (no credential, no global/system git config, no token in the environment)"
    for r in $GP_ORDER $GP_SITE; do
        gp_say "git -c credential.helper= clone -q --depth 1 $GP_CLONE_BASE/$GP_OWNER/$r <tmp>/$r"
        gp_say "curl -q -s -o /dev/null -w '%{http_code}' $GP_WEB_BASE/$GP_OWNER/$r   # 200"
    done
    [ -z "$(for r in $GP_ORDER; do printf '%s' "${BLOCK[$r]}"; done)" ] ||
        gp_say "# NOTE: --check reports blockers; --apply would refuse"
}

# gp_confirm TEXT: la confirmación escrita (--confirm o una línea de stdin) debe ser igual a TEXT
gp_confirm() {
    local got=${GP_CONFIRM-}
    if [ -z "${GP_CONFIRM+x}" ]; then
        printf 'Type exactly: %s\n> ' "$1" >&2
        IFS= read -r got || got=''
    fi
    [ "$got" = "$1" ] || gp_die2 "confirmation text does not match; nothing changed"
}

# --- purga ------------------------------------------------------------------------------------
gp_safe() { tr -c 'A-Za-z0-9._-' '_' <<< "$1"; }   # la correspondencia de nombres de archivo del archivo (agrega un _)

# gp_fetch EP DEST: descarga al archivo; devuelve 1 (y no deja nada) ante un fallo
gp_fetch() {
    if gp_api "$1" > "$2.part" 2> "$GP_TMP/err" && [ -s "$2.part" ]; then mv "$2.part" "$2"; return 0; fi
    rm -f "$2.part"; return 1   # un error, o un cuerpo vacío (nunca se archiva como registro ni artefacto)
}

# gp_record REPO KIND ID NAME CREATED FILE|-: agrega a MANIFEST.tsv (y a SHA256SUMS)
gp_record() {
    local r=$1 k=$2 id=$3 name=$4 created=$5 f=$6 sz=0 h=expired
    if [ "$f" != - ]; then
        sz=$(stat -c %s "$f"); h=$(timeout "$GP_TIMEOUT" sha256sum "$f" | cut -d' ' -f1)
        printf '%s  %s\n' "$h" "${f#"$GP_ARCHIVE"/}" >> "$GP_ARCHIVE/SHA256SUMS"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$r" "$k" "$id" "$name" "$created" "$sz" "$h" >> "$GP_ARCHIVE/MANIFEST.tsv"
}

# gp_verify REPO KIND ID FILE EXPIRED: imprime por qué el id no está archivado de forma segura (nada cuando lo
# está). "expired" (sin archivo) se acepta solo para un artefacto que el listado fresco dice caducado;
# de lo contrario el archivo debe existir, no estar vacío y coincidir con las columnas de tamaño y sha256 de MANIFEST.
gp_verify() {
    local r=$1 k=$2 id=$3 f=$4 exp=$5 row sz want h
    row=$(awk -F '\t' -v r="$r" -v k="$k" -v i="$id" '$1 == r && $2 == k && $3 == i {print $6 "\t" $7; exit}' "$GP_ARCHIVE/MANIFEST.tsv")
    [ -n "$row" ] || { echo "$r $k $id not in the archive"; return; }
    IFS=$'\t' read -r sz want <<< "$row"
    if [ "$want" = expired ]; then
        [ "$k" = artifact ] && [ "$exp" = true ] || echo "$r $k $id recorded as expired but GitHub still has it"
        return
    fi
    [ -r "$f" ] || { echo "$r $k $id: archived file missing"; return; }
    [ "$(stat -c %s "$f")" != 0 ] || { echo "$r $k $id: archived file is empty"; return; }
    # shellcheck disable=SC2015  # C must run when either test fails
    [[ $sz =~ ^[1-9][0-9]*$ ]] && [ "$(stat -c %s "$f")" = "$sz" ] || { echo "$r $k $id: size differs from MANIFEST ($sz)"; return; }
    h=$(timeout "$GP_TIMEOUT" sha256sum "$f" | cut -d' ' -f1)
    [ "$h" = "$want" ] || echo "$r $k $id: sha256 differs"
}

gp_purge() {
    local r ep L id name created exp f h want bad='' nr=0 na=0 nrepo=0 got=0
    local M=$GP_ARCHIVE/MANIFEST.tsv
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -d "$GP_ARCHIVE" ] && [ -r "$M" ] && [ -w "$M" ] || { gp_err "no writable archive MANIFEST.tsv in $GP_ARCHIVE"; return 1; }
    [ "$(stat -c %a "$GP_ARCHIVE")" = 700 ] || { gp_err "$GP_ARCHIVE is not mode 0700"; return 1; }
    [ "$(head -1 "$M")" = "$(printf 'repo\tkind\tid\tname\tcreated_at\tsize\tsha256')" ] || { gp_err "unexpected MANIFEST.tsv header"; return 1; }
    local login; login=$(gp_get user | jq -r .login) || { gp_err "cannot read the token's user"; return 1; }
    [ "$login" = "$GP_OWNER" ] || { gp_err "the token belongs to '$login', not $GP_OWNER"; return 1; }
    umask 077
    L=$GP_TMP/purge; mkdir -p "$L"
    gp_say "== listing runs and artifacts (fresh)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        gp_list "$ep/actions/runs?per_page=100" workflow_runs > "$L/$r.runs.json" || { gp_err "$r: cannot list runs: $(head -c 200 "$GP_TMP/err")"; return 1; }
        gp_list "$ep/actions/artifacts?per_page=100" artifacts > "$L/$r.arts.json" || { gp_err "$r: cannot list artifacts: $(head -c 200 "$GP_TMP/err")"; return 1; }
        jq -r '.[] | [.id, ((.name // "") + " #" + (.run_number|tostring)), .created_at, .status] | @tsv' "$L/$r.runs.json" > "$L/$r.runs"
        jq -r '.[] | [.id, .name, .created_at, (.expired|tostring)] | @tsv' "$L/$r.arts.json" > "$L/$r.arts"
        if awk -F '\t' '$4 != "completed"' "$L/$r.runs" | grep -q .; then
            bad+="$r: a run is not completed ($(awk -F '\t' '$4 != "completed" {print $1}' "$L/$r.runs" | tr '\n' ' ')); "
        fi
    done
    [ -z "$bad" ] || { gp_err "purge refused: ${bad%; }; nothing deleted"; return 1; }
    gp_say "== downloading what the archive lacks"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r; mkdir -p "$GP_ARCHIVE/$r/logs" "$GP_ARCHIVE/$r/artifacts"
        while IFS=$'\t' read -r id name created _; do
            [ -n "$id" ] || continue
            awk -F '\t' -v r="$r" -v i="$id" '$1 == r && $2 == "run-log" && $3 == i {f = 1} END {exit !f}' "$M" && continue
            f=$GP_ARCHIVE/$r/logs/run-$id.zip
            if gp_fetch "$ep/actions/runs/$id/logs" "$f"; then gp_record "$r" run-log "$id" "$name" "$created" "$f"; got=$((got + 1))
            else gp_err "$r: run $id log download failed"; fi
        done < "$L/$r.runs"
        while IFS=$'\t' read -r id name created exp; do
            [ -n "$id" ] || continue
            awk -F '\t' -v r="$r" -v i="$id" '$1 == r && $2 == "artifact" && $3 == i {f = 1} END {exit !f}' "$M" && continue
            if [ "$exp" = true ]; then gp_record "$r" artifact "$id" "$name" "$created" -; got=$((got + 1)); continue; fi
            f=$GP_ARCHIVE/$r/artifacts/artifact-$id-$(gp_safe "$name").zip
            if gp_fetch "$ep/actions/artifacts/$id/zip" "$f"; then gp_record "$r" artifact "$id" "$name" "$created" "$f"; got=$((got + 1))
            else gp_err "$r: artifact $id download failed"; fi
        done < "$L/$r.arts"
    done
    gp_say "downloaded or recorded: $got"
    gp_say "== verifying every listed id against MANIFEST.tsv and its sha256"
    for r in $GP_ORDER; do
        local n=0
        while IFS=$'\t' read -r id name created _; do
            [ -n "$id" ] || continue
            want=$(gp_verify "$r" run-log "$id" "$GP_ARCHIVE/$r/logs/run-$id.zip" false)
            [ -z "$want" ] || bad+="$want; "
            n=$((n + 1))
        done < "$L/$r.runs"
        nr=$((nr + n))
        local m=0
        while IFS=$'\t' read -r id name created exp; do
            [ -n "$id" ] || continue
            want=$(gp_verify "$r" artifact "$id" "$GP_ARCHIVE/$r/artifacts/artifact-$id-$(gp_safe "$name").zip" "$exp")
            [ -z "$want" ] || bad+="$want; "
            m=$((m + 1))
        done < "$L/$r.arts"
        na=$((na + m))
        [ $((n + m)) = 0 ] || nrepo=$((nrepo + 1))
        gp_say "$r: $n runs, $m artifacts archived"
    done
    [ -z "$bad" ] || { gp_err "purge refused: ${bad%; }; nothing deleted"; return 1; }
    [ $((nr + na)) -gt 0 ] || { gp_say "nothing to delete"; return 0; }
    gp_confirm "delete $nr runs and $na artifacts in $nrepo repositories"
    gp_say "== deleting (artifacts, then runs)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id _; do
            [ -z "$id" ] || gp_write DELETE "$ep/actions/artifacts/$id" || { gp_err "stopped at $r; re-run --purge-actions"; return 1; }
        done < "$L/$r.arts"
        while IFS=$'\t' read -r id _; do
            [ -z "$id" ] || gp_write DELETE "$ep/actions/runs/$id" || { gp_err "stopped at $r; re-run --purge-actions"; return 1; }
        done < "$L/$r.runs"
    done
    local left=0 j
    for r in $GP_ORDER; do
        j=$(gp_get "repos/$GP_OWNER/$r/actions/runs?per_page=1" | jq -r .total_count) || j='?'
        h=$(gp_get "repos/$GP_OWNER/$r/actions/artifacts?per_page=1" | jq -r .total_count) || h='?'
        # shellcheck disable=SC2015  # C must run when either test fails
        [ "$j" = 0 ] && [ "$h" = 0 ] || { left=1; gp_say "$r: still $j runs, $h artifacts (created after the listing?)"; }
    done
    [ "$left" = 0 ] || { gp_err "runs or artifacts remain; re-run --purge-actions"; return 1; }
    gp_say "purged $nr runs and $na artifacts; none left"
}

# --- aplicar ------------------------------------------------------------------------------------
# gp_apply: gp_apply_run, y ante cualquier detención tras la confirmación la lista de repositorios que
# son públicos (conocidos como públicos en la verificación, o cambiados por esta ejecución)
GP_PUBLIC='' GP_SITE_DONE=0
gp_apply() {
    local rc=0
    gp_apply_run || rc=$?
    if [ "$rc" != 0 ] && [ "${GP_CONFIRMED:-0}" = 1 ]; then
        gp_say "already public: ${GP_PUBLIC:-none}"
        gp_err "stopped; --check reads the live state, a re-run of --apply resumes"
    fi
    return "$rc"
}

gp_apply_run() {
    local r ep n id t j c
    gp_check || { gp_err "--check has blockers; nothing changed"; return 1; }
    n=$(( $(wc -w <<< "$GP_ORDER") + 1 ))   # y tlania-repo
    gp_confirm "make $n repositories public"
    GP_CONFIRMED=1
    for r in $GP_ORDER; do [ "${VIS[$r]}" != public ] || GP_PUBLIC+="${GP_PUBLIC:+ }$r"; done
    [ "$S_VIS" != public ] || GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
    printf '%s\n' "$GP_WF_JSON" > "$GP_TMP/workflow.json"
    printf '%s\n' "$GP_SA_JSON" > "$GP_TMP/security.json"
    printf '%s\n' "$GP_PROT_JSON" > "$GP_TMP/protection.json"
    printf '%s\n' "$GP_PAGES_JSON" > "$GP_TMP/pages.json"
    gp_say "== 1. while private: Actions default workflow permissions read"
    for r in $GP_ORDER; do
        [ "${WFP[$r]}" = read ] && { gp_say "$r: already read"; continue; }
        gp_write PUT "repos/$GP_OWNER/$r/actions/permissions/workflow" --input "$GP_TMP/workflow.json" || return 1
        j=$(gp_get "repos/$GP_OWNER/$r/actions/permissions/workflow") || { gp_err "$r: workflow permissions read back failed"; return 1; }
        [ "$(gp_wf_ok <<< "$j")" = read ] || { gp_err "$r: workflow permissions read back '$(gp_wf_ok <<< "$j")', expected read; nothing switched"; return 1; }
    done
    gp_say "== 2. switch"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        if [ "${VIS[$r]}" != public ]; then
            gp_write PATCH "$ep" -f visibility=public || { gp_err "stopped at $r (visibility)"; return 1; }
            GP_PUBLIC+="${GP_PUBLIC:+ }$r"
        fi
        { [ "${SS[$r]}" = enabled ] && [ "${PP[$r]}" = enabled ]; } ||
            gp_write PATCH "$ep" --input "$GP_TMP/security.json" || { gp_err "stopped at $r (secret scanning)"; return 1; }
        [ "${PROT[$r]}" = on ] ||
            gp_write PUT "$ep/branches/main/protection" --input "$GP_TMP/protection.json" || { gp_err "stopped at $r (protection)"; return 1; }
        j=$(gp_get "$ep") || { gp_err "$r: read back failed"; return 1; }
        c=$(jq -r '[.visibility, (.security_and_analysis.secret_scanning.status // "-"), (.security_and_analysis.secret_scanning_push_protection.status // "-")] | join(" ")' <<< "$j")
        [ "$c" = "public enabled enabled" ] || { gp_err "$r: read back '$c', expected 'public enabled enabled'; stopped"; return 1; }
        j=$(gp_get "$ep/branches/main/protection") || { gp_err "$r: main protection not readable after the PUT; stopped"; return 1; }
        [ "$(gp_prot_ok <<< "$j")" = on ] || { gp_err "$r: main protection read back is weak (force push, deletion or admin bypass); stopped"; return 1; }
        gp_say "$r: public, secret scanning + push protection enabled, main protected"
    done
    gp_say "== 2b. $GP_SITE (after tlania-distro)"
    gp_site_apply || return 1
    gp_say "== 3. deploy keys and the 8 sibling deploy-key secrets"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id t; do
            [ -z "$id" ] || gp_write DELETE "$ep/keys/$id" || { gp_err "stopped at $r (deploy key $t)"; return 1; }
        done <<< "${KEYS[$r]}"
        for t in $(gp_dksecs "$r"); do gp_write DELETE "$ep/actions/secrets/$t" || { gp_err "stopped at $r (secret $t)"; return 1; }; done
        # lectura de verificación con GET explícitos: un GET fallido es un fallo, nunca una lista vacía
        j=$(gp_get "$ep/keys?per_page=100") || { gp_err "$r: deploy keys read back failed (HTTP $(gp_http))"; return 1; }
        [ "$(jq length <<< "$j")" = 0 ] || { gp_err "$r: deploy keys remain"; return 1; }
        j=$(gp_get "$ep/actions/secrets?per_page=100") || { gp_err "$r: secret names read back failed (HTTP $(gp_http))"; return 1; }
        [ -z "$(jq -r '.secrets[].name' <<< "$j" | gp_sibsecs)" ] || { gp_err "$r: sibling deploy-key secrets remain"; return 1; }
        gp_say "$r: no deploy key, no deploy-key secret"
    done
    gp_say "== 4. anonymous checks"
    local fail=0 home=$GP_TMP/anon code
    mkdir -p "$home"
    for r in $GP_ORDER $GP_SITE; do
        if env -u GH_TOKEN -u GITHUB_TOKEN HOME="$home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
            GIT_TERMINAL_PROMPT=0 timeout "$GP_TIMEOUT" git -c credential.helper= clone -q --depth 1 \
            "$GP_CLONE_BASE/$GP_OWNER/$r" "$home/$r" > /dev/null 2>&1; then c=ok; else c=FAIL; fail=1; fi
        code=$(env -u GH_TOKEN -u GITHUB_TOKEN timeout "$GP_TIMEOUT" curl -q -s -o /dev/null -w '%{http_code}' "$GP_WEB_BASE/$GP_OWNER/$r" || true)
        [ "$code" = 200 ] || fail=1
        gp_say "$r: anonymous clone $c, HTTP $code"
        rm -rf "${home:?}/$r"
    done
    [ "$fail" = 0 ] || { gp_err "an anonymous check failed"; return 1; }
    if [ "$GP_SITE_DONE" = 1 ]; then
        gp_say "public: $n repositories; anonymous clone and HTTP 200 on each; $GP_SITE complete"
    else
        gp_say "public: $n repositories; anonymous clone and HTTP 200 on each; $GP_SITE $GP_PENDING: re-run --apply after the first release deploy"
    fi
}

# gp_site_apply: paso 2b (S_* del --check fresco); cada escritura se lee de nuevo
gp_site_apply() {
    local ep=repos/$GP_OWNER/$GP_SITE j c
    if [ "$S_STATE" = missing ]; then
        gp_write POST user/repos -f name="$GP_SITE" -F private=false -F auto_init=false || { gp_err "stopped at $GP_SITE (creation)"; return 1; }
        # creado público (private=false): en el resumen de detención aunque falle la lectura de verificación de abajo
        GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
        j=$(gp_get "$ep") || { gp_err "$GP_SITE: read back after the creation failed (HTTP $(gp_http)); stopped"; return 1; }
        c=$(jq -r '[.owner.login, .name, (.fork | tostring), .visibility] | join(" ")' <<< "$j")
        [ "$c" = "$GP_OWNER $GP_SITE false public" ] || { gp_err "$GP_SITE: read back '$c', expected '$GP_OWNER $GP_SITE false public'; stopped"; return 1; }
        IFS=$'\t' read -r S_SS S_PP < <(jq -r '[(.security_and_analysis.secret_scanning.status // "n/a"),
            (.security_and_analysis.secret_scanning_push_protection.status // "n/a")] | @tsv' <<< "$j")
        S_VIS=public S_MAIN=no
    elif [ "$S_VIS" != public ]; then
        gp_write PATCH "$ep" -f visibility=public || { gp_err "stopped at $GP_SITE (visibility)"; return 1; }
        GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
    fi
    { [ "$S_SS" = enabled ] && [ "$S_PP" = enabled ]; } ||
        gp_write PATCH "$ep" --input "$GP_TMP/security.json" || { gp_err "stopped at $GP_SITE (secret scanning)"; return 1; }
    j=$(gp_get "$ep") || { gp_err "$GP_SITE: read back failed"; return 1; }
    c=$(jq -r '[.visibility, (.security_and_analysis.secret_scanning.status // "-"), (.security_and_analysis.secret_scanning_push_protection.status // "-")] | join(" ")' <<< "$j")
    [ "$c" = "public enabled enabled" ] || { gp_err "$GP_SITE: read back '$c', expected 'public enabled enabled'; stopped"; return 1; }
    if [ "$S_MAIN" != yes ]; then
        gp_say "$GP_SITE: main absent (empty until the first release deploy, release.yml first_release: true): Pages and main protection wait; re-run --apply after that deploy"
        return 0
    fi
    [ "$S_PAGES" = "main /" ] ||
        gp_write POST "$ep/pages" --input "$GP_TMP/pages.json" || { gp_err "stopped at $GP_SITE (Pages)"; return 1; }
    j=$(gp_get "$ep/pages") || { gp_err "$GP_SITE: Pages read back failed (HTTP $(gp_http)); stopped"; return 1; }
    c=$(jq -r '"\(.build_type // "none") \(.source.branch) \(.source.path)"' <<< "$j")
    [ "$c" = "legacy main /" ] || { gp_err "$GP_SITE: Pages read back '$c', expected 'legacy main /'; stopped"; return 1; }
    [ "$S_PROT" = on ] ||
        gp_write PUT "$ep/branches/main/protection" --input "$GP_TMP/protection.json" || { gp_err "stopped at $GP_SITE (protection)"; return 1; }
    j=$(gp_get "$ep/branches/main/protection") || { gp_err "$GP_SITE: main protection not readable after the PUT; stopped"; return 1; }
    [ "$(gp_prot_ok <<< "$j")" = on ] || { gp_err "$GP_SITE: main protection read back is weak; stopped"; return 1; }
    gp_say "$GP_SITE: public, Pages main /, main protected, secret scanning + push protection enabled (Pages build_type legacy)"
    GP_SITE_DONE=1
}

gp_main() {
    local mode='' understand=0
    while [ $# -gt 0 ]; do
        case $1 in
            --check | --plan | --purge-actions | --apply) [ -z "$mode" ] || gp_die2 "one mode only"; mode=${1#--} ;;
            --i-understand) understand=1 ;;
            --confirm) [ $# -ge 2 ] || gp_die2 "--confirm needs a value"; GP_CONFIRM=$2; shift ;;
            --components) [ $# -ge 2 ] || gp_die2 "$1 needs a value"; GP_COMPONENTS=$2; shift ;;
            --archive) [ $# -ge 2 ] || gp_die2 "$1 needs a value"; GP_ARCHIVE=$2; shift ;;
            --token-file) [ $# -ge 2 ] || gp_die2 "$1 needs a value"
                # shellcheck disable=SC2015  # C must run when either test fails
                [ -r "$2" ] && [ -s "$2" ] || gp_die2 "token file not readable or empty"
                [ "$(stat -c %a "$2")" = 600 ] || gp_die2 "token file must be mode 0600"; GP_TOKEN_FILE=$2; shift ;;
            -h | --help) gp_usage; exit 0 ;;
            *) gp_die2 "unknown argument: $1 (see --help)" ;;
        esac
        shift
    done
    [ -n "$mode" ] || { gp_usage >&2; exit 2; }
    case $mode in
        apply | purge-actions) [ "$understand" = 1 ] || gp_die2 "--$mode changes GitHub: add --i-understand; nothing changed" ;;
    esac
    [ -n "$GP_TOKEN_FILE" ] || gp_die2 "--$mode needs --token-file (gh's stored login is never used)"
    [ -r "$GP_COMPONENTS" ] || gp_die2 "not readable: $GP_COMPONENTS"
    command -v jq > /dev/null || gp_die2 "jq is required"
    GP_ORDER=$(gp_repos) || exit 2
    case $mode in
        check) gp_check ;;
        plan) gp_check || true; gp_plan ;;
        purge-actions) gp_purge ;;
        apply) gp_apply ;;
    esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then gp_main "$@"; fi
