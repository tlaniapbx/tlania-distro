<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pruebas de Correo Electrónico

Probado en la VM de pruebas con el dominio `uitestd.example.test` y la cuenta `uitest1`, eliminados al terminar. Los mensajes se enviaron y recibieron solo dentro de la central.

Resultados: **14** funcionan, **3** con nota, **1** fallan y **4** sin probar.

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Dominios | Crear un dominio | Funciona | Aparece en la lista y en la lista de dominios de buzones virtuales de Postfix. |
| Dominios | Eliminar un dominio | Funciona | Con confirmación; Postfix quedó sin dominios virtuales. |
| Cuentas | Crear una cuenta | Funciona | Con cuota de 10240 KB. |
| Cuentas | Entrega de un mensaje local | Funciona | Postfix lo entregó por LMTP a Cyrus y llegó a la bandeja. |
| Cuentas | Editar la cuota | Funciona | De 10240 a 20480 KB; la lista lo reflejó. |
| Cuentas | Eliminar una cuenta | Funciona | Con confirmación. |
| Cuentas | Exportar, reconstruir buzón y alta por archivo | No probado |  |
| Relay | Aplicar redes | Funciona | El archivo de redes de Postfix cambió; se restauró a `127.0.0.1/32`. |
| Webmail | Entrar con una cuenta y leer un mensaje | Funciona | Roundcube mostró el mensaje de prueba en *Entrada*. |
| Webmail | Redactar y enviar | No probado | No se envió correo hacia fuera. |
| Antispam | Validación de la política sin texto | Funciona | Muestra *Encabezado de reescritura inválido*. |
| Antispam | Guardar con texto | Funciona | El texto quedó en la configuración de SpamAssassin; se restauró. |
| Antispam | Interruptor de estado y nivel | No probado |  |
| SMTP Remoto | Validación del dominio | Funciona | Muestra *Los siguientes campos contienen errores: Dominio*. |
| SMTP Remoto | Guardar con un servidor | No probado | Cambiaría la ruta de salida del correo. |
| Listas de Correo | Crear una lista | Falla | No disponible: Mailman no está empaquetado. El aviso nombraba EL10: COR-001, corregida en una rama. |
| Estadísticas | Cargar las gráficas | Funciona con nota | *Nada que mostrar todavía* aun con un mensaje entregado. |
| Vacaciones | Validación sin cuenta | Funciona | Muestra *Correo Electrónico: [Campo vacío]*. |
| Vacaciones | Elegir una cuenta | Funciona | La ventana emergente lista las cuentas y rellena el campo. |
| Vacaciones | Habilitar la respuesta | Funciona | Se crea el filtro Sieve del buzón. |
| Vacaciones | Desactivar la respuesta | Funciona con nota | Funciona; el mensaje decía *desabilitado*: COR-003, corregida en una rama. |
| Vacaciones | Enlace *Escoger otra cuenta de correo* | Funciona con nota | Texto cortado y con un contorno extraño: COR-002. |
