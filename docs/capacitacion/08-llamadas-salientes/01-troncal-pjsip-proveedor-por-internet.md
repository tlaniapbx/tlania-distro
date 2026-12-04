<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal PJSIP (proveedor por Internet)

**Para qué sirve.** Conecta la central con un proveedor de telefonía por Internet. Ejemplo: la
oficina contrata diez líneas con un proveedor SIP para no depender de líneas físicas; con esta
troncal, las llamadas a celulares salen por Internet.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal PJSIP**.

## Paso a paso: conectar un proveedor por Internet

Tenga a mano los datos que le entregó su proveedor. En este ejemplo usamos datos ficticios.

1. Entre en **Líneas troncales** y elija **Añadir Troncal PJSIP**.
2. En **Nombre de la línea troncal** (arriba) escriba un nombre claro, por ejemplo
   «Proveedor Internet».
3. En **CallerID Saliente** escriba el número principal de la empresa, si su proveedor lo permite.
4. En **Configuración PJSIP**, en **Nombre de la línea troncal** escriba un nombre corto sin
   espacios, por ejemplo «proveedor-internet».
5. En **Usuario** escriba «usuario-del-proveedor» (el usuario real que le dio el proveedor).
6. En **Contraseña** escriba la contraseña que le dio el proveedor.
7. Deje **Autenticación** en **Saliente** y **Registro** en **Enviar**, salvo que el proveedor
   indique otra cosa.
8. En **Servidor SIP** escriba la dirección del proveedor, por ejemplo «proveedor.ejemplo».
9. En **Puerto Servidor SIP** escriba el puerto que indique el proveedor.
10. Pulse **Enviar** y después **Aplicar cambios** en la barra superior.

> **¿Qué es el registro?** Es el «aviso» que la central envía al proveedor para decirle «aquí
> estoy, mándame las llamadas». Si el registro falla, no entran ni salen llamadas por esa troncal.

## Las opciones de la pantalla

![Troncal PJSIP (proveedor por Internet), parte 1](../img/pbx/trunks-pjsip-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo para reconocer la troncal en las listas.
   Use algo claro, como «Proveedor Internet».
2. **CallerID Saliente.** El número que verá la persona a la que usted llama, para las llamadas que
   salen por esta troncal. Si escribe la palabra «hidden» delante del número, se oculta el número,
   siempre que la línea lo permita. Normalmente se pone el número principal de la empresa.
3. **Opciones CID.** Decide qué número de identificación puede salir por esta troncal.
   **Permitir Cualquier CID** deja pasar todos. **Bloquear CID Foráneos** bloquea los números de
   llamadas desviadas desde fuera de la central. **Remover CNAM** quita el nombre y deja solo el
   número. **Forzar CID del Troncal** usa siempre el CallerID de esta troncal, salvo en rutas de
   emergencia. Normalmente se deja en **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes pueden ir a la vez por esta troncal. Las
   entrantes no cuentan. Vacío significa sin límite. Póngale el número de líneas que contrató.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación para esta troncal. Solo cambian
   si marca **Invalidar**. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si la troncal responde «ocupado» o «número inválido», la central
   prueba con la siguiente troncal de la ruta. Sin marcar, solo pasa a la siguiente cuando hay
   congestión (todas las líneas ocupadas). Normalmente se deja sin marcar.
7. **Deshabilitar línea troncal.** Apaga esta troncal en todas las rutas donde se usa, sin
   borrarla. Útil si el proveedor tiene una falla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo por esta
   troncal, con los cuadros **anteponer**, **prefijo** y **patrón de coincidencia** (vea la tabla
   de símbolos al inicio del capítulo). La primera regla que coincide se aplica y las demás se
   ignoran. Todo es opcional; si no hay reglas, el número sale igual.
9. **Asistente de reglas de marcación.** Una lista con reglas listas para usar, por ejemplo
   «marcar siempre con prefijo» o «subir desde CSV» (cargar los patrones desde una hoja de
   cálculo). Algunas opciones solo sirven para Norteamérica. Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas de esta troncal.
    Sirve, por ejemplo, si la troncal está detrás de otra central que pide un 9. En la mayoría de
    los casos se deja en blanco.
11. **Nombre de la línea troncal** (Configuración PJSIP). Nombre técnico único de la troncal, sin
    espacios. Ejemplo: «proveedor-internet».
12. **Usuario.** El usuario que le dio el proveedor para conectarse.
13. **Contraseña.** La contraseña que le dio el proveedor. No la comparta.
14. **Autenticación.** Cuándo se pide usuario y contraseña. Con un proveedor, lo habitual es
    **Saliente** (la central se identifica ante el proveedor).
15. **Registro.** Cuándo se usa el registro. Con un proveedor, lo habitual es **Enviar**.

![Troncal PJSIP (proveedor por Internet), parte 2](../img/pbx/trunks-pjsip-02.png)

1. **Servidor SIP.** El nombre o la dirección del servidor de su proveedor, por ejemplo
   «proveedor.ejemplo». Lo indica el proveedor.
2. **Puerto Servidor SIP.** El puerto en el que escucha el proveedor. Lo indica el proveedor.
3. **Contexto.** Dónde entran en la central las llamadas que llegan por esta troncal. Viene con
   «from-pstn». Normalmente se deja como está.
4. **Transporte.** La forma de conexión: **UDP**, **TCP** o **TLS** (cifrada). Use la que indique
   el proveedor; casi siempre es **UDP**.
5. **Modo DTMF.** Cómo se envían los tonos de las teclas (por ejemplo, cuando marca una opción de
   un menú). **Automático** funciona con la mayoría de los proveedores.
6. **Dominio From.** Dominio que la central pone como remitente al llamar. Solo si el proveedor lo
   pide.
7. **Usuario From.** Usuario que la central pone como remitente al llamar. Solo si el proveedor lo
   pide.
8. **Usuario de contacto.** Extensión o usuario con que se identifican las llamadas que entran.
   Si se deja vacío, vale «s». Normalmente se deja como está.
9. **Intervalo de Reintento General.** Segundos que espera la central antes de volver a intentar
   el registro. Viene en 60. Normalmente se deja como está.
10. **Reintentos Máximos.** Cuántas veces reintenta el registro antes de rendirse. Viene en 10.
    Normalmente se deja como está.
11. **Expiración.** Cada cuántos segundos se renueva el registro. Viene en 3600. Normalmente se
    deja como está.
12. **Frecuencia Qualify.** Cada cuántos segundos la central comprueba que el proveedor responde.
    Viene en 60. Normalmente se deja como está.
13. **Activar o no Encriptación de Medios.** Cifra la voz (SRTP). Actívelo solo si el proveedor
    lo ofrece.
14. **RTP Simétrico.** Ajuste técnico del envío de la voz. Casi siempre debe estar en **Sí**.
15. **Reescribir Contacto.** Corrige la dirección de la central cuando está detrás de un router.
    Normalmente se deja en **Sí**.
16. **Progreso Inband.** Cómo se indica que el teléfono de destino está sonando. Normalmente se
    deja en **No**.
17. **Rechazo Auth Permanente.** Si es **Sí**, un error de usuario o contraseña se trata como
    definitivo y la central deja de intentar. Normalmente se deja en **No**.

![Troncal PJSIP (proveedor por Internet), parte 3](../img/pbx/trunks-pjsip-03.png)

1. **Medios Directos.** Permite que la voz viaje directamente entre los equipos sin pasar por la
   central. Normalmente se deja en **No**.
2. **Confiar RPID/PAI.** Acepta el número de identificación que envía el proveedor en ciertos
   datos técnicos. Normalmente se deja en **No**, salvo que el proveedor lo pida.
3. **Soporte T.38 UDPTL.** Activa T.38, una forma especial de enviar faxes por Internet. Solo si
   usa fax y el proveedor lo admite.
4. **T.38 UDPTL NAT.** Ajuste de T.38 para cuando la central está detrás de un router. Normalmente
   se deja como está.
5. **Corrección Errores T.38 UDPTL.** Método para corregir errores en los faxes T.38. Normalmente
   se deja en **Ninguno**.
6. **Detección de Fax.** Si detecta el tono de un fax, envía la llamada a la extensión de fax.
   Actívelo solo si recibe faxes por esta troncal.
7. **Coincidencia (permitir).** Las direcciones desde las que se aceptan llamadas de esta troncal.
   Si se deja en blanco, la central lo llena sola. Normalmente se deja en blanco.
8. **Admitir Path.** Ajuste técnico del registro para ciertos servidores intermedios.
   Normalmente se deja en **No**.
9. **Proxy saliente.** Un servidor intermedio por el que deben pasar las llamadas. Solo si el
   proveedor lo indica.
10. **Usuario igual a teléfono (user=phone).** Marca el número como número telefónico en los datos
    que se envían. Solo si el proveedor lo pide; normalmente se deja en **No**.
11. **Stir/Shaken.** Sistema de verificación del número que llama, usado por algunos proveedores
    contra las llamadas falsas. Normalmente se deja como está.

![Troncal PJSIP (proveedor por Internet), parte 4](../img/pbx/trunks-pjsip-04.png)

1. **Códecs.** El códec es la forma en que se «empaqueta» la voz para enviarla. Marque los que
   acepte su proveedor; los demás se desactivan. Arrastre para cambiar el orden de preferencia.
   Si no sabe, deje los que vienen marcados.

---

[← Anterior](00-llamadas-salientes.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](02-troncal-dahdi-linea-analogica.md)
