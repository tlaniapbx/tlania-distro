<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Correo Electrónico

El menú **Correo Electrónico** administra el servidor de correo que trae Tlania: **Postfix** envía y recibe, **Cyrus IMAP** guarda los buzones, **SpamAssassin** filtra el spam y **Roundcube** es el correo web. Las páginas se usan en este orden: primero un **dominio**, luego las **cuentas** de ese dominio, y después, si se quiere, el relay, el antispam, las respuestas de vacaciones y el correo web.

Para esta guía se creó un dominio de pruebas con una cuenta, se envió un mensaje local y se leyó en el correo web. Todo lo creado se eliminó al terminar.

## Dominios

Menú *Correo Electrónico > Dominios*. Un dominio es la parte de la dirección que va después de la arroba. El servidor solo acepta correo de los dominios que están dados de alta aquí. Al crearlo, Postfix lo agrega a su lista de dominios de buzones virtuales.

La lista muestra cada dominio con su número de cuentas. Al pulsar el nombre de un dominio se abre su página, que solo tiene los botones **Eliminar** (con confirmación) y **Cancelar**.

![Lista de dominios.](../img/ui/correo/01-dominios.png)

1. **Crear Dominio.** Abre el formulario de la figura siguiente.
2. **Tabla.** Cada fila es un dominio y el número de cuentas que tiene.

Al guardar aparece el mensaje *Dominio ha sido creado* y el dominio queda activo en el servidor.

![Crear un dominio.](../img/ui/correo/02-nuevo-dominio.png)

1. **Nombre del dominio.** Por ejemplo `empresa.example`.
2. **Guardar.**
3. **Cancelar.** Vuelve a la lista sin crear nada.

## Cuentas

Menú *Correo Electrónico > Cuentas*. Cada cuenta es un buzón con su contraseña y su cuota de espacio.

Hay que elegir primero el dominio en la lista.

![Cuentas de un dominio.](../img/ui/correo/03-cuentas.png)

1. **Dominio.** Elige el dominio cuyas cuentas se muestran.
2. **Crear una nueva cuenta.** Abre el formulario de la figura siguiente.
3. **Exportar Cuentas.** Descarga la lista de cuentas del dominio (no se probó).
4. **Tabla.** Nombre de la cuenta, espacio usado frente a la cuota (por ejemplo *0 KB / 10240 KB*) y el enlace *Reconstruir* del buzón (no se probó).

Al guardar aparece *Cambios aplicados con éxito*. Un mensaje enviado a la nueva dirección llegó al buzón en pocos segundos.

![Crear una cuenta.](../img/ui/correo/04-nueva-cuenta.png)

1. **Una cuenta.** Alta de una sola cuenta con el formulario.
2. **Subir archivo.** Alta de varias cuentas desde un archivo (no se probó).
3. **Nombre de la cuenta.** La parte antes de la arroba; el dominio se agrega solo.
4. **Cuota (KB).** Espacio máximo del buzón.
5. **Contraseña.** Con la que la persona entra al correo web o configura su programa de correo.
6. **Reescribir contraseña.** Debe coincidir.
7. **Guardar.**

Al abrir una cuenta se ve su nombre (que no se puede cambiar), la cuota y las contraseñas ocultas. **Editar** habilita la cuota y las contraseñas, y entonces el botón principal pasa a llamarse *Aplicar cambios*. **Eliminar** borra la cuenta y su buzón, previa confirmación.

![Una cuenta existente.](../img/ui/correo/05-editar-cuenta.png)

1. **Editar.** Permite cambiar la cuota y la contraseña.
2. **Eliminar.** Borra la cuenta y su buzón.
3. **Cancelar.** Vuelve a la lista sin cambios.
4. **Cuota (KB).** Nuevo límite de espacio. En la prueba, cambiar de 10240 a 20480 se reflejó en la lista.

## Relay

Menú *Correo Electrónico > Relay*. Lista las redes que pueden enviar correo a dominios externos a través de este servidor. Todo lo que no esté en la lista solo puede enviar a los dominios propios.

Se escribe una red por línea, con su máscara (`127.0.0.1/32` es solo la propia central). Al aplicar aparece *Configuración actualizada correctamente* y la lista queda guardada en el archivo de redes de Postfix.

![Redes con permiso de relay.](../img/ui/correo/06-relay.png)

1. **Redes permitidas.** Una por línea, en formato `dirección/máscara`.
2. **Aplicar cambios.**

## Webmail

Menú *Correo Electrónico > Webmail*. Correo web **Roundcube** dentro de la propia interfaz de Tlania.

Se entra con la dirección completa de la cuenta y su contraseña. Ya dentro se ven la bandeja de entrada, *Redactar*, *Contactos*, *Configuración* y el *Modo oscuro*. En la prueba, el mensaje enviado desde la central apareció en la *Entrada* de la cuenta de ejemplo.

![Webmail: pantalla de entrada.](../img/ui/correo/07-webmail.png)

1. **Webmail integrado.** Marco con Roundcube. Es independiente de la sesión del administrador: hay que escribir usuario y contraseña de una cuenta de correo.

## Antispam

Menú *Correo Electrónico > Antispam*. Configura el filtro SpamAssassin del servidor.

Además de los controles marcados hay un interruptor de **estado** (*ON* u *OFF*) y un deslizador de **nivel** del 1 al 10: con nivel 1 se atrapa más spam pero aumentan los falsos positivos; con nivel 10 se atrapa menos y hay menos falsos positivos.

![Antispam.](../img/ui/correo/08-antispam.png)

1. **Guardar.** Aplica los cambios.
2. **Política.** *Marcar Asunto...* añade un texto al asunto de los mensajes de spam; *Capturar Spam* los aparta.
3. **Texto.** El texto que se antepone al asunto. Es obligatorio con *Marcar Asunto...*: si se deja vacío aparece *Encabezado de reescritura inválido*. El valor guardado aparece en la configuración de SpamAssassin.

## SMTP Remoto

Menú *Correo Electrónico > SMTP Remoto*. Envía todo el correo saliente a través de otro servidor (un *relay* externo), por ejemplo el de su proveedor de internet o un servicio de correo.

El interruptor de **estado** está en *OFF* de fábrica. Guardar sin llenar el dominio muestra *Los siguientes campos contienen errores: Dominio*. Esta función **no se probó con un servidor real** para no cambiar la ruta de salida del correo de la central de pruebas.

![SMTP remoto.](../img/ui/correo/09-smtp-remoto.png)

1. **Guardar.**
2. **Servidor SMTP.** *OTRO* o uno predefinido (*GMAIL*, *HOTMAIL*, *YAHOO*) que rellena el servidor.
3. **Dominio.** Nombre o dirección del servidor de salida (obligatorio). Escrito entre corchetes `[servidor]` desactiva la búsqueda de MX.
4. **Puerto.** 25 de fábrica.
5. **Usuario.** Cuenta de autenticación, por ejemplo `usuario@dominio.com`.
6. **Contraseña.** De esa cuenta. La casilla *Habilitar TLS* (debajo) permite autenticar con certificados.

## Listas de Correo

Menú *Correo Electrónico > Listas de Correo*. Listas de distribución. **En esta versión no están disponibles**: Mailman no viene empaquetado.

La página solo muestra el aviso y una tabla vacía; no se puede crear ni cambiar ninguna lista. El texto del aviso nombraba un sistema operativo que Tlania no usa (falla COR-001, ya corregida para la siguiente versión).

![Listas de correo: función no disponible.](../img/ui/correo/10-listas-de-correo.png)

1. **Aviso.** Indica que las listas de correo no están disponibles porque Mailman no está empaquetado.

## Estadísticas

Menú *Correo Electrónico > Estadísticas*. Gráficas del correo entrante por día y por mes.

En la prueba, con un mensaje entregado, ambas gráficas decían *Nada que mostrar todavía*; el servidor no tenía aún historial suficiente.

![Estadísticas del correo.](../img/ui/correo/11-estadisticas.png)

1. **Correo entrante por día.**
2. **Correo entrante por mes.**

## Vacaciones

Menú *Correo Electrónico > Vacaciones*. Respuesta automática de una cuenta mientras su dueño está ausente. Se implementa con un filtro Sieve en el buzón.

La cuenta no se escribe: se elige en una ventana emergente con la lista de cuentas, que indica cuáles ya tienen la respuesta activada. Al habilitar aparece *Mensaje de vacaciones ha sido habilitado* y el botón cambia a *Desactivar mensaje de vacaciones*. El texto puede usar la variable `{END_DATE}`, que se reemplaza por el último día.

![Respuesta de vacaciones.](../img/ui/correo/12-vacaciones.png)

1. **Habilitar mensaje de vacaciones.**
2. **Primer día.** Desde cuándo se responde.
3. **Último día.** Hasta cuándo.
4. **Cuenta elegida.** Campo de solo lectura que se llena al elegir la cuenta.
5. **Escoger otra cuenta de correo.** Abre la ventana emergente con las cuentas.
6. **Asunto.** Asunto de la respuesta automática.
7. **Mensaje.** Texto de la respuesta.
