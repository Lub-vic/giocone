#!/usr/bin/env bash
# Registra le scene del trailer da una COPIA del progetto.
#   registra.sh <cartella_copia> <cartella_fotogrammi> <every> <scena>...
set -u
PROJ="$1"; OUT="$2"; EVERY="$3"; shift 3
HERE="$(cd "$(dirname "$0")" && pwd)"
G=$(ls /c/Users/*/AppData/Local/Microsoft/WinGet/Packages/GodotEngine*/Godot_v4.7.2-stable_win64_console.exe | head -1)
case "$(cd "$PROJ" && pwd -W 2>/dev/null || pwd)" in *Documents/game/godot) echo "serve una COPIA del progetto"; exit 1;; esac
python -I "$HERE/prepara_copia.py" "$PROJ"
cp "$HERE/trailer_director.gd" "$PROJ/scripts/trailer_director.gd"
"$G" --headless --path "$PROJ" --import > "$OUT.import.log" 2>&1
grep -A3 "SCRIPT ERROR\|Parse Error" "$OUT.import.log" | head -20
if grep -q "SCRIPT ERROR\|Parse Error" "$OUT.import.log"; then exit 1; fi      # senza questo il gioco resterebbe aperto a vuoto
for s in "$@"; do
	d="$OUT/$s"; rm -rf "$d"; mkdir -p "$d"
	timeout 900 "$G" --path "$PROJ" --fixed-fps 30 -- --trailer="$s" --out="$(cygpath -m "$d")" --every="$EVERY" --ufoshow > "$OUT/$s.log" 2>&1
	echo "$s: exit=$? errori=$(grep -c 'SCRIPT ERROR\|Parse Error' "$OUT/$s.log") fotogrammi=$(ls "$d" | wc -l)"
	grep -A3 'SCRIPT ERROR\|Parse Error' "$OUT/$s.log" | head -8
done
