# Header standard

Not legal advice. Exact models for comment headers. Only comments change; no code token changes (spec S18). Audit tooling must compare tokens without comments before and after for every touched file and revert any difference.

## 1. Models

### 1.1 Modified inherited file (category B)

The Tlania block goes first (after shebang/encoding/PHP tag, see rules). The full original notice follows untouched.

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

Rules for the block: the original `SPDX-FileCopyrightText` lines repeat the original holders exactly; the SPDX identifier follows the file's own header text; if the license is class L/M, omit the `SPDX-License-Identifier` line and register an incident.

### 1.2 Original Tlania file (category C)

```
Tlania PBX
https://github.com/tlaniapbx

SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
```

`GPL-3.0-or-later` only when LICENSE-POLICY section 3 allows it; otherwise the compatible identifier.

### 1.3 Sidecar for formats without comments

Binary or comment-less files (images, audio, JSON, some fonts) are never edited. Use `<file>.license`:

```
SPDX-FileCopyrightText: <holder>
SPDX-License-Identifier: <identifier>
```

or a `REUSE.toml` annotation:

```toml
version = 1
[[annotations]]
path = "assets/**"
SPDX-FileCopyrightText = "<holder>"
SPDX-License-Identifier = "<identifier from the source's own license>"
```

Never assign a GPL license to media by default.

## 2. Examples (modified inherited file, GPL-2.0-or-later)

PHP (keep `<?php` first line):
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

Python (shebang first, then encoding line, then header):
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

Bash (shebang first):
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

XML (after the XML declaration, never before it):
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

YAML (after `---` only if the file already starts with it; comments are valid before it):
```yaml
# Tlania PBX - https://github.com/tlaniapbx
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
```
(this YAML example is an original Tlania file, model 1.2).

## 3. Rules

- Shebang stays on line 1. An encoding line (PEP 263, `# vim:` modelines near the top, XML declaration) keeps its required position. PHP: `<?php` stays first; the header goes in a comment right after it. Preserve BOM, line endings (LF/CRLF), file mode and symlinks.
- No `YYYY-MM-DD` placeholders. Years/dates come only from git evidence.
- No Tlania version number in headers.
- Idempotent: running the tool twice yields no further change. Detect an existing Tlania block and update it in place only if its facts changed.
- Only comments change (S18). Verification compares tokens with comments stripped; any difference is reverted.
- The original notice is never edited, reflowed or reordered; the Tlania block is added next to it.
- Files with no safe comment syntax, binaries and generated files use a sidecar (section 1.3). Vendored third-party code is not given a Tlania block.
- Files with class L/M get no SPDX license line; they are listed as incidents.
