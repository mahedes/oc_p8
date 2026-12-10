#!/usr/bin/env python3
"""Convertit le classeur Weather Underground (.xlsx) en JSON.

Usage : xlsx_to_json.py [entrée.xlsx] [sortie.json]
Sortie : { "011024": [ {Time, Temperature, ...}, ... ], ... }
"""
import json
import os
import sys
import tempfile
from datetime import date, datetime, time

import openpyxl

DEFAULT_IN = "../source/WeatherUnderground-IchtegemBE.xlsx"


def clean(v):
    if isinstance(v, str):
        return v.replace("\xa0", " ").strip()   # espace insécable -> espace
    if isinstance(v, (time, datetime, date)):
        return v.isoformat() if not isinstance(v, time) else v.strftime("%H:%M:%S")
    return v


def convert(src, dst):
    wb = openpyxl.load_workbook(src, data_only=True, read_only=True)
    result = {}
    for ws in wb.worksheets:
        rows = ws.iter_rows(values_only=True)
        header = [clean(h) for h in next(rows, [])]
        records = []
        for row in rows:
            if all(c is None for c in row):      # ignore les lignes vides
                continue
            records.append({h: clean(c) for h, c in zip(header, row) if h})
        result[ws.title] = records
    # écriture atomique : pas de fichier JSON tronqué si le script plante
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(os.path.abspath(dst)), suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)
    os.replace(tmp, dst)
    # version à plat (1 relevé par ligne) pour Airbyte : format "jsonl"
    flat = os.path.splitext(dst)[0] + ".jsonl"
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(os.path.abspath(dst)), suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        for sheet, records in result.items():
            try:  # nom d'onglet jjmmaa -> date ISO
                d = datetime.strptime(sheet, "%d%m%y").date().isoformat()
            except ValueError:
                d = None
            for r in records:
                f.write(json.dumps({"sheet": sheet, "date": d, **r}, ensure_ascii=False) + "\n")
    os.chmod(tmp, 0o644)
    os.replace(tmp, flat)
    return {k: len(v) for k, v in result.items()}


if __name__ == "__main__":
    src = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_IN
    dst = sys.argv[2] if len(sys.argv) > 2 else os.path.splitext(src)[0] + ".json"
    stats = convert(src, dst)
    print(f"{datetime.now():%F %T} OK -> {dst} : {stats}")