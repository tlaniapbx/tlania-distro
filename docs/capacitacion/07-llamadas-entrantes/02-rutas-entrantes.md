<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Rutas entrantes

**Para qué sirve.** La ruta entrante decide a dónde va una llamada según el número que marcó el
cliente. Por ejemplo, si la empresa tiene un número para ventas y otro para soporte, cada uno tiene su
ruta: el de ventas suena en el grupo de ventas y el de soporte entra a una cola. Sin ruta entrante,
la central no sabe qué hacer con la llamada.

**Dónde está.** PBX › Configuración PBX › Conectividad › Rutas entrantes.

## Paso a paso: enviar la línea principal a la condición horaria

Entre a **PBX › Configuración PBX › Conectividad › Rutas entrantes**.

### Paso 1. Descripción y número

![Descripción y número DID](../img/pasos/ruta-ent-01-descripcion.png)

1. **Descripción.** Escriba «Línea principal».
2. **Número DID.** Escriba el número que le dio su proveedor, o déjelo vacío para que la ruta acepte
   cualquier llamada. Con una sola línea analógica, déjelo vacío.

### Paso 2. Destino

Baje hasta **Establecer destino**:

![Destino de la ruta entrante](../img/pasos/ruta-ent-02-destino.png)

1. **Tipo de destino.** Elija **Condiciones horarias**.
2. **Condición.** Elija «Abierto o cerrado».
3. **Enviar.** Pulse **Enviar** y después **Aplicar Cambios**.

![Ruta entrante creada](../img/pasos/ruta-ent-04-aplicado.png)

1. **Línea principal.** La ruta ya está en la lista. Debajo dice «Cualquier DID / Cualquier CID»:
   acepta todas las llamadas que entran.

## Las opciones de la pantalla

![Rutas entrantes, parte 1](../img/pbx/did-01.png)

1. **Descripción.** Un nombre para reconocer la ruta, por ejemplo «Línea ventas».
2. **Número DID.** El número entrante que esta ruta atiende, tal como lo envía la troncal. Si lo deja
   vacío, la ruta atiende llamadas con cualquier número o sin número. También acepta un patrón para un
   rango de números (por ejemplo `_2[345]X`); eso normalmente lo configura el técnico.
3. **Número de Identificador CID.** Sirve para dar un trato especial a quien llama desde un número
   concreto (su CallerID). Vacío significa «cualquier llamante», que es lo habitual. También acepta las
   palabras Private, Blocked, Unknown, Restricted, Anonymous y Unavailable para atrapar llamadas sin
   número visible, si el proveedor las envía así.
4. **Ruta Prioritaria por CID.** Solo afecta a rutas que tienen CallerID pero no DID. Si se activa,
   las llamadas de ese CallerID usan esta ruta aunque exista otra ruta para el número marcado. Lo
   normal es que gane la ruta del número marcado. Normalmente se deja como está.
5. **Alert Info.** Permite un timbre distinto en algunos teléfonos SIP para las llamadas de esta ruta.
   Normalmente se deja vacío.
6. **Prefijo Identificador de Nombre.** Texto que se agrega delante del nombre de quien llama. Si
   escribe «Ventas:», la recepcionista verá «Ventas:Juan Pérez» y sabrá por qué línea entró. Útil si
   tiene varias líneas.
7. **Música en espera.** La música que escucha quien llama por esta ruta cuando lo ponen en espera.
   Normalmente se deja la predeterminada.
8. **Señalizar TIMBRE.** Algunos proveedores necesitan recibir la señal de «timbrando» antes de que se
   conteste. Actívelo solo si las llamadas que van directo a un teléfono funcionan, pero las que van a
   un IVR no conectan. Normalmente se deja como está.
9. **Pausa antes de contestar.** Segundos que la central espera antes de atender. Sirve cuando hay un
   fax o una alarma conectados en paralelo a la misma línea y deben poder tomarla primero. Normalmente
   se deja vacío.
10. **Gestor de privacidad.** Si la llamada llega sin número, pide a quien llama que marque su número
    de teléfono. Normalmente se deja en «No».
11. **Fuente.** Una fuente de búsqueda de nombres: la central busca el nombre de quien llama a partir
    de su número. Las fuentes se crean en [Fuentes de identificador de llamante](17-fuentes-de-identificador-de-llamante.md).
    Normalmente se deja en «Ninguna».
12. **Idioma.** El idioma de los mensajes del sistema para las llamadas de esta ruta. Normalmente se
    deja vacío (idioma por omisión de la central).

![Rutas entrantes, parte 2](../img/pbx/did-02.png)

1. **Habilitar Superfecta CID.** Activa la búsqueda del nombre de quien llama con CID Superfecta.
   Vea [CID Superfecta](18-cid-superfecta.md). Normalmente se deja apagado.
2. **Esquema.** Qué esquema de Superfecta usar; los esquemas se configuran en CID Superfecta. Solo
   importa si activó la opción anterior.
3. **Detectar Fax.** Indica si la central debe escuchar si la llamada es un fax. «No»: todas las
   llamadas van al destino de abajo (use esto si la línea es solo de voz o solo de fax). «Si»:
   separa los faxes y los envía a un destino de fax; el resto va al destino normal. «Legado» es para
   rutas de fax antiguas; no lo use en rutas nuevas. Lo habitual es «No».
4. **Grabación de LLamadas.** Si las llamadas de esta ruta se graban. «Permitir» respeta lo que digan
   después la extensión, la cola o el grupo; es el valor habitual. También puede grabar al contestar,
   grabar desde el primer momento (incluye timbre, música y anuncios) o no grabar nunca.
5. **Establecer destino.** A dónde va la llamada: extensión, IVR, condición horaria, grupo, cola,
   etc. Es el campo más importante de la ruta.

---

[← Anterior](01-el-camino-de-una-llamada-entrante.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](03-ivr-menu-de-voz.md)
