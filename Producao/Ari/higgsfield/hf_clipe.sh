#!/usr/bin/env bash
# Uso: Producao/Ari/higgsfield/hf_clipe.sh <clipe> <duração> <semente> "<prompt>"  (ou <clipe> --npz <arq>)
# Repete se as wheels do add-on tiverem sumido (outro Blender resetou as preferências).
cd "$(dirname "$0")/../../.."
BL="/c/Program Files/Blender Foundation/Blender 5.1/blender.exe"
for t in 1 2 3 4; do
  if [[ -n "$HF_SITE" ]]; then
    # cópia própria das wheels na frente do sys.path (a pasta compartilhada some no meio do job)
    saida=$(PYTHONPATH="$HF_SITE" "$BL" -b --python-use-system-env --python Producao/scripts/ari_higgsfield_clipe.py -- "$@" 2>&1)
  else
    saida=$("$BL" -b --python Producao/scripts/ari_higgsfield_clipe.py -- "$@" 2>&1)
  fi
  echo "$saida" | grep -E "^(HF_JOB|HF_BLEND|HF_SEM_WHEELS|[A-Za-z_.]*Error)" | grep -vE "^(PermissionError|httpx?|httpcore|higgsfield._exceptions.HiggsfieldError: (request failed: Server disconnected|Request failed with status 400$))"
  echo "$saida" | grep -q HF_SEM_WHEELS || exit 0
  "$BL" -b --python-expr "import httpx" >/dev/null 2>&1
done
