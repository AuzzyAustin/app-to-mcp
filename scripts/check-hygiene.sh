#!/usr/bin/env bash
# Check the repository for personal or machine-local data. See CONTRIBUTING.md.
#
#   scripts/check-hygiene.sh                  scan the tracked text files (binaries and symlinks are skipped)
#   scripts/check-hygiene.sh --message FILE   scan a commit message (used by a commit-msg hook)
#
# Generic checks always run. When local/hygiene-patterns.txt exists (it is git-ignored and never committed),
# each of its lines is one more case-insensitive Python regular expression to refuse.
# Any tracked file under local/ is a hit too, whatever it contains.
# A hit is reported as file:line and the name of the check, never the matched text.
# Exit status: 0 clean, 1 hits, 2 usage or pattern error.
set -euo pipefail
root=$(git rev-parse --show-toplevel)
exec python3 -I - "$root" "$@" <<'PY'
import os
import re
import subprocess
import sys

root, args = sys.argv[1], sys.argv[2:]

GENERIC = [
    # Paths under a Users or home folder, Unix or Windows style, in any letter case, including the doubled
    # backslashes of a Windows path escaped in JSON. Examples are not spelled out here: this file is scanned too.
    ("home-folder path", re.compile(
        r"(?<![\w.~-])/(?:Users|home)/[A-Za-z0-9._-]+|\b[A-Za-z]:\\\\?Users\\\\?[^\\\s]+", re.I)),
    ("private key block", re.compile(r"-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY(?: BLOCK)?-----")),
    ("GitHub token", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{36,}|\bgithub_pat_[A-Za-z0-9_]{22,}")),
    ("Hugging Face token", re.compile(r"\bhf_[A-Za-z0-9]{30,}")),
    ("sk- secret key", re.compile(r"\bsk-[A-Za-z0-9_-]{20,}")),
    ("AWS access key id", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
    ("Slack token", re.compile(r"\bxox[abposr]-[A-Za-z0-9-]{10,}")),
    ("personal email address", re.compile(
        r"[A-Za-z0-9._%+-]+@(?:gmail|googlemail|outlook|hotmail|live|msn|yahoo|ymail|icloud|me|mac|aol|gmx"
        r"|yandex|proton|protonmail|pm|fastmail|hey|zoho)\.[a-z]{2,}(?:\.[a-z]{2,})?\b", re.I)),
    ("Tailscale IPv4 address", re.compile(
        r"(?<![\d.])100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}(?!\.?\d)")),
    # Tailscale gives each device an IPv6 address in one fixed /48 prefix. The colons are written as [:] so
    # that this line does not match itself.
    ("Tailscale IPv6 address", re.compile(r"(?<![0-9A-Fa-f:])fd7a[:]115c[:]a1e0(?![0-9A-Fa-f])", re.I)),
    ("Tailscale DNS name", re.compile(r"[A-Za-z0-9-]\.ts\.net\b", re.I)),
]

checks = list(GENERIC)
local = os.path.join(root, "local", "hygiene-patterns.txt")
if os.path.exists(local):
    with open(local, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            pattern = line.rstrip("\n")
            if not pattern.strip() or pattern.startswith("#"):
                continue
            try:
                checks.append(("local pattern, line %d" % n, re.compile(pattern, re.I)))
            except re.error as e:
                print("check-hygiene: local/hygiene-patterns.txt line %d does not compile: %s" % (n, e), file=sys.stderr)
                sys.exit(2)

hits = 0


def scan(name, text):
    global hits
    for n, line in enumerate(text.split("\n"), 1):
        for label, rx in checks:
            if rx.search(line):
                print("%s:%d: %s" % (name, n, label))
                hits += 1


if args[:1] == ["--message"] and len(args) == 2:
    with open(args[1], encoding="utf-8", errors="replace") as f:
        text = f.read()
    # git cuts a verbose commit message at the scissors line; the diff below it is not part of the message.
    text = re.split(r"(?m)^\S -{24} >8 -{24}$", text, maxsplit=1)[0]
    scan("commit message", text)
    if hits:
        sys.stdout.flush()
        print("commit refused: the message has %d hygiene hit(s) above; see CONTRIBUTING.md" % hits, file=sys.stderr)
        sys.exit(1)
    sys.exit(0)
if args:
    print("usage: scripts/check-hygiene.sh [--message FILE]", file=sys.stderr)
    sys.exit(2)

listed = subprocess.run(["git", "-C", root, "ls-files", "-z"], capture_output=True, check=True).stdout
files = [p for p in listed.decode("utf-8", "replace").split("\0") if p]
scanned = 0
for path in files:
    # local/ holds each contributor's own patterns and hooks. It is git-ignored, but git add -f can still track
    # a file there, so any tracked file under it is a hit, binary or symlink included.
    if path.startswith("local/"):
        print("%s:1: tracked file under local/" % path)
        hits += 1
    full = os.path.join(root, path)
    if not os.path.isfile(full) or os.path.islink(full):
        continue
    with open(full, "rb") as f:
        data = f.read()
    if b"\0" in data[:8000]:
        continue
    scanned += 1
    scan(path, data.decode("utf-8", "replace"))

where = "generic checks and local/hygiene-patterns.txt" if len(checks) > len(GENERIC) else "generic checks only"
if hits:
    print("check-hygiene: %d hit(s) in %d tracked text files (%s); see CONTRIBUTING.md" % (hits, scanned, where))
    sys.exit(1)
print("check-hygiene: no hits in %d tracked text files (%s)" % (scanned, where))
PY
