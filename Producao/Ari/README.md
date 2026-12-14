# Ari • produção

## Gestos (Higgsfield)

Clipes de gesto e de movimento gerados no Higgsfield (kimodo, `ardy-core-h8`) pelo add-on do Blender. Montados em `game/art/models/ari/Ari_gestos.glb`, com a malha e o esqueleto de `Ari.glb` (mesmos nós e caminhos de trilha), para a biblioteca ser passada ao AnimationPlayer da Ari. O `Ari.glb` não é alterado por este fluxo.

| Clipe | Duração | Semente | Prompt (em inglês, resumo) |
|---|---|---|---|
| gesto_soltar_mascara | 2,35 s | 101 | ajoelha numa perna e tira devagar uma máscara com as duas mãos |
| gesto_limpar_cinza | 1,95 s | 102 | ajoelhado, passa a palma aberta devagar sobre o peito |
| gesto_tocar_sino | 1,95 s | 103 | puxa com as duas mãos uma corda de sino acima da cabeça |
| gesto_pegar_concha | 1,95 s | 201 | abaixa e pega algo pequeno do chão, olha para ele (refeito; a 104 tinha a perna recuando) |
| gesto_entregar_concha | 1,95 s | 105 | oferece algo pequeno com as duas mãos, com leve reverência |
| gesto_gravar_eco | 1,95 s | 106 | mão no peito, depois abre o braço devagar para a frente |
| gesto_olhar_horizonte | 1,95 s | 107 | para, faz sombra nos olhos com a mão e olha longe |
| gesto_segurar_alavanca | 1,95 s | 108 | segura e empurra uma alavanca baixa com esforço leve |
| gesto_aceno | 1,95 s | 109 | aceno calmo de despedida |
| mov_subir_rede | 3,15 s (laço) | 110 | sobe uma rede de pesca vertical, um ciclo |
| mov_pulo_curto | 1,95 s | 111 | pulo curto no lugar, pouso suave |
| mov_balanco_corda | 3,15 s (laço) | 112 | pendurado numa corda, balançando devagar. **Clipe fraco**: gira o corpo para trás e tem deslize de pé de 0,40 m |

Todos os prompts começam com "Calm, gentle, relaxed movement" e não têm agressividade. Duração vem do clipe gerado (taxa do Higgsfield: 20 quadros por segundo).

**Créditos.** Cada clipe de 2 s custa 0,1 crédito. Lote: 12 clipes (1,2 crédito) mais 1 refação do `gesto_pegar_concha` (0,1). As tentativas de refazer o `mov_balanco_corda` falharam no serviço (erros 503 e 524) e depois por falta de bibliotecas do add-on (`HF_SEM_WHEELS`). Não houve clipe novo para ele, então ficou a semente 112. A conta é compartilhada com outra sessão que gerava clipes ao mesmo tempo, então o saldo lido não separa os gastos.

**Como regenerar um clipe.** O script `Producao/scripts/ari_higgsfield_clipe.py` gera o `.npz` e o `.blend` em `Producao/Ari/higgsfield/`:

    "/c/Program Files/Blender Foundation/Blender 5.1/blender.exe" -b --python Producao/scripts/ari_higgsfield_clipe.py -- <clipe> <duração_s> <semente> "<prompt>"

Para converter um `.npz` que já existe, sem gastar crédito, use `-- <clipe> --npz Producao/Ari/higgsfield/<clipe>.npz`. Depois rode a montagem:

    "/c/Program Files/Blender Foundation/Blender 5.1/blender.exe" -b AriMare/Ari.blend --python Producao/scripts/ari_gestos.py -- --folha

Ela grava `game/art/models/ari/Ari_gestos.glb` e a folha de conferência `Producao/Ari/folha_gestos.png` (3 quadros por clipe). O `AriMare/Ari.blend` só é lido, não é salvo.

**Testes.** `game/tests/gestos/test_gestos_ari.gd` confere os 12 clipes, a duração, e que cada trilha aponta para um osso existente na Ari. Vitrine na cena de teste: `--cenario=gestos_ari`, com um log `[gestos]` por clipe.

**Erro conhecido.** Ao rodar o add-on, aparece `No module named httpx` ou `six`. Costuma ser de outro Blender que reiniciou as preferências. Rodar o Blender de novo reinstala as bibliotecas. Erros 400 depois do `HF_BLEND` não impedem a gravação do arquivo.
