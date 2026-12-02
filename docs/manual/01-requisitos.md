# Requisitos y hardware

Tlania 0.1.0-alpha.3 se instala en equipos x86-64 de 64 bits (amd64), físicos o virtuales, con
arranque UEFI (con o sin Secure Boot) o BIOS. La ISO instala sin conexión a Internet. Es una
prueba de concepto, no apta para producción.

## Resumen

| Elemento | Probado (medido en QEMU) |
|---|---|
| CPU | x86-64-v1 o más reciente, 2 núcleos (cualquier procesador de 64 bits de Intel o AMD; no hace falta AVX ni AVX2) |
| Memoria | 4 GB |
| Disco | 20 GB (el instalador borra el disco elegido) |
| Firmware | UEFI, UEFI con Secure Boot o BIOS |
| Red | Ninguna durante la instalación desde la ISO; una interfaz con salida a Internet para las actualizaciones |

Las pruebas de instalación cuyos resultados se dan aquí se hicieron en máquinas virtuales QEMU/KVM
con 2 vCPU, 4 GB de memoria y un disco virtual de 20 GB. La versión candidata que se publica se
probó además en las máquinas virtuales del laboratorio, incluida una fila en un procesador físico
x86-64-v2 (ver [CPU](#cpu) y
[Límites conocidos](15-limites-conocidos.md#validación-de-esta-versión)). Medido en QEMU:

- Memoria: con la central en marcha quedan unos 3 GB disponibles de los 4 GB (`MemAvailable`),
  también durante 30 minutos de llamadas de prueba.
- Disco: después de la instalación y el primer arranque, el disco virtual ocupaba 3,46 GiB; después
  de las pruebas completas y de 30 minutos de llamadas, 3,92 GiB.

Para una central en servicio, dimensione la memoria y el disco según el número de llamadas
simultáneas, de grabaciones y de buzones de correo.

## CPU

Tlania usa el sistema base de Debian 13 amd64, que funciona en cualquier procesador x86-64, y
compila Asterisk sin instrucciones específicas de un modelo de CPU. Por eso basta un procesador
x86-64-v1 o más reciente: funciona también en procesadores antiguos y en máquinas virtuales con
un tipo de CPU genérico.

Medido en QEMU, con BIOS, UEFI y UEFI con Secure Boot:

| Tipo de CPU de QEMU | Nivel | Resultado |
|---|---|---|
| `qemu64` | x86-64-v1 (ningún nivel por encima del básico) | la instalación y las comprobaciones del sistema pasan |
| `Nehalem` | x86-64-v2 (sin v3) | la instalación y las comprobaciones del sistema pasan |
| `host` (la CPU del equipo de pruebas) | — | la instalación y todas las pruebas pasan |

Las filas `qemu64` y `Nehalem` emulan el nivel de CPU. En un procesador físico x86-64-v2 (máquinas
virtuales del laboratorio con el tipo de CPU `host`, con BIOS y con UEFI), la instalación desde la
ISO de la versión candidata, las comprobaciones del sistema, las páginas web y la batería de
pruebas pasaron.

## Red y puertos

Después de la instalación, la central usa estos puertos. Los que abre el firewall de Tlania por
defecto se listan en [Firewall](09-firewall-fail2ban-portknock.md#puertos-definidos-por-defecto).

| Servicio | Puertos |
|---|---|
| SSH | TCP 22 |
| Web (administración, webmail) | TCP 80, 443 |
| SIP | UDP 5004-5082, TCP 5060, TLS 5061 |
| RTP (audio) | UDP 10000-20000 |
| WebRTC | TCP 8088-8089 |
| IAX2 | UDP 4569 |
| XMPP (chat) | TCP 5222 |
| Correo | TCP 25, 110, 143, 993, 995 y 587 (envío autenticado) |

## Hardware de telefonía

Para conectar líneas analógicas use una pasarela SIP (por ejemplo una Grandstream GXW410x, ver
[Troncales](12-troncales.md)). El soporte de tarjetas de telefonía con DAHDI es experimental: una
tarjeta analógica (Digium TDM410) se detecta y se configura, pero no se ha probado ninguna llamada
ni ninguna tarjeta digital (E1/T1); ver
[Límites conocidos](15-limites-conocidos.md#dahdi-en-010-alpha).
