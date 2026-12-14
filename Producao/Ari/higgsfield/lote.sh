#!/usr/bin/env bash
# Gera no Higgsfield os clipes de lote.tsv que ainda não têm .blend. Conta os jobs (0,1 crédito cada).
cd "$(dirname "$0")"
TETO=${TETO:-200}   # máximo de jobs nesta rodada
n=0
while IFS=$'\t' read -r nome dur semente prompt; do
  [[ "$prompt" == "JA_FEITO" ]] && continue
  [[ -f "$nome.blend" ]] && continue
  (( n >= TETO )) && { echo "PARADO_NO_TETO"; break; }
  echo "== $nome"
  bash hf_clipe.sh "$nome" "$dur" "$semente" "$prompt"
  n=$((n+1))
done < "${1:-lote.tsv}"
echo "JOBS_ENVIADOS $n"
