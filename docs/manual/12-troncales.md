# Troncales: PJSIP con una pasarela FXO Grandstream GXW410x

> **Pendiente de verificación: T19.2** — faltan las comprobaciones de CLI ejecutadas de nuevo contra la troncal de la batería y la confirmación del nombre del menú "Outbound Routes" en Debian 13. Los campos de la interfaz y la tabla de PJSIP no dependen de la plataforma, pero el procedimiento con la pasarela se validó en la línea anterior.

Esta guía conecta líneas telefónicas analógicas a Tlania con una pasarela FXO Grandstream
GXW410x (GXW4104/4108, firmware 1.4.1.5 probado). Se crean dos troncales PJSIP: una **de entrada**,
en la que la pasarela se registra con Tlania, y otra **de salida**, con la IP de la pasarela como
servidor. Asterisk 24 solo tiene PJSIP (`chan_sip` no existe).

Valores de ejemplo (reemplácelos por los suyos):

| Valor | En esta guía |
|---|---|
| IP de la pasarela | `<IP-de-la-pasarela>` |
| IP de Tlania | `<IP-del-servidor>` |
| Cuenta SIP de la pasarela | `trunk2` (cuenta 2 = línea 2) |
| DID de las entrantes | `<DID>` |

## Ruta rápida

1. Tlania: troncal de entrada `trunk2` (registro de la pasarela) y troncal de salida (abajo);
   **Apply Config**.
2. Pasarela: cuenta 2 apuntando a Tlania, contraseña de `trunk2`; **reiniciar la pasarela**.
3. Pasarela: entrantes de la línea a la cuenta 2.
4. Tlania: ruta entrante para `<DID>` y ruta saliente por la troncal de salida.
5. Probar con la prueba de eco (`*43`) en ambos sentidos.

## 1. Troncal de entrada (la pasarela se registra)

**Connectivity → Trunks → Add PJSIP Trunk**:

| Campo | Valor |
|---|---|
| Trunk Name / Channel ID | `trunk2` |
| Authentication / Registration | `Inbound` / `Receive` |
| Username / Secret | `trunk2` / una contraseña propia |
| Context | `from-pstn` |
| DTMF Mode | `rfc4733` |
| RTP Symmetric / Rewrite Contact | `yes` / `yes` |
| Direct Media | `no` |
| Codecs | ulaw, alaw, gsm |
| Qualify Frequency | `60` |
| From User / From Domain | `trunk2` / `<IP-de-la-pasarela>` |
| SIP Server | (vacío: la pasarela se registra) |
| **Match (Permit)** | `<IP-de-la-pasarela>` |

**Match (Permit) es obligatorio para las entrantes:** las INVITE de la pasarela llegan con
`From: <sip:unknown@...>` (el número de quien llama), no con `trunk2`. Sin Match, PJSIP no las
asocia a la troncal y responde `401 Unauthorized` sin fin.

## 2. Troncal de salida

Una troncal `Receive` sin servidor no puede marcar ("Could not create dialog to invalid URI"). Cree
una segunda troncal PJSIP, por ejemplo `gw-salida`:

| Campo | Valor |
|---|---|
| Authentication / Registration | `none` / `none` |
| SIP Server | `<IP-de-la-pasarela>` |
| Context, DTMF, codecs | como la troncal de entrada |

Úsela en **Connectivity → Outbound Routes** `<<T10.x: confirmar nombre del menú>>`.

## 3. Pasarela GXW410x

En la interfaz web de la pasarela:

| Página | Campo | Valor |
|---|---|---|
| Accounts → Account 2 | `P402` SIP Server | `<IP-del-servidor>` |
| Accounts → Account 2 | `P403` Outbound Proxy | `<IP-del-servidor>` |
| Accounts → SIP User ID | `P3121` Authenticate Password (cuenta 2) | la contraseña de `trunk2` |
| Settings → Channels Settings → Unconditional Call Forward to VoIP | `P3306` SIP Server | `ch2:p2;` para la línea 2 (las demás líneas conservan su valor; por ejemplo `ch1:p1;ch2:p2;ch3-4:p1;`) |
| Settings → Channels Settings → Unconditional Call Forward to VoIP | `P3607` User ID | el `<DID>` al que llegan las entrantes |

Cuidados:

- **La pasarela no aplica los cambios de una cuenta SIP hasta reiniciarse** (Maintenance →
  Reboot); sin reinicio no envía ningún REGISTER. El reinicio corta todas sus líneas unos 30 s.
- En la página de usuarios están las contraseñas de las cuatro cuentas y se muestran vacías:
  envíe solo los campos que cambia, o borrará las de las otras cuentas.
- Cada cuenta escucha en su propio puerto: 5060 = cuenta 1, 5062 = cuenta 2, 5064, 5066...
- Haga un respaldo de las páginas de configuración de la pasarela antes de cambiarla.

## 4. Rutas

- **Connectivity → Inbound Routes:** DID `<DID>`, destino el que corresponda (para la prueba:
  **Feature Code Admin → Echo Test <\*43>**).
- **Outbound Routes:** el patrón de marcado de su país, troncal `gw-salida`.

## 5. Verificar

```sh
asterisk -rx "pjsip show endpoint trunk2" | grep -E "context|allow|direct_media"
asterisk -rx "pjsip show aor trunk2" | grep max_contacts      # 1
asterisk -rx "pjsip show identify trunk2"                     # match : <IP-de-la-pasarela>/255.255.255.255
asterisk -rx "pjsip show contacts"                            # trunk2/sip:trunk2@<IP-de-la-pasarela>:5062  Avail
asterisk -rx "pjsip show channelstats"                        # durante una llamada: paquetes y pérdidas
```

### Prueba de audio en ambos sentidos

`Playback` cuelga al terminar el mensaje; para probar la troncal use un contexto de eco en
`/etc/asterisk/extensions_custom.conf` (archivo del administrador, Tlania no lo reemplaza):

```
; Two-way audio check through a trunk (echo test, 60 s max, recorded)
[tlania-test-echo]
exten => s,1,Answer()
 same => n,Set(TIMEOUT(absolute)=60)
 same => n,MixMonitor(/var/spool/asterisk/monitor/test-echo-${UNIQUEID}.wav)
 same => n,Playback(demo-echotest)
 same => n,Echo()
 same => n,Hangup()
```

```sh
asterisk -rx "dialplan reload"
asterisk -rx "channel originate PJSIP/trunk2/sip:<número>@<IP-de-la-pasarela>:5062 extension s@tlania-test-echo"
```

El teléfono llamado debe oír las instrucciones y su propia voz. Una llamada entrante al `<DID>`
con destino `*43` prueba el otro sentido.

## Equivalencias chan_sip → PJSIP

Para pasar una troncal `chan_sip` de Issabel 5:

| chan_sip | Campo de la troncal PJSIP |
|---|---|
| `type=friend` + la pasarela se registra | Authentication `Inbound`, Registration `Receive` |
| `username`, `secret` | Username, Secret |
| `context=from-pstn` | Context `from-pstn` |
| `dtmfmode=rfc2833` | DTMF Mode `rfc4733` (mismo método) |
| `nat=yes` | RTP Symmetric `yes`, Rewrite Contact `yes` |
| `directmedia=no` / `canreinvite=no` | Direct Media `no` |
| `allow=ulaw&alaw&gsm` | Codecs ulaw, alaw, gsm |
| `qualify=yes` | Qualify Frequency `60` |
| `fromuser` / `fromdomain` | From User / From Domain |
| `insecure=port,invite` + `host=` | Match (Permit) = IP de la pasarela |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Modelo y firmware; tabla de la troncal; Apply Config; verificación endpoint/aor | `tlaniaPBX/docs/modernization/install-el10/11-troncal-gxw410x.md:1-39` |
| Campos P402/P403/P3121; envío parcial; reinicio obligatorio | `install-el10/11-troncal-gxw410x.md:56-84` |
| Un puerto por cuenta | `install-el10/11-troncal-gxw410x.md:88-90` |
| Reinicio y `pjsip show contacts` (~28 s) | `install-el10/11-troncal-gxw410x.md:114-124` |
| Contexto de eco, `dialplan reload`, `originate`, `channelstats` | `install-el10/11-troncal-gxw410x.md:129-162` |
| P3306/P3607 y ruta entrante | `install-el10/11-troncal-gxw410x.md:164-183` |
| Match (Permit), 401, `pjsip show identify` | `install-el10/11-troncal-gxw410x.md:185-206` |
| Troncal de salida `none`/`none` con servidor | `install-el10/12-pruebas-modulos.md:420-423` |
| `chan_sip` no disponible | `tlaniaPBX/docs/modernization/ASTERISK24_COMPATIBILITY.md:25-27` |
| Equivalencias | `install-el10/11-troncal-gxw410x.md:10-32,199-200` |
| Contexto `tlania-test-echo` | renombrado del contexto de prueba del laboratorio (`map.tsv:37`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T10.x: confirmar nombre del menú>>` (Outbound Routes) | T10.7 (recorrido de la GUI en la instalación nueva) |
