# 03 — Decisión de plataforma destino

## Asterisk: primero 22 LTS, después 24 LTS

| Opción | Ventajas | Desventajas |
|---|---|---|
| **22 LTS** (recomendado ahora) | 2 años de correcciones acumuladas; soporte completo hasta 2028-10; sin eliminaciones adicionales respecto a 21 | Fin de vida en 2029-10, así que más adelante hará falta otra actualización |
| 24 LTS | Soporte hasta 2031-10 | Tiene 9 días (24.0.0); además exige corregir lo eliminado en Asterisk 23 (`DeadAGI`, `VALID_EXTEN`, `users.conf`) |

**Recomendación:** desarrollar contra 22, pero corregir en la misma pasada lo eliminado en Asterisk 23, para que el código funcione en ambas. Pasar producción a 24 cuando salga 24.2+ y supere la misma batería de pruebas. Saltarse 21 y 23 (versiones estándar, ya en fin de vida / solo seguridad).

## PHP: 8.3, probado hasta 8.4

- 8.2: el soporte de seguridad oficial termina el 2026-12-31. No es un destino válido.
- **8.3**: stream base de EL10 (con soporte durante la vida de la entrada AppStream), stream en EL9. Soporte oficial hasta 2027-12.
- 8.4: versión por defecto en Debian 13, stream en EL9/EL10. Requiere `php-imap` desde PECL.

**Recomendación:** dejar el código limpio en 8.3 y 8.4 (matriz de CI con ambas). Desplegar 8.3 en EL10 (stream base, menor fricción). Tomar 8.4 como el siguiente paso.

## Sistema operativo

| Opción | Soporte | PHP | Ventajas | Desventajas |
|---|---|---|---|---|
| **AlmaLinux 10** (recomendado; Rocky 10 exige AVX2) | 2035-05 | 8.3 base, 8.4 | Soporte más largo; conserva los 55 archivos spec y el pipeline RPM; misma familia que el equipo ya conoce | El salto más grande desde EL8 (sin ifcfg, iptables-services obsoleto, paquetes posiblemente ausentes en EPEL 10 — hay que verificar) |
| Rocky/Alma 9 | 2032-05 | streams 8.2/8.3/8.4 (hasta 2029-05) | Más maduro, EPEL 9 está completo | 3 años menos; los streams de PHP terminan en 2029-05, antes que el sistema |
| Debian 13 | 2030-06 (LTS) | 8.4 | Ya existe trabajo comunitario de Issabel en Debian; el ecosistema FreePBX es Debian | Reempaquetar todo como `.deb`; reescribir todas las rutas de código con `/etc/sysconfig`, `rpm -q`, `yum`; el soporte más corto |
| Quedarse en Rocky 8.10 | 2029-05 | stream 8.2 | Cero trabajo de sistema operativo | Solo posterga el problema; de todos modos hay que salir de EL8 antes de 2029 |

**✅ Decisión del equipo (2026-11-14): AlmaLinux 10 (x86_64).** El hardware de los clientes es moderno (con AVX2) y toda instalación será desde cero. Con eso, Debian 13 y Alma 10 quedaron en empate técnico (80.4 contra 79.0, ver `05-distro-evaluation.md` sección 9), y el equipo eligió Alma 10 porque ahorra trabajo (conserva los 55 spec RPM y el código pensado para EL) y por la estabilidad de una sola versión con soporte hasta 2035. El entorno de pruebas base está en `docker/`.

**Recomendación original:** AlmaLinux 10, con su variante x86_64_v2 para equipos sin AVX2. Rocky 10 no es intercambiable: exige CPUs x86-64-v3 y ELevate ya no la soporta. Evaluación completa, versiones y matriz de puntaje en [05-distro-evaluation.md](05-distro-evaluation.md).

**Alternativa:** Debian 13, si el equipo acepta reempaquetar a `.deb` y reinstalar (78/100 contra 81/100; gana si pesa más la cobertura de paquetes que conservar RPM). La verificación de EPEL 10 ya se hizo: faltan fax, festival, dahdi, libpri, mailman y las librerías PHP — ver `05-distro-evaluation.md` sección 4.

## Fuera de alcance explícito (requiere decisión del equipo)

- **Mailman 2**: Python 2, muerto. Propuesta: eliminar la función de listas de correo o hacerla opcional con Mailman 3.
- **Callcenter**: archivado en el proyecto original. Las opciones son (a) portarlo (el mayor esfuerzo de un solo módulo), (b) reemplazarlo por un dialer externo, (c) eliminarlo. Es una decisión de producto.
- **Dispositivos chan_sip**: tras la migración todas las extensiones/troncales pasan a PJSIP. Los teléfonos que solo funcionaban gracias a particularidades de chan_sip deben volver a probarse.
- **MeetMe, chan_skinny, chan_mgcp, Monitor()**: eliminados, no se portan.
