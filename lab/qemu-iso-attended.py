#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Attended install of the Tlania ISO in a local QEMU/KVM guest, driven at the console (T17.5c).

    lab/qemu-iso-attended.py --run-dir DIR --iso FILE [--firmware uefi|bios] [--ssh-port N]
                             [--https-port N] [--tessdata DIR] [--max-minutes N]
    lab/qemu-iso-attended.py --run-dir DIR --pve VMID [--max-minutes N]
                             (the same install on a lab VM of the Proxmox host, driven through qm; the VM is
                             created by the caller with the ISO in ide2, boot order ide2;virtio0, a NIC and the
                             guest agent, and must be stopped)
    lab/qemu-iso-attended.py --classify TEXTFILE     (prints the rule a screen text matches)
    lab/qemu-iso-attended.py --attach --run-dir DIR ...  (drive an install this script started,
                                                         after the driver itself was stopped)

Nothing answers the installer but the console: no answers medium, no NIC during the install.
Every few seconds the screen is read with QMP screendump + tesseract (spa+eng; TESSDATA_PREFIX
or --tessdata must hold spa.traineddata), and the keys for the screen on display are sent
with QMP send-key. A screen is recognised by words of its Spanish text; the installer's
defaults are accepted as shown (Enter), except the passwords (typed) and the yes/no
partitioning confirmations (Yes chosen, the shown default is No).

DIR (created 0700, must not exist) receives the run's random alphanumeric password (pw.txt:
root, user "usuario", MariaDB and web admin alike; alphanumeric because the keyboard is latam
by then), every distinct screen (screens/NNN.png + .txt), screens.tsv (seconds, rule, first
line) and summary.txt with:
  - the screens recognised, in order, and whether a forbidden one appeared: the questions the
    ISO preseeds must not be asked, among them apt-setup/no_mirror ("continuar sin una
    replica en red"), the popularity contest, tasksel and postfix's mail name
  - the defaults shown (language, country es_MX, keyboard latam, time zone Mexico City) as OCR
    saw them
  - seconds: install, first boot (its password dialogs on tty1 answered the same way), and
    power-on to the first successful web login as admin
Exit 0 only when the install completed with every required question asked, no forbidden
question, and the web login worked. The guest is left running (pid DIR/qemu.pid, SSH as
"usuario" with the password, forwarded to 127.0.0.1:--ssh-port); a stalled install leaves the
guest up for inspection (never stop it during the install or the first boot).
"""
import argparse, json, os, re, secrets, shutil, socket, string, subprocess, sys, time, unicodedata

p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument('--run-dir')
p.add_argument('--iso')
p.add_argument('--pve', type=int, metavar='VMID')
p.add_argument('--classify', metavar='TEXTFILE')
p.add_argument('--attach', action='store_true')
p.add_argument('--firmware', choices=['uefi', 'bios'], default='uefi')
p.add_argument('--ssh-port', type=int, default=22421)
p.add_argument('--https-port', type=int, default=22461)
p.add_argument('--tessdata', default=os.environ.get('TESSDATA_PREFIX', ''))
p.add_argument('--max-minutes', type=int, default=60)
a = p.parse_args()
if not a.classify and not (a.run_dir and (a.iso or a.pve)):
    p.error('--run-dir and --iso (or --pve VMID) are required')


def log(msg):
    print(f'[{time.strftime("%T")}] {msg}', flush=True)


class QMP:
    def __init__(self, path):
        for _ in range(50):
            try:
                self.s = socket.socket(socket.AF_UNIX)
                self.s.connect(path)
                break
            except OSError:
                time.sleep(0.2)
        self.f = self.s.makefile('rw')
        self.f.readline()
        self.cmd('qmp_capabilities')

    def cmd(self, name, **args):
        self.f.write(json.dumps({'execute': name, 'arguments': args}) + '\n')
        self.f.flush()
        while True:
            r = json.loads(self.f.readline())
            if 'return' in r or 'error' in r:
                return r

    def keys(self, *combo):
        self.cmd('send-key', keys=[{'type': 'qcode', 'data': k} for k in combo])
        time.sleep(0.15)

    def type(self, text):
        for c in text:
            if c.isdigit() or c.islower():
                self.keys(c)
            elif c.isupper():
                self.keys('shift', c.lower())
            elif c == ' ':
                self.keys('spc')
            else:
                raise ValueError('only letters, digits and spaces can be typed')



class PVE:
    """A lab VM of the Proxmox host through qm, with the interface of QMP that drive() uses
    (cmd screendump, keys, type). Credentials come from the lab environment file (pve_ssh)."""

    def __init__(self, vmid):
        self.vmid = vmid

    def ssh(self, remote, timeout=120):
        return subprocess.run(['bash', '-c', 'source "$HOME/tlania-lab/pve.env" && pve_ssh "$1"', '_', remote],
                              capture_output=True, timeout=timeout)

    def status(self):
        m = re.search(r'status:\s*(\w+)', self.ssh(f'qm status {self.vmid}').stdout.decode(errors='replace'))
        return m.group(1) if m else 'unknown'

    def start(self):
        r = self.ssh(f'qm start {self.vmid}')
        if r.returncode != 0:
            sys.exit(f'qm start {self.vmid} failed: {r.stderr.decode(errors="replace")[:200]}')

    def cmd(self, name, **args):
        assert name == 'screendump'
        tmp = f'/var/tmp/tlania-attended-{self.vmid}.ppm'
        r = self.ssh(f"rm -f {tmp}; echo 'screendump {tmp}' | qm monitor {self.vmid} >/dev/null 2>&1; cat {tmp}")
        if not r.stdout.startswith(b'P6'):
            raise OSError('screendump through qm monitor gave no image')
        with open(args['filename'], 'wb') as f:
            f.write(r.stdout)
        return {'return': {}}

    def keys(self, *combo):
        self.ssh(f"qm sendkey {self.vmid} {'-'.join(combo)}")
        time.sleep(0.15)

    def type(self, text):
        names = []
        for c in text:
            if c.isdigit() or c.islower():
                names.append(c)
            elif c.isupper():
                names.append('shift-' + c.lower())
            elif c == ' ':
                names.append('spc')
            else:
                raise ValueError('only letters, digits and spaces can be typed')
        self.ssh('; '.join(f'qm sendkey {self.vmid} {k}; sleep 0.15' for k in names))

    def guest_ip(self):
        try:
            ifs = json.loads(self.ssh(f'qm guest cmd {self.vmid} network-get-interfaces', timeout=30).stdout)
        except (ValueError, subprocess.TimeoutExpired):
            return ''
        for i in ifs:
            for ad in i.get('ip-addresses', []):
                if ad.get('ip-address-type') == 'ipv4' and not ad['ip-address'].startswith('127.'):
                    return ad['ip-address']
        return ''


def screen(q, name):
    q.cmd('screendump', filename=f'{run}/cur.ppm')
    im = ['magick'] if shutil.which('magick') else ['convert']  # ImageMagick 7 or 6
    subprocess.run(im + [f'{run}/cur.ppm', '-colorspace', 'gray', '-resize', '200%', f'{run}/cur.png'],
                   check=True)
    env = dict(os.environ, TESSDATA_PREFIX=a.tessdata) if a.tessdata else None
    txt = subprocess.run(['tesseract', f'{run}/cur.png', '-', '-l', 'spa+eng', '--psm', '6'], env=env,
                         capture_output=True, text=True).stdout
    return txt, flatten(txt)


def flatten(txt):
    flat = unicodedata.normalize('NFKD', txt).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'\s+', ' ', flat)


ENTER, YES, TYPE_PW, TYPE_NAME = 'enter', 'yes', 'pw', 'name'
# (rule, regex on the flattened OCR text, action). First match wins; order matters.
INSTALL_RULES = [
    ('forbidden:no_mirror', r'sin una replica|replica en red|network mirror', YES),
    # the question, not the progress gauge 'Configurando popularity-contest (amd64)' of pkgsel
    ('forbidden:popcon', r'encuesta (de|sobre el) uso|participar en la encuesta|package usage survey', ENTER),
    ('forbidden:tasksel', r'seleccion de programas|software selection', ENTER),
    ('forbidden:mailname', r'nombre de sistema de correo|mail name', ENTER),
    ('forbidden:cdrom-scan', r'analizar otro|medio de instalacion adicional|scan extra', ENTER),
    ('language', r'choose the language|elegir idioma|select a language', ENTER),
    ('country', r'seleccionar la ubicacion|seleccione su ubicacion|pais, territorio', ENTER),
    ('keyboard', r'configurar el teclado|mapa de teclado', ENTER),
    # no NIC at all (-nic none): d-i offers its driver list (the first entry is "no ethernet
    # card"), asks for a driver medium (No) and says no card was found (Continue)
    ('no-nic-driver', r'seleccionar el controlador de la lista|no ethernet card was detected', 'first'),
    ('no-nic', r'ninguna (interfaz|tarjeta) de red|no network interfaces', ENTER),
    ('no-nic-media', r'cargar los controladores que faltan|load missing drivers', 'no'),
    ('hostname', r'nombre de la maquina|nombre de maquina', ENTER),
    ('domain', r'nombre de dominio', ENTER),
    ('password-verify', r'vuelva a introducir|introduzca de nuevo|de nuevo para verificar', TYPE_PW),
    ('user-fullname', r'se creara una cuenta de usuario|nombre completo', TYPE_NAME),
    ('root-password', r'privilegios de superusuario|contrasena para el superusuario|"root"', TYPE_PW),
    ('user-name', r'nombre de usuario', ENTER),
    ('user-password', r'contrasena para el nuevo usuario|elija una contrasena', TYPE_PW),
    ('timezone', r'seleccione (su|la) zona horaria|zona horaria.*<', ENTER),
    # partman-auto/method is preseeded (lvm): the method question must not come
    # a used disk (a reinstall): the old LVM is removed first; the shown default is No, so Yes is chosen
    ('partman-lvm-remove', r'eliminar todos los datos de los volumenes logicos', YES),
    ('partman-lvm-confirm', r'antes de poder configurar el gestor|configurar (el )?lvm', YES),
    ('partman-overview', r'finalizar el particionado', ENTER),
    ('forbidden:partman-method', r'metodo de particionado:', ENTER),
    ('partman-disk', r'seleccione el disco|disco a particionar', ENTER),
    ('partman-scheme', r'esquema de particionado:', ENTER),
    ('partman-vg-size', r'grupo de volumenes.*(cantidad|tamano)', ENTER),
    ('partman-confirm', r'escribir los cambios en (el|los) disco', YES),
    ('grub-device', r'(cargador de arranque grub|dispositivo para la instalacion).*<(si|no|continuar)>', ENTER),
    ('finish', r'instalacion completada|se ha completado|termino la instalacion|ha finalizado', ENTER),
]
# partman-disk is asked only when the machine has more than one disk (one virtio disk here)
REQUIRED = ['language', 'country', 'keyboard', 'hostname', 'root-password', 'user-password',
            'timezone', 'partman-lvm-confirm', 'partman-overview', 'partman-confirm', 'finish']
# the PBX language dialog comes after the password screens and blocks tlania-firstboot (and with it
# tlania-module-sync and multi-user.target) until somebody answers it: Spanish is the pre-selected item
REQUIRED_FIRSTBOOT = ['fb-password', 'fb-language']
FIRSTBOOT_RULES = [
    ('fb-language', r'select pbx language', ENTER),
    ('fb-password', r'screen [1-4] of 4|password for tlaniapbx|mariadb root password', TYPE_PW),
    ('fb-warning', r'warning', ENTER),
    ('fb-msg', r'<\s*ok\s*>', ENTER),
]
DEFAULTS = {'language': r'espanol|spanish', 'country': r'mexico', 'keyboard': r'latinoamerica',
            'timezone': r'ciudad de mexico|centro|mexico city|central'}


def drive(q, rules, stop, phase, limit):  # stop(seen): True when the phase is over
    seen, last, same_since, acted_on, n = [], None, time.time(), None, 0
    while not stop(seen):
        if time.time() - t0 > a.max_minutes * 60 or time.time() - same_since > limit:
            return seen, f'stalled on: {last[:200] if last else "nothing"}'
        try:
            txt, flat = screen(q, phase)
        except (OSError, subprocess.CalledProcessError, json.JSONDecodeError):
            time.sleep(2)
            continue
        if flat != last:
            n += 1
            last, same_since = flat, time.time()
            name = f'{run}/screens/{phase}-{int(time.time() - t0):05d}s'
            os.replace(f'{run}/cur.png', name + '.png')
            open(name + '.txt', 'w').write(txt)
        rule = next(((r, act) for r, rx, act in rules if re.search(rx, flat)), None)
        if rule is None or acted_on == (rule[0], flat):
            time.sleep(3)
            continue
        r, act = rule
        events.write(f'{int(time.time() - t0)}\t{phase}\t{r}\t{flat[:150]}\n')
        events.flush()
        log(f'{phase}: {r}')
        if r in DEFAULTS and not re.search(DEFAULTS[r], flat):
            seen.append(f'{r}(default not seen by OCR)')
        else:
            seen.append(r)
        time.sleep(1.5)  # let the dialog settle before typing
        if act == ENTER:
            q.keys('ret')
        elif act == 'no':
            q.keys('right')
            q.keys('right')
            q.keys('ret')
        elif act == 'first':
            q.keys('home')
            q.keys('ret')
        elif act == YES:
            q.keys('left')
            q.keys('ret')
        elif act == TYPE_PW:
            q.type(pw)
            q.keys('ret')
        elif act == TYPE_NAME:
            q.type('Usuario')
            q.keys('ret')
        acted_on = (r, flat)
        time.sleep(4)
    return seen, None


if a.classify:
    flat = flatten(open(a.classify, encoding='utf-8').read())
    print(next((r for r, rx, _ in INSTALL_RULES + FIRSTBOOT_RULES if re.search(rx, flat)), 'none'))
    sys.exit(0)

run = os.path.abspath(a.run_dir)
os.umask(0o077)
if a.attach:
    pw = open(run + '/pw.txt').read()
    t0 = os.stat(run + '/pw.txt').st_mtime
    events = open(run + '/screens.tsv', 'a')
else:
    if os.path.exists(run):
        sys.exit(f'{run} exists')
    os.makedirs(run + '/screens', mode=0o700)
    os.chmod(run, 0o700)
    pw = ''.join(secrets.choice(string.ascii_letters + string.digits) for _ in range(18)) + 'T1a'
    open(run + '/pw.txt', 'w').write(pw)
    t0 = time.time()
    events = open(run + '/screens.tsv', 'w')
if a.pve:
    vm = PVE(a.pve)
    state = vm.status()
    if state != 'stopped' and not a.attach:
        sys.exit(f'lab VM {a.pve} is {state}: an install starts only on a stopped VM that the caller created for it')
    if a.attach:
        # resume after an install that already finished (the VM is stopped): its screens are the first pass of screens.tsv
        seen, t_install = [], 0.0
        for line in open(run + '/screens.tsv'):
            f = line.rstrip('\n').split('\t')
            if len(f) > 2 and f[1] == 'install':
                seen.append(f[2])
                if f[2] == 'finish':
                    t_install = float(f[0])
                    break
        if 'finish' not in seen:
            sys.exit('--attach --pve needs a screens.tsv whose install reached "finish"')
        log(f'resuming lab VM {a.pve} after an install that finished at {t_install:.0f}s')
    else:
        log(f'attended install on lab VM {a.pve}')
        # the guest reboots when the installer ends, and the ISO is still the first boot device: reboot=0 makes
        # the VM stop instead (qemu -no-reboot), so that the disk can be booted next, as lab/pve-iso-install.sh does
        vm.ssh(f'qm set {a.pve} --reboot 0')
        vm.start()
        time.sleep(5)
        seen, stall = drive(vm, INSTALL_RULES, lambda s: vm.status() == 'stopped', 'install', 900)
        if stall:
            log(f'install stalled ({stall}); VM {a.pve} left as it is')
            sys.exit(1)
        t_install = time.time() - t0
        log(f'install done in {t_install:.0f}s (the VM stopped when the installer rebooted it)')
    t1 = time.time()
    if state == 'stopped':
        # no installation medium, boot from the disk, reboots allowed again
        vm.ssh(f'qm set {a.pve} --ide2 none,media=cdrom --boot order=virtio0 --delete reboot')
        vm.start()
    else:
        log(f'lab VM {a.pve} is already {state}: its first boot is adopted as it is')

    def web_login_pve():
        ip = vm.guest_ip()
        if not ip:
            return False
        jar = f'{run}/jar'
        base = f'https://{ip}'
        c = ['curl', '-sk', '-m', '10', '-c', jar, '-b', jar]
        if subprocess.run(c + ['-o', '/dev/null', base + '/'], capture_output=True).returncode != 0:
            return False
        subprocess.run(c + ['-o', '/dev/null', '--data-urlencode', 'input_user=admin', '--data-urlencode',
                            'input_pass=' + pw, '--data-urlencode', 'submit_login=', base + '/index.php'],
                       capture_output=True)
        return re.search(r'logout', subprocess.run(c + [base + '/index.php'], capture_output=True,
                                                   text=True).stdout, re.I) is not None

    fb_seen, stall = drive(vm, FIRSTBOOT_RULES, lambda s: 'fb-language' in s and web_login_pve(), 'firstboot', 1500)
    t_web = time.time() - t1
    vm.ssh(f'rm -f /var/tmp/tlania-attended-{a.pve}.ppm')
    forbidden = [s for s in seen if s.startswith('forbidden:')]
    missing = [r for r in REQUIRED if not any(s.split('(')[0] == r for s in seen)]
    missing += [r for r in REQUIRED_FIRSTBOOT if not any(s.split('(')[0] == r for s in fb_seen)]
    ok = not stall and not forbidden and not missing
    with open(run + '/summary.txt', 'w') as f:
        f.write(f'attended install, Proxmox lab VM {a.pve} (driven through qm on the lab host)\n')
        f.write(f'install seconds {t_install:.0f}\n')
        f.write(f'power-on to web login as admin seconds {t_web:.0f}' + (f' (STALLED: {stall})' if stall else '') + '\n')
        f.write('install screens answered: ' + ' '.join(seen) + '\n')
        f.write('first boot screens answered: ' + ' '.join(fb_seen) + '\n')
        f.write('forbidden questions asked: ' + (' '.join(forbidden) or 'none') + '\n')
        f.write('required questions missing: ' + (' '.join(missing) or 'none') + '\n')
        f.write(f'result {"GREEN" if ok else "RED"}\n')
    print(open(run + '/summary.txt').read(), end='')
    sys.exit(0 if ok else 1)

ovmf = os.environ.get('OVMF_DIR', '/usr/share/edk2/x64')

common = ['qemu-system-x86_64', '-name', 'tlania-attended', '-machine', 'q35,accel=kvm', '-cpu', 'host',
          '-smp', '2', '-m', '4096', '-display', 'none', '-vga', 'std',
          '-drive', f'file={run}/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap']
if a.firmware == 'uefi':
    if not a.attach:
        subprocess.run(['cp', f'{ovmf}/OVMF_VARS.4m.fd', f'{run}/ovmf-vars.fd'], check=True)
    common += ['-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={ovmf}/OVMF_CODE.4m.fd',
               '-drive', f'if=pflash,format=raw,unit=1,file={run}/ovmf-vars.fd']
class Pid:  # the install QEMU of an earlier driver (--attach)
    def __init__(self, pid):
        self.pid = pid

    def poll(self):
        try:
            os.kill(self.pid, 0)
            return None
        except ProcessLookupError:
            return 0


if a.attach:
    inst = Pid(int(open(run + '/qemu.pid').read()))
    log(f'attached to install pid {inst.pid}')
else:
    subprocess.run(['qemu-img', 'create', '-q', '-f', 'qcow2', f'{run}/disk.qcow2', '20G'], check=True)
    log(f'attended install, firmware {a.firmware}')
    inst = subprocess.Popen(common + ['-qmp', f'unix:{run}/qmp-install.sock,server=on,wait=off', '-nic', 'none',
                                      '-no-reboot', '-boot', 'order=dc', '-cdrom', a.iso,
                                      '-serial', f'file:{run}/serial-install.log'])
    open(run + '/qemu.pid', 'w').write(str(inst.pid))
    time.sleep(2)
q = QMP(f'{run}/qmp-install.sock')
seen, stall = drive(q, INSTALL_RULES, lambda s: inst.poll() is not None, 'install', 900)
if a.attach and os.path.exists(run + '/seen-before.txt'):
    seen = open(run + '/seen-before.txt').read().split() + seen
if stall:
    log(f'install stalled ({stall}); guest left running, pid {inst.pid}')
    sys.exit(1)
t_install = time.time() - t0
log(f'install done in {t_install:.0f}s')

t1 = time.time()
fb = subprocess.Popen(common + ['-qmp', f'unix:{run}/qmp.sock,server=on,wait=off', '-boot', 'order=c',
                                '-nic', f'user,model=virtio-net-pci,restrict=on,hostfwd=tcp:127.0.0.1:{a.ssh_port}-:22,'
                                        f'hostfwd=tcp:127.0.0.1:{a.https_port}-:443',
                                '-serial', f'file:{run}/serial-firstboot.log'])
open(run + '/qemu.pid', 'w').write(str(fb.pid))
time.sleep(2)
q = QMP(f'{run}/qmp.sock')


def web_login():
    jar = f'{run}/jar'
    base = f'https://127.0.0.1:{a.https_port}'
    c = ['curl', '-sk', '-m', '10', '-c', jar, '-b', jar]
    if subprocess.run(c + ['-o', '/dev/null', base + '/'], capture_output=True).returncode != 0:
        return False
    subprocess.run(c + ['-o', '/dev/null', '--data-urlencode', 'input_user=admin', '--data-urlencode',
                        'input_pass=' + pw, '--data-urlencode', 'submit_login=', base + '/index.php'],
                   capture_output=True)
    # the interface language follows the answer to the PBX language dialog, so the marker is not case sensitive
    return re.search(r'logout', subprocess.run(c + [base + '/index.php'], capture_output=True, text=True).stdout, re.I) is not None


# the web login works while tlania-firstboot still waits for the language dialog, so the first boot is over
# only when the login works and that dialog has been answered
fb_seen, stall = drive(q, FIRSTBOOT_RULES, lambda s: 'fb-language' in s and web_login(), 'firstboot', 1500)
t_web = time.time() - t1
forbidden = [s for s in seen if s.startswith('forbidden:')]
missing = [r for r in REQUIRED if not any(s.split('(')[0] == r for s in seen)]
missing += [r for r in REQUIRED_FIRSTBOOT if not any(s.split('(')[0] == r for s in fb_seen)]
ok = not stall and not forbidden and not missing
with open(run + '/summary.txt', 'w') as f:
    f.write(f'attended install, local qemu firmware {a.firmware} cpu host\n')
    f.write(f'install seconds {t_install:.0f}\n')
    f.write(f'power-on to web login as admin seconds {t_web:.0f}' + (f' (STALLED: {stall})' if stall else '') + '\n')
    f.write('install screens answered: ' + ' '.join(seen) + '\n')
    f.write('first boot screens answered: ' + ' '.join(fb_seen) + '\n')
    f.write('forbidden questions asked: ' + (' '.join(forbidden) or 'none') + '\n')
    f.write('required questions missing: ' + (' '.join(missing) or 'none') + '\n')
    f.write(f'result {"GREEN" if ok else "RED"}\n')
print(open(run + '/summary.txt').read(), end='')
sys.exit(0 if ok else 1)
