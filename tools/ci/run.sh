#!/usr/bin/env bash
# Vérification unique du projet : import, contrôle du monde, marche simulée, captures.
# Usage : tools/ci/run.sh [--sans-captures]
# Variables : GODOT (chemin d'un Godot 4.4.1 déjà installé), CI_OUT (dossier des résultats, défaut ./ci_out).
# Code de sortie : 0 si tout passe, 1 sinon. Résumé dans $CI_OUT/resume.md.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="${CI_OUT:-$ROOT/ci_out}"
GODOT_VERSION="4.4.1"
CAPTURES=1
[ "${1:-}" = "--sans-captures" ] && CAPTURES=0
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
RESUME="$OUT/resume.md"
: > "$RESUME"
ECHECS=0

note() { echo "$*"; echo "$*" >> "$RESUME"; }
echec() { note "- ÉCHEC : $*"; ECHECS=$((ECHECS + 1)); }

# 1. Godot sans écran (téléchargé une fois dans ~/.cache/godot)
if [ -z "${GODOT:-}" ]; then
	CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/godot"
	GODOT="$CACHE/Godot_v${GODOT_VERSION}-stable_linux.x86_64"
	if [ ! -x "$GODOT" ]; then
		mkdir -p "$CACHE"
		echo "Téléchargement de Godot $GODOT_VERSION…"
		curl -sSL -o "$CACHE/godot.zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
			&& unzip -q -o "$CACHE/godot.zip" -d "$CACHE" && rm -f "$CACHE/godot.zip" && chmod +x "$GODOT"
	fi
fi
[ -x "$GODOT" ] || { echo "Godot introuvable : $GODOT"; exit 1; }

# 2. Copie de travail : sans carte graphique, la compression des textures pour le GPU est très lente ;
#    la copie importe les textures sans compression. Le projet lui-même n'est pas modifié.
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
tar -C "$ROOT" --exclude=.git --exclude=.godot --exclude=ci_out -cf - . | tar -C "$WORK" -xf -
find "$WORK" -name '*.import' -exec sed -i 's#^compress/mode=[0-9]*#compress/mode=0#' {} +

note "# Vérification du $(date -u '+%Y-%m-%d %H:%M') UTC"
note ""

echo "Import du projet…"
timeout 1500 "$GODOT" --headless --path "$WORK" --import > "$OUT/import.log" 2>&1
grep -E "SCRIPT ERROR|Parse Error|Failed loading resource" "$OUT/import.log" > /dev/null && echec "erreurs à l'import (voir import.log)"

# 3. Contrôle du monde
echo "Contrôle du monde…"
timeout 900 "$GODOT" --headless --path "$WORK" res://tools/check.tscn > "$OUT/controle.log" 2>&1
if grep -qE "SCRIPT ERROR|Parse Error" "$OUT/controle.log"; then
	echec "erreurs de script au lancement du jeu :"
	grep -E -A2 "SCRIPT ERROR|Parse Error" "$OUT/controle.log" | head -20 | sed 's/^/    /' | tee -a "$RESUME"
fi
source "$ROOT/tools/ci/reference.env"
FLOT=$(grep -oP "boîtes de collision qui flottent : \K[0-9]+" "$OUT/controle.log" || echo "?")
OBST=$(grep -oP "noeuds sol obstrués : \K[0-9]+" "$OUT/controle.log" || echo "?")
note "- Boîtes flottantes : $FLOT (référence $FLOTTANTES_MAX)"
note "- Nœuds de rue obstrués : $OBST (référence $OBSTRUES_MAX)"
[ "$FLOT" = "?" ] && echec "le contrôle du monde n'a pas abouti (voir controle.log)"
[ "$FLOT" != "?" ] && [ "$FLOT" -gt "$FLOTTANTES_MAX" ] && echec "plus de boîtes flottantes que la référence"
[ "$OBST" != "?" ] && [ "$OBST" -gt "$OBSTRUES_MAX" ] && echec "plus de nœuds obstrués que la référence"
grep -E "^\[[A-ZÉ0-9 -]+\] .*(triangles|figurants)" "$OUT/controle.log" | sed 's/^/- /' >> "$RESUME"

# 4. Marche simulée
echo "Marche simulée…"
timeout 1200 "$GODOT" --headless --path "$WORK" res://tools/ci/marche.tscn > "$OUT/marche.log" 2>&1
grep "^\[MARCHE\]" "$OUT/marche.log" | sed 's/^/- /' >> "$RESUME"
grep -q "\[MARCHE\] [0-9]* échec" "$OUT/marche.log" || echec "la marche simulée n'a pas abouti (voir marche.log)"
grep -q ": ÉCHEC" "$OUT/marche.log" && echec "un passage est bloqué (voir ci-dessus)"
grep -qE "SCRIPT ERROR" "$OUT/marche.log" && echec "erreurs de script pendant la marche (voir marche.log)"

# 5. Captures (rendu OpenGL logiciel sous Xvfb ; couleurs et lumière non représentatives)
if [ "$CAPTURES" = "1" ]; then
	if command -v xvfb-run > /dev/null; then
		echo "Captures…"
		CI_OUT="$OUT" timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --path "$WORK" res://tools/ci/captures.tscn > "$OUT/captures.log" 2>&1
		grep "^\[CAPTURE\]" "$OUT/captures.log" | tail -1 | sed 's/^/- /' >> "$RESUME"
		grep -q ": ÉCHEC" "$OUT/captures.log" && echec "captures manquantes (voir captures.log)"
	else
		note "- Captures : ignorées (xvfb-run absent)"
	fi
fi

note ""
if [ "$ECHECS" -eq 0 ]; then
	note "**Résultat : tout passe.**"
	exit 0
fi
note "**Résultat : $ECHECS échec(s).**"
exit 1
