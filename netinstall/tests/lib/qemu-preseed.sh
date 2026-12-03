#!/bin/bash
# qemu-preseed.sh: el preseed solo de prueba del destino QEMU de netinstall/tests/test-netinstall.sh
# (se carga con source; probado por netinstall/tests/qemu_preseed_test.sh).
#
#   netinst_preseed ROOT_HASH SERVER STAMP < lab/preseed/trixie-minimal.cfg > preseed.cfg
#
# El preseed de laboratorio con ROOT_HASH en lugar de @ROOT_PASSWORD_HASH@ y su late command reemplazado
# por uno que descarga el authorized_keys de root y lab-late.sh desde SERVER (http://HOST:PORT).
# STAMP es una marca de tiempo de snapshot.debian.org (20261123T160000Z): el espejo (trixie,
# trixie-updates) pasa a ser snapshot.debian.org/archive/debian/STAMP y el archivo de seguridad
# snapshot.debian.org/archive/debian-security/STAMP, de modo que todo paquete de Debian que descarga el instalador
# proviene de ese único punto en el tiempo. 91security de apt-setup siempre escribe
# http://HOST/debian-security (apt-setup 0.198 no tiene ajuste de ruta; un host de snapshot allí es un
# 404 y un diálogo crítico "Cannot access repository" que detiene la instalación desatendida), así que
# la seguridad se saca de services-select y se agrega como local0 (60local escribe la línea tal
# cual; el llavero de archivo de Debian la firma). STAMP "live" conserva el espejo del preseed de laboratorio.
# Cualquier otra STAMP: exit 2, nada en stdout.
netinst_preseed() {
    local hash=$1 src=$2 stamp=$3
    if [ "$stamp" != live ]; then
        [[ $stamp =~ ^([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2})([0-9]{2})([0-9]{2})Z$ ]] &&
            date -u -d "${BASH_REMATCH[1]}-${BASH_REMATCH[2]}-${BASH_REMATCH[3]} ${BASH_REMATCH[4]}:${BASH_REMATCH[5]}:${BASH_REMATCH[6]}" > /dev/null 2>&1 ||
            { echo "netinst_preseed: '$stamp' is not a snapshot.debian.org timestamp (like 20261123T160000Z) nor live" >&2; return 2; }
    fi
    awk -v h="$hash" -v src="$src" -v stamp="$stamp" '
        /^d-i preseed\/late_command/ {skip = 1}
        skip { if ($0 !~ /\\$/) skip = 0; next }
        stamp != "live" && /^d-i mirror\/http\/hostname / { print "d-i mirror/http/hostname string snapshot.debian.org"; next }
        stamp != "live" && /^d-i mirror\/http\/directory / {
            print "d-i mirror/http/directory string /archive/debian/" stamp
            print "d-i apt-setup/services-select multiselect updates"
            print "d-i apt-setup/local0/repository string http://snapshot.debian.org/archive/debian-security/" stamp " trixie-security main non-free-firmware"
            print "d-i apt-setup/local0/comment string Debian security, snapshot " stamp
            next
        }
        { gsub(/@ROOT_PASSWORD_HASH@/, h); print }
        END {
            print "d-i preseed/late_command string \\"
            print "    mkdir -p -m 700 /target/root/.ssh; \\"
            print "    wget -q -O /target/root/.ssh/authorized_keys " src "/authorized_keys; \\"
            print "    chmod 600 /target/root/.ssh/authorized_keys; \\"
            print "    wget -q -O /target/root/lab-late.sh " src "/lab-late.sh; \\"
            print "    in-target sh /root/lab-late.sh; \\"
            print "    rm -f /target/root/lab-late.sh"
        }'
}
