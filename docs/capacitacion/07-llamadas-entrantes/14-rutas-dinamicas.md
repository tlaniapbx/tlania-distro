<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Rutas dinámicas

**Para qué sirve.** Una ruta dinámica decide el destino consultando una base de datos. Por ejemplo, el
cliente marca su número de cliente y, según lo que diga el sistema de la empresa, la llamada va a su
ejecutivo. Su configuración la hace normalmente el técnico, porque necesita una consulta a una base de
datos.

**Dónde está.** PBX › Configuración PBX › Otros › Rutas Dinámicas.

## Paso a paso: preparar una ruta dinámica con el técnico

1. Pulse **Añadir** y escriba un **Nombre**.
2. Si el cliente debe marcar un dato, active **Capturar dígitos DTMF** y elija el **Anuncio** que se lo
   pide.
3. Pida al técnico que complete **Tipo de origen** y la consulta.
4. Elija el **Destino predeterminado** y los destinos según el valor encontrado.
5. Pulse **Enviar** y **Aplicar cambios**.

## Las opciones de la pantalla

![Rutas dinámicas, parte 1](../img/pbx/dynroute-01.png)

1. **Nombre.** El nombre de la ruta dinámica.
2. **Capturar dígitos DTMF.** Si se activa, la central recoge lo que marca quien llama (por ejemplo, su
   número de cliente) y lo usa en la consulta.
3. **Tiempo a esperar.** Segundos máximos que se espera a que el cliente marque.
4. **Variable de entrada.** Opcional y técnico: un nombre para guardar lo marcado y usarlo después.
   Normalmente se deja vacío.
5. **Variable del resultado.** Opcional y técnico: un nombre para guardar el resultado de la consulta.
   Normalmente se deja vacío.
6. **Anuncio.** Mensaje que se reproduce, por ejemplo «Marque su número de cliente».
7. **Tipo de origen.** Dónde se hace la consulta: una base de datos MySQL o una conexión ODBC. Lo
   configura el técnico.
8. **Destino predeterminado.** Sección **Destinos Opcionales**: a dónde va la llamada si la consulta
   no da un valor que coincida con alguna fila.
9. **Destino según valor encontrado.** Sección **Destinos Opcionales**: a la izquierda se escribe un
   valor que puede devolver la consulta y a la derecha el destino para ese valor. El botón rojo borra
   la fila.

---

[← Anterior](13-directorio.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](15-idiomas.md)
