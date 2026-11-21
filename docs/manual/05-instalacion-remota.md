# Instalación remota con RDP

Para instalar en un equipo sin monitor (un servidor en otro sitio, una máquina virtual sin
consola gráfica), el instalador de AlmaLinux 10 puede publicar su interfaz gráfica por RDP. **EL10
ya no tiene VNC**: las opciones `inst.vnc*` de versiones anteriores no existen.

> La instalación por RDP no se probó en el laboratorio para esta alfa (`<<T10.7: probar inst.rdp>>`):
> los pasos siguen la documentación de AlmaLinux/RHEL 10.

## Ruta rápida

1. En el menú de arranque de la ISO, edite la entrada de instalación (`e` en GRUB).
2. Añada al final de la línea `linux`:

   ```
   inst.rdp inst.rdp.username=<usuario> inst.rdp.password=<contraseña-temporal>
   ```

3. Arranque (`Ctrl+X`). La consola indica a qué dirección conectarse.
4. Conéctese con un cliente RDP (por ejemplo `xfreerdp` o la Conexión a Escritorio remoto de
   Windows) e instale como en la [instalación desde la ISO](03-instalacion-iso.md).

## Recomendaciones

- La contraseña de RDP es solo para la instalación: use una temporal, distinta de la de `root`.
  Queda visible en la línea de arranque.
- El instalador necesita red para RDP: la instalación ya no es "sin red" en este modo, aunque los
  paquetes sigan saliendo de la ISO.
- Si la red no tiene DHCP, añada también la configuración `ip=` del instalador
  `<<T10.7: ejemplo de ip= probado>>`.
- Alternativa sin interfaz gráfica: la consola serie (`console=ttyS0,115200`) con el modo texto.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| EL10 eliminó VNC y lo reemplazó por `inst.rdp` | `tlania-distro/docs/research/06-installer-evaluation.md:38-39` (cita https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/installer-and-image-creation); `odd/tasks/tlania-distro/phase-09-installer.md` T9.5 ("no VNC") |
| `inst.rdp.username`, `inst.rdp.password` | documentación de opciones de arranque de RHEL 10; **no probado en el laboratorio** (`<<T10.7: probar inst.rdp>>`) |
| Consola serie `console=ttyS0,115200` con `inst.text` | `tlania-distro/docs/installer/prototypes.md:29` (usada en todas las instalaciones de prueba) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T10.7: probar inst.rdp>>` | T10.7: una instalación por RDP; registrar qué muestra la consola y el cliente usado (las instalaciones de la fase 9 fueron sin red o desatendidas) |
| `<<T10.7: ejemplo de ip= probado>>` | T10.7 |
