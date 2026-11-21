# 02 — Investigación externa

Datos al 2026-11-14. Lo marcado como **no verificado** no pudo confirmarse con una fuente primaria.

## 1. Ciclo de vida de Asterisk

Fuente: https://docs.asterisk.org/About-the-Project/Asterisk-Versions/

| Serie | Tipo | Lanzamiento | Solo seguridad desde | Fin de vida | Estado hoy |
|---|---|---|---|---|---|
| 18 | LTS | 2020-10-20 | 2024-10-20 | 2025-10-20 | Fin de vida |
| 20 | LTS | 2022-10-19 | 2026-10-19 | 2027-10-19 | Solo correcciones de seguridad |
| 21 | Estándar | 2023-10-18 | 2025-10-18 | 2026-10-18 | Fin de vida |
| **22** | **LTS** | 2024-10-16 | 2028-10-16 | 2029-10-16 | Soporte completo |
| 23 | Estándar | 2025-10-15 | 2026-10-15 | 2027-10-15 | Solo correcciones de seguridad |
| **24** | **LTS** | 2026-11-05 | 2030-10-15 | 2031-10-15 | Soporte completo, 9 días de antigüedad |

- LTS = 4 años de soporte completo + 1 año de correcciones de seguridad.
- Release 24.0.0 en GitHub: 2026-11-05 (https://github.com/asterisk/asterisk/releases/tag/24.0.0). El anuncio en asterisk.org devolvió HTTP 403 (**no verificado** ahí).

## 2. Eliminaciones en Asterisk y notas de actualización

Obsolescencia de módulos: https://docs.asterisk.org/Development/Asterisk-Module-Deprecations/

| Módulo | Obsoleto en | Eliminado en |
|---|---|---|
| `chan_sip` | 17 | **21** |
| `app_macro` | 16 | **21** |
| `res_monitor` (`Monitor()`) | 16 | **21** |
| `chan_skinny`, `chan_mgcp`, `chan_alsa`, `res_pktccops`, `app_osplookup` | 19 | **21** |
| `app_mysql`, `cdr_mysql` | 1.8 | 19 |
| `app_meetme` | 19 | Eliminación **pausada**; todavía se distribuye, obsoleto |

### Asterisk 21 (https://docs.asterisk.org/Asterisk_21_Documentation/WhatsNew/, ChangeLog-21.0.0)

- Eliminadas `ImportVar`, `SetAMAFlags`; eliminadas `NoCDR` y `ResetCDR(e)`.
- Eliminadas las opciones de grabación `w`/`W` de Queue (usar MixMonitor); Queue ya no puede ejecutar una Macro en el canal llamado.
- Eliminado Dial `M()` (usar `U()` con Gosub); desaparece `MACRO_CONTEXT`; ccss y voicemail solo admiten Gosub.
- SLA pasó de app_meetme a app_sla; `users.conf` obsoleto; el bind SSL de `http.conf` pasa a llamarse TLS.

### Asterisk 22 (https://raw.githubusercontent.com/asterisk/asterisk/releases/22/ChangeLogs/ChangeLog-22.0.0.md)

- Sin eliminaciones, sin cambios incompatibles en AMI/ARI.

### Asterisk 23 (https://raw.githubusercontent.com/asterisk/asterisk/releases/23/ChangeLogs/ChangeLog-23.0.0.md)

- Eliminado `users.conf`; eliminado `DeadAGI` (usar `AGI`); eliminado `QUEUE_MEMBER_COUNT`; eliminado `VALID_EXTEN` (usar `DIALPLAN_EXISTS`).
- MusicOnHold elimina `random` / `application=r`; voicemail elimina `maxmessage`/`minmessage`.
- Cambió la semántica de actualización de variables de plantilla (puede afectar configuración escrita por AMI).

### Asterisk 24 (https://raw.githubusercontent.com/asterisk/asterisk/releases/24/ChangeLogs/ChangeLog-24.0.0.md)

- Sin eliminaciones. `queue_log.time` en MySQL/MariaDB pasa a `DATETIME(6)` (el ALTER puede bloquear tablas grandes).

**Consecuencia:** el código que funcione en Asterisk 22 solo necesita los cambios de Asterisk 23 indicados arriba para funcionar en 24.

## 3. Ciclo de vida de PHP

Fuente: https://www.php.net/supported-versions.php

| Rama | Soporte activo hasta | Soporte de seguridad hasta |
|---|---|---|
| 8.1 | — | 2025-12-31 (fin de vida) |
| 8.2 | 2024-12-31 | **2026-12-31** |
| 8.3 | 2025-12-31 | 2027-12-31 |
| 8.4 | 2026-12-31 | 2028-12-31 |
| 8.5 | 2027-12-31 | 2029-12-31 |

Los paquetes de las distribuciones (AppStream de RHEL, Debian) siguen recibiendo parches de seguridad del proveedor más allá de las fechas oficiales de PHP.

Cambios incompatibles relevantes:

- **8.0** (https://www.php.net/manual/en/migration80.incompatible.php): se eliminan `each`, `create_function`, `__autoload`, magic quotes; se elimina la sintaxis `$a{0}`; los constructores PHP4 ya no se invocan; `0 == "foo"` es falso; muchas advertencias pasan a `TypeError`; PDO lanza excepciones por defecto; los ternarios anidados requieren paréntesis.
- **8.1**: `strftime` obsoleto.
- **8.2** (https://www.php.net/manual/en/migration82.deprecated.php): obsoletos propiedades dinámicas, `utf8_encode/decode`, `"${var}"`.
- **8.4** (https://www.php.net/manual/en/migration84.deprecated.php): obsoletos los parámetros nullable implícitos, `E_STRICT`, `mysqli_ping`; **ext/imap sale del núcleo y pasa a PECL**.

Smarty:

- Smarty 5 soporta PHP 7.2–8.5 (https://github.com/smarty-php/smarty).
- Smarty 4 soporta PHP 8 hasta 8.3 (4.3.4+); soporte para PHP 8.4 **no verificado**. Las etiquetas `{php}` no existen desde Smarty 3.1 sin BC.
- Smarty 3.1 no tiene soporte oficial para PHP 8 (**no verificado**, inferido).

## 4. Sistemas operativos

| Sistema | Fin de vida | PHP disponible | Notas |
|---|---|---|---|
| Rocky/Alma 8 | 2029-05-31 | 7.4 base, **stream 8.2 hasta 2029-05** | 8.10 es la última versión menor; 8.8 ya no tiene soporte (hay que estar en 8.10). |
| Rocky/Alma 9 | 2032-05-31 | 8.0 base, streams 8.2 / 8.3 / 8.4 (hasta 2029-05) | Sin Python 2. |
| Rocky/Alma 10 | 2035-05-31 | **8.3 base**, stream 8.4 | Eliminado sendmail; ipset e iptables-nft-services obsoletos en 10.1; desaparecen los archivos de red ifcfg. |
| Debian 12 | LTS hasta 2028-06-30 | 8.2 | El soporte de seguridad regular terminó el 2026-06-10. |
| Debian 13 | 2028-08-09 (+LTS hasta 2030-06-30) | **8.4** | |

Fuentes: https://wiki.rockylinux.org/rocky/version, https://wiki.almalinux.org/release-notes/, https://access.redhat.com/support/policy/updates/rhel-app-streams-life-cycle, https://wiki.debian.org/LTS, https://packages.debian.org/trixie/php, https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/10.1_release_notes/deprecated-packages.

**No verificado:** la lista exacta de paquetes eliminados en EL10 (el apéndice de Red Hat devolvió 403) — revisar `cyrus-imapd`, `iptables-services`, `mod_php`, `hylafax`, `festival` en EL10 + EPEL 10 antes de comprometerse. El repositorio Remi soporta EL8/9/10 (https://rpms.remirepo.net/); no se verificó la lista de versiones de PHP por sistema.

**Importante para el servidor actual:** Rocky 8.8 no es una versión menor con soporte. Actualizar a 8.10 ya, independientemente de este proyecto.

## 5. Estado del proyecto Issabel original

- La organización **IssabelFoundation** está activa (https://github.com/IssabelFoundation): issabelPBX con push el 2026-11-13, system 2026-10-27, security 2026-10-21, framework 2026-10-08. **callcenter está archivado.**
- Commits de issabelPBX: "Deprecate SIP on asterisk 22, not 20" (2025-04-08), "Add user_eq_phone to pjsip trunks..." (2026-04-17).
- framework 2026-07-31: "Fix CRITICAL vulnerability due to a leaked and hardcoded key that allowed call originations…". **Verificar que producción tenga esta corrección.**
- Existe la rama `6` de framework ("add spec for 6", 2026-08-10), pero sigue apuntando a `php` sin versión + Smarty 3. **No se encontró ninguna versión oficial para PHP 8, EL9/10 ni Debian.**
- Instaladores comunitarios para Debian (ninguno oficial): `rojasrjosee/issabel-debian` (PHP 7.4, Asterisk certified 16), `guilhermeleao11/IssabelDebian` (Debian 12, Asterisk 20).
- La organización de GitHub `ISSABELPBX` (remoto de `issabel-debian` y `panel-issabel5` aquí) devolvió 404 desde la API — **no verificado** si fue renombrada o hecha privada.

## 6. Referencia: cómo hizo FreePBX la misma migración

FreePBX comparte origen con issabelPBX (fork de FreePBX 2.x), así que su camino es el precedente más cercano.

- FreePBX 17: GA el 2024-08-02, solo Debian 12, PHP 8.2, Asterisk 21 por defecto, solo chan_pjsip (https://sangomakb.atlassian.net/wiki/spaces/FP/pages/222101505).
- El código de chan_sip se mantiene pero requiere Asterisk ≤ 20 (https://sangomakb.atlassian.net/wiki/spaces/FP/pages/242581508).
- Método Macro → Gosub (https://sangomakb.atlassian.net/wiki/spaces/FP/pages/10092807):
  - renombrar `macro-X` a `sub-X`,
  - dejar un stub en el contexto viejo que registra una advertencia de obsolescencia y salta al nuevo,
  - el generador emite `ext_gosub(1,'s','sub-X',args)`; `${ARGn}` se mantiene, `${MACRO_EXTEN}`/`${MACRO_CONTEXT}` deben reemplazarse.
- El plan de marcación personalizado de los usuarios que usaba Macro tuvo que reescribirse a mano (https://community.freepbx.org/t/no-application-macroexit/105466).

## 7. Técnicas de migración

- **chan_sip → PJSIP:** `contrib/scripts/sip_to_pjsip/sip_to_pjsip.py` convierte configuraciones básicas (https://docs.asterisk.org/Configuration/Channel-Drivers/SIP/Configuring-res_pjsip/Migrating-from-chan_sip-to-res_pjsip/). En Issabel el **generador** debe escribir PJSIP; el script solo sirve como verificación, y la conversión real es una migración en la base de datos de dispositivos/troncales de tecnología `sip` a `pjsip`.
- **Macro → Gosub:** el método de FreePBX descrito arriba. `MacroExit` → `Return`, Dial `M()` → `U()`.
- **MeetMe → ConfBridge:** Issabel ya usa ConfBridge por defecto; eliminar la ruta MeetMe y la interfaz MeetMe del módulo `pbx`.
- **Monitor → MixMonitor:** reemplazar `Monitor`/`StopMonitor` por `MixMonitor`/`StopMixMonitor`; la grabación de Queue solo vía MixMonitor.
