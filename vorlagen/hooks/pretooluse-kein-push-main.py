#!/usr/bin/env python3
"""PreToolUse-Hook (Matcher: Bash): blockiert `git push` nach main/master.

Liest Hook-JSON von stdin (tool_input.command, cwd). Blockiert (Exit 2, Begründung auf stderr) bei:
  - git push ... main|master|+main|HEAD:main|refs/heads/main (auch hinter &&, ;, |, Zeilenumbruch, git -C x push)
  - git push --all / --mirror
  - git push ohne Refspec, während der aktuelle Branch main/master ist
Alles andere: Exit 0 ohne Ausgabe (normale Rechteprüfung läuft weiter). Lokaler Gürtel, die Sperre bleibt der Branch-Schutz.
"""
import json, re, shlex, subprocess, sys

GESCHUETZT = {"main", "master"}


def ziel_name(ref):
    ref = ref.lstrip("+")
    ref = ref.split(":")[-1] if ":" in ref else ref
    return re.sub(r"^refs/heads/", "", ref)


def aktueller_branch(cwd, c_dir=None):
    for d in filter(None, [c_dir, cwd]):
        try:
            out = subprocess.run(["git", "-C", d, "branch", "--show-current"], capture_output=True, text=True, timeout=5).stdout.strip()
            if out:
                return out
        except Exception:
            pass
    return ""


def pruefe_segment(tokens, cwd):
    """Gibt Begründung zurück, wenn das Segment ein verbotener git push ist."""
    try:
        i = tokens.index("git")
    except ValueError:
        return None
    t = tokens[i + 1:]
    c_dir, j = None, 0
    while j < len(t) and t[j].startswith("-"):          # globale git-Optionen: -C dir, -c k=v, --git-dir=..
        if t[j] in ("-C", "-c", "--git-dir", "--work-tree") and j + 1 < len(t):
            if t[j] == "-C":
                c_dir = t[j + 1]
            j += 2
        else:
            j += 1
    if j >= len(t) or t[j] != "push":
        return None
    args = t[j + 1:]
    if any(a in ("--all", "--mirror") for a in args):
        return "git push --all/--mirror kann main überschreiben"
    # Optionen mit separatem Wert überspringen (--repo x, -o x, --push-option x, --receive-pack x)
    skip, pos = False, []
    for a in args:
        if skip:
            skip = False; continue
        if a in ("--repo", "-o", "--push-option", "--receive-pack", "--exec", "--signed") and "=" not in a:
            skip = True; continue
        if not a.startswith("-"):
            pos.append(a)
    refspecs = pos[1:]  # erstes Positionsargument ist das Remote
    for r in refspecs:
        if ziel_name(r) in GESCHUETZT:
            return "Ziel %s ist geschützt" % r
    if not refspecs and aktueller_branch(cwd, c_dir) in GESCHUETZT:
        return "aktueller Branch ist %s und git push hat kein Ziel" % aktueller_branch(cwd, c_dir)
    if refspecs and any(ziel_name(r) == "HEAD" for r in refspecs) and aktueller_branch(cwd, c_dir) in GESCHUETZT:
        return "HEAD zeigt auf geschützten Branch"
    return None


def qm_projekt(d):
    """Nur Projekte im QM-Kreislauf schuetzen (FEHLERREGISTER.md oder qm/ im Repo-Wurzelordner).
    Wissens- und Skill-Repos (z. B. ~/Wissen mit git push gitea main) bleiben frei."""
    import os
    try:
        root = subprocess.run(["git", "-C", d, "rev-parse", "--show-toplevel"], capture_output=True, text=True, timeout=5).stdout.strip()
    except Exception:
        return False
    return bool(root) and (os.path.exists(os.path.join(root, "FEHLERREGISTER.md")) or os.path.isdir(os.path.join(root, "qm")))


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    if data.get("tool_name", "Bash") != "Bash":
        return 0
    cmd = (data.get("tool_input") or {}).get("command", "")
    cwd = data.get("cwd") or "."
    if "push" not in cmd:
        return 0
    for seg in re.split(r"&&|\|\||[;|\n]", cmd):
        try:
            tokens = shlex.split(seg, comments=False)
        except ValueError:
            tokens = seg.split()
        if tokens[:1] == ["cd"] and len(tokens) > 1:
            import os
            cwd = os.path.normpath(os.path.join(cwd, os.path.expanduser(tokens[1])))
            continue
        grund = pruefe_segment(tokens, cwd)
        cdir = tokens[tokens.index("-C") + 1] if "-C" in tokens and tokens.index("-C") + 1 < len(tokens) else cwd
        if grund and not qm_projekt(cdir):
            grund = None
        if grund:
            sys.stderr.write("BLOCKIERT (Bau-QM-Kreislauf): Push nach main/master ist verboten (%s). "
                             "Auf einem Feature-Branch pushen und per Pull-Request mergen; Gate und Freigabe müssen grün sein.\n" % grund)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
