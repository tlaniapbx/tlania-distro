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

Ejemplo: la oficina atiende de lunes a viernes, de 9:00 a 18:00. En ese horario se escucha un menú
«Para ventas marque 1…». Fuera de ese horario se escucha un aviso de «estamos cerrados» y la persona
puede dejar un mensaje. Cada paso tiene su página con imágenes; hágalos en este orden, porque cada
uno usa lo que creó el anterior.

1. **Suba los mensajes.** En **Grabaciones del sistema** suba el menú y el aviso de cerrado. Vea
   [Grabaciones del sistema](05-grabaciones-del-sistema.md).
2. **Cree el grupo de timbrado.** En **Grupos de extensiones** cree el grupo `600` «Sonar todos» con
   los teléfonos de la oficina. Vea [Grupos de timbrado](10-grupos-de-timbrado.md).
3. **Cree la cola.** En **Colas** cree la cola `400` «Soporte». Vea [Colas](11-colas.md).
4. **Cree el aviso de cerrado.** En **Anuncios** cree «Aviso cerrado», que termina en el buzón
   `300`. Vea [Anuncios](04-anuncios.md).
5. **Cree el menú de voz.** En **IVR** cree «Menú principal»: `1` → extensión 103 (Ventas),
   `2` → cola «Soporte», `0` → grupo «Sonar todos». Vea [IVR](03-ivr-menu-de-voz.md).
6. **Cree el grupo horario.** En **Grupos horarios** cree «Horario de oficina», de lunes a viernes
   de 9:00 a 18:00. Vea [Grupos horarios](07-grupos-horarios.md).
7. **Cree la condición horaria.** En **Condiciones horarias** cree «Abierto o cerrado»: en horario
   va al IVR y fuera de horario al aviso. Vea [Condiciones horarias](08-condiciones-horarias.md).
8. **Cree la ruta entrante.** En **Rutas entrantes** cree «Línea principal» con destino la
   condición horaria. Vea [Rutas entrantes](02-rutas-entrantes.md).
9. Pulse **Aplicar Cambios** cuando termine. Puede hacerlo una sola vez al final de varios
   **Enviar**; hasta entonces, nada de lo guardado se usa.
10. Haga una llamada de prueba desde un celular, dentro y fuera del horario.

El corazón del ejemplo es la condición horaria, que reparte las llamadas según la hora:

![La condición horaria reparte las llamadas](../img/pasos/condicion-02-destinos.png)

1. **Si la hora coincide.** Tipo **IVR**.
2. **Menú principal.** En horario de oficina, quien llama oye el menú.
3. **Si la hora no coincide.** Tipo **Anuncios**.
4. **Aviso cerrado.** Fuera de horario, quien llama oye el aviso y después puede dejar un mensaje.
5. **Enviar.** Guarda la condición.

## Cómo comprobar que funciona

En el laboratorio de esta guía se probó así, con dos softphones:

- **Fuera de horario** (23:45): la llamada entró por la ruta, la condición la mandó al «Aviso
  cerrado», sonó el aviso completo (14 segundos) y después el buzón 300 grabó el mensaje. En
  **Reportes › Reporte CDR** quedó como contestada hacia `vms300`.
- **Menú de voz:** al marcar `1` durante el menú, sonó y contestó la extensión 103 (Ventas).

Si al llamar desde un celular no pasa esto, vea [Si algo falla](../20-si-algo-falla/00-si-algo-falla.md).

> **Importante.** Cada vez que guarde algo en el PBX con **Enviar**, aparece el botón
> **Aplicar Cambios** al inicio del menú interno. Si no lo pulsa, la central sigue funcionando con la
> configuración anterior.

---

[← Anterior](00-llamadas-entrantes.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](02-rutas-entrantes.md)
