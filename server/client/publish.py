#!/usr/bin/env python3
"""Veröffentlicht einen Windows-Build für den Kurvenfieber-Launcher.

Legt jede Spieldatei unter <out>/files/<2 Zeichen>/<sha256> ab (gleiche Datei = gleicher Name,
deshalb laden Spieler bei einem Update nur geänderte Dateien) und schreibt <out>/manifest.json.
Dateien, die weder die neue noch die vorige Version braucht, werden gelöscht.

Aufruf (macht client_build.sh):
  publish.py --zip spiel.zip --exe KurvenfieberSpiel.exe --setup Kurvenfieber_Setup.exe \
             --out /var/www/kurvenfieber/storage/downloads --version "1234 (abc1234)" \
             --launcher-version 1.0.0 [--notes neuigkeiten.txt]
"""
import argparse
import hashlib
import json
import os
import shutil
import sys
import tempfile
import time
import zipfile

CHUNK = 1 << 20


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            b = f.read(CHUNK)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def store(out, src_stream, size_hint=0):
    """Strom in den Ablageordner schreiben, Hash zurückgeben (atomar über temporäre Datei)."""
    tmpdir = os.path.join(out, "files", ".tmp")
    os.makedirs(tmpdir, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=tmpdir)
    h = hashlib.sha256()
    n = 0
    with os.fdopen(fd, "wb") as f:
        while True:
            b = src_stream.read(CHUNK)
            if not b:
                break
            h.update(b)
            f.write(b)
            n += len(b)
    digest = h.hexdigest()
    dest_dir = os.path.join(out, "files", digest[:2])
    dest = os.path.join(dest_dir, digest)
    os.makedirs(dest_dir, exist_ok=True)
    os.chmod(dest_dir, 0o755)
    if os.path.exists(dest):
        os.remove(tmp)
    else:
        os.chmod(tmp, 0o644)
        os.replace(tmp, dest)
    return digest, n


def atomic_copy(src, dest):
    tmp = dest + ".tmp"
    shutil.copyfile(src, tmp)
    os.chmod(tmp, 0o644)
    os.replace(tmp, dest)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", required=True)
    ap.add_argument("--exe", required=True)
    ap.add_argument("--exe-name", default="KurvenfieberSpiel.exe")
    ap.add_argument("--setup", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--version", required=True)
    ap.add_argument("--launcher-version", required=True)
    ap.add_argument("--notes", default="")
    a = ap.parse_args()

    out = a.out
    os.makedirs(os.path.join(out, "files"), exist_ok=True)
    files = []
    total = 0
    with zipfile.ZipFile(a.zip) as z:
        names = z.namelist()
        if "project.binary" not in names or len(names) < 50:
            sys.exit("Export sieht unvollständig aus (%d Dateien, project.binary fehlt?). Nichts veröffentlicht." % len(names))
        for info in z.infolist():
            if info.is_dir():
                continue
            name = info.filename.replace("\\", "/")
            if name.startswith("/") or ".." in name.split("/"):
                sys.exit("Ungültiger Pfad im Export: " + name)
            with z.open(info) as src:
                digest, n = store(out, src)
            files.append({"p": name, "h": digest, "s": n})
            total += n
    with open(a.exe, "rb") as src:
        digest, n = store(out, src)
    files.append({"p": a.exe_name, "h": digest, "s": n})
    total += n
    files.sort(key=lambda e: e["p"])

    # Launcher (= Setup-exe): für den Download auf der Homepage und das Selbst-Update
    setup_dest = os.path.join(out, "Kurvenfieber_Setup.exe")
    atomic_copy(a.setup, setup_dest)
    launcher = {"version": a.launcher_version, "sha256": sha256_file(setup_dest), "size": os.path.getsize(setup_dest)}

    notes = ""
    if a.notes and os.path.exists(a.notes):
        with open(a.notes, encoding="utf-8") as f:
            notes = f.read().strip()

    manifest = {
        "version": a.version,
        "built_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "exe": a.exe_name,
        "notes": notes,
        "launcher": launcher,
        "total": total,
        "files": files,
    }

    man_path = os.path.join(out, "manifest.json")
    prev_path = os.path.join(out, "manifest_prev.json")
    keep = {e["h"] for e in files}
    if os.path.exists(man_path):
        try:
            with open(man_path, encoding="utf-8") as f:
                old = json.load(f)
            if old.get("version") != a.version:
                atomic_copy(man_path, prev_path)
        except (OSError, ValueError):
            pass
    if os.path.exists(prev_path):
        try:
            with open(prev_path, encoding="utf-8") as f:
                keep |= {e["h"] for e in json.load(f).get("files", [])}
        except (OSError, ValueError):
            pass
    tmp = man_path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, separators=(",", ":"))
    os.chmod(tmp, 0o644)
    os.replace(tmp, man_path)

    # Aufräumen: Dateien, die keine der beiden Versionen braucht
    removed = 0
    files_dir = os.path.join(out, "files")
    for sub in os.listdir(files_dir):
        d = os.path.join(files_dir, sub)
        if not os.path.isdir(d):
            continue
        for fn in os.listdir(d):
            if sub == ".tmp" or fn not in keep:
                os.remove(os.path.join(d, fn))
                removed += 1
    shutil.rmtree(os.path.join(files_dir, ".tmp"), ignore_errors=True)

    print("Version %s veröffentlicht: %d Dateien, %.0f MB, Launcher %s (%.0f MB), %d alte Dateien entfernt."
          % (a.version, len(files), total / 1048576, a.launcher_version, launcher["size"] / 1048576, removed))


if __name__ == "__main__":
    main()
