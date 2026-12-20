#!/usr/bin/env python3
"""Semgrep-Läufer für qm/semgrep/regeln.yml.

Nutzt `semgrep`, wenn installiert (und QM_SEMGREP != lite), sonst einen eingebauten Ersatzläufer für die schlichten
Regeln dieser Vorlage (pattern-regex + paths.include). Ausgabe je Befund: `datei:zeile: regel-id: meldung`.
Exit 0 = keine Befunde, 1 = Befunde, 2 = Aufruf-/Regelfehler.

Aufruf: qm_semgrep.py REGELN ZIEL [--exclude MUSTER]...
"""
import fnmatch, json, os, re, shutil, subprocess, sys

ALWAYS_EXCLUDE = [".git", "node_modules", ".venv", "venv", "__pycache__", "vendor"]


def parse_rules(path):
    rules, cur, section = [], None, None
    for raw in open(path, encoding="utf-8"):
        line = raw.rstrip("\n")
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = re.match(r"^\s*- id:\s*(\S+)\s*$", line)
        if m:
            cur = {"id": m.group(1), "include": [], "regex": None, "message": ""}
            rules.append(cur); section = None
            continue
        if cur is None:
            continue
        m = re.match(r"^\s+(pattern-regex|message|severity):\s*(.*)$", line)
        if m:
            val = m.group(2).strip()
            if val[:1] == "'" and val[-1:] == "'":
                val = val[1:-1].replace("''", "'")
            elif val[:1] == '"' and val[-1:] == '"':
                val = val[1:-1]
            cur["regex" if m.group(1) == "pattern-regex" else m.group(1)] = val
            continue
        if re.match(r"^\s+include:\s*$", line):
            section = "include"; continue
        m = re.match(r"^\s+-\s+(.+)$", line)
        if m and section == "include":
            cur["include"].append(m.group(1).strip().strip("\"'"))
    for r in rules:
        if not r["regex"]:
            sys.exit("Regel %s ohne pattern-regex (Ersatzläufer kann nur pattern-regex)" % r["id"])
    return rules


def walk(root, excludes):
    for d, dirs, files in os.walk(root):
        rel_d = os.path.relpath(d, root)
        dirs[:] = [x for x in dirs if x not in ALWAYS_EXCLUDE
                   and not any(fnmatch.fnmatch(os.path.normpath(os.path.join(rel_d, x)), e.rstrip("/")) for e in excludes)]
        for f in files:
            rel = os.path.normpath(os.path.join(rel_d, f))
            if any(fnmatch.fnmatch(rel, e.rstrip("/") + "*") or fnmatch.fnmatch(rel, e) for e in excludes):
                continue
            yield rel


def lite(rules_path, root, excludes):
    rules = parse_rules(rules_path)
    out = []
    for rel in walk(root, excludes):
        for r in rules:
            if r["include"] and not any(fnmatch.fnmatch(os.path.basename(rel), g) or fnmatch.fnmatch(rel, g) for g in r["include"]):
                continue
            try:
                text = open(os.path.join(root, rel), encoding="utf-8").read()
            except (OSError, UnicodeDecodeError):
                continue
            for m in re.finditer(r["regex"], text, re.M):
                out.append((rel, text.count("\n", 0, m.start()) + 1, r["id"], r["message"]))
    return out


def real_semgrep(rules_path, root, excludes):
    cmd = ["semgrep", "scan", "--config", rules_path, "--json", "--quiet", "--metrics=off", "--disable-version-check"]
    for e in excludes:
        cmd += ["--exclude", e]
    p = subprocess.run(cmd + ["."], cwd=root, capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr); sys.exit(2)
    data = json.loads(p.stdout or "{}")
    return [(x["path"], x["start"]["line"], x["check_id"].split(".")[-1], x["extra"].get("message", "")) for x in data.get("results", [])]


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    rules_path, root, excludes = argv[1], argv[2], []
    rest = argv[3:]
    while rest:
        if rest[0] == "--exclude" and len(rest) > 1:
            excludes.append(rest[1]); rest = rest[2:]
        else:
            sys.exit("Unbekanntes Argument: " + rest[0])
    use_real = shutil.which("semgrep") and os.environ.get("QM_SEMGREP") != "lite"
    findings = (real_semgrep if use_real else lite)(os.path.abspath(rules_path), root, excludes)
    for f, line, rid, msg in sorted(findings):
        print("%s:%s: %s: %s" % (f, line, rid, msg))
    sys.stderr.write("[qm] Engine: %s, Befunde: %d\n" % ("semgrep" if use_real else "lite", len(findings)))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
