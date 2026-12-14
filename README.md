<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-horizontal-fondo-oscuro-640.png">
    <img src="docs/images/logo-horizontal-640.png" alt="Logotipo de Tlania PBX: emblema de la T con greca y el nombre TLANIA PBX" width="420">
  </picture>
</p>

<h1 align="center">Tlania</h1>

<p align="center">
  <strong>La central telefónica IP de código abierto, en español y lista para instalar.</strong><br>
  Basada en <strong>Issabel 5</strong> · Debian 13 · Asterisk 24 LTS · Software libre<br>
  <strong>Versión 0.1.0-beta.2 (beta)</strong>
</p>

> **Versión beta.** Tlania funciona de punta a punta y las funciones de la versión 0.1.0 ya están
> definidas, pero sigue en pruebas y corrección de errores: todavía puede cambiar y tener errores.
> Recomendamos probarla en equipos de prueba y no en una central que esté dando servicio. Los
> comentarios y reportes de errores son bienvenidos.

<p align="center">
  <img src="docs/images/greca_escalonada_piramide.png" alt="" width="820">
</p>

## ¿Qué es Tlania?

**Tlania** es una central telefónica IP de código abierto, pensada para oficinas, negocios,
escuelas y centros de atención. Se instala en un equipo o servidor y, en pocos minutos, deja
lista una PBX completa: extensiones, líneas, buzón de voz, colas de atención, menús de voz,
grabaciones, reportes, correo y seguridad, todo desde una sola pantalla en el navegador.

Su guía es **Tania**, la VTuber mascota del proyecto, que también pone la voz en español de
México a los mensajes de la central.

<table align="center">
  <tr>
    <td align="center"><img src="docs/images/icons/pbx.png" width="64" alt=""><br><sub>PBX</sub></td>
    <td align="center"><img src="docs/images/icons/extensiones.png" width="64" alt=""><br><sub>Extensiones</sub></td>
    <td align="center"><img src="docs/images/icons/troncales.png" width="64" alt=""><br><sub>Troncales</sub></td>
    <td align="center"><img src="docs/images/icons/rutas-entrantes.png" width="64" alt=""><br><sub>Rutas</sub></td>
    <td align="center"><img src="docs/images/icons/colas.png" width="64" alt=""><br><sub>Colas</sub></td>
    <td align="center"><img src="docs/images/icons/ivr-menu.png" width="64" alt=""><br><sub>IVR</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/icons/buzon-de-voz.png" width="64" alt=""><br><sub>Buzón de voz</sub></td>
    <td align="center"><img src="docs/images/icons/grabaciones.png" width="64" alt=""><br><sub>Grabaciones</sub></td>
    <td align="center"><img src="docs/images/icons/conferencia.png" width="64" alt=""><br><sub>Conferencias</sub></td>
    <td align="center"><img src="docs/images/icons/correo-electronico.png" width="64" alt=""><br><sub>Correo</sub></td>
    <td align="center"><img src="docs/images/icons/reportes.png" width="64" alt=""><br><sub>Reportes</sub></td>
    <td align="center"><img src="docs/images/icons/firewall.png" width="64" alt=""><br><sub>Firewall</sub></td>
  </tr>
</table>

<p align="center">
  <img src="docs/images/friso_serpientes_y_piramide.png" alt="" width="820">
</p>

## ¿Qué se puede hacer con Tlania?

- **Extensiones y teléfonos:** dar de alta a cada persona con su extensión, su buzón de voz y
  su teléfono IP, de escritorio o en el celular; los teléfonos de la red se detectan y se
  configuran solos.
- **Llamadas entrantes y salientes:** conectar líneas con proveedores de telefonía, decidir a
  dónde llega cada llamada y por qué ruta sale.
- **Atención a clientes:** menús de voz ("marque 1 para ventas…"), colas de espera con música,
  grupos de timbrado, horarios de oficina, desvíos y un panel operador en tiempo real.
- **Comunicación interna:** conferencias, videoconferencias, chat, correo con webmail, agenda
  y calendario.
- **Grabaciones y reportes:** escuchar grabaciones, consultar el historial de llamadas, medir
  la atención y calcular costos.
- **Seguridad:** firewall con filtrado por país, bloqueo automático de ataques, aviso de claves
  débiles, certificados y respaldos programados.
- **En español:** la interfaz y los mensajes de voz vienen en español de México de serie, con
  el inglés disponible.

## La voz de Tania

Tlania incluye de serie un juego completo de **mensajes de voz en español de México**,
locutados con la voz de Tania. Son los audios que escuchan quienes llaman y los usuarios de la
central:

- **Más de 1,900 mensajes:** saludos, menús, buzón de voz ("tiene un mensaje nuevo…"),
  números, fechas y horas, conferencias, colas de espera, desvíos, avisos del sistema y mucho
  más.
- **Español por defecto:** una instalación nueva ya contesta y guía en español; el inglés
  sigue disponible para quien lo necesite.
- **Calidad para telefonía:** en los formatos que usan los teléfonos y proveedores (GSM,
  G.711 µ-law y A-law, y G.722 de alta definición).
- **Se actualizan solos:** llegan como paquetes del sistema y se instalan y actualizan junto con
  la central.

Los audios viven en su propio repositorio, [tlania-sounds-es-mx](https://github.com/tlaniapbx/tlania-sounds-es-mx).

## Descarga e instalación

Tlania se distribuye como un sistema completo listo para instalar:

- **Imagen de instalación (ISO):** se graba en una memoria USB, se arranca el equipo y el
  instalador hace el resto, sin necesidad de Internet.
- **Instalación por red:** sobre un Debian 13 recién instalado (por ejemplo en la nube o en un
  servidor privado virtual), un solo comando agrega Tlania.

Después del primer arranque, que pide las contraseñas y activa el firewall, todo se administra
desde el navegador y se mantiene al día con las actualizaciones del sistema, firmadas por el
proyecto.

El manual del usuario, en español, explica paso a paso los requisitos, la descarga y su
verificación, la instalación, el primer arranque, el correo, las troncales, las actualizaciones
y los límites conocidos. Está en su propio repositorio, junto con la guía de capacitación:
[tlania-docs](https://github.com/tlaniapbx/tlania-docs/blob/main/docs/manual/README.md).

Sitio del proyecto: [tlaniapbx.com](https://www.tlaniapbx.com) · guías en PDF: [tlaniapbx.com/capacitacion](https://www.tlaniapbx.com/capacitacion/) · videos de capacitación: [YouTube @TlaniaPBX](https://www.youtube.com/@TlaniaPBX).

⭐ Si Tlania le es útil, [dele una estrella en GitHub](https://github.com/tlaniapbx/tlania-distro): ayuda a que más personas encuentren el proyecto.

## ¿Viene de Issabel 5?

Tlania incluye una herramienta para llevar extensiones, configuración, grabaciones, buzones y
reportes de un Issabel 5 a un Tlania nuevo: se exportan los datos del sistema anterior, sin
modificarlo, y se importan en Tlania. Los pasos están en el manual
([migración](https://github.com/tlaniapbx/tlania-docs/blob/main/docs/manual/07-migracion-desde-issabel.md)).

## Sobre qué funciona

Tlania usa una base moderna y con soporte a largo plazo: **Debian 13**, **Asterisk 24 LTS**,
**PHP 8.4** y **MariaDB**.

## Versiones

Tlania numera sus versiones con [Versionado Semántico](https://semver.org/lang/es/)
(`MAYOR.MENOR.PARCHE`):

- **0.x — desarrollo inicial:** mientras la versión empiece con 0, cualquier cosa puede
  cambiar entre una versión y otra.
- **Etapas antes de cada versión estable:** `alpha` (primeras pruebas, funciones todavía en
  cambio) → `beta` (funciones completas, se corrigen errores) → `rc` (candidata final) →
  versión estable. Ejemplo: `0.1.0-alpha.3` < `0.1.0-beta.2` < `0.1.0-rc.1` < `0.1.0`.
- **1.0.0** será la primera versión estable, recomendada para producción.

En los paquetes del sistema la etapa se escribe con tilde, como manda Debian
(`0.1.0~beta2`), para que la versión estable `0.1.0` siempre se instale como actualización.

## Basado en Issabel 5

Tlania continúa el trabajo de **Issabel 5** (Issabel Foundation), que a su vez deriva de
Elastix (PaloSanto Solutions) y de FreePBX 2.x. Se conservan las licencias y los avisos de
autoría del software original; el proyecto se renovó para una plataforma actual y lleva ahora
el nombre de Tlania.

## Repositorios del proyecto

Todo el proyecto vive en [github.com/tlaniapbx](https://github.com/tlaniapbx):

| Repositorio | Qué contiene |
|---|---|
| [tlaniaPBX](https://github.com/tlaniapbx/tlaniaPBX) | La consola web de la central: extensiones, troncales, rutas, colas, menús de voz. |
| [tlania-framework](https://github.com/tlaniapbx/tlania-framework) | La base de la consola web: acceso, menús, usuarios, permisos y temas. |
| [tlania-pbx](https://github.com/tlaniapbx/tlania-pbx) | Conferencias, grabaciones, buzón de voz, carga masiva y música en espera. |
| [tlania-control-panel](https://github.com/tlaniapbx/tlania-control-panel) | Panel operador: la central en tiempo real en una sola pantalla. |
| [tlania-my_extension](https://github.com/tlaniapbx/tlania-my_extension) | Autoservicio: cada usuario ajusta su propia extensión. |
| [tlania-agenda](https://github.com/tlaniapbx/tlania-agenda) | Contactos y calendario con llamadas a un clic. |
| [tlania-reports](https://github.com/tlaniapbx/tlania-reports) | Historial de llamadas, gráficas y tarifación. |
| [tlania-security](https://github.com/tlaniapbx/tlania-security) | Firewall, bloqueo de ataques, claves débiles y certificados. |
| [tlania-geoip](https://github.com/tlaniapbx/tlania-geoip) | Datos de país para el firewall. |
| [tlania-packetbl](https://github.com/tlaniapbx/tlania-packetbl) | Filtro de llamadas desde direcciones con mala reputación. |
| [tlania-portknock](https://github.com/tlaniapbx/tlania-portknock) | Acceso a servicios solo para usuarios autorizados. |
| [tlania-email_admin](https://github.com/tlaniapbx/tlania-email_admin) | Servidor de correo, antispam y webmail. |
| [tlania-prosody-auth](https://github.com/tlaniapbx/tlania-prosody-auth) | Chat interno con las cuentas de la consola web. |
| [tlania-endpointconfig2](https://github.com/tlaniapbx/tlania-endpointconfig2) | Detección y configuración automática de teléfonos IP. |
| [tlania-extras](https://github.com/tlaniapbx/tlania-extras) | Paquete de transición: retira Tlania Meet de las centrales existentes (falla EXT-001); una instalación nueva no lo incluye. |
| [tlania-storage](https://github.com/tlaniapbx/tlania-storage) | Grabaciones y buzones en un disco USB o tarjeta SD. |
| [tlania-system](https://github.com/tlaniapbx/tlania-system) | Red, respaldos, actualizaciones y panel de inicio. |
| [tlania-firstboot](https://github.com/tlaniapbx/tlania-firstboot) | Ajustes y contraseñas del primer arranque. |
| [tlania-config_helpers](https://github.com/tlaniapbx/tlania-config_helpers) | Idioma, tecnología SIP y base común de los componentes. |
| [tlania-asterisk](https://github.com/tlaniapbx/tlania-asterisk) | El motor de telefonía: Asterisk 24 LTS. |
| [tlania-sounds-es-mx](https://github.com/tlaniapbx/tlania-sounds-es-mx) | La voz de Tania: mensajes de voz en español de México. |
| [tlania-release](https://github.com/tlaniapbx/tlania-release) | Versión, imagen de marca y actualizaciones firmadas. |
| [tlania-distro](https://github.com/tlaniapbx/tlania-distro) | Este repositorio: instalador, imagen ISO, migración y manual. |

<p align="center">
  <img src="docs/images/divisor_rombos_puntos.png" alt="" width="820">
</p>

**Para desarrolladores:** la guía para contribuir está en [CONTRIBUTING.md](CONTRIBUTING.md) y la documentación técnica en [docs/](docs/).

## Sobre este repositorio

Este repositorio reúne lo que arma Tlania como sistema completo: el instalador por red
(`netinstall/`), la imagen ISO (`iso/`), el repositorio APT firmado (`repo/`), el laboratorio de pruebas
(`lab/`), la herramienta de renombrado `tlania-rename` (`rename/`), el manual de usuario
(`docs/manual/`) y las políticas legales comunes (`docs/legal/`).

No produce ningún paquete Debian propio: los paquetes salen de los demás repositorios de la tabla
anterior. Sus pruebas se ejecutan sin conexión con `.github/ci/distro-tests.sh` (las suites
están en `tests/`, `iso/tests/`, `repo/tests/` y `netinstall/tests/`); los pasos están en
[CONTRIBUTING.md](CONTRIBUTING.md).

Si encuentra un problema, repórtelo en los
[Issues](https://github.com/tlaniapbx/tlania-distro/issues) del repositorio.

## Licencia

Tlania es software libre. El código propio de este repositorio se distribuye bajo la GNU
General Public License versión 3 o posterior (`LICENSE`). Cada componente conserva su propia
licencia y sus avisos; consulte `NOTICE` y `LEGAL.md`.

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
proyecto Debian.

## Aviso sobre terceros

Todos los nombres de productos y empresas son marcas comerciales™ o marcas registradas® de sus
respectivos titulares; su uso no implica afiliación ni respaldo. Debian es una marca registrada de
Software in the Public Interest, Inc. en los Estados Unidos; Asterisk es una marca de Sangoma US
Inc.; Issabel y Elastix pertenecen a sus respectivos titulares. Tlania no está afiliada a ninguno
de ellos. El detalle y sus fuentes están en `LEGAL.md` (sección "Marcas").

## Créditos

Tlania está basada en [Issabel 5](https://www.issabel.org/) y es software de código abierto.
Este repositorio conserva las licencias y los avisos de copyright del software original.

Las siluetas de los iconos de `docs/images/icons/` derivan de
[Font Awesome Free](https://fontawesome.com/license/free) (Fonticons, Inc.,
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), adaptadas a los emblemas de Tlania
(ver `docs/images/icons/ATTRIBUTION.md`). La voz de Tania en los mensajes en español fue
generada con [ElevenLabs](https://elevenlabs.io) a partir de una voz propia del proyecto; los
textos adaptan los mensajes originales de Asterisk (CC BY-SA 3.0).

Tlania es desarrollada por **Evert Daniel Romero Garrido**
([tlaniapbx@gmail.com](mailto:tlaniapbx@gmail.com)).
