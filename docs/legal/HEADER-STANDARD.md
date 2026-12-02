# Estándar de cabeceras

No es asesoría legal. Modelos exactos para las cabeceras en comentarios. Solo cambian los comentarios; ningún token de código cambia. Las herramientas de auditoría deben comparar los tokens sin comentarios antes y después en cada archivo tocado y revertir cualquier diferencia.

## 1. Modelos

### 1.1 Archivo heredado modificado (categoría B)

El bloque de Tlania va primero (después del shebang, la línea de codificación o la etiqueta de PHP; véanse las reglas). El aviso original completo sigue sin cambios.

```
Tlania PBX
https://github.com/tlaniapbx
Based on Issabel 5

Modified by Tlania: <short factual summary of the change>
Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>

SPDX-FileCopyrightText: <original holder line(s), verbatim> 
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: <identifier decided by LICENSE-POLICY>

<original notice, unchanged>
```

Reglas del bloque: las líneas `SPDX-FileCopyrightText` originales repiten exactamente a los titulares originales; el identificador SPDX sigue el texto de la cabecera propia del archivo; si la licencia es de clase L/M, omita la línea `SPDX-License-Identifier` y registre un incidente.

### 1.2 Archivo original de Tlania (categoría C)

```
Tlania PBX
https://github.com/tlaniapbx

SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
```

`GPL-3.0-or-later` solo cuando la sección 3 de LICENSE-POLICY lo permita; de lo contrario, el identificador compatible.

### 1.3 Archivo auxiliar (*sidecar*) para formatos sin comentarios

Los archivos binarios o sin comentarios (imágenes, audio, JSON, algunas tipografías) nunca se editan. Use `<archivo>.license`:

```
SPDX-FileCopyrightText: <holder>
SPDX-License-Identifier: <identifier>
```

o una anotación de `REUSE.toml`:

```toml
version = 1
[[annotations]]
path = "assets/**"
SPDX-FileCopyrightText = "<holder>"
SPDX-License-Identifier = "<identifier from the source's own license>"
```

Nunca asigne una licencia GPL a archivos multimedia por defecto.

## 2. Ejemplos (archivo heredado modificado, GPL-2.0-or-later)

PHP (conserve `<?php` como primera línea):
```php
<?php
/*
 * Tlania PBX
 * https://github.com/tlaniapbx
 * Based on Issabel 5
 *
 * Modified by Tlania: adapted to PHP 8.5.
 * Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 *
 * SPDX-FileCopyrightText: 2006 Palosanto Solutions S. A.
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
/* vim: set expandtab tabstop=4 ...  (original notice follows, untouched) */
```

JavaScript:
```js
/*
 * Tlania PBX - https://github.com/tlaniapbx - Based on Issabel 5
 * Modified by Tlania: replaced removed API calls.
 * Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-FileCopyrightText: <original holder>
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
```

Python (primero el shebang, luego la línea de codificación y después la cabecera):
```python
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# Tlania PBX - https://github.com/tlaniapbx - Based on Issabel 5
# Modified by Tlania: ported to Python 3.
# Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-FileCopyrightText: <original holder>
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-2.0-or-later
```

Bash (primero el shebang):
```bash
#!/bin/bash
# Tlania PBX - https://github.com/tlaniapbx - Based on Issabel 5
# Modified by Tlania: Debian 13 paths.
# Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-FileCopyrightText: <original holder>
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-2.0-or-later
```

C:
```c
/*
 * Tlania PBX - https://github.com/tlaniapbx - Based on Issabel 5
 * Modified by Tlania: build fixes for GCC 14.
 * Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-FileCopyrightText: <original holder>
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
```

XML (después de la declaración XML, nunca antes):
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!--
  Tlania PBX - https://github.com/tlaniapbx - Based on Issabel 5
  Modified by Tlania: updated module metadata.
  Modifications Copyright (c) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
  SPDX-FileCopyrightText: <original holder>
  SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
  SPDX-License-Identifier: GPL-2.0-or-later
-->
```

YAML (después de `---` solo si el archivo ya empieza con él; los comentarios son válidos antes):
```yaml
# Tlania PBX - https://github.com/tlaniapbx
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
```
(este ejemplo de YAML es un archivo original de Tlania, modelo 1.2).

## 3. Reglas

- El shebang permanece en la línea 1. Una línea de codificación (PEP 263, líneas `# vim:` cerca del inicio, declaración XML) conserva su posición obligatoria. PHP: `<?php` permanece primero; la cabecera va en un comentario inmediatamente después. Conserve el BOM, los fines de línea (LF/CRLF), el modo del archivo y los enlaces simbólicos.
- Sin marcadores de posición `YYYY-MM-DD`. Los años y las fechas provienen solo de la evidencia de git.
- Sin número de versión de Tlania en las cabeceras.
- Idempotente: ejecutar la herramienta dos veces no produce más cambios. Detecte un bloque de Tlania existente y actualícelo en su lugar solo si sus datos cambiaron.
- Solo cambian los comentarios. La verificación compara los tokens sin comentarios; cualquier diferencia se revierte.
- El aviso original nunca se edita, reajusta ni reordena; el bloque de Tlania se agrega junto a él.
- Los archivos sin una sintaxis de comentarios segura, los binarios y los archivos generados usan un archivo auxiliar (sección 1.3). Al código de terceros incluido (*vendored*) no se le agrega un bloque de Tlania.
- Los archivos de clase L/M no reciben línea de licencia SPDX; se listan como incidentes.
