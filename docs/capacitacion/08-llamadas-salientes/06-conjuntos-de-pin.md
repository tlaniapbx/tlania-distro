<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Conjuntos de PIN

**Para qué sirve.** Crean listas de claves numéricas (PIN) para controlar quién puede usar una
ruta. Ejemplo: solo gerencia puede llamar al extranjero; cada gerente tiene su PIN y lo marca
antes de la llamada.

**Dónde está.** PBX › Configuración PBX › Configuración › Conjunto de PIN.

## Paso a paso: pedir PIN en una ruta

En el ejemplo, la lista «Gerencia» tiene dos PIN, uno por gerente. Use claves propias: las de la
imagen son solo de ejemplo.

### Paso 1. Crear la lista de PIN

Entre a **Configuración › Conjunto de PIN**.

![Nuevo conjunto de PIN](../img/pasos/pin-01-conjunto.png)

1. **Descripción.** Escriba «Gerencia».
2. **Registrar en CDR.** Actívelo para que el reporte de llamadas guarde qué PIN se usó.
3. **Lista de PIN.** Un PIN por línea, uno por persona.
4. **Enviar.** Púlselo.

![Conjunto creado](../img/pasos/pin-02-creado.png)

1. **Gerencia.** La lista ya aparece a la derecha.

### Paso 2. Pedir el PIN en la ruta

Abra la ruta saliente que quiere proteger (por ejemplo, la de llamadas internacionales) en
**Conectividad › Rutas salientes**.

![Conjunto de PIN en la ruta](../img/pasos/pin-03-ruta.png)

1. **Conjunto de PIN.** Elija «Gerencia».

### Paso 3. Enviar y aplicar

![Ruta aplicada](../img/pasos/pin-04-aplicado.png)

1. **La ruta.** Pulse **Enviar** y luego **Aplicar Cambios**; la ruta queda en la lista.

### Paso 4. Probarlo

Desde una extensión, marque un número que use esa ruta. La central pide la contraseña: marque el
PIN y la tecla `#`. Si el PIN es correcto, la llamada sigue; si no, la vuelve a pedir y, tras tres
intentos, cuelga.

> **Cómo comprobar que funciona.** En la central de prueba se hizo una ruta de prueba que solo
> llama a extensiones internas, para no gastar la línea. Con un PIN equivocado y con solo `#`, la
> central volvió a pedir la contraseña y no dejó pasar la llamada. Con el PIN correcto, la llamada
> sonó en la otra extensión, y el reporte de llamadas guardó el PIN en el campo **Código de
> cuenta**.

> **Importante.** Quien conozca un PIN puede usar la ruta desde cualquier extensión. Cambie los PIN
> cuando alguien deje la empresa.

## Las opciones de la pantalla

![Conjuntos de PIN, parte 1](../img/pbx/pinsets-01.png)

1. **Descripción.** El nombre de esta lista de PIN, por ejemplo «Gerencia».
2. **Registrar en CDR?** Si se marca, el PIN usado queda guardado en el registro de llamadas
   (CDR). Así puede saber quién hizo cada llamada.
3. **Lista de PIN.** Los PIN permitidos, uno por línea. Use claves que no sean fáciles de adivinar.

---

[← Anterior](05-rutas-salientes.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](07-mensajes-de-ruta-congestionada.md)
