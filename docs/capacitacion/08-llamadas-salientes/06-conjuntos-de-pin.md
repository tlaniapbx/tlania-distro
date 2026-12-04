<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Conjuntos de PIN

**Para qué sirve.** Crean listas de claves numéricas (PIN) para controlar quién puede usar una
ruta. Ejemplo: solo gerencia puede llamar al extranjero; cada gerente tiene su PIN y lo marca
antes de la llamada.

**Dónde está.** PBX › Configuración PBX › Configuración › Conjunto de PIN.

## Paso a paso: pedir PIN para llamadas internacionales

1. Entre en **Conjunto de PIN** y cree uno nuevo.
2. En **Descripción** escriba «Gerencia».
3. En **Lista de PIN** escriba un PIN por línea, uno para cada persona autorizada.
4. Pulse **Enviar**.
5. En la ruta internacional, en **Conjunto de PIN**, elija «Gerencia». Pulse **Enviar** y
   **Aplicar cambios**.

## Las opciones de la pantalla

![Conjuntos de PIN, parte 1](../img/pbx/pinsets-01.png)

1. **Descripción.** El nombre de esta lista de PIN, por ejemplo «Gerencia».
2. **Registrar en CDR?** Si se marca, el PIN usado queda guardado en el registro de llamadas
   (CDR). Así puede saber quién hizo cada llamada.
3. **Lista de PIN.** Los PIN permitidos, uno por línea. Use claves que no sean fáciles de adivinar.

---

[← Anterior](05-rutas-salientes.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](07-mensajes-de-ruta-congestionada.md)
