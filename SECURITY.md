# Política de seguridad

Si encontró una vulnerabilidad en Tlania, **no abra un issue público**. Repórtela en privado
para que podamos corregirla antes de que se conozca.

## Cómo reportar

1. Entre al repositorio afectado en GitHub, `https://github.com/tlaniapbx/<repositorio>` (o a
   <https://github.com/tlaniapbx/tlania-distro> si no sabe cuál es).
2. Abra **Security → Advisories → Report a vulnerability** (reporte privado de vulnerabilidades
   de GitHub, disponible en los repositorios públicos de `tlaniapbx`).
3. Describa el problema, la versión de Tlania (`cat /etc/tlania-release` y
   `dpkg -l 'tlania*'`), los pasos para reproducirlo y su impacto.

El reporte queda visible solo para usted y para los mantenedores. Le responderemos en el mismo
aviso de seguridad, coordinaremos la corrección y publicaremos el aviso cuando haya una versión
corregida.

Si no puede usar GitHub, escriba al contacto del proyecto, <tlaniapbx@gmail.com>, con el asunto
"Seguridad Tlania" y la misma información; no la publique en ningún otro lugar.

## Versiones con soporte

| Versión | Soporte de seguridad |
|---|---|
| Tlania 0.1.0-beta.2 sobre Debian 13 (canal de pruebas `tlania-13-testing`) | Sí: la versión beta más reciente |
| Versiones anteriores de la serie 0.1.0 (alfa y beta previas) | No: actualice a la más reciente |
| Issabel y Elastix | No: Tlania no da soporte a los proyectos de los que deriva |

## Qué no es una vulnerabilidad de Tlania

- Fallas de paquetes de Debian 13 que Tlania no modifica: repórtelas a Debian
  (<https://www.debian.org/security/>).
- Fallas de Asterisk que no dependan de cómo lo empaqueta o configura Tlania: repórtelas a
  Asterisk.
- Configuraciones inseguras hechas a mano por el administrador del servidor.
