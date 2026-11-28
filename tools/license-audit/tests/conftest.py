import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

TLANIA = ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com")
OTHER = ("Nicolas Gudino", "asternic@gmail.com")


def git_env(author, date):
    env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "HOME": "/nonexistent", "LC_ALL": "C.UTF-8"}
    env.update(
        GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_SYSTEM="/dev/null",
        GIT_AUTHOR_NAME=author[0], GIT_AUTHOR_EMAIL=author[1],
        GIT_COMMITTER_NAME=author[0], GIT_COMMITTER_EMAIL=author[1],
        GIT_AUTHOR_DATE=date + "T12:00:00+00:00", GIT_COMMITTER_DATE=date + "T12:00:00+00:00",
    )
    return env


class Repo:
    def __init__(self, path):
        self.path = str(path)
        os.makedirs(self.path, exist_ok=True)
        self.git("init", "-q", "-b", "main", env=git_env(OTHER, "2017-05-31"))

    def git(self, *args, env=None):
        r = subprocess.run(["git", "-C", self.path, *args], capture_output=True,
                           env=env or git_env(TLANIA, "2026-11-20"))
        if r.returncode:
            raise RuntimeError("git %s failed: %s" % (args, r.stderr.decode()))
        return r.stdout.decode()

    def write(self, rel, data, mode=None):
        p = os.path.join(self.path, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())
        if mode:
            os.chmod(p, mode)

    def commit(self, msg, author, date):
        env = git_env(author, date)
        self.git("add", "-A", env=env)
        self.git("commit", "-q", "-m", msg, env=env)


@pytest.fixture
def repo(tmp_path):
    return Repo(tmp_path / "repo")


GPL2_LATER = """\
Copyright (C) 2010 Palosanto Solutions S. A.

This program is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 2 of the License, or
(at your option) any later version.
"""
GPL2_ONLY = """\
Copyright (c) 1997-2003 Palosanto Solutions S. A.
The contents of this file are subject to the General Public License
(GPL) Version 2 (the "License"); you may not use this file except in
compliance with the License.
"""
