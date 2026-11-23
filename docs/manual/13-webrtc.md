# WebRTC: teléfonos en el navegador

Tlania acepta teléfonos WebRTC (clientes SIP que corren en el navegador) por WebSocket seguro (WSS)
en el puerto 8089. El audio va cifrado con DTLS-SRTP y atraviesa NAT con ICE.

## Ruta rápida

1. En **PBX → Configuración PBX → Aplicaciones → Extensiones** (*Applications → Extensions*), cree
   una extensión con el dispositivo **Dispositivo WebRTC PJSIP** (*PJSIP WebRTC Device*). Los
   valores propuestos del formulario sirven; escriba el número, el nombre y una contraseña, y
   aplique los cambios.
2. Abra en el firewall TCP 8089 para las redes de los usuarios (abajo).
3. Instale un certificado que el navegador acepte (abajo).
4. En el cliente WebRTC use:
   - servidor WebSocket: `wss://<servidor>:8089/ws`;
   - usuario y contraseña de la extensión; dominio `<servidor>`.
5. Llame al `*43` (prueba de eco) para comprobar el audio en ambos sentidos.

## Requisitos

| Requisito | Detalle |
|---|---|
| Puertos | TCP 8089 (WebSocket seguro) y UDP 10000-20000 (RTP). Las reglas por defecto de una instalación nueva no abren el 8089: agréguelo en el [firewall](09-firewall-fail2ban-portknock.md#puertos-definidos-por-defecto) |
| Certificado | El navegador debe confiar en el certificado de `wss://`. El certificado autofirmado que crea el primer arranque no sirve sin una excepción manual en cada navegador |
| Contexto seguro | El cliente debe servirse por HTTPS (o desde `localhost`): fuera de un contexto seguro el navegador no da acceso al micrófono |

## Certificado

**Seguridad → Certificado HTTPS (Let's Encrypt)** (*Security → HTTPS Certificate (Let's Encrypt)*)
pide un certificado de Let's Encrypt para un dominio (uno por formulario). Let's Encrypt debe poder
comprobar que el dominio apunta al servidor, normalmente por el puerto 80 accesible desde Internet.
Esta página no se ha probado en esta alfa ([Límites conocidos](15-limites-conocidos.md#sin-probar)).

## Comprobar

```sh
asterisk -rx "pjsip show contacts"        # el contacto de la extensión con transport=ws
```

Durante una llamada, el cliente debe mostrar una oferta SDP `UDP/TLS/RTP/SAVPF`, cifrado SRTP e
ICE en estado `connected`.

## Problemas típicos

| Síntoma | Causa |
|---|---|
| El registro falla en el navegador sin error claro | Certificado no aceptado: abra una vez `https://<servidor>:8089/` y acepte la excepción, o instale un certificado válido |
| El navegador no conecta y el servidor no ve nada | El puerto 8089 no está abierto en el firewall |
| `ERR_BLOCKED_BY_LOCAL_NETWORK_ACCESS_CHECKS` | El navegador bloquea páginas públicas que conectan a direcciones de la red local: sirva el cliente desde el propio servidor o desde un origen de la misma red |
| Sin micrófono | La página no es un contexto seguro (use HTTPS) |
