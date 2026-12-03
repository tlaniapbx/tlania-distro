<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: llamadas que salen

Este capítulo explica cómo salen las llamadas de la oficina hacia la calle: a un celular, a un
número fijo o a otra ciudad.

Cuando una persona marca un número desde su teléfono, la llamada recorre este camino:

1. **La extensión marca.** La extensión es el teléfono interno de cada persona.
2. **La ruta saliente decide.** La ruta saliente es una regla que mira el número marcado y decide
   por dónde debe salir. Para reconocer el número usa un **patrón de marcación** (una «plantilla»
   de dígitos, por ejemplo «cualquier número de 10 dígitos»).
3. **La troncal lleva la llamada.** La troncal es la conexión de la central con la compañía
   telefónica. Una central puede tener varias.
4. **La compañía telefónica entrega la llamada** al número de destino.

Hay dos tipos de troncal que verá casi siempre:

- **Troncal DAHDI (línea analógica).** Las líneas telefónicas normales de la compañía se conectan a
  una tarjeta instalada dentro del servidor. La central agrupa esas líneas en un **grupo**; el
  primero se llama **g0** (grupo cero). Una troncal DAHDI usa ese grupo.
- **Troncal PJSIP (proveedor por Internet).** Un **proveedor SIP** es una empresa que vende líneas
  telefónicas que funcionan por Internet. La central se conecta a ese proveedor con un usuario y
  una contraseña que el proveedor le entrega.

> **¿Qué es el CallerID saliente?** Es el número que ve la persona a la que usted llama en la
> pantalla de su teléfono. Normalmente es el número principal de la empresa.

### Cómo se escriben los patrones de marcación

Los patrones de marcación aparecen en las rutas salientes y en las troncales. Usan estos símbolos,
tal como los describe la ayuda del propio sistema:

| Símbolo | Qué significa | Ejemplo |
|---|---|---|
| **X** | Cualquier dígito del 0 al 9 | `XXXX` = cualquier número de 4 dígitos |
| **Z** | Cualquier dígito del 1 al 9 | `Z` = cualquier dígito menos el 0 |
| **N** | Cualquier dígito del 2 al 9 | `NXXXXXXXXX` = 10 dígitos que no empiezan con 0 ni con 1 |
| **[1-5]** | Cualquiera de los dígitos entre corchetes; el guion marca un rango | `[1237-9]` = 1, 2, 3, 7, 8 o 9 |
| **.** (punto) | Comodín: uno o más dígitos cualesquiera | `00.` = todo lo que empiece con 00 |
| **\|** (raya) | En pantalla separa el **prefijo** del **patrón de coincidencia** | el prefijo se quita antes de enviar |
| **+** | En pantalla une el cuadro **anteponer** con el resto: esos dígitos se agregan delante | anteponer un código antes de enviar |

En cada línea de patrón hay hasta cuatro cuadros:

- **anteponer**: dígitos que se agregan delante del número antes de enviarlo.
- **prefijo**: dígitos que el usuario marca y que se quitan antes de enviar. Por ejemplo, el 9 que
  algunas oficinas marcan «para sacar línea».
- **patrón de coincidencia**: la plantilla del número.
- **Identificador de llamada** (solo en rutas): si se llena, la regla solo vale para las
  extensiones cuyo número coincida.

## Troncal PJSIP (proveedor por Internet)

**Para qué sirve.** Conecta la central con un proveedor de telefonía por Internet. Ejemplo: la
oficina contrata diez líneas con un proveedor SIP para no depender de líneas físicas; con esta
troncal, las llamadas a celulares salen por Internet.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal PJSIP**.

### Paso a paso: conectar un proveedor por Internet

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

### Las opciones de la pantalla

![Troncal PJSIP (proveedor por Internet), parte 1](img/pbx/trunks-pjsip-01.png)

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

![Troncal PJSIP (proveedor por Internet), parte 2](img/pbx/trunks-pjsip-02.png)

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

![Troncal PJSIP (proveedor por Internet), parte 3](img/pbx/trunks-pjsip-03.png)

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

![Troncal PJSIP (proveedor por Internet), parte 4](img/pbx/trunks-pjsip-04.png)

1. **Códecs.** El códec es la forma en que se «empaqueta» la voz para enviarla. Marque los que
   acepte su proveedor; los demás se desactivan. Arrastre para cambiar el orden de preferencia.
   Si no sabe, deje los que vienen marcados.

## Troncal DAHDI (línea analógica)

**Para qué sirve.** Conecta la central con las líneas telefónicas normales de la compañía, que
llegan a la tarjeta de líneas instalada en el servidor. Ejemplo: la oficina tiene cuatro líneas
de la compañía local conectadas a la tarjeta; con esta troncal, la central las usa para llamar.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal DAHDI**.

### Paso a paso: usar las líneas de la tarjeta analógica

1. Entre en **Líneas troncales** y elija **Añadir Troncal DAHDI**.
2. En **Nombre de la línea troncal** escriba «Líneas analógicas».
3. En **CallerID Saliente** escriba el número principal de la empresa (en líneas analógicas la
   compañía suele mostrar el número de la línea, sin importar este valor).
4. En **Líneas DAHDI** elija **Grupo 0 Ascendente**, que corresponde al grupo **g0**: todas las
   líneas del grupo cero, probadas en orden.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Paso a paso: crear la ruta «Celulares y nacionales»

1. Entre en **Rutas salientes** (vea la sección más adelante) y cree una ruta nueva.
2. En **Nombre de Ruta** escriba «Celulares y nacionales».
3. En **Patrones de marcación a usar en esta Ruta**, en el cuadro **patrón de coincidencia**,
   escriba `NXXXXXXXXX` (10 dígitos que no empiezan con 0 ni con 1). Deje vacíos **anteponer** y
   **prefijo**.
4. En **Secuencia de troncal para rutas coincidentes** elija la troncal «Líneas analógicas».
5. Pulse **Enviar** y después **Aplicar cambios**.

Ahora, cuando una extensión marque un número de 10 dígitos, la llamada saldrá por las líneas
analógicas.

### Las opciones de la pantalla

![Troncal DAHDI (línea analógica), parte 1](img/pbx/trunks-dahdi-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal, por ejemplo «Líneas
   analógicas».
2. **CallerID Saliente.** El número que verá la persona a la que usted llama. Escribiendo «hidden»
   delante se oculta, si la línea lo permite.
3. **Opciones CID.** Qué número de identificación puede salir. Igual que en la troncal PJSIP.
   Normalmente se deja en **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez puede usar la troncal. Vacío
   significa sin límite. Normalmente se deja vacío.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación; solo cambian si marca
   **Invalidar**. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si la línea da «ocupado» o «número inválido», prueba la siguiente
   troncal de la ruta. Normalmente se deja sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo por las líneas,
   con **anteponer**, **prefijo** y **patrón de coincidencia**. Por ejemplo, quitar dígitos que la
   compañía local no necesita. Todo es opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar, como «eliminar prefijos de
   números locales», útil en líneas analógicas. Algunas opciones solo sirven para Norteamérica.
   Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. En líneas
    analógicas a veces se usa una «w» (una pequeña pausa) para esperar el tono de marcar y no
    perder dígitos. En la mayoría de los casos se deja en blanco.
11. **Líneas DAHDI.** Qué líneas de la tarjeta usa esta troncal: un grupo o un canal (una línea
    suelta) configurados en el módulo de tarjetas. Elija **Grupo 0 Ascendente** (g0) para usar
    todas las líneas del grupo cero. Las opciones «Round Robin» reparten las llamadas entre las
    líneas por turnos.

## Troncal IAX2

**Para qué sirve.** IAX2 es otra forma de conectar la central por Internet, usada sobre todo
para unir dos centrales Asterisk entre sí. Ejemplo: la oficina central y una sucursal, cada una
con su propia central, se llaman entre extensiones sin pagar llamadas.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal IAX2**.

### Las opciones de la pantalla

![Troncal IAX2, parte 1](img/pbx/trunks-iax2-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal.
2. **CallerID Saliente.** El número que verá la persona a la que usted llama.
3. **Opciones CID.** Qué número de identificación puede salir. Normalmente se deja en
   **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez. Vacío significa sin límite.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si da «ocupado», prueba la siguiente troncal. Normalmente se deja
   sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo, con
   **anteponer**, **prefijo** y **patrón de coincidencia**. Todo es opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar. Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. Normalmente se
    deja en blanco.
11. **Nombre de la línea troncal** (Opciones salientes). Nombre técnico único, sin espacios.
12. **Detalles del par.** Los datos de conexión con el otro lado: dirección del servidor, usuario,
    contraseña y tipo. Vienen como plantilla con asteriscos; reemplácelos con los datos que le
    entregue el técnico o el proveedor.

![Troncal IAX2, parte 2](img/pbx/trunks-iax2-02.png)

1. **Contexto del usuario.** Casi siempre es el nombre o número de cuenta que le dio el proveedor.
   Con él se definen los detalles del usuario de abajo.
2. **Detalles del usuario.** Los datos para recibir llamadas desde el otro lado: contraseña, tipo
   y contexto. Vienen como plantilla; los completa el técnico.

## Troncal personalizada

**Para qué sirve.** Para equipos o servicios especiales que no son PJSIP, DAHDI ni IAX2. La usa
casi siempre un técnico.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal CUSTOM**.

### Las opciones de la pantalla

![Troncal personalizada, parte 1](img/pbx/trunks-custom-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal.
2. **CallerID Saliente.** El número que verá la persona a la que usted llama.
3. **Opciones CID.** Qué número de identificación puede salir. Normalmente se deja en
   **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez. Vacío significa sin límite.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si da «ocupado», prueba la siguiente troncal. Normalmente se deja
   sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo. Todo es
   opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar. Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. Normalmente se
    deja en blanco.
11. **Cadena de marcación personalizada.** La instrucción técnica para marcar por este equipo. Debe
    incluir la palabra `$OUTNUM$` donde va el número marcado. La escribe el técnico.

## Rutas salientes

**Para qué sirve.** Deciden por qué troncal sale cada llamada según el número marcado. Ejemplo:
los números de 10 dígitos salen por las líneas analógicas y las llamadas internacionales por el
proveedor de Internet, que es más barato.

**Dónde está.** PBX › Configuración PBX › Conectividad › Rutas salientes.

El paso a paso para crear la ruta «Celulares y nacionales» está en la sección «Troncal DAHDI
(línea analógica)».

> **Importante.** Las rutas se revisan en orden, de arriba hacia abajo. La primera cuyo patrón
> coincide con el número marcado es la que se usa. Una ruta con un patrón muy amplio (por ejemplo,
> solo un punto) colocada arriba «se come» las llamadas de las rutas de abajo.

### Las opciones de la pantalla

![Rutas salientes, parte 1](img/pbx/routing-01.png)

1. **Nombre de Ruta.** Describe qué llamadas permite la ruta, por ejemplo «Celulares y nacionales»
   o «Internacional».
2. **Identificador CID de Ruta.** CallerID opcional para las llamadas de esta ruta. Si se llena,
   reemplaza a los demás, salvo el de emergencia, el que la troncal obliga a usar y el de llamadas
   desviadas. Si marca **Anular Extensión**, también reemplaza el de cada extensión. Normalmente
   se deja vacío.
3. **Contraseña de la ruta.** Si se llena, el sistema pide esta contraseña numérica antes de dejar
   pasar la llamada. Útil para limitar llamadas internacionales. Si usa **Conjunto de PIN**, deje
   este campo vacío.
4. **Tipo de Ruta.** **Emergencia**: la ruta es para números de emergencia y usa el CallerID de
   emergencia de cada extensión. **Intra-Compañía**: la ruta une sedes de la misma empresa y
   conserva el número de extensión como identificación. Normalmente no se marca ninguno.
5. **¿Música en espera?** La música que se oye durante la llamada en ciertos momentos. Puede
   elegir una distinta según el destino. Normalmente **por defecto**.
6. **Grupo Horario.** Si elige un grupo horario (un horario guardado), la ruta solo funciona en
   esas horas. Sin elegir, funciona siempre.
7. **Posición.** En qué lugar de la lista de rutas se coloca esta. Recuerde que se revisan en
   orden.
8. **Grabación de LLamadas.** Si se graban las llamadas de esta ruta. **Permitir** respeta lo que
   diga cada extensión. **Grabar al atender** graba desde que contestan. **Grabar inmediatamente**
   graba desde el inicio, incluido el timbre. Normalmente **Permitir**.
9. **Conjunto de PIN.** Una lista de PIN (claves numéricas) que el usuario debe marcar para usar
   la ruta. Vea «Conjuntos de PIN». Normalmente **Ninguno**.
10. **Patrones de marcación.** Los números que acepta esta ruta, con los cuadros **anteponer**,
    **prefijo**, **patrón de coincidencia** e **Identificador de llamada** (vea la tabla de
    símbolos al inicio del capítulo). Si el número coincide, ninguna ruta posterior se prueba.
    Use **Agregar Más Patrones de Marcado** para añadir líneas.
11. **Asistente de reglas de marcación.** Agrega patrones listos (locales, internacionales,
    emergencia) o los carga desde un archivo CSV. Los patrones que propone son de Norteamérica;
    revíselos antes de usarlos. Normalmente es más claro escribir el patrón a mano.
12. **Destino opcional en caso de Congestión.** A dónde va la llamada si todas las troncales
    están congestionadas (todas las líneas ocupadas), por ejemplo un anuncio. Con **Congestión
    Normal** se oye el mensaje «todas las líneas están ocupadas» o el que defina en «Mensajes de
    ruta congestionada». Normalmente se deja en **Congestión Normal**.

## Conjuntos de PIN

**Para qué sirve.** Crean listas de claves numéricas (PIN) para controlar quién puede usar una
ruta. Ejemplo: solo gerencia puede llamar al extranjero; cada gerente tiene su PIN y lo marca
antes de la llamada.

**Dónde está.** PBX › Configuración PBX › Configuración › Conjunto de PIN.

### Paso a paso: pedir PIN para llamadas internacionales

1. Entre en **Conjunto de PIN** y cree uno nuevo.
2. En **Descripción** escriba «Gerencia».
3. En **Lista de PIN** escriba un PIN por línea, uno para cada persona autorizada.
4. Pulse **Enviar**.
5. En la ruta internacional, en **Conjunto de PIN**, elija «Gerencia». Pulse **Enviar** y
   **Aplicar cambios**.

### Las opciones de la pantalla

![Conjuntos de PIN, parte 1](img/pbx/pinsets-01.png)

1. **Descripción.** El nombre de esta lista de PIN, por ejemplo «Gerencia».
2. **Registrar en CDR?** Si se marca, el PIN usado queda guardado en el registro de llamadas
   (CDR). Así puede saber quién hizo cada llamada.
3. **Lista de PIN.** Los PIN permitidos, uno por línea. Use claves que no sean fáciles de adivinar.

## Mensajes de ruta congestionada

**Para qué sirve.** Eligen lo que escucha la persona cuando su llamada no puede salir. Ejemplo:
todas las líneas están ocupadas y el usuario oye «todas las líneas están ocupadas» en lugar de un
tono que no entiende.

**Dónde está.** PBX › Configuración PBX › Configuración › Mensajes de Ruta Congestionada.

### Las opciones de la pantalla

![Mensajes de ruta congestionada, parte 1](img/pbx/outroutemsg-01.png)

1. **Mensaje o Tono** (Rutas Estándar). Lo que se oye si no hay troncales disponibles en las rutas
   normales. Normalmente se deja como está.
2. **Mensaje o Tono** (Rutas Intra-Compañía). Lo mismo, pero solo para rutas marcadas como
   intra-compañía.
3. **Mensaje o Tono** (Rutas de Emergencia). Lo que se oye si una llamada de emergencia no puede
   salir. Conviene un mensaje que pida usar otro medio, como un celular.
4. **Mensaje o Tono** (Números no asignados). Lo que se oye si el número marcado no existe.
5. **Mensaje o Tono** (Sin Respuesta). Lo que se oye si nadie contesta. El mensaje por omisión
   dice que el número no responde.
6. **Mensaje o Tono** (Número o Dirección Incompletos). Lo que se oye si el número marcado está
   incompleto, casi siempre porque es demasiado corto. El mensaje por omisión pide revisar el
   número.

## Balanceo de troncales

**Para qué sirve.** Pone límites o reparte las llamadas entre troncales. Ejemplo: el plan del
proveedor incluye 1000 minutos al mes; al llegar al límite, esa troncal deja de usarse y la
llamada sale por otra.

**Dónde está.** PBX › Configuración PBX › Otros › Balanceo de troncal.

El balanceo crea una troncal «balanceada» que luego se elige en la **Secuencia de troncal** de una
ruta, como cualquier otra troncal.

### Las opciones de la pantalla

![Balanceo de troncales, parte 1](img/pbx/trunkbalance-01.png)

1. **Desactivar Balanceo de Troncal.** Si se activa, esta troncal balanceada no permite llamadas,
   sin importar las demás reglas.
2. **Descripción de Troncal.** Un nombre para esta troncal balanceada, por ejemplo «Proveedor 1000
   minutos».
3. **Destino de Troncal.** La troncal real que se usa y se controla.
4. **Grupo Horario.** La troncal solo funciona en las horas del grupo horario elegido.
5. **Regla de Coincidencia.** Qué números marcados se cuentan para los límites. Se escribe con `%`
   como comodín, por ejemplo `0033%` para todo lo que empieza con 0033. Varias reglas se separan
   con comas.
6. **Aplicar todas las reglas de coincidencia.** Normalmente basta con que se cumpla una de las
   reglas; si lo activa, deben cumplirse todas. Solo importa si hay varias reglas.
7. **Regla de Exclusión.** Qué números no se cuentan, con el mismo formato que la regla anterior.
8. **Aplicar todas las reglas de exclusión.** Igual que el punto 6, pero para las exclusiones.
9. **Elija ciclo de facturación.** El período en que se cuentan los límites (por ejemplo, semanal
   o mensual), para que coincida con su factura.
10. **Hora de Facturación.** La hora del día en que se pone el contador en cero.
11. **Día de Facturación.** El día de la semana en que se pone el contador en cero. Solo para el
    ciclo semanal.
12. **Fecha de Facturación.** El día del mes en que se pone el contador en cero. Solo para el ciclo
    mensual.
13. **Hora de Facturación Flotante.** Cuántas horas hacia atrás se cuentan; 0 cuenta todo. Solo
    para el ciclo flotante.
14. **Fecha de Finalización.** Fecha en que esta troncal balanceada deja de funcionar, en formato
    AAAA-MM-DD HH:mm. Vacío, no vence nunca.
15. **Incluir Llamadas Entrantes.** Las salientes siempre se cuentan; si lo marca, también las
    entrantes.

![Balanceo de troncales, parte 2](img/pbx/trunkbalance-02.png)

1. **Incluir Llamadas no atendidas.** Las llamadas contestadas siempre se cuentan; si lo marca,
   también las que nadie contestó.
2. **Tiempo Máximo de llamadas entrantes/salientes.** Total de minutos permitidos por período. Se
   revisa antes de cada llamada: no corta una llamada en curso.
3. **Cantidad Máxima de llamadas entrantes/salientes.** Número máximo de llamadas por período.
4. **Cantidad máxima de llamadas salientes únicas.** Cuántos números distintos se pueden llamar
   por período.
5. **Relación de Carga.** Qué parte de las llamadas acepta esta troncal. Por ejemplo, 3 significa
   que acepta 1 de cada 3 llamadas.
6. **URL.** Una dirección web que la central consulta antes de llamar; `$OUTNUM$` se reemplaza por
   el número marcado. Lo configura el técnico; normalmente se deja vacío.
7. **Tiempo Máximo URL.** Segundos que espera la respuesta de esa dirección web.
8. **regex.** Una expresión de búsqueda que se aplica a la respuesta de la dirección web. La
   escribe el técnico; normalmente se deja vacío.

## Clases de servicio

**Para qué sirve.** Una clase de servicio define a qué puede llamar un grupo de extensiones.
Ejemplo: el teléfono de la sala de espera solo puede llamar a extensiones internas, no a la calle.
Después se asigna la clase a cada extensión.

**Dónde está.** PBX › Configuración PBX › Conectividad › Clase de servicio.

### Las opciones de la pantalla

![Clases de servicio, parte 1](img/pbx/customcontexts-01.png)

1. **Clase.** El nombre de la clase de servicio, por ejemplo «solo-internas». Este nombre luego se
   elige en la extensión para limitar lo que puede marcar.
2. **Descripción.** Una explicación corta, por ejemplo «Teléfonos públicos: solo internas».

## Administrar clases de servicio

**Para qué sirve.** Es la parte técnica de las clases de servicio: define qué piezas del sistema
pueden ofrecerse dentro de ellas. Normalmente la usa solo el técnico.

**Dónde está.** PBX › Configuración PBX › Administración › Administrar clases de servicio.

### Las opciones de la pantalla

![Administrar clases de servicio, parte 1](img/pbx/customcontextsadmin-01.png)

1. **Clase.** El nombre técnico (contexto) cuyas opciones se ofrecerán en las clases de servicio.
   Quitarlo de aquí no lo borra del sistema; solo deja de estar disponible. Lo escribe el técnico.
2. **Descripción.** El título con que aparece esa lista de opciones en la página **Clase de
   servicio**.

## DISA

**Para qué sirve.** DISA permite llamar a la oficina desde fuera, marcar un PIN y obtener tono
para hacer llamadas como si estuviera en su escritorio. Ejemplo: un vendedor de viaje llama a la
oficina, marca su PIN y llama a un cliente usando las líneas de la empresa.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › DISA.

> **Importante.** Un DISA sin PIN, o con un PIN fácil, permite que extraños hagan llamadas a costa
> de la empresa. Use siempre un PIN difícil de adivinar.

### Las opciones de la pantalla

![DISA, parte 1](img/pbx/disa-01.png)

1. **Nombre de DISA.** Un nombre corto para reconocerlo, por ejemplo «Acceso vendedores».
2. **PIN.** La clave que se pide para usar el DISA. Si quiere varias, sepárelas con comas.
3. **Tiempo de espera para la respuesta.** Segundos que espera antes de colgar si el número marcado
   está incompleto o no es válido. Viene en 10. Normalmente se deja como está.
4. **Tiempo de espera de marcado.** Segundos máximos entre una tecla y la siguiente al marcar.
   Viene en 5. Normalmente se deja como está.
5. **Pedir confirmación.** Pide una confirmación antes de pedir el PIN. Útil si la línea contesta
   de inmediato. Normalmente se deja como está.
6. **Identificador de llamante.** Opcional. El CallerID que se usará en las llamadas hechas desde
   el DISA, con el formato `"Nombre" <número>`.
7. **Contexto.** Solo para expertos: desde dónde se hacen las llamadas. Normalmente se deja como
   está.
8. **Permitir colgar.** Permite terminar la llamada actual marcando `**` y recibir de nuevo tono
   para hacer otra.
9. **Anulación de CallerID.** Decide si se conserva el CallerID de quien llama o se reemplaza. Viene
   activado. Normalmente se deja como está.

## Devolución de llamada

**Para qué sirve.** La central cuelga y devuelve la llamada a quien llamó (o a un número fijo), y
después lo lleva a un destino, por ejemplo un DISA. Ejemplo: un empleado de viaje llama, la
central le devuelve la llamada y así el costo lo paga la empresa.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Devolución de llamada.

### Las opciones de la pantalla

![Devolución de llamada, parte 1](img/pbx/callback-01.png)

1. **Descripción de la devolución de llamada.** Un nombre para reconocerla.
2. **Número al que devolver la llamada.** Opcional. El número al que se devuelve la llamada. Si
   se deja vacío, se llama al número de quien llamó.
3. **Retardo antes de devolver la llamada.** Opcional. Segundos que espera la central antes de
   devolver la llamada.
4. **Destino después de devolver la llamada.** A dónde va la persona cuando contesta la
   devolución, por ejemplo un DISA o un menú de voz (IVR). Elija el tipo de destino y después el
   destino concreto.

## Resumen

- Una llamada sale así: extensión → ruta saliente (patrón de marcación) → troncal → compañía
  telefónica.
- La **troncal DAHDI** usa las líneas analógicas de la tarjeta (grupo **g0**); la **troncal
  PJSIP** usa un proveedor por Internet con usuario, contraseña y registro.
- Las **rutas salientes** se revisan en orden; el patrón `NXXXXXXXXX` acepta números de 10
  dígitos.
- Para limitar llamadas use **Conjuntos de PIN**, **Clases de servicio** o **Balanceo de
  troncales**.
- **DISA** y **Devolución de llamada** permiten llamar desde fuera usando las líneas de la
  oficina; protéjalos siempre con PIN.
- Después de cada cambio pulse **Enviar** y luego **Aplicar cambios** en la barra superior.
