# Ari · avatar modular

[Elenco](../README.md) · [Frente em T](../../../../AriMare.png) · [Blender](../../../../AriMare/Ari.blend) · [GLB](../../../../AriMare/Ari.glb) · [Movimento](../../../../AriMare/Ari.mp4)

O traje corrigido usa uma blusa curta azul-marinho de gola alta, espiral dourada assimétrica, cós cruzado integrado à calça marfim ampla, faixas escuras e botas marrons. O cabelo branco preso é removível. A imagem frontal mostra a cabeça sem cabelo para modelagem. Manter cinto, bolsa, cachecol e ampulheta fora da base.

A versão de trabalho é `AriMare`. O teste antigo em `AriP2` foi descartado. O gerador Tripo P2 Smart Mesh continua disponível no fluxo.

## Conferência do modelo

| Medida | Referência atual | Limite ou implicação |
|---|---|---|
| Fonte equipada | 3.922 faces, incluindo triângulos e outras faces | Manter o conjunto dentro do teto de 4.000 faces e conferir também o GLB |
| GLB | 7.484 triângulos | Até 8.000 no personagem equipado. Sobram 516 se nada for substituído |
| Partes | Ari_Body, Ari_Head, Ari_Hair | Uma skin com 66 articulações. As três partes têm UV e pesos |
| Cabelo | Cor de vértice em COLOR_0 | Preservar a cor ao trocar material e ao gerar LOD |
| Movimento | Idle, Walk, Run | Conferir [animações](../../Animacoes/README.md) e a transição entre elas |

## Próxima revisão

- [ ] Salvar uma cópia do mestre antes de alterar malha, pesos ou UV. Conferir o encaixe entre cabeça e tronco ao girar o pescoço. Manter as bordas coincidentes e com pesos equivalentes.
- [ ] Refinar olhos e boca na textura mestre 4K com projeção frontal. Corrigir o perfil e as orelhas no UV. Comparar uma cópia 2K na câmera de jogo.
- [ ] Preparar máscaras de pele, íris, sardas e pintura facial. Testar as alterações isoladas em duas instâncias ao mesmo tempo, sem tingir o traje do outro jogador.
- [ ] Preparar duas alternativas ao cabelo atual. Vincular a base a `mixamorig:Head` e a parte móvel, quando houver, a `mixamorig:Ponytail`. Exibir apenas um penteado por vez. Medir cada conjunto completo.
- [ ] Testar mãos, costas e cintura com peças de prova em corrida, esquiva e conjuração. Conferir pés, dedos e cabelo quadro a quadro.
- [ ] Aprovar quando a troca de cabelo não abrir lacunas, o rosto continuar legível em diálogo e as versões reduzidas mantiverem a silhueta na câmera alta.
