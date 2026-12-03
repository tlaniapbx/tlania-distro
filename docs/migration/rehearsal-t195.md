# Ensayo de migración sobre la ISO de la versión candidata

Este ensayo repite el ensayo de migración original contra un Tlania recién instalado desde la ISO de la versión
candidata. El laboratorio es un invitado local de QEMU (sustituye al laboratorio Proxmox). El origen no se vuelve a tocar:
el ensayo usa la exportación que produjo el ensayo original tal como quedó, junto con la instantánea del origen,
`expected.env`, `secrets.env` y el resultado R18 de esa corrida (los resultados del ensayo original están en
`docs/migration/known-limits.md`).

## Entrada fijada: la exportación del ensayo original

| Dato | Valor |
|---|---|
| Corrida | ensayo con la fuente (b) en QEMU (sexta ronda de la ISO), directorio de resultados con `KEEP_EXPORT=1` |
| Exportación | `export/` de esa corrida: formato 1, 70945740 bytes (`.export-bytes`), 51 archivos |
| Identidad | `f67c6380ab2a2a3296fd09edd777cb46977b5c72a74311419b1335e68331c890` |

La exportación es un directorio, no un tarball. Su identidad es el sha256 de su `SHA256SUMS`.
`lab/lib/migrate.sh` (`t195_export_identity`) la acepta solo si `SHA256SUMS` lista exactamente
los archivos del directorio, sin que falte ni sobre ninguno, y cada archivo coincide
(`sha256sum -c --strict`). Así la identidad fija cada byte de la exportación sin depender de las
fechas de modificación ni de cómo se arme un tar. El ensayo original no anotó un sha256 de tarball. El valor
de arriba se calculó el 2026-11-23 sobre los archivos de ese ensayo sin modificarlos (`SHA256SUMS` con
fecha 2026-11-23 13:46, la hora de la exportación). El directorio de la corrida contiene secretos:
queda fuera de todo repositorio (0700).

## Ejecución (un comando)

```
lab/qemu-migrate.sh --run-dir RUN --iso tlania-0.1.0-alpha.3-amd64.iso \
    --rehearsal <DIR-del-ensayo-original> --imap-accounts <ARCHIVO-de-cuentas-IMAP> \
    --export-digest f67c6380ab2a2a3296fd09edd777cb46977b5c72a74311419b1335e68331c890
```

Pasos (`--steps`, todos por defecto):

1. `identity`: se comprueba la identidad de la exportación.
2. `install`: se instala la ISO con `lab/qemu-iso-install.sh` y se ejecutan las comprobaciones
   del invitado y la preparación de la batería.
3. `snapshot`: snapshot qcow2 `installed` con el invitado apagado.
4. `migrate`: se copian los archivos y se comprueba de nuevo la identidad. Se verifica que la
   zona horaria sea la misma que la del origen. Después, `tests/migration/rehearse.sh` ejecuta
   solo las etapas del destino: `push snap-pre import-dry import snap-dst compare probe`. El
   informe de `tlania-import --dry-run` queda en `mig/import-dry.out` antes de la importación.
5. `battery`: primero `tests/migration/guitest_guard.sh`. Si un nombre GUITEST pertenece a
   datos importados, las baterías no arrancan. Después se ejecuta la batería R9-R16 del ensayo,
   con los secretos de las extensiones y el PIN del buzón leídos de la exportación. Siguen
   `assert` (R1-R18).
6. `t195-battery`: se detienen los SIPp que dejó la batería anterior (sus UAS mantienen los
   puertos 1200 s y la etapa 02 fallaría con rc 254). Después corre la batería propia de este ensayo:
   páginas 84/0 y etapas `02 03 05 06 11 10`, precedidas de la etapa `00`, cuya marca de inicio
   es la ventana de la etapa 10. Este paso puede repetirse por separado sobre la misma importación.
7. `report`: se escribe `RUN/t195-summary.txt`, con una línea PASS/FAIL por aserción y
   `result GREEN|RED`.

`--steps revert` vuelve al snapshot `installed` para otro intento sin reinstalar. Cada importación
necesita un directorio `RUN/mig` nuevo.

## Límites

- R18 (origen sin cambios) es el resultado del ensayo original y se arrastra tal cual, porque el origen no
  se vuelve a exportar.
- R7 y la batería usan la contraseña de admin del origen (`secrets.env`). La contraseña de
  MariaDB es la del destino, porque la importación no la cambia.
- Las fuentes de las baterías salen de referencias de git (`TLANIAPBX_REPO`, `--battery-ref`,
  por defecto `debian13`), nunca de los árboles de trabajo.
