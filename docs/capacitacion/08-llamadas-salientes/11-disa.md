<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# DISA

**Para qué sirve.** DISA permite llamar a la oficina desde fuera, marcar un PIN y obtener tono
para hacer llamadas como si estuviera en su escritorio. Ejemplo: un vendedor de viaje llama a la
oficina, marca su PIN y llama a un cliente usando las líneas de la empresa.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › DISA.

> **Importante.** Un DISA sin PIN, o con un PIN fácil, permite que extraños hagan llamadas a costa
> de la empresa. Use siempre un PIN difícil de adivinar.

## Las opciones de la pantalla

![DISA, parte 1](../img/pbx/disa-01.png)

1. **Nombre de DISA.** Un nombre corto para reconocerlo, por ejemplo «Acceso vendedores».
2. **PIN.** La clave que se pide para usar el DISA. Si quiere varias, sepárelas con comas.
3. **Tiempo de espera para la respuesta.** Segundos que espera antes de colgar si el número marcado
   está incompleto o no es válido. Viene en 10. Normalmente se deja como está.
4. **Tiempo de espera de marcado.** Segundos máximos entre una tecla y la siguiente al marcar.
   Viene en 5. Normalmente se deja como está.
5. **Pedir confirmación.** Pide una confirmación antes de pedir el PIN. Útil si la línea contesta
   de inmediato. Normalmente se deja como está.
6. **Identificador de llamante.** Opcional. El CallerID que se usará en las llamadas hechas desde
   el DISA, con el formato `"Nombre" <número>`.
7. **Contexto.** Solo para expertos: desde dónde se hacen las llamadas. Normalmente se deja como
   está.
8. **Permitir colgar.** Permite terminar la llamada actual marcando `**` y recibir de nuevo tono
   para hacer otra.
9. **Anulación de CallerID.** Decide si se conserva el CallerID de quien llama o se reemplaza. Viene
   activado. Normalmente se deja como está.

---

[← Anterior](10-administrar-clases-de-servicio.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](12-devolucion-de-llamada.md)
