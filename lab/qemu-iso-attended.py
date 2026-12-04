#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Instalación asistida de la ISO de Tlania en un invitado local QEMU/KVM, manejada desde la consola.

    lab/qemu-iso-attended.py --run-dir DIR --iso FILE [--firmware uefi|bios] [--ssh-port N]
                             [--https-port N] [--tessdata DIR] [--max-minutes N]
    lab/qemu-iso-attended.py --run-dir DIR --pve VMID [--max-minutes N]
                             (la misma instalación en una VM de laboratorio del host Proxmox, manejada con qm; la VM la
                             crea quien llama con la ISO en ide2, orden de arranque ide2;virtio0, una NIC y el
                             agente de invitado, y debe estar detenida)
    lab/qemu-iso-attended.py --classify TEXTFILE     (imprime la regla con la que coincide el texto de una pantalla)
    lab/qemu-iso-attended.py --attach --run-dir DIR ...  (maneja una instalación que inició este script,
                                                         después de que el propio controlador se detuvo)

Nada responde al instalador salvo la consola: sin medio de respuestas, sin NIC durante la instalación.
Cada pocos segundos se lee la pantalla con QMP screendump + tesseract (spa+eng; TESSDATA_PREFIX
o --tessdata debe contener spa.traineddata), y las teclas de la pantalla mostrada se envían
con QMP send-key. Una pantalla se reconoce por palabras de su texto en español; los
valores por omisión del instalador se aceptan tal como se muestran (Enter), excepto las contraseñas (se escriben) y las
confirmaciones de particionado sí/no (se elige Sí, el valor mostrado por omisión es No).

DIR (creado 0700, no debe existir) recibe la contraseña alfanumérica aleatoria de la ejecución (pw.txt:
root, usuario "usuario", MariaDB y administrador web por igual; alfanumérica porque el teclado ya es latam
en ese momento), cada pantalla distinta (screens/NNN.png en gris para el OCR, NNN-color.png a color y tamaño real, + .txt), screens.tsv (segundos, regla, primera
línea) y summary.txt con:
  - las pantallas reconocidas, en orden, y si apareció una prohibida: las preguntas que los
    preseed de la ISO no deben hacer, entre ellas apt-setup/no_mirror ("continuar sin una
    replica en red"), el concurso de popularidad, tasksel y el nombre de correo de postfix
  - los valores por omisión mostrados (idioma, país es_MX, teclado latam, zona horaria Ciudad de México) tal como el OCR
    los vio
  - segundos: instalación, primer arranque (sus diálogos de contraseña en tty1 se responden igual), y
    del encendido al primer acceso web correcto como administrador
Sale con 0 solo cuando la instalación se completó con todas las preguntas requeridas hechas, ninguna pregunta
prohibida y el acceso web funcionó. El invitado se deja en ejecución (pid DIR/qemu.pid, SSH como
"usuario" con la contraseña, redirigido a 127.0.0.1:--ssh-port); una instalación detenida deja el
invitado activo para inspección (nunca lo detenga durante la instalación ni el primer arranque).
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


def ocr_languages():
    """Idiomas que tesseract ve con --tessdata (o TESSDATA_PREFIX); vacío si no responde."""
    env = dict(os.environ, TESSDATA_PREFIX=a.tessdata) if a.tessdata else None
    try:
        out = subprocess.run(['tesseract', '--list-langs'], env=env, capture_output=True, text=True,
                             timeout=30).stdout
    except (OSError, subprocess.SubprocessError):
        return set()
    return {ln.strip() for ln in out.splitlines()[1:] if ln.strip()}


# Sin los datos de spa y eng cada pantalla se lee como texto vacío y la instalación se detiene
# sin decir por qué: se comprueba antes de crear el directorio o tocar una VM.
if not a.classify:
    missing = sorted({'spa', 'eng'} - ocr_languages())
    if missing:
        print(f'tesseract has no {"+".join(missing)} data: pass --tessdata DIR (or set TESSDATA_PREFIX) '
              f'with {", ".join(m + ".traineddata" for m in missing)}', file=sys.stderr)
        sys.exit(2)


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
    """Una VM de laboratorio del host Proxmox mediante qm, con la interfaz de QMP que usa drive()
    (cmd screendump, keys, type). Las credenciales vienen del archivo de entorno del laboratorio (pve_ssh)."""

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
    im = ['magick'] if shutil.which('magick') else ['convert']  # ImageMagick 7 o 6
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
# (regla, regex sobre el texto OCR aplanado, acción). Gana la primera coincidencia; el orden importa.
INSTALL_RULES = [
    ('forbidden:no_mirror', r'sin una replica|replica en red|network mirror', YES),
    # la pregunta, no el indicador de progreso 'Configurando popularity-contest (amd64)' de pkgsel
    ('forbidden:popcon', r'encuesta (de|sobre el) uso|participar en la encuesta|package usage survey', ENTER),
    ('forbidden:tasksel', r'seleccion de programas|software selection', ENTER),
    ('forbidden:mailname', r'nombre de sistema de correo|mail name', ENTER),
    ('forbidden:cdrom-scan', r'analizar otro|medio de instalacion adicional|scan extra', ENTER),
    # grub-installer/bootdev está preconfigurado: con BIOS (grub-pc) la lista de dispositivos no debe aparecer
    ('forbidden:grub-bootdev', r'dispositivo donde instalar el cargador|device for boot loader installation', ENTER),
    ('language', r'choose the language|elegir idioma|select a language', ENTER),
    ('country', r'seleccionar la ubicacion|seleccione su ubicacion|pais, territorio', ENTER),
    ('keyboard', r'configurar el teclado|mapa de teclado', ENTER),
    # sin NIC en absoluto (-nic none): d-i ofrece su lista de controladores (la primera entrada es "no ethernet
    # card"), pide un medio de controladores (No) y dice que no se encontró tarjeta (Continue)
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
    # partman-auto/method está preconfigurado (lvm): la pregunta del método no debe aparecer
    # un disco usado (una reinstalación): primero se elimina el LVM anterior; el valor mostrado por omisión es No, así que se elige Sí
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
# partman-disk se pregunta solo cuando la máquina tiene más de un disco (aquí un disco virtio)
REQUIRED = ['language', 'country', 'keyboard', 'hostname', 'root-password', 'user-password',
            'timezone', 'partman-lvm-confirm', 'partman-overview', 'partman-confirm', 'finish']
# el diálogo de idioma de la PBX aparece tras las pantallas de contraseña y bloquea tlania-firstboot (y con él
# tlania-module-sync y multi-user.target) hasta que alguien lo responde: español es el elemento preseleccionado
REQUIRED_FIRSTBOOT = ['fb-password', 'fb-language']
FIRSTBOOT_RULES = [
    ('fb-language', r'select pbx language', ENTER),
    ('fb-password', r'screen [1-4] of 4|password for tlaniapbx|mariadb root password', TYPE_PW),
    ('fb-warning', r'warning', ENTER),
    ('fb-msg', r'<\s*ok\s*>', ENTER),
]
DEFAULTS = {'language': r'espanol|spanish', 'country': r'mexico', 'keyboard': r'latinoamerica',
            'timezone': r'ciudad de mexico|centro|mexico city|central'}


def drive(q, rules, stop, phase, limit):  # stop(seen): True cuando la fase terminó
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
            # Copia a color y a tamaño real de la consola (la que muestra Proxmox) para el manual;
            # la .png en gris y al doble existe solo para el OCR.
            im = ['magick'] if shutil.which('magick') else ['convert']
            subprocess.run(im + [f'{run}/cur.ppm', name + '-color.png'], check=False)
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
        time.sleep(1.5)  # dejar que el diálogo se asiente antes de escribir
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
        # reanudar tras una instalación que ya terminó (la VM está detenida): sus pantallas son la primera pasada de screens.tsv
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
        # el invitado se reinicia cuando termina el instalador, y la ISO sigue siendo el primer dispositivo de arranque: reboot=0 hace que
        # la VM se detenga en su lugar (qemu -no-reboot), para poder arrancar el disco después, como hace lab/pve-iso-install.sh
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
        # sin medio de instalación, arranque desde el disco, reinicios permitidos de nuevo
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
class Pid:  # el QEMU de instalación de un controlador anterior (--attach)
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
    # el idioma de la interfaz sigue la respuesta al diálogo de idioma de la PBX, por lo que la marca no distingue mayúsculas
    return re.search(r'logout', subprocess.run(c + [base + '/index.php'], capture_output=True, text=True).stdout, re.I) is not None


# el acceso web funciona mientras tlania-firstboot aún espera el diálogo de idioma, así que el primer arranque termina
# solo cuando el acceso web funciona y ese diálogo se ha respondido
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
