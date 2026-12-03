# 04 — Ruta de migración

Destino: **AlmaLinux 10 + PHP 8.3 (probado en 8.4) + Asterisk 22 LTS → 24 LTS.**

> **Documento de investigación histórico.** Esta ruta se escribió antes de decidir, el 2026-11-21, que la
> base del producto pasa a Debian 13 + Asterisk 24 LTS; la línea AlmaLinux 10 quedó archivada
> (`docs/el10-archive.md`). Las etapas de este documento son las de la propuesta de migración original, no las
> del trabajo que se hizo después. Se conserva porque los riesgos, el orden de cambio por capas y el trabajo
> de plan de marcación y de PHP siguen siendo válidos para la línea Debian.

## Principio: cambiar una capa a la vez

Cambian tres capas (sistema operativo, PHP, Asterisk). Cambiarlas juntas hace que cada falla sea ambigua. El orden siguiente funciona porque:

- EL8 ya ofrece un stream de PHP 8.2 (y Remi ofrece 8.3), así que PHP puede portarse **sobre el sistema operativo actual**.
- Asterisk 20 todavía incluye `chan_sip`, `app_macro` y `res_monitor`, así que el generador de plan de marcación puede reescribirse y probarse **con esos módulos en `noload`**, antes de cambiar Asterisk.
- Cuando el código ya no necesite ninguna funcionalidad eliminada, los saltos de Asterisk y de sistema operativo son trabajo de empaquetado.

```
Etapa 0  Línea base y laboratorio     (Rocky 8.10, PHP 7.x, Ast 20)
Etapa 1  Port a PHP 8                 (Rocky 8.10, PHP 8.3 Remi, Ast 20)
Etapa 2  Port de plan de marcación    (Rocky 8.10, PHP 8.3, Ast 20 con noload de chan_sip/app_macro/res_monitor)
        y canales
Etapa 3  Asterisk 22                  (Rocky 8.10, PHP 8.3, Ast 22)
Etapa 4  Nuevo sistema operativo      (AlmaLinux 10, PHP 8.3, Ast 22)
Etapa 5  Migración de datos y puesta en producción
Etapa 6  Asterisk 24                  (AlmaLinux 10, PHP 8.3/8.4, Ast 24)
```

## Etapa 0 — Línea base y laboratorio

1. Actualizar producción de Rocky 8.8 a 8.10 (8.8 ya no tiene soporte). Confirmar que está desplegada la corrección del framework del 2026-07-31 sobre la clave fija.
2. Resolver las cuestiones de responsabilidad del equipo planteadas en `03-target-decision.md` (callcenter, Mailman, alcance).
3. Estrategia de ramas: una rama por repositorio (`modernization`), incorporando primero los cambios del IssabelFoundation original (issabelPBX tiene commits "please PHP 8").
4. Montar un laboratorio reproducible: VM o imagen de contenedor del stack de producción actual + un respaldo de producción anonimizado.
5. Pipeline de compilación: reemplazar la acción externa `asternic/rpmbuild@centos8` por compilaciones propias en contenedor (`rockylinux:8`, luego `almalinux:10` y su variante x86_64_v2), como en `ai_assistant/.github/workflows/main.yml`.
6. **Hacerse cargo de la compilación de Asterisk.** Ningún repositorio de aquí la hace. Crear un spec/compilación de `asterisk` (reutilizando las opciones de menuselect de `issabel-debian/install-issabel-debian.sh:90-258`).
7. Arnés de pruebas:
   - `php -l` + PHPStan (nivel 0–2) o PHPCompatibility (`phpcompatibility/php-compatibility`, `--runtime-set testVersion 8.3-8.4`) en CI.
   - Pruebas de humo: iniciar sesión, abrir cada menú, crear extensión/troncal/IVR/cola/grupo de timbrado, aplicar configuración, hacer llamadas (SIPp o dos softphones), buzón de voz, grabación, reporte de CDR.
   - Diff del plan de marcación: volcar el `extensions_additional.conf` generado antes y después de cada cambio.

**Salida:** el laboratorio reproduce producción; la CI compila todos los RPM desde nuestro propio pipeline; la prueba de humo de línea base pasa.

## Etapa 1 — Port a PHP 8 (sobre Rocky 8.10)

Instalar PHP 8.3 desde Remi en el laboratorio. Corregir en este orden:

1. **Errores fatales:** el error de sintaxis `=& new`, scripts AGI con `mysql_*` → PDO/mysqli, `implode` invertido (primero el firewall `fwconfig:403,440`), `each`, `create_function`, `ereg`/`split`, `money_format`.
2. **Constructores PHP4 (59 archivos)** → `__construct`. Empezar por el dialer del callcenter y las clases del framework. Fallan en silencio, así que hay que buscarlos con grep, no esperar a ver errores.
3. **Librerías:** Smarty 3 → 4 (o 5) y eliminar etiquetas `{php}`; PHPMailer 5 → 6; PEAR DB → 1.12.x; Fat-Free → 3.8+; una sola copia compartida de phpagi; GeoIP → GeoIP2; `php-imap` desde PECL si se prueba en 8.4.
4. **Obsolescencias:** `utf8_encode/decode` → `mb_convert_encoding`, `strftime` → `IntlDateFormatter`/`date`, `"${var}"` → `"{$var}"`, propiedades dinámicas (declararlas, o `#[\AllowDynamicProperties]` como medida temporal), `E_STRICT`, parámetros nullable implícitos.
5. Ejecutar con `error_reporting=E_ALL`, `display_errors=Off`, `log_errors=On`; recorrer cada menú y corregir cada warning/TypeError del log.
6. Cambiar Apache `mod_php` → pool de php-fpm ejecutándose como `asterisk` (EL10 lo va a necesitar de todos modos).

**Salida:** todos los módulos funcionan en PHP 8.3 y 8.4 en CI; cero warnings en el log de la prueba de humo; todavía sobre Asterisk 20.

## Etapa 2 — Port de plan de marcación y canales (todavía Asterisk 20)

En `modules.conf`: `noload => chan_sip.so`, `noload => app_macro.so`, `noload => res_monitor.so`, `noload => app_meetme.so`. Todo debe seguir funcionando.

1. **Macro → Gosub** en issabelPBX, siguiendo el método de FreePBX 17: renombrar `macro-X` → `sub-X`, `ext_macro` → `ext_gosub`, `MacroExit` → `Return`, Dial `M()` → `U()`, reemplazar `${MACRO_EXTEN}`/`${MACRO_CONTEXT}`; mantener stubs para el plan de marcación personalizado de los usuarios con una advertencia en el log. 260 puntos de llamada + 33 contextos — la tarea individual más grande. También `callcenter/setup/installer.php:365`, pbx (6), system (2).
2. **chan_sip → solo PJSIP:** los generadores de dispositivos y troncales emiten solo PJSIP; reemplazar las llamadas AMI/CLI `sip show`/`SIPpeers` por `pjsip show`/`PJSIPShowEndpoints` (issabelPBX, panel-issabel5, endpointconfig2, system, pbx); escribir una migración de base de datos que convierta los dispositivos/troncales `sip` existentes a `pjsip`.
3. **Grabación:** `Monitor`/`StopMonitor` → `MixMonitor`/`StopMixMonitor`; `w/W` de Queue → MixMonitor.
4. **CDR/aplicaciones eliminadas en 21:** `NoCDR`, `ResetCDR(e)` → `CDR_PROP()`; `ImportVar`, `SetAMAFlags` → `IMPORT()`, `CHANNEL(amaflags)`; `cdr_mysql`/`app_mysql` → `cdr_adaptive_odbc` / `func_odbc`.
5. **Eliminaciones de Asterisk 23 ahora** (para que 24 salga gratis después): `DeadAGI` → `AGI`, `VALID_EXTEN` → `DIALPLAN_EXISTS`, dejar de depender de `users.conf`.
6. **MeetMe:** quitarlo de `pbx` y del módulo de conferencias de issabelPBX; solo ConfBridge.
7. **Callcenter (si se mantiene):** reemplazar `chan_agent` por miembros de cola / `app_agent_pool` (`AgentLogin`, `AgentRequest`), interpretar canales `PJSIP/`, eliminar las cadenas de canal `Agent/`, convertir `issabeldialer` en una unidad systemd.

**Salida:** la prueba de humo completa pasa con los módulos viejos en `noload`; diff del plan de marcación revisado; `sip.conf` sin uso.

## Etapa 3 — Asterisk 22 (todavía Rocky 8.10)

1. Compilar el RPM de Asterisk 22 (nuestro propio spec de la etapa 0). menuselect: `chan_pjsip`, `chan_iax2`, `res_pjsip_*`, `res_ari_*`, `app_confbridge`, `app_mixmonitor`, `cdr_adaptive_odbc`, `func_odbc`, `res_odbc`; sin `chan_sip`/`app_macro` (ya no existen).
2. Quitar el error fatal `>= 21` de `issabelPBX/framework/install_amp:1368`; extender `engine_getinfo` / las verificaciones de versión a 22 y 24.
3. Revisar cambios de eventos/campos AMI contra el dialer del callcenter y el panel (Asterisk 22 no lista cambios incompatibles en AMI, pero hay que verificar los eventos `QueueMember*`, `Bridge*`, `Agent*` con tráfico real).
4. Prueba de humo completa + prueba de carga (SIPp) sobre Asterisk 22.

**Salida:** el laboratorio corre Rocky 8.10 + PHP 8.3 + Asterisk 22 con las pruebas de humo y de carga en verde.

## Etapa 4 — Plataforma AlmaLinux 10

1. Verificar que cada dependencia RPM exista en EL10 + EPEL 10 (cyrus-imapd, hylafax, festival, fail2ban, dahdi DKMS, php-pecl-*). Decidir reemplazos para los que falten. Si hay demasiados huecos → volver a Rocky 9.
2. Actualizar todos los archivos spec: `php-mysql` → `php-mysqlnd`, `ntp` → `chrony`, quitar los requires de `/sbin/chkconfig`, condicionales `%{?el10}`, sacar del pipeline activo los árboles heredados `build/2.5`/`4.0`.
3. **Reescritura del firewall** (módulo `security`, `fwconfig`, packetbl, acciones de fail2ban): pasar de `iptables-services` + `/etc/sysconfig/iptables` a nftables (nativo) o firewalld. Mantener el modelo de reglas de `iptables.db`; cambiar solo el backend.
4. **Unidades systemd** para cada script SysV (issabeldialer, festival, portknock, generic-cloexec); actualizar sudoers y helpers privilegiados (`rchkconfig`, `ryum` → `dnf`, `netconfig` → NetworkManager `nmcli`/keyfiles).
5. Port a Python 3 de las herramientas de `endpointconfig2`.
6. Stack de correo: postfix + cyrus (o dovecot) + spamassassin; Mailman según la decisión del equipo.
7. Política de SELinux (probablemente Issabel corre hoy en permissive — decidir y documentar).
8. Nuevo kickstart/ISO o script de instalación para AlmaLinux 10 (x86_64 y x86_64_v2). Para la base instalada: Rocky 8 → Alma 8 (almalinux-deploy) → ELevate 8→9→10. Ver `05-distro-evaluation.md`.

**Salida:** instalación limpia en AlmaLinux 10 desde nuestro repositorio; pruebas de humo y de carga en verde.

## Etapa 5 — Migración de datos y puesta en producción

1. Herramienta de migración: respaldo en el servidor viejo → restauración en el nuevo. Incluye MariaDB (asterisk, asteriskcdrdb, call_center), SQLite en `/var/www/db/*.db`, archivos personalizados de `/etc/asterisk`, grabaciones, buzones de voz, audios, certificados.
2. Ejecutar como parte de la restauración la migración de base de datos de la etapa 2 (dispositivos/troncales sip → pjsip).
3. Detectar el plan de marcación personalizado de los usuarios (`extensions_custom.conf`, dialplan injection) que todavía use `Macro`/`Monitor`/`SIP/` y reportarlo — nunca reescribirlo automáticamente en silencio.
4. Piloto: un sitio de bajo riesgo, operación en paralelo y luego despliegue. Mantener el servidor viejo como reversión hasta que se apruebe el piloto.

**Salida:** el sitio piloto corre sobre el nuevo stack durante un período acordado sin regresiones.

## Etapa 6 — Asterisk 24

Cuando salga 24.2+: compilar el RPM, correr la misma batería de pruebas, aplicar el ALTER de `queue_log.time DATETIME(6)` en una ventana de mantenimiento y desplegar. Debería ser poco trabajo si se hizo el paso 5 de la etapa 2.

## Riesgos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| La reescritura Macro → Gosub rompe flujos de llamada en silencio | Llamadas mal enrutadas | Diff del plan de marcación + batería de pruebas de flujo de llamada por funcionalidad, antes y después |
| Dialer del callcenter (archivado, clases PHP4, chan_agent) | La mayor incógnita | Decidir mantener/reemplazar/eliminar en la etapa 0; si se mantiene, subproyecto dedicado |
| El issabelPBX original sigue cambiando | Conflictos de merge | Seguir los cambios del original semanalmente; enviar correcciones como PR |
| Huecos de paquetes en EL10 | Etapa 4 bloqueada | Verificar en la etapa 0; respaldo con Rocky 9 |
| Plan de marcación personalizado en sistemas en producción | Se rompe tras la actualización | Escáner previo a la actualización que reporte uso de Macro/SIP/Monitor |
| Teléfonos que dependen del comportamiento de chan_sip | Problemas de registro/NAT | Probar cada modelo de teléfono con PJSIP en la etapa 2 |
| Hoy no hay compilación propia de Asterisk | No se puede entregar 22/24 | Spec propio + CI en la etapa 0 |

## Orientación de esfuerzo (aproximada, solo para planificación)

Tamaño relativo, no estimaciones: Etapa 2 (plan de marcación) > port del callcenter > Etapa 1 (PHP) > Etapa 4 (sistema operativo/empaquetado) > Etapa 3 (compilación de Asterisk) > Etapa 5 > Etapa 6.
