<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Pruebas: módulos de la PBX de la A a la L

Resultados sobre la VM 205 (instalación limpia de la ISO con DAHDI). Resultado: **funciona**, **funciona con nota**, **falla** o **no probada** (con el motivo).

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Extensiones | Abrir la página | funciona | Carga sin avisos de PHP |
| Extensiones | Alta | funciona | lista: pjsip 9993: uitest ext |
| Extensiones | Edición | funciona | pjsip 9993: uitest ext editada |
| Extensiones | Configuración de extensiones con una extensión | funciona | tabla set_table: 1 |
| Extensiones | Baja | funciona | tras confirmar «¿Está seguro?» |
| IVR | Abrir la página | funciona | Carga sin avisos de PHP |
| IVR | Alta | funciona | selects: gotoinvalid=Colgar,gototimeout=Colgar,gotoDESTID=Colgar,directdial=Extensiones |
| IVR | Edición | funciona |  |
| IVR | Baja | funciona |  |
| Rutas entrantes | Abrir la página | funciona | Carga sin avisos de PHP |
| Rutas entrantes | Alta | funciona | selects: gotoFAX=Colgar,goto0=Colgar,callrecording=Grabar al atender |
| Rutas entrantes | Edición | funciona |  |
| Rutas entrantes | Baja | funciona |  |
| Configuración de hardware DAHDI | Abrir la página | funciona | Carga sin avisos de PHP (con aviso: ver PBA-001, corregido) |
| Configuración de hardware DAHDI | Ventana de habilitar escrituras: deshabilitar | funciona | se muestra el hardware detectado y el botón «Recargar módulo Dahdi en Asterisk» |
| DIDs de canales DAHDI | Abrir la página | funciona | Carga sin avisos de PHP |
| DIDs de canales DAHDI | Alta | funciona |  |
| DIDs de canales DAHDI | Edición | funciona |  |
| DIDs de canales DAHDI | Baja | funciona |  |
| Anuncios | Abrir la página | funciona | Carga sin avisos de PHP |
| Anuncios | Alta | funciona | selects: goto0=Colgar,repeat_msg=0 |
| Anuncios | Edición | funciona |  |
| Anuncios | Baja | funciona |  |
| Lista de bloqueo | Abrir la página | funciona | Carga sin avisos de PHP |
| Lista de bloqueo | Alta | funciona |  |
| Lista de bloqueo | Edición | funciona |  |
| Lista de bloqueo | Baja | funciona |  |
| Jefe Secretaria | Abrir la página | funciona | Carga sin avisos de PHP |
| Jefe Secretaria | Alta, edición y baja | no probada | No se probó el alta: necesita extensiones existentes, y la prueba solo creó una extensión temporal que luego eliminó. |
| Devolución de llamada | Abrir la página | funciona | Carga sin avisos de PHP |
| Devolución de llamada | Alta | funciona | selects: goto0=Colgar |
| Devolución de llamada | Edición | funciona |  |
| Devolución de llamada | Baja | funciona |  |
| Grabación de llamadas | Abrir la página | funciona | Carga sin avisos de PHP |
| Grabación de llamadas | Alta | funciona | selects: goto0=Colgar,callrecording_mode=Grabar al atender |
| Grabación de llamadas | Edición | funciona |  |
| Grabación de llamadas | Baja | funciona |  |
| Fuentes de CallerID | Abrir la página | funciona | Carga sin avisos de PHP |
| Fuentes de CallerID | Alta | funciona |  |
| Fuentes de CallerID | Edición | funciona |  |
| Fuentes de CallerID | Baja | funciona |  |
| Conferencias | Abrir la página | funciona | Carga sin avisos de PHP |
| Conferencias | Alta | funciona |  |
| Conferencias | Edición | funciona | valor leído: uitest conf editada |
| Conferencias | Baja | funciona |  |
| Clases de servicio (contextos) | Abrir la página | funciona | Carga sin avisos de PHP |
| Clases de servicio (contextos) | Alta, edición y baja | no probada | No se probó el alta, edición y baja: la página es de consulta o necesita datos o hardware que esta instalación no tiene. |
| Administrar clases de servicio | Abrir la página | funciona | Carga sin avisos de PHP |
| Administrar clases de servicio | Alta | funciona |  |
| Administrar clases de servicio | Edición | funciona |  |
| Administrar clases de servicio | Baja | funciona |  |
| Destinos personalizados | Abrir la página | funciona | Carga sin avisos de PHP |
| Destinos personalizados | Alta | funciona |  |
| Destinos personalizados | Edición | funciona |  |
| Destinos personalizados | Baja | funciona |  |
| Extensiones personalizadas | Abrir la página | funciona | Carga sin avisos de PHP |
| Extensiones personalizadas | Alta | funciona |  |
| Extensiones personalizadas | Edición | funciona | valor leído: uitest exten editada |
| Extensiones personalizadas | Baja | funciona |  |
| Base de datos de clientes | Abrir la página | funciona | Carga sin avisos de PHP |
| Base de datos de clientes | Alta, edición y baja | no probada | Formulario de 20 campos de cliente: se abrió y se revisó; no se probó el alta. |
| Control de flujo de llamadas | Abrir la página | funciona | Carga sin avisos de PHP |
| Control de flujo de llamadas | Alta | funciona | selects: goto0=Colgar,goto1=Colgar |
| Control de flujo de llamadas | Edición | funciona | valor leído: uitest dn editado |
| Control de flujo de llamadas | Baja | funciona | funciona desde la corrección PBA-005 (antes el índice 0 no tenía botón Eliminar) |
| Inyección de dialplan | Abrir la página | funciona | Carga sin avisos de PHP |
| Inyección de dialplan | Alta | funciona | selects: goto0=Colgar |
| Inyección de dialplan | Edición | funciona |  |
| Inyección de dialplan | Baja | funciona |  |
| Directorio | Abrir la página | funciona | Carga sin avisos de PHP |
| Directorio | Alta | funciona | selects: goto0=Colgar,addusersel=Todos los usuarios |
| Directorio | Edición | funciona |  |
| Directorio | Baja | funciona |  |
| DISA | Abrir la página | funciona | Carga sin avisos de PHP |
| DISA | Alta | funciona |  |
| DISA | Edición | funciona |  |
| DISA | Baja | funciona |  |
| Búsqueda DUNDi | Abrir la página | funciona | Carga sin avisos de PHP |
| Búsqueda DUNDi | Buscar un número | funciona | la consulta responde: enciado bajo la GPL Copyright© 2004-2026 Código fuente / Source code (tlaniaPBX 2.12.0.48) |
| Funcionalidades dinámicas | Abrir la página | funciona | Carga sin avisos de PHP |
| Funcionalidades dinámicas | Alta | funciona |  |
| Funcionalidades dinámicas | Edición | funciona | el cambio se guarda («El elemento ha sido guardado»); la lista muestra solo el nombre |
| Funcionalidades dinámicas | Baja | funciona |  |
| Rutas dinámicas | Abrir la página | funciona | Carga sin avisos de PHP |
| Rutas dinámicas | Alta, edición y baja | no probada | No se probó el alta, edición y baja: la página es de consulta o necesita datos o hardware que esta instalación no tiene. |
| Opciones de fax | Abrir la página | funciona | Carga sin avisos de PHP |
| Opciones de fax | Alta, edición y baja | no probada | Configuración global: se abrió y se revisó; no se guardaron cambios. |
| Códigos de función | Abrir la página | funciona | Carga sin avisos de PHP |
| Códigos de función | Mostrar la lista de códigos | funciona | campos de código mostrados: 61 |
| Sígueme | Abrir la página | funciona | Carga sin avisos de PHP |
| Sígueme | Alta, edición y baja | no probada | Se configura dentro de cada extensión; la página sin extensión elegida no tiene formulario. |
| Configuración IAX | Abrir la página | funciona | Carga sin avisos de PHP |
| Configuración IAX | Alta, edición y baja | no probada | Configuración global: se abrió y se revisó; no se guardaron cambios para no alterar la central. |
| Estado del sistema de TlaniaPBX | Abrir la página | funciona | Carga sin avisos de PHP |
| Estado del sistema de TlaniaPBX | Estado del sistema | funciona | notificaciones, estadísticas de la PBX y del sistema visibles |
| Estado del sistema de TlaniaPBX | Aplicar cambios (botón de la barra del marco) | funciona | Asterisk se recargó («Last reload: 14 seconds»); el botón reaparece mientras otras pruebas siguen creando cambios |
| Inventario | Abrir la página | funciona | Carga sin avisos de PHP |
| Inventario | Alta, edición y baja | no probada | Formulario de inventario de 14 campos: se abrió y se revisó; no se probó el alta. |
| Idiomas | Abrir la página | funciona | Carga sin avisos de PHP |
| Idiomas | Alta | funciona | selects: goto0=Colgar |
| Idiomas | Edición | funciona |  |
| Idiomas | Baja | funciona |  |
| Archivos de registro de Asterisk | Abrir la página | funciona | Carga sin avisos de PHP |
| Archivos de registro de Asterisk | Elegir archivo y número de líneas, mostrar | funciona | archivos: 8; con «messages» y 10 líneas la salida baja de 500 a 10 líneas |
| Configuración de archivos de registro | Abrir la página | funciona | Carga sin avisos de PHP |
| Configuración de archivos de registro | Alta, edición y baja | no probada | Configuración global: se abrió y se revisó; no se guardaron cambios (afectaría al registro de Asterisk). |
| Configuración de extensiones | Abrir la página | funciona | Carga sin avisos de PHP |
| Configuración de extensiones | Alta, edición y baja | no probada | Se verificó la tabla con una extensión de prueba; sin extensiones la página queda vacía (PBA-002). |
| Información sobre Asterisk | Abrir la página | funciona | Carga sin avisos de PHP |
| Información sobre Asterisk | Actualizar | funciona | versión: Asterisk (Versión24.0.0): Resumen |
| Configuración avanzada | Abrir la página | funciona | Carga sin avisos de PHP |
| Configuración avanzada | Buscador | funciona | filas visibles que contienen «dial»: 1 |
