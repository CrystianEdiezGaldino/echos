#!/usr/bin/env bash
# Grava uma cena da Godot em vídeo para o histórico do jogo.
# Uso: game/tools/gravar_cena.sh <frente> <res://cena.tscn> <segundos> "<descrição>" [--resolution 1280x720] [-- args do jogo]
# Saída: ECHOES OF FATE/Historico/AAAA-MM-DD_HHMM_<frente>_<cena>.mp4 e uma linha em Historico/README.md
set -euo pipefail
FRENTE="$1"; CENA="$2"; SEGUNDOS="$3"; DESC="$4"; shift 4
RES="1280x720"
if [[ "${1:-}" == "--resolution" ]]; then RES="$2"; shift 2; fi
EXTRA=("$@")
GODOT="/c/Users/Administrador/Documents/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe"
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
HIST="$RAIZ/Historico"
mkdir -p "$HIST"
NOME="$(date +%Y-%m-%d_%H%M)_${FRENTE}_$(basename "$CENA" .tscn)"
TMP="$HIST/.tmp_${NOME}"
mkdir -p "$TMP"
FPS=30
QUADROS=$(( SEGUNDOS * FPS ))
"$GODOT" --path "$RAIZ/game" --resolution "$RES" --fixed-fps "$FPS" --write-movie "$TMP/cena.avi" --quit-after "$QUADROS" "$CENA" "${EXTRA[@]}" >"$TMP/godot.log" 2>&1 || true
if [[ ! -s "$TMP/cena.avi" ]]; then
  echo "Falhou: nenhum vídeo gerado. Log em $TMP/godot.log" >&2
  exit 1
fi
ffmpeg -y -loglevel error -i "$TMP/cena.avi" -c:v libx264 -pix_fmt yuv420p -crf 23 -c:a aac "$HIST/$NOME.mp4"
ffmpeg -y -loglevel error -ss 1 -i "$HIST/$NOME.mp4" -frames:v 1 "$HIST/$NOME.jpg" || true
mv "$TMP/godot.log" "$HIST/.logs_${NOME}.txt" 2>/dev/null || true
rm -f "$TMP/cena.avi"; rmdir "$TMP" 2>/dev/null || true
if [[ ! -f "$HIST/README.md" ]]; then
  printf '# Histórico de produção · Echoes of Fate\n\nCada linha é uma gravação de cena de teste, na ordem em que foi feita.\n\n| Data | Frente | Cena | O que mostra | Vídeo |\n|---|---|---|---|---|\n' > "$HIST/README.md"
fi
printf '| %s | %s | `%s` | %s | [%s](%s.mp4) |\n' "$(date '+%Y-%m-%d %H:%M')" "$FRENTE" "$CENA" "$DESC" "$NOME" "$NOME" >> "$HIST/README.md"
echo "$HIST/$NOME.mp4"
