<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Usuarios, grupos y permisos

**Para qué sirve.** Decide quién puede entrar a la interfaz web y qué pantallas ve. Por ejemplo, la
recepcionista entra con su propio usuario y ve solo el panel del operador, mientras que el
administrador ve todo. Un **grupo** es un conjunto de usuarios con los mismos permisos.

**Antes de empezar.** Si el usuario tendrá extensión, ya debe existir (ver [Extensiones](../05-extensiones/00-extensiones.md)).

**Dónde está.** Sistema › Usuarios › Usuarios, Grupos y Permisos de Grupo.

## Usuarios

![Usuarios de la interfaz](../../manual/img/ui/sistema/13-usuarios.png)

1. **Crear Nuevo Usuario.** Abre el formulario de alta.
2. **Eliminar Usuario.** Borra el usuario seleccionado en la lista (pide confirmación).
3. **Lista de usuarios.** Usuario, nombre, grupo y extensión asociada. Un clic en el nombre abre su edición.

## Paso a paso: crear un usuario

### Paso 1. Llenar el formulario

![Formulario de nuevo usuario](../../manual/img/ui/sistema/24-usuario-nuevo.png)

1. **Usuario.** Nombre para entrar a la web. Obligatorio.
2. **Nombre.** Nombre completo, solo para mostrar.
3. **Contraseña.** Obligatoria; debajo se repite para confirmarla. Use una clave que nadie más conozca.
4. **Grupo.** Define a qué pantallas puede entrar: Administrador, Operator o Extensión, y los que usted cree.
5. **Extensión.** Extensión de la central asociada a la persona, en *Perfil PBX*.
6. **Guardar.** Crea el usuario.

Debajo está *Perfil de Correo*, con el usuario, el dominio y la contraseña del correo web.

### Paso 2. Corregir si hay errores

![Error de validación al crear un usuario](../../manual/img/ui/sistema/25-usuario-error.png)

1. **Mensaje de error.** Lista los campos que faltan o están mal.
2. **Guardar.** Con el formulario vacío muestra ese mensaje; si las dos contraseñas no coinciden dice «Las contraseñas están vacías o no concuerdan».

## Grupos

![Grupos de usuarios](../../manual/img/ui/sistema/14-grupos.png)

1. **Crear Nuevo Grupo.** Abre el formulario de alta.
2. **Grupos.** Nombre y descripción. Un clic en el nombre abre el grupo, donde también se elimina.

![Nuevo grupo](../../manual/img/ui/sistema/26-grupo-nuevo.png)

1. **Grupo.** Nombre del grupo. Obligatorio.
2. **Descripción.** Descripción corta. Obligatoria.
3. **Guardar.** Crea el grupo.

## Permisos de grupo

Define a qué menús y pantallas puede entrar cada grupo.

![Permisos de grupo](../../manual/img/ui/sistema/15-permisos-de-grupo.png)

1. **Mostrar Filtro.** Elige el grupo cuyos permisos se ven.
2. **Recursos.** Cada fila es un menú o una pantalla, con cuántas opciones tiene disponibles y habilitadas; la casilla decide si el grupo puede entrar. *Guardar selección como accesible*, arriba, aplica los cambios.

> **Importante.** Quitar permisos al grupo Administrador puede dejarlo sin acceso a pantallas
> necesarias. Cambie los permisos de grupos de personal, no los del administrador.

> **Nota.** En esta versión las casillas de las filas de grupo se ven como cuadrados blancos grandes
> (falla SIS-010). Funcionan igual.

## Cómo comprobar que funciona

Entre con el usuario nuevo en otra ventana del navegador (modo privado): debe ver solo las pantallas
permitidas a su grupo.

---

[← Anterior](05-red.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](07-preferencias.md)
