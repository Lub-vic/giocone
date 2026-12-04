#!/usr/bin/env python3
"""Build the English locale with a local Ollama model and a fixed game glossary.

This is a developer tool, not a runtime dependency. The game ships the resulting
JSON catalog and never requires Ollama or Python.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request

from localization_candidates import collect

ROOT = pathlib.Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot"
OUT = GODOT / "locale" / "en.json"
OLLAMA = "http://127.0.0.1:11434/api/generate"
MODEL = "qwen2.5:3b"

# Names and invented terms that must remain stable across languages.
KEEP = {
    "Temporama", "Kilgore", "Kilgore T.", "Vespa", "Cronotone", "Gigowatt",
    "ANACRON", "ANACRONISMI", "UFO", "FALO'", "ANACRON.", "W3D",
}

# Preferred English equivalents. The model receives these as examples.
GLOSSARY = {
    "ANIME": "SOULS", "FIALA": "FLASK", "FALO'": "BONFIRE", "VITA": "HEALTH",
    "STAMINA": "STAMINA", "MANA": "MANA", "CRITICO": "CRITICAL", "DANNO": "DAMAGE",
    "VELOCITA'": "SPEED", "PORTATA": "REACH", "ARMATURA": "ARMOR", "ARMA": "WEAPON",
    "SPADA": "SWORD", "SCUDO": "SHIELD", "MAGIA": "MAGIC", "POTERE MAGICO": "MAGIC POWER",
    "L'ANZIANO": "THE ELDER", "CANTIANTE": "BELL RINGER", "IL CARRO D'ARGENTO": "THE SILVER CARRIAGE",
    "IL CARRO": "THE CARRIAGE", "LA CAMPANA": "THE BELL", "IL CUSTODE": "THE WARDEN",
    "I CUSTODI": "THE WARDENS", "CUSTODE": "WARDEN", "CUSTODI": "WARDENS",
    "IL SIGNORE DELLA CRIPTA": "THE LORD OF THE CRYPT", "CAMPIONE": "CHAMPION",
    "IL CARCERIERE": "THE JAILER", "IL FALCIATORE": "THE REAPER",
    "LA MADRE DELLE MELME": "THE MOTHER OF OOZE", "IL GIGANTE DI GHIACCIO": "THE FROST GIANT",
    "COLOSSO DI BRACE": "THE EMBER COLOSSUS", "L'IMPICCATO": "THE HANGED ONE",
}

FORMAT_RE = re.compile(r"%(?:\+)?(?:\d+)?(?:\.\d+)?[sdfix]")


def formats(text: str) -> list[str]:
    return sorted(FORMAT_RE.findall(text))


def split_batches(values: list[str], size: int = 18) -> list[list[str]]:
    return [values[i:i + size] for i in range(0, len(values), size)]


def ask_model(batch: list[str], attempt: int = 0) -> dict[str, str]:
    glossary = "\n".join(f"- {source} => {target}" for source, target in GLOSSARY.items())
    keep = ", ".join(sorted(KEEP))
    prompt = f"""Translate each Italian game string into natural, concise English.
Rules:
- Return a strict JSON object only, with every input string as a key.
- Preserve every formatting placeholder exactly (%s, %d, %02d, %.1f, %%).
- Keep these proper names/invented terms unchanged: {keep}.
- Use uppercase when the source is uppercase.
- Translate player UI, dialogue, lore, items, creatures and tutorial text naturally.
- Do not omit, merge, split or add strings.
- Use this glossary for common terms:
{glossary}

INPUT:
{json.dumps(batch, ensure_ascii=False)}"""
    payload = json.dumps({
        "model": MODEL,
        "prompt": prompt,
        "stream": False,
        "format": "json",
        "options": {"temperature": 0.05, "num_ctx": 8192},
    }).encode("utf-8")
    request = urllib.request.Request(OLLAMA, payload, {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=180) as response:
            result = json.loads(response.read().decode("utf-8"))
        parsed = json.loads(result.get("response", "{}"))
        if not isinstance(parsed, dict):
            raise ValueError("response is not an object")
        return {str(k): str(v) for k, v in parsed.items()}
    except Exception as exc:
        if attempt >= 2:
            print(f"  batch failed: {exc}", flush=True)
            return {}
        time.sleep(2 + attempt * 2)
        return ask_model(batch, attempt + 1)


def main() -> int:
    existing: dict[str, dict[str, str]] = {}
    if OUT.exists():
        try:
            old = json.loads(OUT.read_text(encoding="utf-8"))
            existing = {"exact": old.get("exact", {}), "templates": old.get("templates", {})}
        except (OSError, json.JSONDecodeError):
            pass
    exact = dict(existing.get("exact", {}))
    templates = dict(existing.get("templates", {}))
    candidates = collect()
    pending: list[str] = []
    for value in candidates:
        if FORMAT_RE.search(value):
            if value not in templates:
                pending.append(value)
        elif value not in exact:
            pending.append(value)
    print(f"{len(candidates)} candidates, {len(pending)} pending, model {MODEL}", flush=True)
    batches = split_batches(pending)
    for number, batch in enumerate(batches, 1):
        translated = ask_model(batch)
        for source in batch:
            target = translated.get(source, "")
            if not target:
                continue
            if formats(source) != formats(target):
                print(f"  placeholder mismatch: {source!r} -> {target!r}", flush=True)
                continue
            if FORMAT_RE.search(source):
                templates[source] = target
            else:
                exact[source] = target
        if number % 5 == 0 or number == len(batches):
            OUT.parent.mkdir(parents=True, exist_ok=True)
            OUT.write_text(json.dumps({"version": 1, "exact": exact, "templates": templates}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            print(f"batch {number}/{len(batches)}: exact={len(exact)} templates={len(templates)}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
