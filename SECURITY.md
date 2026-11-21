# Política de seguridad

Si encontró una vulnerabilidad en Tlania, **no abra un issue público**. Repórtela en privado
para que podamos corregirla antes de que se conozca.

## Cómo reportar

1. Entre al repositorio afectado en GitHub (o a `tlania-distro` si no sabe cuál es).
2. Abra **Security → Report a vulnerability** (reporte privado de vulnerabilidades de GitHub,
   disponible cuando el repositorio es público).
3. Describa el problema, la versión de Tlania, los pasos para reproducirlo y su impacto.

El reporte queda visible solo para usted y para los mantenedores. Le responderemos en el mismo
aviso de seguridad, coordinaremos la corrección y publicaremos el aviso cuando haya una versión
corregida.

## Versiones con soporte

| Versión | Soporte de seguridad |
|---|---|
| Tlania 1.0.x | Sí |
| Anteriores a 1.0 (versiones de prueba) | No |
| Issabel y Elastix | No: Tlania no da soporte a los proyectos de los que deriva |

## Qué no es una vulnerabilidad de Tlania

- Fallas de paquetes de AlmaLinux OS o EPEL: repórtelas a esos proyectos.
- Fallas de Asterisk que no dependan de cómo lo empaqueta o configura Tlania: repórtelas a
  Asterisk.
- Configuraciones inseguras hechas a mano por el administrador del servidor.
