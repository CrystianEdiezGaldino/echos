# Referência • Shooter de ficção científica feito em 3,5 h (Blender + Higgsfield)

[Beaconsworn](../Beaconsworn/README.md) · [Kena](../Kena/README.md) · [07-Arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md)

Fonte: post "Fable 5.2 Built a Playable Sci-Fi Shooter in 3.5 Hours", de @higgsfield.studio no blog da Higgsfield (9/11/2026), lido em 14/12/2026. O Claude Code modelou a arma, os inimigos e a fase no Blender, rodando o Blender sozinho, e montou o jogo na Unreal. A Higgsfield gerou só o vídeo de 360° do inimigo.

**Regra de uso.** Só princípios de fluxo para criar cenários. O gênero (tiro em primeira pessoa, câmera de peito, estação espacial) não tem nada a ver com o Echoes.

## O que serve para os cenários do Echoes

1. **Ver todos os lados antes de modelar.** Uma imagem mostra só um lado, e o modelador adivinha o resto. Eles geram um vídeo de 12 s com a câmera girando 360° em volta do objeto, em fundo cinza liso e luz de estúdio, e modelam a partir dele.
   **No Echoes:** para cada marco grande (Sino da Maré, farol, torre do templo, Cervo), gerar primeiro uma ficha em aquarela com a [linha de estilo](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md) e, se a forma for complexa, um giro de 360°. Para peças simples, a ficha basta.
2. **Uma peça, um arquivo.** Cada peça fica num `.blend` próprio (arma, inimigo, chefe, fase, kit de efeitos). Dá para conferir ou trocar uma peça sem quebrar o resto, e o motor importa a pasta inteira.
   **No Echoes:** um `.blend` por marco e um por kit de cenário (cais, templo, ponte, sino, farol) em `Producao/Arte/Cenarios/`, exportados como GLB para `game/art/models/cenario/`.
3. **Inventário antes de construir.** Antes de criar qualquer coisa, eles listam o que existe, com nome, papel no jogo, medidas, polígonos, materiais, colisão, rig e o que falta. Num arquivo `ASSET_INVENTORY.json`. Trabalham sempre numa cópia e nunca alteram o original.
4. **A fase tem uma lista de peças com função.** Chegada que ensina o movimento, passagens estreitas, espaços abertos, troca de altura, rotas alternativas, passarelas quebradas, arcos danificados, poças, o objetivo e a plataforma final. As barreiras físicas e os eventos de missão controlam o avanço.
   **No Echoes:** é o mesmo "gargalo e abertura" do 07-Arte. Cada ilha precisa de uma chegada, um gargalo, uma abertura, um ponto alto com o próximo marco à vista e uma saída com portão.
5. **Ordem de construção.** Primeiro o jogo inteiro em formas simples (blocagem jogável). Depois os modelos de verdade. Depois câmera, animação, luz, efeitos e som. Nunca deixar o sistema central para o fim.
6. **Leitura acima do brilho.** Mesmo com luz intensa, o chão e a silhueta do inimigo precisam continuar legíveis. Para nós, isso vale para a aquarela: o pós-processo não pode apagar perigo, eco nem o caminho.
7. **Corrigir uma peça só.** Quando a arma ficou ruim, refizeram só ela no Blender e trocaram no projeto, sem mexer no resto. Isso só funciona porque cada peça mora num arquivo próprio.

## Como aplicamos (14/12/2026)

- Marcos de horizonte das cinco ilhas: dados e quadros em `game/world/marcos/` (teste `tests/world/test_marcos_ilhas.gd`, cenário `quadros_ilhas`).
- Marcos modelados no Blender, um arquivo por marco, com ficha em aquarela antes: ver `Producao/Arte/Cenarios/README.md`.
