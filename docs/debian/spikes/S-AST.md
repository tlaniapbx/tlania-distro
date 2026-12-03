# Asterisk 24 compila y arranca en trixie x86-64-v1

## Estado
**HECHO (2026-11-21).** Asterisk **24.0.0** compilado en un contenedor desechable `debian:13`
(`ast-spike-build`, GCC 14.2.0, OpenSSL 3.5.9, pjproject 2.17.0 incluido, la línea de menuselect de la especificación RPM de `tlania-asterisk`,
`BUILD_NATIVE` desactivado) y probado en un invitado QEMU local con `-cpu qemu64`: `asterisk -V`,
ejecución de 10 s en consola con `asterisk -cvvv`, `core stop gracefully`, 311 módulos cargados
(esa primera corrida fue con KVM y no prueba v1); la prueba válida es la corrida independiente con
`-accel tcg -cpu qemu64` (327 módulos según `module show`, 0 instrucciones ilegales). No se tocaron las imágenes ni los contenedores `tlania/*` (solo un
contenedor desechable propio, eliminado después). Directorio temporal:
`<home>/d13/ast-spike/` (`dl`, `src`, `logs`, `img`, `guest`,
`ast-img.tar.gz`; 2.1 GB, conservado como evidencia).

| Elemento | Estado |
|---|---|
| Última 24.x el 2026-11-21 | 24.0.0 (sha256 verificado contra el archivo de la release de GitHub) |
| Compila en trixie, GCC 14 / OpenSSL 3.5 | **probado** (`make` ≈ 80 s con `-j12`) |
| pjproject incluido | **probado** (2.17.0, descargado durante configure, compilado como `libasteriskpj.so.2`) |
| Lista de módulos de la especificación RPM de `tlania-asterisk` (menuselect) | **probado** (se compilaron los 7 módulos nombrados; diferencia = `BUILD_NATIVE` + sonidos solamente) |
| Sin ajuste nativo de CPU | **probado** (0 × `-march=native`/`-mtune=native` en el log completo de compilación) |
| Arranca en x86-64-v1 (`-cpu qemu64`) | **probado** con `-accel tcg` (ejecución independiente, ver abajo); la primera ejecución con KVM solo enmascaraba CPUID y por sí sola no probaba nada |
| Directorio de módulos del paquete `tlania-asterisk` | **confirmado**: `/usr/lib/asterisk/modules` (sin multiarch) |

## Pregunta
¿Compila en Debian 13 la última Asterisk 24.x (con GCC 14/OpenSSL 3.5 de trixie, pjproject incluido,
la lista de módulos de la especificación RPM de `tlania-asterisk` mediante menuselect y sin ajuste nativo de CPU), y arranca el binario
resultante en una CPU x86-64-v1 (`-cpu qemu64`)? ¿Qué organización de directorios de módulos y
configuración debe fijar el paquete `tlania-asterisk`, y sobrevive sin cambios en trixie la selección de menuselect de la especificación RPM?

## Método
- Versión elegida: última 24.x publicada el 2026-11-21 = **24.0.0**
  (`downloads.asterisk.org/pub/telephony/asterisk/asterisk-24.0.0.tar.gz`; sha256
  `ece42a75bc965180007c56b03f2fd1dc8484eb84fc4cddc090db0ee5d5da1af9`, igual al del archivo de la
  release de GitHub de la etiqueta `24.0.0`; el sitio ya no publica `.sha1`/`.md5`, solo `.asc`).
- Contenedor desechable: `sudo docker run -d --name ast-spike-build
  -v <home>/d13/ast-spike:/work debian:13` (sin tocar las imágenes `tlania/*`
  existentes ni `tl13-base-1`); dependencias de compilación mediante `apt-get install -y
  --no-install-recommends` (lista de la investigación §3; versiones exactas abajo).
- Configure y menuselect exactamente como en la spec RPM de `tlania-asterisk`, sin el
  `--libdir=/usr/lib64` exclusivo de EL (en Debian el valor por defecto es `/usr/lib`):
  `./configure --with-pjproject-bundled --with-jansson-bundled=no` →
  `make menuselect.makeopts` → `menuselect/menuselect --disable BUILD_NATIVE --enable
  app_confbridge --enable app_mixmonitor --enable res_fax --enable res_fax_spandsp --enable
  cdr_adaptive_odbc --enable res_odbc --enable func_odbc --disable-category
  MENUSELECT_CORE_SOUNDS --disable-category MENUSELECT_MOH --disable-category
  MENUSELECT_EXTRA_SOUNDS menuselect.makeopts` → `make -j12 NOISY_BUILD=1` →
  `make install DESTDIR=/work/img` + `make samples DESTDIR=/work/img`.
- Prueba de arranque: invitado QEMU local desechable, comando puntual (`lab/qemu-deb13.sh` todavía
  no existía): `qemu-system-x86_64 -machine q35 -accel kvm -cpu qemu64 -m 1024 -smp 2 -display
  none -serial file:… -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22123-:22 …` con el qcow2
  `genericcloud` de Debian 13 (sha512 de `cloud.debian.org` verificado) como imagen base más una
  semilla NoCloud (usuario desechable `spike`, clave SSH del laboratorio). El prefijo de instalación
  (`ast-img.tar.gz`, 60 MB) se copió por SSH y se extrajo en `/`; las bibliotecas de ejecución se
  instalaron desde paquetes de trixie. Después, `asterisk -V`, una ejecución en consola con
  `asterisk -cvvv` a la que se envió `core stop gracefully` a los 10 s por una FIFO, y comprobaciones
  por CLI.
- Prueba del juego de instrucciones: la prueba principal es una ejecución con `-cpu qemu64` bajo
  **TCG** (solo TCG hace cumplir el modelo de CPU; KVM solo enmascara CPUID, ver el control abajo);
  la secundaria es `objdump -d` del binario, los 314 módulos y `libasteriskpj.so.2`, buscando
  mnemónicos exclusivos de v2/v3.

## Salida observada

### Cadena de herramientas (contenedor, debian:13 = trixie)
```
gcc (Debian 14.2.0-19) 14.2.0
PKG libssl-dev:amd64  3.5.9-1~deb13u1        PKG libjansson-dev  2.14-2+b3
PKG libspandsp-dev:amd64 0.0.6+dfsg-2.2      PKG unixodbc-dev    2.3.12-2+deb13u1
PKG libpri-dev 1.6.0-2                       PKG libncurses-dev  6.5+20250216-2
```
Final de configure: `configure: OS type : linux-gnu`, `Host CPU : x86_64`.

### pjproject incluido
El tarball de la release 24.0.0 **no** contiene `third-party/pjproject/`; la primera ejecución de
configure falló con `configure: error: A download utility (wget, curl, or fetch) is
required to download bundled pjproject`. Tras instalar `curl`+`wget`, configure descargó
pjproject **2.17.0** (`third-party/pjproject/source/pjlib/include/pj/config.h`:
`PJ_VERSION_NUM_MAJOR 2 / MINOR 17 / REV 0`) desde
`raw.githubusercontent.com/asterisk/third-party/master/pjproject/…` (según su Makefile) y lo compiló
como una **biblioteca compartida propia de Asterisk** instalada como `/usr/lib/libasteriskpj.so.2`
(+ `libasteriskssl.so.1`): ni enlace estático ni dependencia de un pjproject del sistema.

### menuselect: la lista de la especificación RPM frente al resultado
`make menuselect.makeopts` (valores por defecto) frente a después de la línea de la especificación RPM; los únicos cambios:
```
- MENUSELECT_CFLAGS=BUILD_NATIVE OPTIONAL_API
+ MENUSELECT_CFLAGS=OPTIONAL_API            ← BUILD_NATIVE is ON by default; the explicit --disable is REQUIRED
- MENUSELECT_CORE_SOUNDS=CORE-SOUNDS-EN-GSM
- MENUSELECT_MOH=MOH-OPSOUND-WAV
+ (both cleared: sounds not part of the binary build; the packages ship them as subpackages)
```
Diferencias: **no se descartó ningún módulo del conjunto de la especificación RPM**. Los 7 módulos activados
explícitamente ya estaban activados por defecto una vez presentes sus dependencias (los `--enable`
no tienen efecto con la lista de dependencias de la investigación §3 instalada, exactamente igual que
en la VM alma10): `app_confbridge.so app_mixmonitor.so res_fax.so res_fax_spandsp.so cdr_adaptive_odbc.so
res_odbc.so func_odbc.so`, todos compilados. Los módulos que quedaron desactivados están todos en
`MENUSELECT_DEPSFAILED` (faltan bibliotecas opcionales, ninguna de las que pide la especificación RPM): `chan_dahdi`/`app_flash`/
`codec_dahdi` (sin cabeceras de dahdi; DAHDI es opcional, esperado), `chan_console`, `chan_mobile`,
`app_jack`, `func_curl`/`res_curl`/`res_config_curl`, `func_speex`/`codec_speex`,
`cdr/cel_{pgsql,radius,tds,beanstalkd}`, `res_config_{ldap,pgsql}`, `res_xmpp`, `pbx_lua`,
`format_ogg_vorbis`/`format_ogg_speex`, `codec_{opus,silk,siren7,siren14,g729a}`,
`res_snmp`, `res_corosync`, `res_ari_mailboxes`, extras de calendario/recursos, y la batería de
pruebas (no seleccionada). 209 módulos compilados en los directorios clásicos, **314 instalados**.

### Compilación
`grep -c -- "-march=native\|-mtune=native" make.log` → **0** (log completo de comandos con
`NOISY_BUILD`). Resultado:
```
+--------- Asterisk Build Complete ---------+
+ Asterisk has successfully been built, and +
+ can be installed by running:  make install +
+-------------------------------------------+
```
Tiempo real ≈ 80 s con `make -j12` (host compartido de 28 núcleos).

### Organización de la instalación (`make install DESTDIR` + `make samples DESTDIR`, 144 MB)
```
/usr/sbin/asterisk
/usr/lib/asterisk/modules/          314 modules (.so)
/usr/lib/libasteriskpj.so.2 -> libasteriskpj.so (+ libasteriskssl.so.1)   ← plain /usr/lib, no multiarch
/etc/asterisk/                      106 sample config files (incl. asterisk.conf, modules.conf, pjsip.conf)
/var/lib/asterisk/  agi-bin documentation firmware images keys moh phoneprov rest-api scripts sounds static-http
/var/spool/asterisk/ dictate meetme monitor recording system tmp voicemail
/var/log/asterisk/  cdr-csv cdr-custom cel-custom
```
`make samples` funciona con `DESTDIR`; el `asterisk.conf` de ejemplo fija todas las opciones de directorio.

### Invitado qemu64 (Debian 13 genericcloud 13.7, KVM: solo CPUID enmascarado, no es una prueba de v1)
```
$ grep -m1 flags /proc/cpuinfo
flags: fpu de pse tsc msr pae mce cx8 apic sep mtrr pge mca cmov pat pse36 clflush mmx
fxsr sse sse2 ht syscall nx lm constant_tsc nopl xtopology cpuid tsc_known_freq …
                                            ← CPUID ends at sse2, but under KVM the host CPU still executes SSE4.2/POPCNT
$ /usr/sbin/asterisk -V
Asterisk 24.0.0
```
Ejecución en consola (`asterisk -cvvv`, `core stop gracefully` a los 10 s por FIFO, exit 0):
```
Asterisk 24.0.0, Copyright (C) 1999 - 2025, Sangoma Technologies Corporation and others.
…
Asterisk Ready.
…
Waiting for inactivity to perform halt...
    -- Unregistering FAX module type 'Spandsp'
Asterisk cleanly ending (0).
Executing last minute cleanups
```
Ningún `SIGILL`/instrucción ilegal/segfault en todo el log de consola. Ejecución como demonio:
```
$ asterisk -rx "core show version"
Asterisk 24.0.0 built by root @ fa743d19672c on a x86_64 running Linux on 2026-11-21 23:52:19 UTC
$ asterisk -rx "core show settings" | grep -iE "director"
  Configuration directory:     /etc/asterisk
  Module directory:            /usr/lib/asterisk/modules
  Spool directory:             /var/spool/asterisk
  Log directory:               /var/log/asterisk
  Run/Sockets directory:       /var/run/asterisk
  VarLib/Data directory:       /var/lib/asterisk
$ asterisk -rx "module show like ."
311 modules loaded            ← 314 installed; res_hep, res_hep_pjsip, res_hep_rtcp do not autoload (standard upstream behaviour: explicit load only)
```

### Comprobación puntual con objdump (prueba secundaria)
Desensamblado de `/usr/sbin/asterisk` + los 314 módulos + `libasteriskpj.so.2`:
1 845 573 instrucciones analizadas; búsqueda por palabra completa de mnemónicos exclusivos de v2/v3
(SSE3 `haddp*|lddqu`, SSSE3 `phadd*|pshufb|palignr|pabs*`, SSE4.1 `pmulld|pmaxsb|pextrb|ptest|packusdw`,
SSE4.2 `crc32|pcmpgtq`, `popcnt|lzcnt|movbe`, AES/PCLMUL/RDRAND, AVX `v*`): **0 coincidencias**.
(Las únicas coincidencias de patrón fueron `pextrw`/`pmaxsw` de la base SSE2, legales en v1, y
`call crc32@plt`, la *llamada a la función de zlib*, no la instrucción SSE4.2.)

### Control KVM frente a TCG y ejecución TCG independiente (revisión del supervisor, 2026-11-21)
El primer invitado de arriba se ejecutó con `-accel kvm`. KVM solo oculta los indicadores de
características en CPUID; la CPU del host sigue ejecutando las instrucciones. Control: una sonda
estática que ejecuta `popcnt` y `crc32` en dos invitados `-cpu qemu64`:
```
accel=kvm -cpu qemu64: cpuinfo: no popcnt/sse4_2   -> probe exit=0 (v2 instructions EXECUTED)
accel=tcg -cpu qemu64: cpuinfo: no popcnt/sse4_2   -> Illegal instruction, exit=132
```
Por tanto, la ejecución con KVM no es una prueba de v1. El mismo `ast-img.tar.gz`
(sha256 `f06f6a12316bebbecd56bc32924926ca9f3d8abc08f2ddbadc5d5c4adfb7d9f5`) se volvió a ejecutar con
`-accel tcg -cpu qemu64` (2 vCPU, 2 GB, mismo conjunto de paquetes de ejecución):
```
$ /usr/sbin/asterisk -V
Asterisk 24.0.0
$ asterisk -rx "core waitfullybooted"; asterisk -rx "core show uptime"
System uptime: 9 seconds
$ asterisk -rx "module show" | tail -1
327 modules loaded
$ asterisk -rx "module show like pjsip" | tail -1 ; asterisk -rx "module show like codec" | tail -1
50 modules loaded
11 modules loaded
$ asterisk -rx "core stop gracefully"
Asterisk cleanly ending (0).
$ dmesg | grep -iE "invalid opcode|traps:"     -> none
$ grep -iE "illegal|sigill|segfault" ast-fg.log -> none
```
(`module show` y `module show like .` cuentan de forma distinta: 327 frente a 311 en la primera ejecución.)
Análisis estático independiente: 318 archivos ELF del árbol (binario, módulos, bibliotecas), 0 con
mnemónicos SSSE3/SSE4/POPCNT/CRC32/MOVBE/BMI/AVX; control positivo sobre la sonda: 5042 coincidencias.
Evidencia y scripts: `<home>/d13/supervisor/` (`S-AST-tcg-evidence.md`,
`ast-tcg-run.sh`, `probe.c`). Por este motivo, `lab/qemu-deb13.sh` usa ahora TCG por defecto.

### Dependencias de ejecución del invitado (paquetes de Debian, misma suite)
`libedit2 libjansson4 libsqlite3-0 libuuid1 libssl3t64 libsrtp2-1 libspandsp2t64 libtiff6
libcodec2-1.2 libunbound8 liburiparser1 libodbc2 libevent-2.1-7t64 libltdl7 libnss3
libnspr4 libtinfo6` (+ bibliotecas base). Obtenidas de forma mecánica: `ldd` del binario y de cada
módulo, con los sonames asignados a paquetes de la misma distribución.

## Resultado
**Establecido.** La última 24.x (24.0.0) compila en Debian 13 trixie con GCC 14.2.0 y OpenSSL 3.5.9,
pjproject 2.17.0 incluido y la línea de menuselect de la especificación RPM, en unos 80 s con `-j12`; no se descartó nada
del conjunto de módulos de la especificación RPM; el binario no lleva ajuste al host (`BUILD_NATIVE` desactivado de forma
explícita; cero `-march=native`); y el árbol compilado arranca, carga 327 módulos (`module show`) y se detiene
limpiamente en una CPU x86-64-v1 emulada (`-accel tcg -cpu qemu64`), lo que corroboran dos análisis
independientes a nivel de instrucción de todos los objetos entregados.

## Decisión
- **Paquete `tlania-asterisk` CONFIRMADO**, con la organización concreta que debe fijar: módulos
  `/usr/lib/asterisk/modules`, configuración `/etc/asterisk`, spool `/var/spool/asterisk`,
  logs `/var/log/asterisk`, ejecución `/var/run/asterisk`, varlib `/var/lib/asterisk`,
  caché `/var/cache/asterisk`; binario `/usr/sbin/asterisk`. La instalación propia de upstream no
  usa ninguna ruta multiarch (`/usr/lib/x86_64-linux-gnu`), y nada (coinstalación de terceros,
  compilaciones multiarch ajenas) la exige para Tlania.
- **Lista de módulos de la especificación RPM CONFIRMADA en trixie**: el bloque configure/menuselect de la spec se traslada literalmente,
  salvo `--libdir=/usr/lib64` (exclusivo de EL). Dos precisiones: (1) `BUILD_NATIVE` está **activado
  por defecto** en upstream, así que el `--disable BUILD_NATIVE` explícito es obligatorio, no
  cosmético; (2) el pjproject incluido se descarga durante configure (no está en el tarball) y se
  instala como `libasteriskpj.so.2`, propia de Asterisk, en `/usr/lib`; el `.deb` debe incluirla
  (no se crea ninguna dependencia de un `libpjproject` del sistema).

## Pendientes
- Empaquetado: el tarball orig de asterisk por sí solo no se puede compilar sin red;
  incluir el tarball fijado de pjproject 2.17.0 como segundo orig (como ya estaba previsto) y conservar la
  suma de verificación; los sonidos siguen fuera de la compilación del binario (subpaquetes).
- Empaquetado: considerar `--disable-build-details`; el binario incrusta el usuario que compila,
  el nombre de host/ID del contenedor y la fecha (`built by root @ fa743d19672c …`), lo que perjudica
  la reproducibilidad (aquí es cosmético, sin efecto sobre el ajuste de CPU; la ejecución TCG con
  `qemu64` lo demuestra).
- Empaquetado: añadir `libxslt1-dev` a Build-Depends si se quiere incrustar la documentación XML
  completa (la consola avisó `XSLT support not found`); inofensivo en ejecución.
- Empaquetado: revisar el tratamiento de `res_hep*` en `modules.conf` (compilados, no se cargan
  automáticamente; esperado).
- Las demás piezas de empaquetado de `tlania-asterisk` (unidad systemd, sysusers.d `asterisk`, tmpfiles.d
  para `/run/asterisk`, `Provides/Conflicts/Replaces: asterisk`) no formaban parte de esta prueba.
- Directorio temporal conservado como evidencia (2.1 GB): `<home>/d13/ast-spike/`
  (`dl/` tarball + qcow2, `src/` árbol de compilación, `logs/` logs completos de compilación e
  instalación, `img/` árbol DESTDIR, `ast-img.tar.gz`, `guest/` overlay + log serie). Puede podarse una vez revisada la prueba; el contenedor desechable `ast-spike-build` y el
  invitado QEMU ya se eliminaron (los contenedores ajenos a esta prueba no se tocaron).
