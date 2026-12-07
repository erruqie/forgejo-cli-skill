#!/usr/bin/env python3
"""Validate every skill under skills/ against the Agent Skills spec (https://agentskills.io/specification).

Checks: frontmatter fields and limits, name == directory name, relative markdown links,
SKILL.md length, executable scripts. No third-party dependencies.
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "skills")
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
errors = []


def err(msg):
    errors.append(msg)
    print("ERROR:", msg)


def frontmatter(text):
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        return None
    fm, key = {}, None
    for line in m.group(1).splitlines():
        top = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if top:
            key = top.group(1)
            fm[key] = top.group(2).strip()
    return fm


for skill in sorted(os.listdir(ROOT)):
    d = os.path.join(ROOT, skill)
    if not os.path.isdir(d):
        continue
    path = os.path.join(d, "SKILL.md")
    if not os.path.isfile(path):
        err(f"{skill}: SKILL.md missing")
        continue
    text = open(path, encoding="utf-8").read()
    fm = frontmatter(text)
    if fm is None:
        err(f"{skill}: no YAML frontmatter")
        continue
    name, desc = fm.get("name", ""), fm.get("description", "")
    if not (1 <= len(name) <= 64 and NAME_RE.match(name)):
        err(f"{skill}: invalid name {name!r}")
    if name != skill:
        err(f"{skill}: name {name!r} must equal directory name")
    if not (1 <= len(desc) <= 1024):
        err(f"{skill}: description length {len(desc)} not in 1..1024")
    if "compatibility" in fm and not (1 <= len(fm["compatibility"]) <= 500):
        err(f"{skill}: compatibility length out of range")
    if text.count("\n") > 500:
        err(f"{skill}: SKILL.md longer than 500 lines")
    for base, _, files in os.walk(d):
        for f in files:
            p = os.path.join(base, f)
            if f.endswith(".md"):
                for m in re.finditer(r"\]\(([^)#\s]+)(#[^)]*)?\)", open(p, encoding="utf-8").read()):
                    target = m.group(1)
                    if re.match(r"^[a-z]+:", target):
                        continue
                    if not os.path.exists(os.path.normpath(os.path.join(base, target))):
                        err(f"{os.path.relpath(p, ROOT)}: broken link {target}")
            if base.endswith("scripts") and f.endswith(".sh") and not os.access(p, os.X_OK):
                err(f"{os.path.relpath(p, ROOT)}: script not executable")
    print(f"ok: {skill} (name={name}, description={len(desc)} chars, {text.count(chr(10))} lines)")

sys.exit(1 if errors else 0)
