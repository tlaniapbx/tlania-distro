# Requisitos y hardware

Tlania 0.1.0-alpha.2 se instala en equipos x86-64 de 64 bits (amd64), físicos o virtuales, con
arranque UEFI (con o sin Secure Boot) o BIOS. La ISO instala sin conexión a Internet. Es una
prueba de concepto, no apta para producción.

## Resumen

| Elemento | Recomendado para empezar |
|---|---|
| CPU | 2 núcleos x86-64 (cualquier procesador de 64 bits de Intel o AMD; no hace falta AVX ni AVX2) |
| Memoria | 4 GB |
| Disco | 20 GB (el instalador borra el disco elegido) |
| Firmware | UEFI, UEFI con Secure Boot o BIOS |
| Red | Ninguna durante la instalación desde la ISO; una interfaz con salida a Internet para las actualizaciones |

Esta es la forma de las máquinas virtuales de prueba de Tlania. Para una central en servicio,
dimensione la memoria y el disco según el número de llamadas simultáneas, de grabaciones y de
buzones de correo.

## CPU

Tlania usa el sistema base de Debian 13 amd64, que funciona en cualquier procesador x86-64, y
compila Asterisk sin instrucciones específicas de un modelo de CPU. Por eso no exige un nivel de
microarquitectura concreto (x86-64-v1 o más reciente): funciona también en procesadores antiguos
y en máquinas virtuales con un tipo de CPU genérico.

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
[Troncales](12-troncales.md)). Las tarjetas de telefonía (FXO/FXS, E1/T1) con DAHDI son
opcionales y experimentales en esta alfa y no se han probado con puertos reales; ver
[Límites conocidos](15-limites-conocidos.md#dahdi-opcional-y-experimental).
