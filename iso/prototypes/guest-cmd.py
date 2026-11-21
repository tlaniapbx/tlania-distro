#!/usr/bin/env python3
"""PROTOTYPE: run shell commands on a VM's serial console (QEMU chardev socket).

    guest-cmd.py SOCKET PASSWORD 'cmd1' ['cmd2' ...]

Logs in as root on the serial getty (once), runs each command and prints its output.
Each command's end is detected with a unique marker, so long commands (dnf) are fine.
"""
import socket, sys, time, re

sock_path, password, cmds = sys.argv[1], sys.argv[2], sys.argv[3:]
s = socket.socket(socket.AF_UNIX)
s.connect(sock_path)
s.settimeout(1)

def read_until(pattern, timeout):
    buf, end = "", time.time() + timeout
    while time.time() < end:
        try:
            data = s.recv(65536).decode(errors="replace")
        except socket.timeout:
            continue
        buf += data
        if re.search(pattern, buf):
            return buf
    raise TimeoutError(f"waiting for {pattern!r}; last output:\n{buf[-2000:]}")

def send(line):
    s.sendall((line + "\r").encode())

send("")
out = read_until(r"(login: ?$|# ?$)", 900)
if re.search(r"login: ?$", out):
    send("root"); read_until(r"(assword|ontrase).*: ?$", 60)  # es_MX: "Contraseña:"
    send(password); read_until(r"# ?$", 120)
send("stty -echo cols 200; export PAGER=cat SYSTEMD_PAGER=cat TERM=dumb PS1='# '")
read_until(r"# ?$", 30)
for i, cmd in enumerate(cmds):
    marker = f"__END_{i}_{int(time.time())}__"
    send(f"{cmd}; echo {marker} rc=$?")
    out = read_until(marker + r" rc=\d+", 3600)
    body = out.split(marker)[0]
    rc = re.search(marker + r" rc=(\d+)", out).group(1)
    print(f"### {cmd}\n{body.strip()}\n### rc={rc}\n", flush=True)
s.close()
