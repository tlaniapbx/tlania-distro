<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Seguridad

Este capítulo describe el menú **Seguridad** de la interfaz web: la auditoría de accesos, las revisiones de contraseñas, el certificado HTTPS, el cortafuegos con su golpeo de puertos y GeoIP, y Fail2Ban. En cada figura, los recuadros rojos numerados señalan los controles que explica la lista que está debajo; los números coinciden.

> Todas las pruebas de este capítulo se hicieron en una central de laboratorio. Las direcciones IP de las figuras están enmascaradas.

## Auditoría

Menú: **Seguridad ▸ Auditoría**

Registro de los accesos a la interfaz web: quién entró, cuándo y qué páginas visitó. Sirve para detectar accesos que no reconoces.

![Figura 1. Auditoría](img/ui/seguridad/01-auditoria.png)

*Figura 1. Auditoría.*

1. **Muestra u oculta el filtro por fecha, tipo y usuario.**
2. **Descarga el registro de auditoría.**
3. **Número de página que se muestra.**
4. **Columnas: fecha, tipo, usuario y mensaje.**

Por defecto muestra el día de hoy. Usa el filtro (1) para elegir otra fecha, un tipo de evento (`LOGIN`, `NAVIGATION`) o un usuario. Con (3) avanzas entre páginas y con (2) descargas el resultado.

> **Nota.** Cada visita a una página genera un renglón, así que el registro crece rápido. Las direcciones IP aparecen enmascaradas en las figuras de este manual.

## Claves débiles

Menú: **Seguridad ▸ Claves Débiles**

Revisa las extensiones y los usuarios de la central y señala los que usan una contraseña débil, fácil de adivinar.

![Figura 2. Claves débiles](img/ui/seguridad/02-claves-debiles.png)

*Figura 2. Claves débiles.*

1. **Filtra la lista.**
2. **Descarga la lista de extensiones con clave débil.**
3. **Extensiones cuya contraseña es débil y su estado.**

Abre la página: la lista (3) muestra cada extensión con su descripción y estado. El filtro (1) y la descarga (2) funcionan igual que en la auditoría. Corrige las contraseñas desde el módulo de extensiones de la PBX.

> **Nota.** Una lista vacía significa que no se encontró ninguna contraseña débil.

## Configuraciones avanzadas

Menú: **Seguridad ▸ Configuraciones Avanzadas**

Opciones de seguridad que cambian la forma de acceder a la central y la contraseña de la base de datos y de la administración web.

![Figura 3. Configuraciones avanzadas](img/ui/seguridad/03-configuraciones-avanzadas.png)

*Figura 3. Configuraciones avanzadas.*

1. **Guarda los cambios de esta página.**
2. **Habilita el acceso directo y las llamadas SIP anónimas.**
3. **Nueva contraseña de la base de datos y de la administración web.**
4. **Confirmación de la contraseña.**

Activa o desactiva las opciones del bloque (2) y pulsa Guardar (1). Para cambiar la contraseña escribe la nueva en (3) y repítela en (4): si no coinciden, la página muestra un aviso y no cambia nada.

> **Nota.** La contraseña se usa a la vez para la base de datos y para la administración web de la PBX; cámbiala solo cuando tengas la nueva anotada. Con PJSIP la opción de llamadas SIP anónimas no aplica y la página lo indica.

## Certificado HTTPS (Let's Encrypt)

Menú: **Seguridad ▸ Certificado HTTPS**

Solicita y renueva el certificado HTTPS de la central con Let's Encrypt.

![Figura 4. Certificado HTTPS (Let's Encrypt)](img/ui/seguridad/04-certificado-https.png)

*Figura 4. Certificado HTTPS (Let's Encrypt).*

1. **Aviso: se debe entrar por un nombre de dominio válido, no por la dirección IP.**

Entra a la interfaz por un nombre de dominio que apunte a la central (no por la dirección IP) y vuelve a esta página para pedir el certificado.

> **Nota.** Si entras por la dirección IP la página solo muestra el aviso (1), porque Let's Encrypt valida el nombre de dominio. Esa es la situación de la figura.

## Reglas del cortafuegos

Menú: **Seguridad ▸ Cortafuegos ▸ Reglas del Cortafuegos**

Lista de reglas del cortafuegos que filtran el tráfico de la central: qué se acepta, qué se descarta y desde dónde.

![Figura 5. Reglas del cortafuegos](img/ui/seguridad/05-reglas-cortafuegos.png)

*Figura 5. Reglas del cortafuegos.*

1. **Borra las reglas marcadas.**
2. **Apaga o enciende el cortafuegos completo.**
3. **Abre el formulario para crear una regla.**
4. **Columnas: tráfico, objetivo, interfaz, origen, destino, protocolo y detalles.**
5. **Activa o desactiva esta regla.**
6. **Edita esta regla.**

Cada renglón es una regla: se evalúan en orden de arriba abajo. Con (5) activas o desactivas una regla sin borrarla; con (6) la editas; con (3) creas una nueva. Marca las casillas y pulsa (1) para borrar varias. El botón (2) apaga o enciende todo el cortafuegos.

> **Nota.** Apagar el cortafuegos deja la central sin filtro: hazlo solo en una red de confianza. Una regla nueva se coloca antes de la regla final que descarta o rechaza el resto, para que tenga efecto.

## Nueva regla

Menú: **Seguridad ▸ Cortafuegos ▸ Reglas del Cortafuegos ▸ Nueva Regla**

Formulario para crear o editar una regla del cortafuegos.

![Figura 6. Nueva regla](img/ui/seguridad/06-regla-nueva.png)

*Figura 6. Nueva regla.*

1. **Sentido del tráfico: entrada, salida o a través.**
2. **Interfaz de entrada.**
3. **Dirección de origen.**
4. **Máscara de origen.**
5. **Protocolo: todos, TCP, UDP, ICMP, IP, estado o GeoIP.**
6. **Acción: aceptar, descartar o rechazar.**
7. **Guarda la regla.**
8. **Cierra el formulario sin guardar.**

Elige el sentido del tráfico (1) y la interfaz (2), la dirección y la máscara de origen (3, 4) y de destino, el protocolo (5) y la acción (6). Según el protocolo aparecen más campos (puertos, tipo ICMP, estado o países). Pulsa Guardar (7) o Cancelar (8).

> **Nota.** Para una regla de un solo equipo usa la máscara `32`; `0.0.0.0` con máscara `0` significa cualquier dirección. Para limitar una regla a un puerto, defínelo antes en *Definir puertos*.

## Definir puertos

Menú: **Seguridad ▸ Cortafuegos ▸ Definir Puertos**

Define puertos con nombre (por ejemplo HTTP, SIP o un rango de RTP) para usarlos después en las reglas.

![Figura 7. Definir puertos](img/ui/seguridad/07-definir-puertos.png)

*Figura 7. Definir puertos.*

1. **Define un puerto o un rango con nombre.**
2. **Elimina los puertos marcados.**
3. **Filtra la lista de puertos.**
4. **Página de la lista (hay más de una).**
5. **Muestra el detalle de este puerto.**

Pulsa (1) para definir un puerto nuevo, marca los que sobran y pulsa (2) para eliminarlos. La lista tiene más de una página (4). El enlace (5) muestra el detalle.

> **Nota.** Un puerto que una regla está usando no debe eliminarse.

## Definir un puerto

Menú: **Seguridad ▸ Cortafuegos ▸ Definir Puertos ▸ Definir Puerto**

Formulario para definir un puerto o un rango de puertos.

![Figura 8. Definir un puerto](img/ui/seguridad/08-puerto-nuevo.png)

*Figura 8. Definir un puerto.*

1. **Nombre del puerto.**
2. **Puerto o inicio del rango.**
3. **Fin del rango (opcional).**
4. **Comentario.**
5. **Guarda el puerto.**
6. **Vuelve sin guardar.**

Escribe el nombre (1), elige el protocolo, el puerto (2) y, si es un rango, el último puerto (3). Añade un comentario (4) y pulsa Guardar (5).

> **Nota.** El puerto nuevo aparece en la última página de la lista.

## Lista blanca

Menú: **Seguridad ▸ Cortafuegos ▸ Lista Blanca**

Direcciones IP que el cortafuegos nunca bloquea.

![Figura 9. Lista blanca](img/ui/seguridad/09-lista-blanca.png)

*Figura 9. Lista blanca.*

1. **Agrega una dirección IP que el cortafuegos nunca bloquea.**
2. **Quita las direcciones marcadas.**
3. **Direcciones de la lista blanca y su nota.**

Pulsa (1) para agregar una dirección; marca las que quieras quitar y pulsa (2). La tabla (3) muestra cada dirección y su nota.

> **Nota.** Agrega aquí la dirección desde la que administras la central.

## Agregar una dirección a la lista blanca

Menú: **Seguridad ▸ Cortafuegos ▸ Lista Blanca ▸ Agregar**

Formulario para agregar una dirección a la lista blanca.

![Figura 10. Agregar una dirección a la lista blanca](img/ui/seguridad/10-ip-nueva.png)

*Figura 10. Agregar una dirección a la lista blanca.*

1. **Dirección IP que se debe permitir siempre.**
2. **Nota para recordar el motivo.**
3. **Guarda la dirección.**
4. **Vuelve sin guardar.**

Escribe la dirección (1) y una nota (2) para recordar por qué está permitida, y pulsa Guardar (3).

> **Nota.** Si escribes algo que no es una dirección IP, la página muestra un aviso de validación y no guarda nada.

## Interfaces del golpeo de puertos

Menú: **Seguridad ▸ Cortafuegos ▸ Interfaces Golpeo de Puertos**

El golpeo de puertos (port knocking) oculta un puerto hasta que el usuario toca una secuencia previa. Esta página lista las interfaces donde está activo.

![Figura 11. Interfaces del golpeo de puertos](img/ui/seguridad/11-golpeo-interfaces.png)

*Figura 11. Interfaces del golpeo de puertos.*

1. **Quita la protección de la interfaz marcada.**
2. **Interfaz, protección y puerto que se debe tocar.**

Marca una interfaz protegida y pulsa (1) para quitarle la protección. La tabla (2) muestra la interfaz, su protección y el puerto que se debe tocar.

> **Nota.** No actives el golpeo en los puertos de la interfaz web ni de SSH desde los que administras la central.

## Usuarios del golpeo de puertos

Menú: **Seguridad ▸ Cortafuegos ▸ Usuarios Golpeo de Puertos**

Usuarios autorizados para abrir puertos mediante golpeo de puertos.

![Figura 12. Usuarios del golpeo de puertos](img/ui/seguridad/12-golpeo-usuarios.png)

*Figura 12. Usuarios del golpeo de puertos.*

1. **Revoca las autorizaciones marcadas.**
2. **Autoriza a un usuario nuevo.**
3. **Usuarios y puertos que tienen autorizados.**

Pulsa (2) para autorizar a un usuario; marca los existentes y pulsa (1) para revocarles la autorización. La tabla (3) muestra sus puertos.

## Autorizar un usuario

Menú: **Seguridad ▸ Cortafuegos ▸ Usuarios Golpeo de Puertos ▸ Autorizar nuevo usuario**

Formulario para autorizar a un usuario y elegir los puertos que puede abrir.

![Figura 13. Autorizar un usuario](img/ui/seguridad/13-golpeo-usuario-nuevo.png)

*Figura 13. Autorizar un usuario.*

1. **Marca cada puerto que el usuario puede abrir.**
2. **Aplica los cambios.**

Elige el usuario, marca cada puerto que podrá abrir (1) y pulsa Aplicar cambios (2).

> **Nota.** Solo aparecen los usuarios de la central que todavía no tienen autorización.

## Clave de GeoIP

Menú: **Seguridad ▸ Cortafuegos ▸ GeoIP KEY**

Guarda la clave de licencia de MaxMind que usan las reglas por país y el mapa de GeoIP.

![Figura 14. Clave de GeoIP](img/ui/seguridad/14-geoip-clave.png)

*Figura 14. Clave de GeoIP.*

1. **License Key de MaxMind.**
2. **Guarda la clave.**

Obtén una clave gratuita en el sitio de MaxMind, pégala en (1) y pulsa Guardar (2). Si la clave está vacía, la página muestra *Error de Validación: Clave de licencia no válida*, como en la figura.

## Mapa de GeoIP

Menú: **Seguridad ▸ Cortafuegos ▸ Mapa GeoIP**

Mapa de los países desde los que llegan conexiones a la central.

![Figura 15. Mapa de GeoIP](img/ui/seguridad/15-geoip-mapa.png)

*Figura 15. Mapa de GeoIP.*

1. **La página no muestra ningún mapa.**

Abre la página después de guardar la clave de GeoIP.

> **Nota.** En la prueba, sin la clave de GeoIP, la página muestra un panel vacío, sin mapa ni mensaje (ver SEG-006 en las fallas).

## Administrador de Fail2Ban

Menú: **Seguridad ▸ Fail2Ban ▸ Administrador**

Fail2Ban bloquea durante un tiempo las direcciones que fallan demasiadas veces al entrar. Esta página administra sus cárceles (jails).

![Figura 16. Administrador de Fail2Ban](img/ui/seguridad/16-fail2ban-administrador.png)

*Figura 16. Administrador de Fail2Ban.*

1. **Apaga o enciende Fail2Ban.**
2. **Cárcel, intentos fallidos, tiempo de bloqueo, lista blanca y estado.**
3. **Muestra el detalle de la cárcel.**

El botón (1) apaga o enciende Fail2Ban. La tabla (2) muestra cada cárcel: asterisk, sshd, postfix, apache y cyrus. Con (3) abres el detalle de una cárcel.

> **Nota.** La lista blanca de fábrica solo contiene `127.0.0.1` y `::1`: la dirección desde la que administras no está protegida (ver SEG-005).

## Detalle de una cárcel de Fail2Ban

Menú: **Seguridad ▸ Fail2Ban ▸ Administrador ▸ Ver**

Detalle de una cárcel de Fail2Ban.

![Figura 17. Detalle de una cárcel de Fail2Ban](img/ui/seguridad/18-fail2ban-carcel.png)

*Figura 17. Detalle de una cárcel de Fail2Ban.*

1. **Número de intentos fallidos antes de bloquear.**
2. **Horas que dura el bloqueo.**
3. **Direcciones que esta cárcel nunca bloquea (lista blanca).**
4. **Indica si la cárcel está activada.**
5. **Guarda los cambios de la cárcel.**

Cambia el número de intentos fallidos (1) y las horas de bloqueo (2), agrega a la lista blanca (3) las direcciones que nunca deben bloquearse y pulsa Modificar (5). La casilla (4) muestra si la cárcel está activada.

> **Nota.** Una cárcel con pocos intentos y muchas horas de bloqueo es más estricta, pero bloquea antes a un administrador que se equivoca de contraseña.

## IPs bloqueadas

Menú: **Seguridad ▸ Fail2Ban ▸ IPs Bloqueadas**

Direcciones que Fail2Ban tiene bloqueadas en este momento.

![Figura 18. IPs bloqueadas](img/ui/seguridad/17-fail2ban-bloqueadas.png)

*Figura 18. IPs bloqueadas.*

1. **Desbloquea las direcciones marcadas.**
2. **Cárcel, dirección y país de cada IP bloqueada.**

Marca las direcciones que quieras liberar y pulsa (1); la página pide confirmación. La tabla (2) muestra la cárcel, la dirección y el país.

> **Nota.** Si te bloqueas a ti mismo, otro administrador (o la consola del servidor) puede liberarte desde aquí.

## Cómo se probó

El resultado de cada función probada, página por página, está en [pruebas/seguridad.md](pruebas/seguridad.md). Lo que falló, con su causa y su estado de reparación, está en [fallas/seguridad.md](fallas/seguridad.md).
