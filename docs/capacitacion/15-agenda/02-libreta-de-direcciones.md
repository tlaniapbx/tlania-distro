<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Libreta de direcciones

**Para qué sirve.** Tener a la mano los teléfonos de la empresa y de sus proveedores y clientes. Por
ejemplo: guardar a la papelería de siempre y llamarle desde la lista con un clic.

La libreta tiene dos directorios. El **interno** se llena solo con las extensiones de la central. El
**externo** contiene los contactos que usted mismo agrega.

**Dónde está.** Agenda › Libreta de Direcciones.

## Paso a paso: agregar un contacto

### Paso 1. Ver la lista

![Libreta de direcciones](../../manual/img/ui/agenda/03-libreta-de-direcciones.png)

1. **Crea un contacto.** Abre el formulario de contacto nuevo.
2. **Abre el filtro (con la flecha).** Permite elegir el directorio (**Interno** o **Externo**) y buscar
   por nombre o extensión. Se abre con la flechita de al lado del botón (falla REP-001).
3. **Contactos.** Una fila por contacto: foto, nombre, teléfono de trabajo, correo, el icono verde de
   **Llamar**, **Transferir** (pasar la llamada en curso a ese contacto) y el tipo. Llamar y transferir
   necesitan una extensión asociada a su usuario.

> **Nota.** Al elegir **Externo** en el filtro, la dirección de la barra del navegador sigue diciendo
> «internal», aunque se vea el directorio externo (falla AGE-003). Es solo estético.

### Paso 2. Llenar el contacto

Pulse **Nuevo Contacto**.

![Formulario de contacto nuevo](../../manual/img/ui/agenda/04-nuevo-contacto.png)

1. **Alta de un contacto.** Para agregar un solo contacto con este formulario.
2. **Alta desde un archivo CSV.** Para agregar varios contactos de una vez desde un archivo.
3. **Nombre.** Obligatorio.
4. **Apellido.** El apellido del contacto.
5. **Teléfono de trabajo.** El número al que la central llamará cuando usted pulse **Llamar**.
6. **Correo electrónico.** Su dirección de correo.
7. **Guarda el contacto.** Pulse **Guardar** (está arriba, en la barra de botones).

El formulario tiene más datos opcionales (celular, casa, empresa, cargo, notas, fotografía y si el
contacto es privado o público). Normalmente se dejan vacíos.

### Paso 3. Cambiar o borrar un contacto

Pulse el nombre del contacto para abrir su ficha, luego **Editar** y, al terminar, **Guardar**. Para
borrarlo, marque su casilla en la lista y pulse **Eliminar** (botón rojo); pide confirmación.

## Cómo comprobar que funciona

Agregue un contacto de prueba con nombre y teléfono, pulse **Guardar** y revise que aparezca en el
directorio **Externo**. Así se hizo en la central de prueba:

![Contacto de prueba](../img/pasos/contacto-01-datos.png)

1. **Nombre.** «Papelería».
2. **Apellido.** «del Centro».
3. **Teléfono de trabajo.** El número del proveedor (en la imagen está tapado).

![El contacto en el directorio externo](../img/pasos/contacto-02-guardado.png)

1. **El contacto.** Ya aparece en el directorio **Externo**.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| Aparece «El usuario actual no tiene un número de extensión asociado» | Use el enlace del aviso para asociar una extensión a su usuario. |
| El botón **Mostrar Filtro** no responde | Use la flechita de al lado (falla REP-001). |
| No veo un contacto | Revise que esté en el directorio correcto, **Interno** o **Externo**. |

---

[← Anterior](01-calendario.md) · [Inicio](../README.md) · [Agenda](00-agenda.md) · [Siguiente →](../16-reportes/00-reportes.md)
