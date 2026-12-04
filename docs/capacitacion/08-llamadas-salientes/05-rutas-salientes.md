<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Rutas salientes

**Para qué sirve.** Deciden por qué troncal sale cada llamada según el número marcado. Ejemplo:
los números de 10 dígitos salen por las líneas analógicas y las llamadas internacionales por el
proveedor de Internet, que es más barato.

**Dónde está.** PBX › Configuración PBX › Conectividad › Rutas salientes.

El paso a paso para crear la ruta «Celulares_y_nacionales» está en la sección «Troncal DAHDI
(línea analógica)».

> **Importante.** Las rutas se revisan en orden, de arriba hacia abajo. La primera cuyo patrón
> coincide con el número marcado es la que se usa. Una ruta con un patrón muy amplio (por ejemplo,
> solo un punto) colocada arriba «se come» las llamadas de las rutas de abajo.

## Las opciones de la pantalla

![Rutas salientes, parte 1](../img/pbx/routing-01.png)

1. **Nombre de Ruta.** Describe qué llamadas permite la ruta, por ejemplo «Celulares_y_nacionales»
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

---

[← Anterior](04-troncal-personalizada.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](06-conjuntos-de-pin.md)
