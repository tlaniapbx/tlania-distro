<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal DAHDI (línea analógica)

**Para qué sirve.** Conecta la central con las líneas telefónicas normales de la compañía, que
llegan a la tarjeta de líneas instalada en el servidor. Ejemplo: la oficina tiene cuatro líneas
de la compañía local conectadas a la tarjeta; con esta troncal, la central las usa para llamar.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal DAHDI**.

## Paso a paso: usar las líneas de la tarjeta analógica

Entre a **PBX › Configuración PBX › Conectividad › Líneas troncales** y pulse **Añadir Troncal
DAHDI**.

### Paso 1. Nombre de la troncal

![Nombre de la troncal DAHDI](../img/pasos/troncal-01-nombre.png)

1. **Nombre de la línea troncal.** Escriba `Líneas analógicas`.
2. **CallerID Saliente.** Puede escribir el número principal de la empresa. En las líneas analógicas
   la compañía muestra el número de la línea, sin importar este valor; puede dejarlo vacío.

### Paso 2. Qué líneas usa

Baje hasta **Opciones salientes**.

![Líneas DAHDI de la troncal](../img/pasos/troncal-02-canales.png)

1. **Líneas DAHDI.** Elija **Grupo 0 Ascendente** (`g0`): todas las líneas de la tarjeta, probadas
   en orden. Las que no tienen línea conectada se saltan solas.
2. **Enviar.** Guarda la troncal.

### Paso 3. Aplique los cambios

![Aplicar la troncal](../img/pasos/troncal-03-aplicar.png)

1. **Aplicar Cambios.** Púlselo.
2. **Líneas analóg (dahdi).** La troncal ya está en la lista. La lista corta los nombres largos;
   el nombre completo sí se guardó.

## Paso a paso: crear la ruta «Celulares_y_nacionales»

Entre a **Conectividad › Rutas salientes**.

> **Importante.** El nombre de una ruta solo admite letras sin acentos, números, guion (`-`) y
> guion bajo (`_`), sin espacios. Si escribe un espacio o un acento, aparece «El nombre de la ruta
> no es válido, inténtelo de nuevo» y no se guarda.

### Paso 1. Nombre de la ruta

![Nombre de la ruta saliente](../img/pasos/ruta-sal-01-nombre.png)

1. **Nombre de Ruta.** Escriba `Celulares_y_nacionales`.

### Paso 2. Qué números usan la ruta

Baje hasta **Patrones de marcación a usar en esta Ruta**.

![Patrón de marcación de la ruta](../img/pasos/ruta-sal-02-patron.png)

1. **anteponer.** Déjelo vacío.
2. **prefijo.** Déjelo vacío.
3. **patrón de coincidencia.** Escriba `NXXXXXXXXX`: diez dígitos que no empiezan con 0 ni con 1,
   como los celulares y fijos de México.

### Paso 3. Por dónde salen

![Troncal de la ruta](../img/pasos/ruta-sal-03-troncal.png)

1. **Secuencia de troncal para rutas coincidentes.** Elija `Líneas analógicas`.
2. **Enviar.** Guarda la ruta. Después pulse **Aplicar Cambios**.

![Ruta creada](../img/pasos/ruta-sal-05-aplicado.png)

1. **Celulares_y_nacionales.** La ruta ya está en la lista, después de `9_outside`, una ruta que
   Tlania trae de fábrica: con ella, marcar `9` antes del número también saca la llamada por la
   primera troncal.

### Paso 4. Revise la troncal

Vuelva a abrir la troncal **Líneas analógicas**.

![La troncal en uso por la ruta](../img/pasos/troncal-04-aplicado.png)

1. **Líneas analóg (dahdi).** Al abrirla, arriba del formulario aparece **En uso por 1 ruta**: la
   ruta que acaba de crear ya la usa.

## Cómo comprobar que funciona

Desde una extensión, marque un celular de 10 dígitos. Debe oír que suena y la otra persona debe ver
la llamada. Después, en **Reportes › Reporte CDR** aparece la llamada con destino al
número marcado y canal `DAHDI/…`.

> **Importante.** En una línea analógica la central no sabe cuándo levantan el teléfono del otro
> lado: el reporte marca la llamada como **contestada** apenas termina de marcar, aunque nadie
> conteste.

## Las opciones de la pantalla

![Troncal DAHDI (línea analógica), parte 1](../img/pbx/trunks-dahdi-01.png)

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

---

[← Anterior](01-troncal-pjsip-proveedor-por-internet.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](03-troncal-iax2.md)
