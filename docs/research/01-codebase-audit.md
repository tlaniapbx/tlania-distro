# 01 — Auditoría del código

De qué depende el código actual de Issabel 5. Las rutas son relativas a la raíz del espacio de trabajo.

## 1. Tamaño

| Repositorio | Archivos PHP | Líneas PHP |
|---|---|---|
| issabelPBX | 639 | 166,976 |
| framework | 151 | 44,095 |
| callcenter | 151 | 41,401 |
| pbx | 53 | 18,250 |
| system | 54 | 9,359 |
| reports | 38 | 8,433 |
| email_admin | 30 | 7,312 |
| security | 39 | 7,235 |
| agenda | 16 | 5,806 |
| endpointconfig2 | 23 | 5,539 |
| panel-issabel5 | 9 | 3,399 |
| addons | 7 | 3,070 |
| my_extension | 7 | 1,313 |
| ai_assistant / storage / extras / portknock | 2 / 2 / 3 / 1 | 445 / 400 / 269 / 32 |
| **Total** | **~1,225** | **~323k** |

Además hay 68 scripts PHP sin extensión con shebang (~21k líneas), en su mayoría helpers privilegiados en `/usr/share/issabel/privileged`. Una parte importante de issabelPBX es código de terceros incluido en el repositorio (shim php-upgrade, phpsysinfo, oauth-php).

## 2. PHP

### 2.1 Requisitos de versión

Ningún spec fija una versión de PHP; todos requieren `php` / `php-*` sin versión. Los principales:

| Spec | Requisitos PHP |
|---|---|
| `framework/issabel-framework.spec:14` | `php, php-gd, php-pear, php-xml, php-mysql, php-pdo, php-imap, php-soap` |
| `framework/issabel-framework.spec:38-41` | `php-Smarty, php-jpgraph, php-tcpdf, php-PHPMailer` |
| `issabelPBX/issabelPBX.spec:11-15` | `php php-cli php-mysqlnd php-mbstring`, `%{?el8: php-pear php-pear-DB}` |
| `email_admin/issabel-email_admin.spec:13-17` | `php-imap`, `php-jpgraph`, `php-PHPMailer` |
| `security/issabel-security.spec:23` | `php-pecl-geoip` |

Extensiones problemáticas en PHP reciente:

- **php-imap**: salió del núcleo en PHP 8.4 (solo PECL). La usan framework, email_admin (14 llamadas) y system (5).
- **php-pecl-geoip**: abandonada. 5 puntos de uso (framework 3, security 2). Reemplazar por MaxMind GeoIP2 (`geoip2/geoip2` o `maxminddb`).
- **mcrypt**: en `Net/Growl/Gntp.php` incluido en superfecta (9 llamadas) y `portknock/client/sample_client.php`.

### 2.2 Construcciones que rompen en PHP 8

| Construcción | Casos reales | Ubicaciones principales | Gravedad |
|---|---|---|---|
| Error de sintaxis (`=& new`) | 1 | `callcenter/modules/callcenter_config/index.php:70` | Fatal (ya roto en PHP 7) |
| Constructores estilo PHP4 (PHP 8 nunca los invoca) | 59 archivos | callcenter 29 (incluye el dialer: `AMIClientConn.class.php:190`, `AppLogger.class.php:31`, `ConfigDB.class.php:188`, `phpagi.php:147`), issabelPBX 11, agenda 4, framework 3, reports 3, otros | **Falla silenciosa** — los objetos nunca se inicializan |
| `mysql_*()` | 135 | issabelPBX 134 (`core/agi-bin/sql.php:145`, `trunkbalance/agi-bin/sqltrunkbal.php`, `timeconditions/functions.inc.php:587,882,900`; 45 en el shim `php-upgrade`, 34 en oauth-php de superfecta) | Fatal |
| `implode($arr, $sep)` con argumentos invertidos | 5 | `security/.../privileged/fwconfig:403,440` (¡el firewall!), `issabelPBX/framework/install_amp:1577-1588` | TypeError fatal |
| `each()` | 8 | `framework/framework/html/libs/issabelEvents.class.php:57`, `issabelPBX/fax/bin/fax2mail.php:123,138` | Fatal |
| `create_function` | 5 | `issabelPBX/framework/install_amp:734` + php-upgrade | Fatal |
| `ereg*()` / `split()` | 3 | `callcenter/modules/cb_extensions/libs/Agentes.class.php:237`, `callcenter/modules/client/libs/paloSantoUploadFile.class.php:114` | Fatal |
| `money_format` | 1 | `framework/framework/html/pbxapi/lib/base.php:897` (Fat-Free 3.6.1) | Fatal |
| `continue` apuntando a `switch` | 2 | `issabelPBX/fax/install.php:202,216` | Advertencia de compilación |
| `strftime` (obsoleto en 8.1) | 12 | `system/modules/time_config/index.php:179`, `issabelPBX/cdr/page.cdr.php:951` | Obsoleto, se elimina en PHP 9 |
| `utf8_encode/decode` (obsoleto en 8.2) | 49 | reports 20, issabelPBX 16, callcenter 5, email_admin 5 | Obsoleto |
| `"${var}"` (obsoleto en 8.2) | 19 | `issabelPBX/voicemail/functions.inc.php:556-570`, `core/functions.inc.php:8301` | Obsoleto |
| Propiedades dinámicas (obsoletas en 8.2) | ~36 archivos de clases | framework 26, issabelPBX 6 | Avisos de obsolescencia |
| Parámetro opcional antes de uno obligatorio (obsoleto en 8.0) | ~13 | `issabelPBX/ringgroups/functions.inc.php:255` | Obsoleto |
| `E_STRICT` (obsoleto en 8.4) | 7 | issabelPBX 6, framework 1 | Obsoleto |

A esto se suman los cambios de comportamiento generales de PHP 8 que grep no puede contar (`0 == "foo"`, `count()` sobre null, aritmética con cadenas no numéricas, PDO lanzando excepciones por defecto). Solo aparecen al probar; véase la ruta de migración en [04-roadmap.md](04-roadmap.md).

El issabelPBX original ya tiene varios commits "please PHP 8"; ese trabajo debe incorporarse, no rehacerse.

### 2.3 Librerías

| Librería | Hoy | Necesario |
|---|---|---|
| Smarty | RPM del sistema `php-Smarty`, Smarty 3 + respaldo `SmartyBC` (`framework/framework/html/libs/misc.lib.php:908-933`); etiquetas `{php}` en 3 plantillas; 11 llamadas a `get_template_vars`; 237 archivos `.tpl` | Smarty 4 o 5. Eliminar `{php}`, reemplazar `get_template_vars` → `getTemplateVars`, acceso a propiedades → setters. Corregir también el bug de `'$basedir/...'` sin interpolar en `misc.lib.php:917`. |
| PEAR DB | Capa de BD de issabelPBX (`libraries/db_connect.php`, `issabelpbx_DB.php`) vía mysqli | `pear/DB` 1.12.x funciona en PHP 8; a largo plazo reemplazar por PDO. |
| PHPMailer | API 5.x (`class.phpmailer.php`) en agenda, extras, email_admin | PHPMailer 6 (con namespaces). |
| phpagi | 2.0, tres copias | Actualizar una copia y compartirla. |
| Fat-Free | 3.6.1 (pbxapi) | 3.8+ (soporte PHP 8). |
| jQuery | framework 1.11.2, issabelPBX 3.6.0, panel 1.8.3 | No bloquea PHP; se recomienda actualizar por seguridad. |

### 2.4 Base de datos

- framework/módulos: `paloDB` sobre PDO, archivos SQLite en `/var/www/db` (`acl.db`, `settings.db`, `email.db`, `iptables.db`, ...) y MariaDB.
- issabelPBX: PEAR DB + mysqli; algunos scripts AGI todavía usan `mysql_*`.

## 3. Asterisk

### 3.1 Versiones soportadas

- `issabelPBX/framework/install_amp:1368`: **error fatal con Asterisk ≥ 21**.
- Verificación de versión más alta en issabelPBX: `core/functions.inc.php:8453` (`$sip_deprecated` en ≥ 20). Nada contempla 21+.
- La versión se detecta en `framework/amp_conf/htdocs/admin/functions.inc.php:243` (`engine_getinfo`), y puede forzarse con `FORCED_ASTVERSION`.
- Ningún repositorio de este espacio de trabajo construye el RPM de Asterisk. Viene de un repositorio externo.

### 3.2 Funcionalidades eliminadas que siguen en uso

Eliminadas en Asterisk 21 salvo que se indique otra cosa.

| Funcionalidad | issabelPBX | Otros | Notas |
|---|---|---|---|
| `app_macro` | 260 `new ext_macro(`, 331 refs `macro-` (33 contextos), 59 `Macro(` literales | pbx 6, system 2, callcenter 1 (`callcenter/setup/installer.php:365`) | Solo existen 109 `ext_gosub`. **Bloqueo principal.** |
| `chan_sip` | 20 `SIP/`, 28 `sip.conf`, 30 `sip show`, 18 `SIPpeers` | callcenter 64 `SIP/`, panel 28, pbx 22, endpointconfig2 7 `sip show` | El soporte PJSIP ya existe (378 coincidencias) desde Asterisk 13. |
| `Monitor()` / `StopMonitor` | 13 | callcenter 3, my_extension 3, framework 1 | `extensions.class.php:1701` todavía genera `StopMonitor(`. También desaparecen las opciones `w/W` de Queue. |
| `MeetMe` | 119 | pbx 28, system 7 | Obsoleto, **todavía no eliminado**. La app de conferencias por defecto ya es ConfBridge (`ASTCONFAPP`). |
| `ImportVar`, `SetAMAFlags` | `logfiles/functions.inc.php`, `dialplaninjection/install.php` | | Eliminadas en 21. |
| `NoCDR`, `ResetCDR(e)` | `extensions.class.php`, `timeconditions/bin/schedtc.php`, `pinsets/functions.inc.php` | | Eliminadas en 21. |
| `chan_agent` | | callcenter `modules/agents/libs/Agentes.class.php:437,449,473` | Eliminado en Asterisk **12**. |
| `DeadAGI` | `extensions.class.php`, `logfiles`, `dialplaninjection` | | Eliminado en **23** (bloquea 24). |
| `VALID_EXTEN` | `directory/functions.inc.php`, `directory/agi-bin/directory.lib.php` | | Eliminado en **23** (bloquea 24). |
| `cdr_mysql` / `app_mysql` | 12 / 11 | system 2, security 2 | Ya eliminados en 19. Usar `cdr_adaptive_odbc`. |

### 3.3 Dialer del callcenter

- Daemon PHP `callcenter/setup/dialer_process/dialer/dialerd`, script de arranque SysV `issabeldialer`.
- Maneja tanto los eventos antiguos (`Link`, `Join`, `Agentlogin`...) como los eventos de bridge de Asterisk 12+ (`BridgeEnter`, `DialBegin`...), así que la capa AMI está parcialmente modernizada.
- Bloqueos: CLI de `chan_agent` (`agent show online`, `module reload chan_agent.so`), solo interpreta canales `SIP/`/`IAX2/` (`SQLWorkerProcess.class.php:537`, `CampaignProcess.class.php:1073-1083`), 113 referencias a `Agent/`, constructores PHP4.
- El repositorio `IssabelFoundation/callcenter` original está **archivado** — quien lo migre se hace cargo de él.

## 4. Sistema operativo

| Área | Hoy | Problema en EL9/EL10/Debian |
|---|---|---|
| Firewall | `security/.../privileged/fwconfig:88-94` escribe `/etc/sysconfig/iptables` y ejecuta `/sbin/iptables`; requiere `iptables-services`, `ipset-service`. packetbl usa `libnetfilter_queue`. | iptables-services está obsoleto en EL10.1; lo nativo es nftables/firewalld. Debian no tiene `/etc/sysconfig`. |
| Servicios | Scripts SysV (festival, portknock, generic-cloexec, issabeldialer); solo 4 unidades systemd | Convertir a unidades systemd. |
| Sudo / helpers | `framework/additionals/etc/sudoers` permite `/sbin/service`, `/sbin/chkconfig`; 34 helpers privilegiados, entre ellos `ryum`, `repoconfig`, `rchkconfig`, `netconfig` | Los wrappers `chkconfig`/`service` son heredados; `netconfig` asume archivos `ifcfg` (EL10 solo usa keyfiles de NetworkManager). |
| Web | Apache `httpd` + `mod_php` ejecutándose como usuario `asterisk` (`issabel-framework.spec:243-247`) | EL9/10 usan php-fpm por defecto. Usar un pool de php-fpm como `asterisk`. |
| Hora | `Requires: ntp` | Usar chrony (ya hecho en `framework/build/6.0`). |
| Python 2 | `endpointconfig2/setup/usr/bin/issabel-endpointconfig`, `privileged/detect_endpoints` | No hay Python 2 en EL9+. Portar a Python 3 (el spec ya tiene dependencias py3 para lo que no es EL7). |
| Correo | postfix, cyrus-imapd, spamassassin, **mailman 2.1** (Python 2), saslauthd | Mailman 2 está muerto; eliminarlo o reemplazarlo por Mailman 3. Verificar disponibilidad de cyrus-imapd en EL10 (EPEL). |
| Hardware de telefonía | dahdi (62 referencias en system), wanpipe | Hay que recompilar los módulos del kernel para el kernel nuevo (DKMS). |
| Otros | hylafax, vsftpd, festival, picotts, referencias a openfire | Verificar disponibilidad en cada sistema destino; openfire probablemente es código muerto. |

## 5. Compilación y entrega

- 21 repositorios tienen GitHub Actions; usan las acciones externas `asternic/rpmbuild@centos8` o `@master` y suben los RPM por SCP.
- `ai_assistant` es el único con un contenedor explícito `rockylinux:8`.
- 55 archivos spec, muchos de ellos copias heredadas en `build/2.5`, `build/4.0`, `build/6.0`.
- Existen `framework/build/6.0` y la rama `6` en el repositorio original, pero siguen apuntando a Smarty 3 / `php` sin versión.

## 6. issabel-debian (instalador comunitario en este espacio de trabajo)

- `install-issabel-debian.sh`, Debian 9–12. Instala **solo issabelPBX** (desde `github.com/asternic/issabelPBX`), no el framework ni los módulos de Issabel.
- **PHP 7.4 desde packages.sury.org** con `apt-mark hold php8*` — evita PHP 8 en lugar de portar el código.
- Asterisk compilado desde las fuentes; por defecto `asterisk-certified-16.8-cert14`. menuselect compila solo `chan_pjsip` (sin chan_sip), habilita `app_macro` y deshabilita `res_monitor`.
- Parches: solo dos correcciones de expresiones regulares para las cadenas de versión "certified" (`issabel/patch/functions_inc.patch`, `issabel/patch/install_amp.patch`).
- Útil como referencia para compilar Asterisk en Debian y para la unidad systemd; no es una ruta de migración para PHP ni para Asterisk 21+.
