#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""act-release.py: ejecuta .github/workflows/release.yml localmente, paso a paso.

Un sustituto local de una ejecución de prueba con `workflow_dispatch` mientras GitHub Actions no está disponible
(repositorios privados sin minutos de Actions). Lee el propio archivo del workflow y
ejecuta los pasos `run:` de cada job, en el orden de los jobs, con la imagen de contenedor, el entorno,
el shell y las condiciones `if:` del job, de modo que los scripts que se ejecutan son los que ejecutaría GitHub. Diferencias
con GitHub, todas deliberadas e impresas en el registro:

    - El único paso de red "Download the deb13 artifacts of the tagged commits" (gh api) se
        reemplaza por una copia de directorios de artefactos locales: --artifacts DIR contiene un directorio por
        repositorio de repo/components.list, cada uno con lo que sube la ejecución deb13 de ese repositorio
        (.deb, .dsc + tarballs, SHA256SUMS). --tree-before DIR representa el árbol publicado.
    - actions/checkout copia los archivos rastreados y los no rastreados no ignorados del árbol de trabajo;
        actions/upload-artifact y actions/download-artifact copian directorios bajo --work.
    - Los jobs con contenedor se ejecutan con `docker run -d <image> sleep infinity` + `docker exec`, con el directorio
        de trabajo montado en la misma ruta; los jobs sin contenedor se ejecutan en este host, con un
        shim de `docker` que llama al comando --docker.
    - Solo ejecuciones de prueba: el driver rechaza --dry-run false, así que el job de despliegue nunca se ejecuta aquí.
    - Los secretos provienen de archivos (--secret NAME=FILE); cada valor de paso llega a `docker exec` como
        "-e NAME" mediante el entorno del cliente docker (sudo --preserve-env cuando --docker empieza
        con sudo), nunca en una línea de comandos. Nada se enmascara en el registro, así que un grep del registro de
        un secreto es una verificación real.
    - timeout-minutes y concurrency no se aplican.
    - github.ref es --ref (por omisión refs/heads/main); inputs.first_release es --first-release.

Uso:
  act-release.py --tag T --artifacts DIR --work DIR --log FILE [--channel testing]
                 [--first-release false] [--ref refs/heads/main] [--tree-before DIR] [--secret NAME=FILE]... [--env NAME=VALUE]...
                 [--docker "sudo -n docker"] [--docker-arg ARG]... [--workflow FILE]
Estado de salida: 0 cuando cada job que se ejecutó tuvo éxito, 1 en otro caso, 2 ante un error de uso o una
construcción del workflow que este driver no conoce (así se nota un cambio del workflow).
"""
import argparse
import os
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile

import yaml

SUBSTITUTED = "Download the deb13 artifacts of the tagged commits"
KNOWN_USES = ("actions/checkout@", "actions/upload-artifact@", "actions/download-artifact@")
TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Unsupported(Exception):
    pass


def parse_args(argv):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--workflow", default=os.path.join(TOP, ".github/workflows/release.yml"))
    p.add_argument("--tag", required=True)
    p.add_argument("--channel", default="testing")
    p.add_argument("--dry-run", default="true")
    p.add_argument("--first-release", default="false", choices=["true", "false"])
    p.add_argument("--ref", default="refs/heads/main")
    p.add_argument("--artifacts", required=True)
    p.add_argument("--tree-before")
    p.add_argument("--work", required=True)
    p.add_argument("--log", required=True)
    p.add_argument("--secret", action="append", default=[])
    p.add_argument("--env", action="append", default=[])
    p.add_argument("--docker", default="docker")
    p.add_argument("--docker-arg", action="append", default=[])
    p.add_argument("--name-prefix", default="act-release")
    p.add_argument("--plan", action="store_true",
                   help="print what each step would do and check every construct; run nothing")
    a = p.parse_args(argv)
    if a.dry_run != "true":
        p.error("only dry runs are supported (--dry-run true); the deploy job never runs here")
    work = os.path.realpath(a.work)
    if work == TOP or work.startswith(TOP + os.sep):
        p.error("--work must be outside the worktree")
    a.work = work
    return a


class Runner:
    def __init__(self, a):
        self.a = a
        with open(a.workflow) as f:
            self.wf = yaml.safe_load(f)
        # PyYAML lee la clave "on" como True
        on = self.wf.get("on", self.wf.get(True))
        self.inputs = {}
        for k, spec in on["workflow_dispatch"]["inputs"].items():
            self.inputs[k] = spec.get("default")
        self.inputs.update({"tag": a.tag, "channel": a.channel, "dry_run": True,
                            "first_release": a.first_release == "true"})
        self.secrets = {}
        for s in a.secret:
            name, path = s.split("=", 1)
            with open(path) as f:
                self.secrets[name] = f.read().rstrip("\n")
        self.env_override = dict(e.split("=", 1) for e in a.env)
        self.docker = shlex.split(a.docker)
        self.log = open(a.log, "a", buffering=1)
        self.art_store = os.path.join(a.work, "artifacts-store")
        os.makedirs(self.art_store, exist_ok=True)
        os.chmod(a.work, 0o777)
        self.results = {}
        names = [st.get("name") for j in self.wf["jobs"].values() for st in j["steps"]]
        if names.count(SUBSTITUTED) != 1:
            raise Unsupported("expected exactly one step named '%s' (the step this driver replaces)" % SUBSTITUTED)

    def say(self, msg):
        line = "[act-release] " + msg
        print(line, flush=True)
        self.log.write(line + "\n")

    # --- expresiones --------------------------------------------------------------------------
    def value(self, expr, ctx):
        expr = expr.strip()
        neg = expr.startswith("!")
        if neg:
            expr = expr[1:].strip()
        if expr.startswith("inputs."):
            v = self.inputs[expr[7:]]
        elif expr.startswith("secrets."):
            v = self.secrets.get(expr[8:], "")
        elif expr == "runner.temp":
            v = ctx["RUNNER_TEMP"]
        elif expr == "github.event.repository.name":
            v = "tlania-distro"
        elif expr == "github.ref":
            v = self.a.ref
        else:
            raise Unsupported("expression: " + expr)
        if neg:
            return not (v is True or v == "true")
        return v

    def render(self, text, ctx):
        def one(m):
            v = self.value(m.group(1), ctx)
            if v is True or v is False:
                return "true" if v else "false"
            return "" if v is None else str(v)
        return re.sub(r"\$\{\{(.*?)\}\}", one, str(text))

    def condition(self, cond, ctx, ok_so_far):
        if cond is None:
            return ok_so_far
        c = str(cond).strip()
        m = re.fullmatch(r"\$\{\{(.*)\}\}", c)
        if m:
            c = m.group(1).strip()
        if c == "always()":
            return True
        if c == "success()":
            return ok_so_far
        if c == "failure()":
            return not ok_so_far
        return ok_so_far and bool(self.value(c, ctx))

    # --- auxiliares de procesos ----------------------------------------------------------------------
    def run_logged(self, cmd, env=None, new_session=False):
        self.log.flush()
        p = subprocess.Popen(cmd, stdout=self.log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                             env=env, start_new_session=new_session)
        return p.wait(), p.pid

    def dk(self, *args):
        return self.docker + list(args)

    # --- pasos uses: --------------------------------------------------------------------------
    def checkout(self, ws, with_):
        dest = os.path.join(ws, with_.get("path", ""))
        os.makedirs(dest, exist_ok=True)
        files = subprocess.run(["git", "-C", TOP, "ls-files", "-co", "--exclude-standard", "-z"],
                               check=True, capture_output=True).stdout.split(b"\0")
        n = 0
        for f in files:
            if not f:
                continue
            src = os.path.join(TOP, f.decode())
            if not os.path.lexists(src):
                continue
            dst = os.path.join(dest, f.decode())
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(src, dst, follow_symlinks=False)
            n += 1
        self.say("checkout: %d files of the working tree -> %s" % (n, dest))

    def upload(self, with_, ctx):
        name = self.render(with_["name"], ctx)
        path = self.render(with_["path"], ctx).rstrip("/")
        dest = os.path.join(self.art_store, name)
        if not os.path.isdir(path) or not os.listdir(path):
            if with_.get("if-no-files-found") == "ignore":
                self.say("upload-artifact %s: no files, ignored" % name)
                return 0
            self.say("upload-artifact %s: no files at %s" % (name, path))
            return 1
        shutil.rmtree(dest, ignore_errors=True)
        os.makedirs(dest)
        rc, _ = self.run_logged(["cp", "-a", "--no-preserve=ownership", path + "/.", dest + "/"])
        self.say("upload-artifact %s <- %s (rc %d)" % (name, path, rc))
        return rc

    def download(self, with_, ctx):
        name = self.render(with_["name"], ctx)
        path = self.render(with_["path"], ctx)
        src = os.path.join(self.art_store, name)
        if not os.path.isdir(src):
            self.say("download-artifact %s: no such artifact" % name)
            return 1
        os.makedirs(path, exist_ok=True)
        rc, _ = self.run_logged(["cp", "-a", "--no-preserve=ownership", src + "/.", path + "/"])
        self.run_logged(["chmod", "-R", "a+rwX", path])
        self.say("download-artifact %s -> %s (rc %d)" % (name, path, rc))
        return rc

    def substituted_download(self, ctx):
        tmp = ctx["RUNNER_TEMP"]
        os.makedirs(os.path.join(tmp, "artifacts"), exist_ok=True)
        comps = os.path.join(TOP, "repo/components.list")
        with open(comps) as f:
            repos = [l.strip() for l in f if l.strip() and not l.lstrip().startswith("#")]
        for r in repos:
            src = os.path.join(self.a.artifacts, r)
            if not os.path.isdir(src):
                self.say("%s: no local artifact directory %s" % (r, src))
                return 1
            rc, _ = self.run_logged(["cp", "-a", "--no-preserve=ownership", src, os.path.join(tmp, "artifacts", r)])
            if rc:
                return rc
            self.say("%s %s local artifact %s" % (r, self.inputs["tag"], src))
        before = os.path.join(tmp, "tree-before")
        os.makedirs(before, exist_ok=True)
        if self.a.tree_before:
            self.run_logged(["cp", "-a", "--no-preserve=ownership", self.a.tree_before + "/.", before + "/"])
            self.say("tree-before <- %s" % self.a.tree_before)
        self.run_logged(["chmod", "-R", "a+rwX", tmp])
        return 0

    # --- jobs ---------------------------------------------------------------------------------
    def job_order(self):
        jobs = self.wf["jobs"]
        done, order = set(), []
        while len(order) < len(jobs):
            progressed = False
            for name, j in jobs.items():
                if name in done:
                    continue
                needs = j.get("needs", [])
                needs = [needs] if isinstance(needs, str) else needs
                if all(n in done for n in needs):
                    order.append(name)
                    done.add(name)
                    progressed = True
            if not progressed:
                raise Unsupported("job dependency cycle")
        return order

    def run_job(self, name, job):
        jdir = os.path.join(self.a.work, "jobs", name)
        shutil.rmtree(jdir, ignore_errors=True)
        ws, tmp = os.path.join(jdir, "ws"), os.path.join(jdir, "temp")
        for d in (jdir, ws, tmp):
            os.makedirs(d)
            os.chmod(d, 0o777)
        genv = os.path.join(tmp, "github_env")
        open(genv, "w").close()
        os.chmod(genv, 0o666)
        ctx = {"RUNNER_TEMP": tmp}
        env = {}
        env.update({k: self.render(v, ctx) for k, v in (self.wf.get("env") or {}).items()})
        env.update(self.env_override)
        env.update({k: self.render(v, ctx) for k, v in (job.get("env") or {}).items()})
        env.update({"RUNNER_TEMP": tmp, "GITHUB_WORKSPACE": ws, "GITHUB_ENV": genv, "CI": "true",
                    "GITHUB_ACTIONS": "true"})
        cont = job.get("container")
        cname = None
        if cont:
            image = cont["image"] if isinstance(cont, dict) else cont
            cname = "%s-%s" % (self.a.name_prefix, name)
            self.run_logged(self.dk("rm", "-f", cname))
            rc, _ = self.run_logged(self.dk("run", "-d", "--name", cname, "-v", "%s:%s" % (self.a.work, self.a.work),
                                            *self.a.docker_arg, "-w", ws, image, "sleep", "infinity"))
            if rc:
                self.say("job %s: cannot start container %s" % (name, image))
                return False
            self.say("job %s: container %s (%s)" % (name, cname, image))
        shim = tempfile.mkdtemp(prefix="act-shim.")
        with open(os.path.join(shim, "docker"), "w") as f:
            f.write("#!/bin/sh\nexec %s \"$@\"\n" % " ".join(shlex.quote(x) for x in self.docker))
        os.chmod(os.path.join(shim, "docker"), 0o755)
        ok = True
        sessions = []
        try:
            for i, step in enumerate(job["steps"], 1):
                title = step.get("name") or step.get("uses") or "step %d" % i
                if not self.condition(step.get("if"), ctx, ok):
                    self.say("job %s step %d '%s': skipped (if: %s)" % (name, i, title, step.get("if")))
                    continue
                self.say("job %s step %d '%s'" % (name, i, title))
                if "uses" in step:
                    uses = step["uses"]
                    with_ = step.get("with") or {}
                    if uses.startswith("actions/checkout@"):
                        self.checkout(ws, with_)
                        rc = 0
                    elif uses.startswith("actions/upload-artifact@"):
                        rc = self.upload(with_, ctx)
                    elif uses.startswith("actions/download-artifact@"):
                        rc = self.download(with_, ctx)
                    else:
                        raise Unsupported("uses: " + uses)
                elif title == SUBSTITUTED:
                    self.say("SUBSTITUTED: local artifact copy instead of gh api / gh run download")
                    rc = self.substituted_download(ctx)
                else:
                    rc = self.run_step(step, env, ctx, genv, cname, shim, sessions, i)
                if rc and step.get("continue-on-error"):
                    self.say("  rc %d (continue-on-error)" % rc)
                    rc = 0
                if rc:
                    self.say("  FAILED rc %d" % rc)
                    ok = False
        finally:
            for pid in sessions:
                try:
                    os.killpg(pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
            if cname:
                self.run_logged(self.dk("rm", "-f", cname))
            shutil.rmtree(shim, ignore_errors=True)
        return ok

    def run_step(self, step, env, ctx, genv, cname, shim, sessions, i):
        senv = dict(env)
        # valores agregados a GITHUB_ENV por pasos anteriores
        with open(genv) as f:
            for line in f:
                if "=" in line:
                    k, v = line.rstrip("\n").split("=", 1)
                    senv[k] = v
        senv.update({k: self.render(v, ctx) for k, v in (step.get("env") or {}).items()})
        script = os.path.join(ctx["RUNNER_TEMP"], "step-%d.sh" % i)
        with open(script, "w") as f:
            f.write(self.render(step["run"], ctx))
        os.chmod(script, 0o644)
        shell = step.get("shell")
        if shell == "bash":
            argv = ["bash", "--noprofile", "--norc", "-eo", "pipefail", script]
        elif shell is None:
            argv = ["sh", "-e", script] if cname else ["bash", "-e", script]
        else:
            raise Unsupported("shell: " + str(shell))
        if cname:
            # los valores viajan en el entorno del cliente docker ("-e NAME" sin valor),
            # nunca en una línea de comandos ni en un archivo
            cenv = dict(os.environ)
            cenv.update(senv)
            names = sorted(senv)
            cmd = list(self.docker)
            if cmd and os.path.basename(cmd[0]) == "sudo":
                cmd.insert(1, "--preserve-env=" + ",".join(names))
            cmd += ["exec"] + [x for n in names for x in ("-e", n)] + ["-w", senv["GITHUB_WORKSPACE"], cname] + argv
            rc, _ = self.run_logged(cmd, env=cenv)
            return rc
        henv = dict(os.environ)
        henv.update(senv)
        henv["PATH"] = shim + os.pathsep + henv.get("PATH", "")
        self.log.flush()
        p = subprocess.Popen(argv, stdout=self.log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                             env=henv, cwd=senv["GITHUB_WORKSPACE"], start_new_session=True)
        sessions.append(p.pid)
        return p.wait()

    def plan(self):
        """Imprime líneas de job/paso/acción; lanza Unsupported ante cualquier cosa que el driver no pueda ejecutar."""
        ctx = {"RUNNER_TEMP": "/tmp/plan"}
        for name in self.job_order():
            job = self.wf["jobs"][name]
            if not self.condition(job.get("if"), ctx, True):
                print("%s\t-\tSKIPPED (if: %s)" % (name, job.get("if")))
                continue
            for k, v in (job.get("env") or {}).items():
                self.render(v, ctx)
            for i, step in enumerate(job["steps"], 1):
                title = step.get("name") or step.get("uses")
                for k, v in (step.get("env") or {}).items():
                    self.render(v, ctx)
                for k, v in (step.get("with") or {}).items():
                    self.render(v, ctx)
                if "uses" in step:
                    if not step["uses"].startswith(KNOWN_USES):
                        raise Unsupported("uses: " + step["uses"])
                    action = "USES " + step["uses"].split("@")[0]
                elif title == SUBSTITUTED:
                    action = "SUBSTITUTED"
                else:
                    if step.get("shell") not in (None, "bash"):
                        raise Unsupported("shell: " + str(step.get("shell")))
                    self.render(step["run"], ctx)
                    action = "RUN" + (" in " + str(job["container"]["image"] if isinstance(job["container"], dict) else job["container"]) if job.get("container") else " on host")
                print("%s\t%d\t%s\t%s" % (name, i, action, title))
        return 0

    def run(self):
        self.say("workflow %s, inputs %s" % (self.a.workflow, {k: v for k, v in self.inputs.items()}))
        if self.env_override:
            self.say("env overrides: %s" % ", ".join(sorted(self.env_override)))
        ok = True
        for name in self.job_order():
            job = self.wf["jobs"][name]
            needs = job.get("needs", [])
            needs = [needs] if isinstance(needs, str) else needs
            ctx = {"RUNNER_TEMP": ""}
            if not all(self.results.get(n) for n in needs):
                self.say("job %s: skipped (a needed job did not succeed)" % name)
                self.results[name] = False
                continue
            if not self.condition(job.get("if"), ctx, True):
                self.say("job %s: skipped (if: %s)" % (name, job.get("if")))
                self.results[name] = True
                continue
            r = self.run_job(name, job)
            self.results[name] = r
            self.say("job %s: %s" % (name, "success" if r else "failure"))
            ok = ok and r
        self.say("result: %s" % ("success" if ok else "failure"))
        return 0 if ok else 1


def main(argv):
    a = parse_args(argv)
    try:
        r = Runner(a)  # puede lanzar Unsupported
        return r.plan() if a.plan else r.run()
    except Unsupported as e:
        print("act-release.py: unsupported workflow construct: %s" % e, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
