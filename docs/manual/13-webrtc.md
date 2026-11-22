# WebRTC: teléfonos en el navegador

> **Pendiente de verificación: T19.2** — faltan los campos de la extensión WebRTC copiados de la etapa 01 de la batería y la prueba WebRTC (`tests/real-server/webrtc`) en Debian 13. El menú de certificados y los requisitos de Let's Encrypt no se han ejercitado; si no se prueban, pasan a [Límites conocidos](15-limites-conocidos.md).

Tlania acepta teléfonos WebRTC (un cliente SIP que corre en el navegador) por WebSocket seguro
(WSS) en el puerto 8089. El audio va cifrado con DTLS-SRTP y atraviesa NAT con ICE. Se validó con
Chromium y el cliente JsSIP 3.10.1: registro, llamada a la prueba de eco y audio en ambos sentidos.

## Ruta rápida

1. Cree una extensión PJSIP configurada para WebRTC `<<T10.x: campos exactos de la extensión WebRTC>>`.
2. Instale un certificado que el navegador acepte (abajo).
3. En el cliente WebRTC use:
   - servidor WebSocket: `wss://<servidor>:8089/ws`
   - usuario y contraseña de la extensión; dominio `<servidor>`.
4. Llame al `*43` (prueba de eco) para verificar audio.

## Requisitos

| Requisito | Detalle |
|---|---|
| Puertos | TCP 8088-8089 (WebSocket) y UDP 10000-20000 (RTP); abiertos en las reglas por defecto del firewall |
| Certificado | El navegador debe confiar en el certificado de `wss://`. El certificado autofirmado de la instalación no sirve sin una excepción manual |
| Contexto seguro | El cliente debe servirse por HTTPS (o `localhost`): fuera de un contexto seguro el navegador no da acceso al micrófono |

## Certificado

**Security → HTTPS Certificate (Let's Encrypt)** obtiene un certificado válido para un dominio
(uno solo por formulario). Requiere que el dominio apunte al servidor y que el puerto 80 sea
accesible desde Internet durante la validación `<<T10.x: confirmar requisitos de Let's Encrypt>>`.

## Comprobar

```sh
asterisk -rx "pjsip show contacts"        # el contacto de la extensión con transport=ws
```

Durante una llamada: oferta SDP `UDP/TLS/RTP/SAVPF`, cifrado `SRTP_AES128_CM_HMAC_SHA1_80` e ICE
`connected` en el cliente.

## Problemas típicos

| Síntoma | Causa |
|---|---|
| El registro falla en el navegador sin error claro | Certificado no aceptado: abra `https://<servidor>:8089/` una vez o instale un certificado válido |
| `ERR_BLOCKED_BY_LOCAL_NETWORK_ACCESS_CHECKS` | El navegador bloquea páginas públicas que conectan a IPs de la red local: sirva el cliente desde el propio servidor o desde un origen de la misma red |
| Sin micrófono | La página no es un contexto seguro (use HTTPS) |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Prueba con Chromium 157 + JsSIP 3.10.1; `wss://...:8089/ws`; `transport=ws`; SDP, SRTP, ICE; `*43` | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:431-448` |
| Detalles del navegador (red local, contexto seguro, certificado autofirmado) | `install-el10/12-pruebas-modulos.md:450-454` |
| Puertos 8088-8089 en el firewall | `install-el10/10-firewall.md:107-111` |
| Menú de Let's Encrypt; un solo dominio | `tlania-security/menu.xml:75`; `install-el10/12-pruebas-modulos.md:312` |
| Certificado autofirmado por instalación | `odd/tasks/tlania-distro/phase-09-installer.md` T9.6 |
| Solución "abrir `https://<servidor>:8089/` una vez" | práctica común con certificados autofirmados; **no trazada a evidencia** (`<<T10.x: confirmar requisitos de Let's Encrypt>>` la revisa junto con el certificado) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T10.x: campos exactos de la extensión WebRTC>>` | T10.7 (la batería crea la extensión "PJSIP WebRTC" en la etapa 01 de `tests/real-server`; copiar sus campos) |
| `<<T10.x: confirmar requisitos de Let's Encrypt>>` | T10.7 |
