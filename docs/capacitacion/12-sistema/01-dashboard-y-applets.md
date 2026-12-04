<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Tablero (Dashboard) y applets

**Para qué sirve.** Es la primera pantalla después de entrar. Como el tablero de un coche, muestra de
un vistazo si la central está sana: cuánto procesador y memoria usa, si sus servicios están
encendidos y cuánto espacio queda en el disco. Si una mañana nadie puede llamar, aquí se ve primero
si algún servicio está detenido.

**Dónde está.** Sistema › Dashboard (se abre solo al entrar).

![Dashboard del sistema](../../manual/img/ui/sistema/01-dashboard.png)

1. **Menú principal.** Las categorías de la interfaz: Sistema, Agenda, Correo Electrónico, PBX, Reportes, Extras, Mi extensión y Seguridad.
2. **Cuadrícula de applets.** Un «applet» es un recuadro pequeño con un dato. Hay *Recursos del Sistema* (procesador, memoria y tiempo encendida), *Estado de Procesos* (servidores telefónico, de mensajería, de correo, de base de datos y web), *Discos Duros*, *Gráfico de Rendimiento*, *Anuncios* y *Actividad de Comunicación* (llamadas, canales, extensiones y troncales registradas). Cada uno tiene un icono para actualizarse y se puede arrastrar a otra posición.
3. **Obtener reporte de directorios.** Calcula cuánto espacio ocupan la configuración, los mensajes de voz, las grabaciones y los anuncios. Puede tardar y hacer más lenta la central mientras corre; úselo fuera del horario de más llamadas.

En *Estado de Procesos* cada servicio tiene una flecha a la derecha para iniciarlo, detenerlo o
reiniciarlo. Detener un servicio corta el servicio que presta (por ejemplo, detener el servidor
telefónico corta todas las llamadas).

> **Nota.** En una instalación nueva el applet *Anuncios* puede decir que no está instalado el
> soporte de noticias, y «Ultimo acceso» se lee sin acento (falla SIS-010). No afecta el funcionamiento.

## Paso a paso: elegir qué applets ve cada usuario

### Paso 1. Abrir el Administrador de Applets

Desde el Dashboard abra el administrador de applets. Cada usuario escoge los suyos: su selección no
cambia lo que ven los demás.

### Paso 2. Marcar los applets

![Administrador de Applets](../../manual/img/ui/sistema/02-applets.png)

1. **Seleccionar/Deseleccionar Todo.** Marca o desmarca todas las casillas de un golpe.
2. **Lista de applets.** Cada fila es un applet; la casilla *Activado* decide si aparece en su Dashboard.
3. **Guardar.** Aplica la selección. El Dashboard cambia de inmediato.

## Cómo comprobar que funciona

Vuelva al Dashboard: solo deben verse los applets que dejó marcados.

---

[← Anterior](00-sistema.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](02-cabecera-y-ayuda.md)
