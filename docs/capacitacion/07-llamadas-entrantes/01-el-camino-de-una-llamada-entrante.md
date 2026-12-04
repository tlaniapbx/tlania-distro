<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El camino de una llamada entrante

Toda llamada que entra sigue el mismo camino, paso a paso:

```text
Compañía telefónica
      │
      ▼
Troncal  (la conexión de la central con la compañía telefónica)
      │
      ▼
Ruta entrante  (decide qué hacer según el número al que llamaron)
      │
      ▼
Condición horaria  (opcional: ¿estamos en horario de oficina?)
      │                         │
   sí, abierto               no, cerrado
      │                         │
      ▼                         ▼
IVR (menú de voz)          Anuncio o buzón de voz
      │
      ├── 1 ▶ Grupo de timbrado de ventas
      ├── 2 ▶ Cola de soporte
      └── 0 ▶ Extensión de recepción
```

En cada pantalla de este capítulo verá un campo de **destino**.

> **¿Qué es un destino?** Es el lugar al que se envía la llamada en el siguiente paso: una extensión
> (un teléfono de la oficina), un IVR, un grupo de timbrado, una cola, un anuncio, un buzón de voz o
> colgar. Se elige en una lista: primero el tipo (por ejemplo **IVR**) y después cuál de ellos. Al
> lado de cada tipo aparece **Añadir nuevo …**, que abre la pantalla para crear uno en ese momento.

Palabras que verá a menudo:

- **DID o número entrante:** el número de teléfono que marcó el cliente para llamar a la empresa.
  Una empresa puede tener varios (uno para ventas, otro para soporte).
- **CallerID o identificador de llamante:** el número (y a veces el nombre) de quien llama, el que se
  ve en la pantalla del teléfono.
- **DTMF:** los tonos que suenan cuando el cliente pulsa las teclas de su teléfono. El IVR los usa
  para saber qué opción eligió.

## Paso a paso: horario de oficina con menú de voz

Ejemplo: la empresa atiende de lunes a viernes, de 9:00 a 18:00. En ese horario se escucha un menú
«Para ventas marque 1…». Fuera de ese horario se escucha un mensaje de «estamos cerrados».

1. **Grabe los mensajes.** En **Grabaciones del sistema** cree dos grabaciones: el menú («Bienvenido.
   Para ventas marque 1, para soporte marque 2, para recepción marque 0») y el aviso de cerrado.
   Vea [Grabaciones del sistema](05-grabaciones-del-sistema.md).
2. **Cree el grupo de timbrado de recepción.** En **Grupos de extensiones** cree, por ejemplo, el
   grupo «Recepción» con los teléfonos de recepción. Pulse **Enviar**.
3. **Cree el menú de voz.** En **IVR** cree «Menú principal», elija la grabación del menú en
   **Anuncio** y, en las entradas, ponga `1` → grupo de ventas, `2` → cola o grupo de soporte,
   `0` → grupo «Recepción». Pulse **Enviar**.
4. **Cree el grupo horario.** En **Grupos horarios** cree «Horario de oficina» con hora de inicio
   09:00, hora de fin 18:00, día de la semana de inicio lunes y de fin viernes. Deje los días del
   mes y los meses vacíos («-»), así vale para todo el año. Pulse **Enviar**.
5. **Cree la condición horaria.** En **Condiciones horarias** cree «Abierto o cerrado», elija el
   grupo «Horario de oficina», ponga como **Destino si la hora coincide** el IVR «Menú principal» y
   como **Destino si la hora no coincide** un anuncio con el aviso de cerrado (o un buzón de voz).
   Pulse **Enviar**.
6. **Cree la ruta entrante.** En **Rutas entrantes** cree «Línea principal». Escriba el número
   entrante en **Número DID**, o déjelo vacío si es la única línea. En **Establecer destino** elija
   **Condiciones horarias** › «Abierto o cerrado». Pulse **Enviar**.
7. Pulse **Aplicar cambios** en la barra superior. Hasta ese momento, nada de lo anterior se usa.
8. Haga una llamada de prueba desde un celular, dentro y fuera del horario.

> **Importante.** Cada vez que guarde algo en el PBX con **Enviar**, aparece el botón
> **Aplicar cambios** en la barra superior. Si no lo pulsa, la central sigue funcionando con la
> configuración anterior.

---

[← Anterior](00-llamadas-entrantes.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](02-rutas-entrantes.md)
