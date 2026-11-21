# 05 — Evaluación de distribuciones Linux

Fecha: 2026-11-14. Evaluación documental (sin instalar nada): listados reales de repositorios (Rocky 9.8/10.2 BaseOS/AppStream/CRB, EPEL 9/10, Debian/Ubuntu madison), páginas oficiales de ciclo de vida y código fuente de Asterisk 24.0.0. Lo marcado **no verificado** no pudo confirmarse en fuente primaria.

> **Decisión final (2026-11-14): AlmaLinux 10.** Con hardware moderno e instalación desde cero, Debian 13 y Alma 10 quedaron en empate técnico (sección 9). El equipo eligió Alma 10 porque conserva el empaquetado RPM y el código pensado para EL (menos trabajo) y por la estabilidad de una sola versión hasta 2035.

## 1. Veredicto

| Puesto | Distribución | Puntaje | Cuándo elegirla |
|---|---|---|---|
| 1 | **AlmaLinux 10** (variante x86_64_v2 para equipos viejos) | **81/100** | Recomendada para este proyecto: conserva los 55 spec RPM, tiene ruta de actualización en sitio para la base instalada, soporta CPUs sin AVX2 y dura hasta 2035. |
| 2 | **Debian 13 (trixie)** | 78/100 | La mejor base técnica genérica para una PBX (más paquetes, PHP 8.4, hacia donde van FreePBX 18 e Incredible PBX). Elegirla si el equipo acepta reempaquetar todo a `.deb` y reinstalar. |
| 3 | AlmaLinux / Rocky 9 | 77/100 | El menor esfuerzo, pero PHP tope 8.3 y el soporte activo termina en 2027-05. Solo como escalón temporal. |
| 4 | Ubuntu 26.04 LTS | 70/100 | Viable, pero PHP 8.5 se pasa del objetivo 8.3/8.4 y no hay precedente PBX. |
| 5 | Ubuntu 24.04 LTS | 69/100 | PHP 8.3, DAHDI viejo (2.11). |
| 6 | Rocky Linux 10 | 62/100 | Igual que Alma 10 en paquetes, pero **solo x86-64-v3** y sin actualización en sitio. |
| 7 | Oracle Linux 10 / CentOS Stream 10 | — | Descartadas: solo v3; Stream es rolling y termina en 2030. |

**Cambio respecto a `03-target-decision.md`:** la recomendación pasa de "Rocky/Alma 10" a **AlmaLinux 10** específicamente, por dos hallazgos nuevos: Rocky 10 exige CPUs con AVX2 y ELevate dejó de soportar Rocky.

## 2. Versiones de cada distribución

| Componente | Alma/Rocky 10 | Alma/Rocky 9 | Debian 13 | Ubuntu 24.04 | Ubuntu 26.04 |
|---|---|---|---|---|---|
| Kernel | 6.12.0 (parcheado RH) | 5.14 | 6.12.107 (backports hasta 7.2) | 6.8 (HWE 6.14/6.17) | 7.0 |
| CPU mínima | v3 (AVX2); **Alma ofrece v2** | v2 | v1 (cualquier x86-64) | v1 | v1 |
| PHP | **8.3.36** + 8.4.27 | 8.3 máx. | **8.4** | 8.3 | 8.5 |
| MariaDB | 10.11.18 | 10.5 (+11.8 módulo) | 11.8.6 | 10.11.14 | — |
| OpenSSL | 3.5.5 | 3.5.8 | 3.5.7 | 3.0.13 | 3.5.5 |
| GCC | 14 | 11 | 14 | 13 | 15 |
| glibc | 2.39 | 2.34 | 2.41 | 2.39 | — |
| Python 3 | 3.12 (+3.14) | 3.9 (+3.14) | 3.13 | 3.12 | — |
| Red | Solo NetworkManager keyfiles | NetworkManager | ifupdown | netplan | netplan |
| Seguridad | SELinux enforcing | SELinux | AppArmor | AppArmor | AppArmor |
| Asterisk empaquetado | ninguno | 18.26 (EPEL) | ninguno (22.10 solo en sid) | 20.6 | 22.5 |

Como Asterisk se compila con RPM/DEB propio, que la distribución no lo empaquete no es un problema.

## 3. Ciclo de vida

| Distribución | Soporte gratuito | Extendido |
|---|---|---|
| AlmaLinux 10 | Activo hasta 2030-05-31, seguridad hasta **2035-05-31** | — |
| Rocky 10 | 2035-05-31 | — |
| Alma/Rocky 9 | Alma: activo hasta 2027-05-31, seguridad hasta 2032-05-31 | — |
| Debian 13 | Regular hasta 2028-08-09, LTS hasta **2030-06-30** | ELTS (Freexian, pago, subconjunto amd64) hasta 2035-06-30 |
| Ubuntu 24.04 | Estándar hasta 2029-05 | ESM (Ubuntu Pro) hasta 2034-05 |
| Ubuntu 26.04 | Estándar hasta 2031-05 | ESM hasta 2036-05 |

Fuentes: https://wiki.almalinux.org/release-notes/, https://endoflife.date/rocky-linux, https://www.debian.org/releases/, https://www.freexian.com/lts/extended/docs/debian-13-support/, https://ubuntu.com/about/release-cycle.

## 4. Paquetes que necesita Issabel

✅ disponible · ⚠️ disponible con cambios · ❌ no existe (hay que empaquetarlo o reemplazarlo)

| Paquete | EL10 + EPEL10 | EL9 + EPEL9 | Debian 13 | Ubuntu 24.04 |
|---|---|---|---|---|
| postfix / cyrus-imapd | ✅ 3.8 / 3.8 | ✅ 3.5 / 3.4 | ✅ 3.10 / 3.10 | ✅ |
| dovecot | ✅ 2.3 | ✅ 2.3 | ⚠️ 2.4 (nuevo formato de config) | ✅ 2.3 |
| spamassassin | ✅ EPEL | ✅ | ✅ | ✅ |
| mailman | ❌ | ⚠️ mailman3 | ⚠️ mailman3 | ⚠️ mailman3 |
| hylafax / iaxmodem | ❌ / ❌ | ❌ / ❌ | ✅ 6.0.7 / ✅ | ✅ / ✅ |
| festival | ❌ | ✅ | ✅ | ✅ |
| fail2ban / nftables / firewalld | ✅ | ✅ | ✅ | ✅ |
| iptables-services | ❌ (ni en EPEL) | ⚠️ solo EPEL | ⚠️ iptables-persistent | ⚠️ |
| dahdi | ❌ | ⚠️ solo tools | ✅ **dahdi-dkms 3.1 parcheado** | ⚠️ 2.11 viejo |
| libpri / libss7 / spandsp | ❌ / ✅ / ✅ | ✅ | ✅ | ✅ |
| php-imap | ❌ | ❌ | ❌ (solo PECL experimental) | ✅ 8.3 |
| php-geoip | ❌ | ❌ | ❌ | ❌ |
| PEAR DB | ❌ | ❌ | ✅ 1.12.2 | ✅ 1.11 |
| Smarty | ⚠️ solo smarty4 | ✅ 3.1 + 4 | ✅ 3.1 + 4 | ✅ |
| PHPMailer / TCPDF / SimplePie | ❌ / ❌ / ❌ | ❌ | ✅ 6.9 / 6.9 / 1.5 | ✅ |
| jpgraph | ❌ | ❌ | ❌ | ❌ |
| unixODBC / ODBC MariaDB | ✅ | ✅ | ✅ | ✅ |
| sox / lame / mpg123 | ✅ | ✅ | ✅ | ✅ |
| uw-imap / c-client | ❌ | — | ❌ | ✅ |

**Huecos por distribución:**

- **EL10:** fax (hylafax, iaxmodem), festival, dahdi, libpri, mailman, librerías PHP (PEAR DB, PHPMailer, TCPDF, SimplePie, jpgraph), iptables-services, c-client. Unos 12 paquetes a empaquetar o reemplazar.
- **Debian 13:** php-imap, geoip, jpgraph. Unos 3.
- **En todas:** php-geoip está muerto, así que hay que usar MaxMind GeoIP2 vía composer. Las librerías PHP pueden ir con composer en cualquier distribución, lo que reduce mucho la desventaja de EL10.

## 5. Evaluación contra Asterisk 24.0.0

- **Versiones vigentes:** 24.0.0, 22.12.0, 23.6.0 y 20.22.0 se publicaron el 2026-11-05.
- **Dependencias mínimas:** `configure.ac` exige OpenSSL ≥ 1.1.0. Asterisk trae incluidos pjproject 2.17, jansson 2.15.1 y libjwt 1.15.3. **Todas las candidatas cumplen.**
- **`install_prereq`** es idéntico en 22.12.0 y 24.0.0, y solo distingue familia Debian o familia RedHat:
  - EL10: con `--skip-broken` omite en silencio `uw-imap-devel`, `iksemel-devel`, `libresample-devel`, `mysql-devel`, `gmime-devel` y `jack-devel`. El núcleo de dependencias está disponible activando CRB y EPEL.
  - Debian 13: pide `libc-client2007e-dev`, `libmysqlclient-dev`, `libsrtp0-dev` y `libgmime-2.6-dev`, que no existen en trixie. No se verificó si aptitude aborta por eso.
  - **Conclusión:** en ninguna sirve tal cual. Hay que mantener una lista propia de dependencias de compilación en el spec o en el control del paquete.
- **Problemas de compilación conocidos:**
  - pjproject incluido falla con OpenSSL 4 (Ubuntu 26.10). Se corrige en **24.1.0** ([#2267](https://github.com/asterisk/asterisk/issues/2267)). No afecta a EL10, Debian 13 ni Ubuntu 26.04, que traen OpenSSL 3.5.
  - Errores de const con GCC 15, ya corregidos ([#2042](https://github.com/asterisk/asterisk/pull/2042)). Solo tocan a Ubuntu 26.04.
  - No hay issues específicos de compilación en EL10 o trixie.
- **DAHDI con kernel 6.12** (EL10 y Debian 13): dahdi-linux 3.4.0 no compila; la rama master sí, y está probada en Rocky 10. Debian ya trae dahdi-dkms parcheado.
  - Fuentes: https://community.asterisk.org/t/release-of-dahdi-linux-complete-for-linux-kernel-6-12/109853, https://community.asterisk.org/t/dahdi-linux-complete-3-4-0-make-error/110066
- **BUILD_NATIVE:** si se compila en un servidor v3 con `-march=native`, los binarios fallan en equipos v2. Hay que desactivarlo en el empaquetado.
- **Usar Asterisk 24.1.0 o posterior** cuando salga, por las correcciones de compilación.

## 6. Evidencia de rendimiento

| Comparativa | Resultado | Fuente |
|---|---|---|
| Rocky 10 vs Alma 10 vs RHEL 10 | Sin diferencias significativas | https://www.phoronix.com/review/almalinux-10-rocky-linux-10 |
| Ubuntu amd64v3 vs amd64 (v1) | v3 gana en la mayoría, incluido OpenSSL; mejora notable en hardware de gama baja (cifra exacta no verificada) | https://www.phoronix.com/review/ubuntu-2610-amd64v3 |
| Debian 13 vs Ubuntu 26.04 | Ubuntu gana algunas pruebas de Python/Erlang | https://www.phoronix.com/review/framework-laptop-13-pro-linux/9 |
| Asterisk/PJSIP con SIPp por distribución | **No existe ninguna publicada.** Los cuellos de botella reportados son los buffers UDP y la transcodificación, no la distribución | https://community.asterisk.org/t/asterisk-performance-problem-on-centos-7-virtual-machine-udp-socket-buffer-gets-overflowed/77903 |

**Conclusión:** el rendimiento de Asterisk no es un criterio que diferencie a las candidatas. Las diferencias de v2 contra v3 son pequeñas frente al costo del RTP y la transcodificación. La decisión se toma por soporte, hardware, paquetes y esfuerzo de migración.

## 7. Ventajas y desventajas

### AlmaLinux 10

**Ventajas**
- Conserva los 55 spec, la CI RPM, las rutas `/etc/sysconfig` y los helpers `rpm`/`dnf`: el código de Issabel ya está pensado para EL.
- Variante **x86_64_v2** con EPEL recompilado y soporte prometido por 10 años: funciona en appliances Atom/Celeron sin AVX2.
- **Actualización en sitio** para clientes existentes: Rocky 8 → Alma 8 (almalinux-deploy, no verificado para 2026) → ELevate 8→9→10.
- PHP 8.3 base + 8.4 en paralelo; soporte de seguridad hasta 2035 sin costo.
- CRB activado por defecto desde 10.1.

**Desventajas**
- Unos 12 paquetes a empaquetar o reemplazar (fax, festival, dahdi, libpri, mailman, librerías PHP).
- Sin iptables-services: el firewall de Issabel debe pasar a nftables o firewalld.
- Sin ifcfg: `netconfig` debe reescribirse para NetworkManager.
- SELinux enforcing: hay que escribir políticas para Asterisk, httpd y los spools de fax.
- Poco precedente de otras PBX en EL10.
- Soporte activo hasta 2030; de ahí a 2035, solo seguridad.
- Rebuild v2 de EPEL mantenido por Alma: no verificado que esté al día en 2026.

### Debian 13

**Ventajas**
- La mayor cobertura de paquetes para este stack: fax, festival, dahdi-dkms parcheado, PEAR DB, PHPMailer 6, TCPDF, SimplePie.
- PHP 8.4 nativo; corre en cualquier CPU x86-64.
- Ecosistema PBX activo: FreePBX 18 e Incredible PBX 2026 apuntan a Debian 13.
- `apt full-upgrade` entre versiones de Debian es un procedimiento maduro.
- Es donde ya hay trabajo comunitario de Issabel (issabel-debian).

**Desventajas**
- Reempaquetar todo a `.deb` y reescribir las rutas EL (`/etc/sysconfig`, `rpm -q`, `yum`, `chkconfig`).
- No hay actualización en sitio desde Rocky 8: hay que reinstalar y migrar los datos de cada cliente.
- El soporte regular termina en **2028-08**; LTS gratis hasta 2030; hasta 2035 solo ELTS pago.
- Dovecot 2.4 con nueva sintaxis; MariaDB 11.8 es un salto grande desde 10.x.
- Sin php-imap (afecta a email_admin).

### AlmaLinux / Rocky 9

**Ventajas**
- El menor cambio desde Rocky 8: tiene iptables-services en EPEL, festival, libpri, dahdi-tools y Smarty 3.
- Kernel 5.14 sin problemas para DAHDI; corre en CPUs v2.

**Desventajas**
- PHP tope 8.3, cuyos streams terminan en 2029-05.
- Soporte activo de Alma 9 hasta 2027-05.
- Obliga a una segunda migración pronto.

### Rocky Linux 10

**Ventajas**
- Igual que Alma 10 en paquetes y fechas.

**Desventajas**
- **Exige CPUs con AVX2 (x86-64-v3):** no arranca en equipos viejos ("Fatal glibc error: CPU does not support x86-64-v3", https://access.redhat.com/solutions/7066628).
- ELevate retiró el soporte de Rocky el 2025-11-03: no hay actualización en sitio (https://almalinux.org/elevate/).

### Ubuntu 24.04 / 26.04

**Ventajas**
- Soporte largo con ESM (2034 / 2036); corren en cualquier CPU.
- 24.04 todavía tiene php-imap.

**Desventajas**
- Mismo costo de reempaquetado que Debian, con menos precedente PBX.
- 24.04 trae DAHDI 2.11 viejo.
- 26.04 trae PHP 8.5 (fuera del objetivo) y GCC 15.
- ESM requiere Ubuntu Pro.

## 8. Matriz de puntaje

Escala 1–5 por criterio, ponderada a 100. Los pesos reflejan este proyecto, no una PBX genérica.

| Criterio (peso) | Alma 10 | Debian 13 | Alma/Rocky 9 | Ubuntu 26.04 | Ubuntu 24.04 | Rocky 10 |
|---|---|---|---|---|---|---|
| Esfuerzo de migración desde el Issabel actual (25) | 5 | 2 | 5 | 2 | 2 | 3 |
| Cobertura de paquetes (20) | 2 | 5 | 3 | 4 | 4 | 2 |
| Soporte gratuito (15) | 5 | 3 | 3 | 5 | 4 | 5 |
| Compatibilidad de hardware (15) | 5 | 5 | 5 | 5 | 5 | 2 |
| PHP objetivo 8.3/8.4 (10) | 5 | 5 | 3 | 3 | 3 | 5 |
| Precedente en la comunidad PBX (10) | 2 | 5 | 3 | 2 | 3 | 2 |
| Compilación de Asterisk 24 (5) | 4 | 4 | 4 | 4 | 4 | 4 |
| **Total** | **81** | **78** | **77** | **70** | **69** | **62** |

**Sensibilidad:** si el peso de "esfuerzo de migración" baja de 25 a 15 y esos 10 puntos pasan a "cobertura de paquetes", gana Debian 13 (84 contra 75). La elección entre las dos finalistas depende, en el fondo, de cuánto pesa conservar el empaquetado RPM y la ruta de actualización en sitio para la base instalada de clientes.

## 9. Lo que el equipo debe confirmar antes de cerrar la decisión

1. **Hardware de los clientes:** ✅ **Resuelto (2026-11-14): hardware moderno, con AVX2.** No hace falta la variante x86_64_v2. Recalculado: Alma 10 81, Debian 13 78, Rocky 10 **71** (antes 62, ya no la penaliza el hardware). Alma 10 sigue primera porque Rocky 10 no tiene actualización en sitio (ELevate no la soporta).
2. **Actualización en sitio:** ✅ **Resuelto (2026-11-14): toda instalación será desde cero** (reinstalación + migración de datos). La ruta ELevate deja de ser una ventaja: "esfuerzo de migración" baja de 5 a 4 para Alma 10 y Alma/Rocky 9 (siguen conservando RPM y el código pensado para EL) y sube de 3 a 4 para Rocky 10. Debian 13 se mantiene en 2 (reempaquetado a `.deb`).

   | Con hardware moderno + instalación desde cero | Distribución | Instalador (doc 06) | Combinado |
   |---|---|---|---|
   | **Debian 13** | **78** | 86 | **80.4** |
   | Alma/Rocky 9 | 72 | 97 | 79.5 (solo prototipo) |
   | AlmaLinux 10 | 76 | 86 | 79.0 |
   | Rocky 10 | 76 | 83 | 78.1 |
   | Ubuntu 24.04 | 69 | 55 | 64.8 |
   | Ubuntu 26.04 | 70 | 46 | 62.8 |

   **Empate técnico** entre Debian 13 y AlmaLinux 10 (1.4 puntos). Lo que desempata ya no son los números, sino la estrategia: Debian = mejor cobertura de paquetes y ecosistema PBX (FreePBX 18), a cambio de reescribir el empaquetado y renovar la versión cada ~2 años (`apt full-upgrade`); Alma 10 = conservar RPM y una sola versión hasta 2035, a cambio de empaquetar ~12 paquetes que faltan.
3. **Fax y placas de telefonía:** ¿se usan hylafax o placas DAHDI? En EL10 implican empaquetarlos uno mismo; en Debian ya vienen.
