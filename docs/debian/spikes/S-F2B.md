# fail2ban: valores por defecto de fail2ban 1.1 en trixie, backend del journal, acción nftables

## Estado
**Ejecutado el 2026-11-21** en la VM de laboratorio 201 (Debian 13.8, snapshot `clean`). Todos los
comandos de abajo se ejecutaron tal como están escritos; los baneos se simularon solo con las
direcciones de documentación 192.0.2.10/192.0.2.11. Después, la VM 201 se revirtió a `clean` y se
reinició; verificado: `fail2ban` ausente, sin tablas de nftables.

## Pregunta
¿Qué backend usa la jail sshd en trixie? ¿Existen `/var/log/auth.log` y `/var/log/mail.log` sin
rsyslog? ¿Un baneo se queda local en el invitado? ¿Funciona la acción nftables en una tabla propia?

## Método
Ver los comandos en Salida observada. Una prueba de baneo real desde la máquina de desarrollo solo
es segura contra el invitado: las acciones de fail2ban se ejecutan dentro del netfilter del propio
invitado y el firewall del host Proxmox no interviene (`firewall=0` en `net0`). Aun así, la máquina
de desarrollo perdería el SSH a la VM 201 durante `bantime`; el baneo simulado lo evita y es la forma
recomendada.

## Salida observada
`apt-get install -y fail2ban nftables` → fail2ban 1.1.0-8, python3-systemd 235-1+b6,
**rsyslog no instalado** (no es dependencia de nada).

```
$ dpkg -l fail2ban rsyslog python3-systemd | tail -3
ii  fail2ban        1.1.0-8      all
dpkg-query: no packages found matching rsyslog
ii  python3-systemd 235-1+b6     amd64
$ ls -la /var/log/auth.log /var/log/mail.log
ls: cannot access '/var/log/auth.log': No such file or directory
ls: cannot access '/var/log/mail.log': No such file or directory
$ fail2ban-client status
Jail list:    sshd
$ fail2ban-client get sshd journalmatch
Current match filter:
_SYSTEMD_UNIT=ssh.service + _COMM=sshd
$ fail2ban-client get sshd actions
The jail sshd has the following actions:
nftables
$ cat /etc/fail2ban/jail.d/defaults-debian.conf
[DEFAULT]
banaction = nftables
banaction_allports = nftables[type=allports]

[sshd]
backend = systemd
journalmatch = _SYSTEMD_UNIT=ssh.service + _COMM=sshd
enabled = true
```

Nota: `fail2ban-client get sshd backend` imprime `Invalid command (no get action or not yet
implemented)` en 1.1.0; el backend queda demostrado por `defaults-debian.conf` (`backend = systemd`)
y por `journalmatch`.

Baneo simulado (dirección de documentación, solo local en el invitado):

```
$ fail2ban-client set sshd banip 192.0.2.10
1
$ fail2ban-client status sshd
|- Currently banned: 1
   `- Banned IP list: 192.0.2.10
$ nft list ruleset
table inet f2b-table {
	set addr-set-sshd {
		type ipv4_addr
		elements = { 192.0.2.10 }
	}
	chain f2b-chain {
		type filter hook input priority filter - 1; policy accept;
		tcp dport 22 ip saddr @addr-set-sshd reject with icmp port-unreachable
	}
}
```

Tabla propia con la acción nftables (`nft add table inet tl13test`, drop-in
`/etc/fail2ban/jail.d/tl13test.local` = `[sshd]\nbanaction = nftables[type=multiport,
table=tl13test]`, `systemctl restart fail2ban`):

```
$ fail2ban-client set sshd banip 192.0.2.11
1
$ nft list table inet tl13test
table inet tl13test {
	set addr-set-sshd {
		type ipv4_addr
		elements = { 192.0.2.10, 192.0.2.11 }
	}
	chain f2b-chain {
		type filter hook input priority filter - 1; policy accept;
		tcp dport 22 ip saddr @addr-set-sshd reject with icmp port-unreachable
	}
}
```

Detalle observado: una llamada a `fail2ban-client` en el mismo segundo que `systemctl restart fail2ban`
falla con `Failed to access socket path: /var/run/fail2ban/fail2ban.sock`; el servidor necesita un
momento después del reinicio ("Server ready" en el journal); reintentar al cabo de unos segundos.

## Resultado
La jail sshd en trixie funciona sobre el **backend del journal de systemd** (`[sshd] backend = systemd`
en `/etc/fail2ban/jail.d/defaults-debian.conf`; journalmatch `_SYSTEMD_UNIT=ssh.service +
_COMM=sshd`; `get <jail> backend` no es un comando de cliente implementado en 1.1.0). Sin rsyslog,
`/var/log/auth.log` y `/var/log/mail.log` **no** existen: las estadísticas de correo que leen
`mail.log` siguen necesitando rsyslog, exactamente como lo prevé la política de logs de la distribución. Un baneo se queda local en el
invitado: crea `table inet f2b-table` (set `addr-set-sshd`, chain `f2b-chain`, hook input con
prioridad filter-1, reject tcp/22) dentro del netfilter del propio invitado; el firewall del host
Proxmox no interviene. La acción nftables funciona en una tabla propia: `banaction =
nftables[type=multiport, table=tl13test]` en un drop-in de `jail.d` coloca el set y la chain en
`table inet tl13test`, la forma que usará la futura acción `nftables-tlania`. Dato adicional: los
baneos persisten tras reiniciar fail2ban (la base de datos sqlite vuelve a banear en la tabla
actual: 192.0.2.10 reapareció en `tl13test` después del reinicio).

## Decisión
Política de logs **confirmada** (2026-11-21): fail2ban con los valores por defecto de Debian (backend del journal
para sshd, banaction nftables), jails de Tlania como archivos propios en `jail.d` sobre sus propios
logs; rsyslog sigue siendo dependencia solo mientras las estadísticas de correo lean `mail.log`, y
esta prueba muestra que esa es la condición correcta (sin rsyslog no hay mail.log).

## Pendientes
- Probar la acción de producto `nftables-tlania` (tlania-security) contra `table inet tlania`
  cuando exista el paquete (misma forma del parámetro `table=` probada aquí).
- Los drop-ins de las jails de Tlania van en `jail.d` (regla de configurar solo con drop-ins); tener en cuenta
  el comportamiento de reiniciar y esperar al automatizar `fail2ban-client` justo después de
  `systemctl restart fail2ban`.
