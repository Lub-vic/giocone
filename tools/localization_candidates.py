#!/usr/bin/env python3
"""Collect player-facing Italian strings used by the Godot game.

The list is intentionally conservative: technical identifiers, diagnostics,
paths and editor-only code are excluded. The generated list is used to build
and audit godot/locale/en.json.
"""
from __future__ import annotations

import json
import pathlib
import re
from typing import Iterable

ROOT = pathlib.Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot"
SCRIPTS = GODOT / "scripts"

# Test harnesses and editor/debug tooling are not part of the player-facing
# language. Their visible strings are intentionally left in Italian.
EXCLUDED_FILES = {
    "w3d_cine_edit.gd", "w3d_edit.gd", "world_audit.gd", "block_log.gd",
    "playlog.gd", "modelli.gd", "ufo_aim_fx.gd", "ufo_strike.gd",
    "climb_boss_preview.gd", "weather_test.gd",
}

PROSE_FIELDS = {
    "txt", "testo", "chi", "name", "msg", "x", "say", "atto", "nome",
    "title", "titolo", "desc", "description", "sottotitolo", "subtitle", "line",
}

FORMAT_RE = re.compile(r"%(?:\+)?(?:\d+)?(?:\.\d+)?[sdfix]")


def gd_strings(text: str) -> Iterable[str]:
    """Yield normal quoted strings, skipping comments and triple-quoted code."""
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "#":
            end = text.find("\n", i)
            i = n if end < 0 else end
            continue
        if ch not in "\"'":
            i += 1
            continue
        quote = ch
        if text.startswith(quote * 3, i):
            end = text.find(quote * 3, i + 3)
            i = n if end < 0 else end + 3
            continue
        end = i + 1
        buf: list[str] = []
        while end < n:
            if text[end] == "\\" and end + 1 < n:
                buf.extend((text[end], text[end + 1]))
                end += 2
                continue
            if text[end] == quote or text[end] == "\n":
                break
            buf.append(text[end])
            end += 1
        raw = "".join(buf)
        try:
            value = bytes(raw, "utf-8").decode("unicode_escape")
        except UnicodeDecodeError:
            value = raw
        value = value.replace('\\"', '"').replace("\\'", "'")
        if 2 <= len(value) <= 500 and "\n" not in value and re.search(r"[A-Za-zÀ-ÿ]", value):
            yield value
        i = end + 1


def technical(value: str) -> bool:
    if value.startswith(("res://", "user://", "--", "KEY_", "JOY_", "MOUSE_", "WINDOW_")):
        return True
    if re.fullmatch(r"[a-z0-9_./:%+@ -]+", value) and " " not in value:
        return True
    if re.fullmatch(r"[A-Za-z0-9_.:-]+", value):
        return True
    if "=" in value and not FORMAT_RE.search(value) and " " not in value:
        return True
    if any(token in value for token in ("\t", "var ", "func ", "return ", "();", "&&", "||")):
        return True
    if value.endswith("=") or value.startswith(("[", "{", "]")):
        return True
    return False


def json_strings(value: object, key: str = "") -> Iterable[str]:
    if isinstance(value, dict):
        for child_key, child in value.items():
            if isinstance(child, str) and child_key.lower() in PROSE_FIELDS:
                if 2 <= len(child) <= 500 and "\n" not in child and re.search(r"[A-Za-zÀ-ÿ]", child):
                    yield child
            else:
                yield from json_strings(child, child_key)
    elif isinstance(value, list):
        for child in value:
            yield from json_strings(child, key)


def collect() -> list[str]:
    found: set[str] = set()
    for path in SCRIPTS.glob("*.gd"):
        if "test" in path.name or path.name in EXCLUDED_FILES:
            continue
        for value in gd_strings(path.read_text(encoding="utf-8", errors="replace")):
            if not technical(value):
                found.add(value)
    for path in (GODOT / "data").glob("*.json"):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            continue
        for value in json_strings(data):
            if not technical(value):
                found.add(value)
    return sorted(found, key=str.casefold)


if __name__ == "__main__":
    values = collect()
    out = GODOT / "locale" / "candidates.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(values, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(values)} candidates -> {out}")
