#!/usr/bin/env python3
"""Surveille un dossier : à chaque ajout/modification d'un .xlsx, le convertit
en JSON et dépose le résultat dans le dossier de sortie.

Usage : watch_xlsx.py 
DOSSIER_SURVEILLE_ACTUEL : /sources
DOSSIER_SORTIE : /tmp/airbyte_local
"""
import os
import sys
import threading
import time
from datetime import datetime

from watchdog.events import FileSystemEventHandler
from watchdog.observers import Observer
from watchdog.observers.polling import PollingObserver

from xlsx_to_json import convert

DEBOUNCE = 3  # secondes d'inactivité avant conversion (évite de lire un fichier en cours d'écriture)


def log(msg):
    print(f"{datetime.now():%F %T} {msg}", flush=True)


class Handler(FileSystemEventHandler):
    def __init__(self, dest):
        self.dest = dest
        self.timers = {}
        self.lock = threading.Lock()

    def _schedule(self, path):
        name = os.path.basename(path)
        if not name.lower().endswith(".xlsx") or name.startswith(("~$", ".")):
            return
        with self.lock:
            if path in self.timers:
                self.timers[path].cancel()
            t = threading.Timer(DEBOUNCE, self._run, [path])
            self.timers[path] = t
            t.start()

    def _run(self, path):
        with self.lock:
            self.timers.pop(path, None)
        if not os.path.exists(path):
            return
        out = os.path.join(self.dest, os.path.splitext(os.path.basename(path))[0] + ".json")
        try:
            stats = convert(path, out)
            os.chmod(out, 0o644)
            log(f"OK {path} -> {out} {stats}")
        except Exception as e:
            log(f"ERREUR {path}: {e!r}")

    def on_created(self, e):
        if not e.is_directory: self._schedule(e.src_path)

    def on_modified(self, e):
        if not e.is_directory: self._schedule(e.src_path)

    def on_moved(self, e):
        if not e.is_directory: self._schedule(e.dest_path)


if __name__ == "__main__":
    watch = os.path.abspath(sys.argv[1])
    dest = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else "/tmp/airbyte_local")
    os.makedirs(dest, exist_ok=True)
    h = Handler(dest)
    # POLL=1 : scrutation périodique, plus fiable sur les volumes Docker Desktop
    obs = PollingObserver(timeout=2) if os.environ.get("POLL") == "1" else Observer()
    obs.schedule(h, watch, recursive=False)
    obs.start()
    log(f"Surveillance de {watch} -> {dest}")
    for f in os.listdir(watch):  # conversion initiale des fichiers déjà présents
        h._schedule(os.path.join(watch, f))
    try:
        while True:
            time.sleep(3600)
    except KeyboardInterrupt:
        obs.stop()
    obs.join()