# AppArmor: estado de AppArmor de serie en trixie con el conjunto de servicios de Tlania

## Estado
**Ejecutado el 2026-11-21** en la VM de laboratorio 201 (Debian 13.8, snapshot `clean`). Todos los
comandos de abajo se ejecutaron tal como están escritos (la instalación del conjunto de servicios
se resume en su resultado). Después, la VM 201 se revirtió a `clean` y se reinició; verificado:
paquetes de servicios ausentes, arranque limpio.

## Pregunta
¿Qué perfiles de AppArmor están cargados y en modo enforce en un servidor trixie recién instalado,
y después de instalar apache2, php8.4-fpm, mariadb-server, fail2ban, postfix, cyrus-imapd y
prosody? ¿Está confinado algún proceso que Tlania controla?

## Método
Ver los comandos en Salida observada. Debe ejecutarse en la VM 201: AppArmor no está disponible
dentro del contenedor sin privilegios 211 (allí `aa-status: command not found`, observado).

## Salida observada
Servidor d-i recién instalado, antes del conjunto de servicios (apparmor 4.1.0-1; `apparmor-profiles` NO instalado):

```
$ aa-status
apparmor module is loaded.
102 profiles are loaded.
3 profiles are in enforce mode.
   lsb_release
   nvidia_modprobe
   nvidia_modprobe//kmod
23 profiles are in complain mode.
   Xorg, plasmashell, sbuild*, transmission-*, unix-chkpwd, unprivileged_userns
76 profiles are in unconfined mode.     # stacked desktop/container profiles (firefox, flatpak, lxc-*, ...)
0 processes have profiles defined.
$ cat /sys/module/apparmor/parameters/enabled
Y
$ dpkg -l apparmor apparmor-profiles
ii  apparmor  4.1.0-1  amd64   # apparmor-profiles: no packages found
```

Conjunto de servicios instalado sin errores (exit 0):

```
ii  apache2        2.4.71-1~deb13u1
ii  php8.4-fpm     8.4.28-1~deb13u1
ii  mariadb-server 1:11.8.9+ds-0+deb13u1
ii  fail2ban       1.1.0-8
ii  postfix        3.10.13-0+deb13u1
ii  cyrus-imapd    3.10.2-1+deb13u2
ii  prosody        13.0.1-1+deb131u
```

Después de la instalación:

```
$ aa-status | sed -n '1,5p'          # unchanged
102 profiles are loaded.
3 profiles are in enforce mode.       # still lsb_release, nvidia_modprobe x2
0 processes have profiles defined.
$ ls /etc/apparmor.d/disable
(empty)
$ ps -eZ | grep -Ev "unconfined|^LABEL"     # processes with a label
(no output — nothing confined)
$ ps -eZ | grep -E "apache2|php-fpm|mariadbd|master|cyrus|prosody"
unconfined  <pid>  mariadbd
unconfined  <pid>  apache2
unconfined  <pid>  master            # postfix
unconfined  <pid>  php-fpm8.4
$ journalctl -k -b | grep -i "apparmor.*DENIED"
(none; grep -ci denied on the kernel journal = 0)
```

Un servicio falló por un motivo ajeno a AppArmor; se registra como entrada para la prueba de correo (`S-MAIL.md`):
`cyrus/master: cannot find executable for service 'pop3'` → exit 78/CONFIG (el `cyrus.conf`
por defecto hace referencia a pop3; `cyrus-pop3d` es un paquete aparte en trixie).

## Resultado
Un servidor trixie d-i recién instalado trae AppArmor habilitado (`enabled = Y`, apparmor 4.1.0-1)
con 102 perfiles cargados (3 en enforce: `lsb_release`, `nvidia_modprobe`; 23 en complain; 76
perfiles apilados unconfined para binarios de escritorio/contenedores) y **ningún proceso
confinado**. Instalar todo el conjunto de servicios de Tlania (apache2, php8.4-fpm, mariadb-server,
fail2ban, postfix, cyrus-imapd, prosody) **no añade ningún perfil ni cambia nada**: todos los
demonios observados corren `unconfined` (apache2, php-fpm8.4, mariadbd, master/postfix; la
salida de `ps -eZ` no incluyó una línea de prosody, así que su etiqueta no quedó registrada),
`/etc/apparmor.d/disable` está vacío y no hay ni una sola línea AppArmor DENIED en el journal del
kernel de ese arranque. Nada del estado de serie confina ni bloquea la pila de Tlania (asterisk es
una compilación propia, no empaquetada por Debian, así que tampoco tiene perfil de serie).

## Decisión
Decisión **confirmada** (2026-11-21): AppArmor se queda como lo entrega Debian; Tlania no entrega ningún
perfil en modo enforce en la alfa (un perfil en modo complain para Asterisk sigue siendo un dato
opcional para más adelante); las opciones de endurecimiento de systemd se aplican donde los
helpers lo permiten.

## Pendientes
- Hecho aquí: etiquetas registradas para apache2, php-fpm8.4, mariadbd, master (postfix) (prosody: no registrada, ver Resultado),
  todas `unconfined` (el master de cyrus falló por configuración, no por AppArmor; ver la entrada
  para la prueba de correo arriba).
- Cuando exista el paquete tlania-asterisk, repetir `ps -eZ` + la búsqueda de DENIED en el journal
  sobre la pila completa (la validación del candidato de publicación lo hace como parte del criterio de aceptación "0 AppArmor denials caused by Tlania").
