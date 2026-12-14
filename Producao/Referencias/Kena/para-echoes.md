# Do Kena para o Echoes • inspiração, não cópia

[Referência Kena](README.md) · [Roteiro](../../../Echoes_of_Fate_Docs/Docs/14-Roteiro.md) · [Blocagem da Maré](../../Arte/Cenarios/BlocagemMare.md) · [Cenários](../../Arte/Cenarios/README.md)

14/12/2026 · Aprovado pelo criador e levado aos documentos oficiais no mesmo dia: [07-Arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md) (seção "Guiar o olhar e mostrar a cura"), [08-Interface-Audio](../../../Echoes_of_Fate_Docs/Docs/08-Interface-Audio.md) (HUD e feedback por evento) e [14-Roteiro](../../../Echoes_of_Fate_Docs/Docs/14-Roteiro.md) (regra de ritmo, capítulos 3, 6 e 9, epílogo e mudanças 18 a 23). Os documentos oficiais valem sobre este. Nada foi implementado no jogo ainda.

O Kena ensinou **como** guiar, ensinar e mostrar a cura. Cada item abaixo traduz o princípio para uma solução nossa, com ilhas, maré, sinos, eco, aquarela e clima de paz. Nenhuma área, puzzle, criatura ou cena do Kena deve ser reproduzida.

## Em uma página

1. **A cura é a recompensa que se vê.** Cada sino tocado deve mudar o mundo no mesmo enquadramento, com a cor voltando como tinta que se espalha no papel.
2. **O destino aparece antes do caminho.** Todo trecho termina com o próximo sino, ilha ou farol visível no terço de cima do quadro.
3. **Uma cor para cada pergunta.** Dourado do Tempo é o próximo passo, ciano do Eco é o que se usa com o eco, a faixa hachurada de Perigo é o que machuca e a Corrupção é o que está doente. O resto fica em tons médios de aquarela.
4. **Ensinar o eco em quatro passos**: seguro, repetir, variar e combinar. O nosso roteiro já faz isso, mas tem um buraco de 25 min sem eco nos capítulos 4 a 6.
5. **Nenhuma cena longa sem controle.** As duas cenas de 6 min do Kena são o ponto mais fraco do vídeo.

## 1. Cura do mundo • o tema virou imagem

| No Kena | No Echoes |
|---|---|
| Antes e depois na mesma câmera ([vila](prints/05-04-00_vila-em-chamas.jpg) → [viva](prints/05-03-20_vila-viva-com-lanternas.jpg)) | **Quadro de antes e de depois por ilha.** O capítulo 4 já repete o quadro do prólogo com o céu menos escuro. Estender a regra: cada ilha da Maré ganha um quadro fixo no estado 1 do céu, e o mesmo quadro volta depois do sino no estado 2. O epílogo mostra todos lado a lado no diário de Anil. |
| Cristais caem do alto sobre a área doente ([rajada](prints/04-20-40_cristais-em-rajada.jpg)) | **O toque do sino lava a aquarela.** Ao tocar, um anel de som sai do sino e por onde ele passa a cor volta como tinta molhada se espalhando no papel. É uma solução nossa: o pós-processamento de aquarela já existe (render_watercolor_post), e o efeito vira assinatura do jogo. |
| Cor volta de baixo para cima e a névoa diminui (03:38 a 03:44) | Depois do Cervo, a água recua (já está no capítulo 3), a espuma volta a ser branca e os barcos do porto se acendem. Ordem sugerida: chão, depois água, depois céu. |
| Cura parcial: limpo e doente no mesmo quadro (03:46) | **O que falta fica no horizonte.** Do alto do Sino da Maré, as Falésias do Sal continuam cinza ao longe, com a coluna de cinza do capítulo 5. O jogador vê o próximo problema. |
| A vida volta: criaturas pequenas aparecem nas áreas limpas (04:26) | Gaivotas de volta aos telhados, Siris de Sal calmos na areia e peixes no cais depois do primeiro sino. São criaturas acalmadas que continuam no mundo, o que reforça "nenhuma morre". |
| Frase final sobre perdoar a si mesmo (06:24) | O nosso tema, "lembrar sem prender", já tem a silhueta azul e a Sálvia. Não precisa de frase explicando: a imagem da cor voltando basta. |

## 2. Composição • guiar o olhar sem seta

| Princípio ([doc](docs/01-composicao-e-guia-do-olhar.md)) | Onde aplicar |
|---|---|
| A luz mais clara e fria é o caminho, e o quente e saturado é perigo | **Uma cor para cada pergunta** (tabela no capítulo 07): dourado do Tempo (#FFC85C) para o próximo passo, como o marcador do sino e o caminho dourado do capítulo 3; ciano do Eco (#54E5EE) só no que se usa com o eco; faixa hachurada de Perigo (#FF694D) para o que machuca; Corrupção (#673E83) para o que está doente. A água do mar fica turquesa diluído. |
| O destino aparece antes do caminho | **Porto:** o Sino da Maré visível do cais desde o primeiro minuto. **Templo:** as faces de pedra emolduram a cisterna. **Capítulo 9:** a Garça revela as Ilhas Suspensas (já está no roteiro). Regra de blocagem: o próximo marco no terço de cima do quadro, contra o céu ou a névoa. Isso reforça o passo 1 da [Blocagem](../../Arte/Cenarios/BlocagemMare.md). |
| Gargalo e depois abertura | As pontes de 72 m são os nossos gargalos e as ilhas, as aberturas. Para não repetir as cinco pontes da Maré (aviso já na blocagem), Cinza usa escadarias e arcos de pedra como gargalo, e Vento usa as correntes de vento. |
| O único objeto saturado é o interativo | **A placa do eco é o único objeto turquesa da sala.** Altares, válvulas e cordas de sino seguem a mesma regra: o resto fica em tons médios. |
| A arena é desenhada pelo chão | **Arena do Cervo:** o limite é a linha de maré molhada na areia, e não parede invisível. A placa lateral é a única pedra clara da borda. |
| A névoa apaga o fundo no combate | O eclipse escurece as bordas da tela na luta e deixa a arena clara. Testar em 720p com a faixa hachurada (README de Cenários). |
| Trilha de luz no chão quando o cenário fica carregado | **Ilhas Suspensas, capítulo 11:** as páginas de mapa podem deixar uma trilha de tinta no ar entre as ilhas, como o traço da letra do jogador. |

## 3. Ensinar o eco • o padrão de quatro passos

O Kena apresenta uma mecânica sozinha num lugar seguro, mostra um painel curto só na primeira vez, repete sem painel com uma variação e só depois combina ([doc](docs/02-ensino-de-mecanica.md)). O nosso roteiro **já segue esse desenho**:

| Passo | Capítulo do Echoes | Situação |
|---|---|---|
| Seguro, com painel | 1 · Treino do cais: placa e grade | Já previsto |
| Repetir com variação | 3 · Ponte: eco como caminho longo | Já previsto |
| Combinar com luta | 3 · Placa lateral contra o anel do Cervo | Já previsto |
| Combinar com tempo | 7 · Placa dupla em até 4 s | Já previsto |
| Combinar com chefe | 9 · Válvulas da Garça | Já previsto |
| Variação nova | 11 · Plataformas de eco | Já previsto |
| Prova final | 13 · Guardião do Eclipse | Já previsto |

**Buraco encontrado:** entre o fim do capítulo 3 e o capítulo 7 passam cerca de 25 min (capítulos 4, 5 e 6) sem usar o eco. O jogador pode esquecer o gesto antes da placa dupla. Proposta: uma placa simples e opcional na Costa das Conchas (capítulo 6) guardando uma das doze conchas. Custa menos de 1 min e lembra o V antes das Falésias.

Outras traduções:
- **Dica só quando serve:** o ícone do V aparece no mundo, sobre a placa, quando o jogador chega perto, e não como texto fixo na tela. A barra de técnicas não muda, porque ela está trancada.
- **Legenda que sugere sem resolver:** na ponte, a voz de Nilo pela bússola pode dizer só o problema ("As tábuas só ficam enquanto alguém pisa ali..."). O jogador descobre o eco sozinho.
- **Feedback que ensina o tempo:** quando o eco pisa a placa no momento certo, os dois toques do sino soam baixinho. O ouvido aprende a janela.

## 4. Chefes • ler o golpe e acalmar

| Princípio ([doc](docs/04-chefes-e-acalmar.md)) | Cervo, Garça e Guardião |
|---|---|
| O golpe se escreve no chão antes ([anel](prints/02-28-39_anel-vermelho-de-ataque.jpg)) | Já é a nossa regra (faixa de 3 × 12 m e 1,2 s de aviso). Desenhar o aviso como água escura que molha a areia antes da corrida. É de aquarela, e não de fogo. |
| O ponto fraco é a parte mais clara | **Cervo:** a rachadura da máscara de sal brilha. **Garça:** o peito aceso (já está no roteiro). **Guardião:** a silhueta azul no peito (já está no roteiro). |
| A fase muda o espaço, e não só o ataque | **Cervo, fase 2:** a maré sobe pela arena e só a placa lateral fica seca. Assim a mecânica da fase vira o cenário. **Garça:** a fumaça já muda o espaço. |
| Acalmar é um gesto, e o objetivo vira "Soltar" ([print](prints/06-25-40_objetivo-soltar-no-vale-nevado.jpg)) | No fim de cada chefe, o objetivo na tela vira uma ação suave (Soltar a máscara, Abrir as asas) e o jogador faz o último gesto com E. É um gesto, não um golpe. Cena curta, de até 20 s, com o controle de volta logo. |
| Respiro logo depois do chefe | Já existe: o capítulo 4 vem depois do Cervo e é só conversa, e o capítulo 10 vem depois da Garça. Manter. |

## 5. Ritmo • o que copiar e o que evitar

O Kena dedica só 3% do tempo a puzzle ([doc](docs/03-ritmo.md)). Para composição, cura e ensino ele é ótima referência. Para puzzle com eco, não.

- **Ciclo curto:** de 3 a 5 min de exploração, de 1 a 2 min de ação e uma cena curta. Isso cabe nos nossos capítulos de 11 a 14 min, com dois ou três ciclos cada.
- **Falar caminhando:** a história em legenda com o controle livre. Já é o nosso caso com a voz de Nilo pela bússola. Usar mais.
- **Evitar:** cenas de 6 min sem controle e chefes em sequência. Meta: nenhuma cena acima de 60 s sem controle, fora o prólogo e o epílogo.
- **Pico opcional:** o desafio com tempo do Kena seria agressivo demais para o nosso clima. A versão nossa: **"Refazer com o eco"** no farol, depois dos créditos, em que salas já resolvidas ganham uma meta de menos passos (não de tempo). Respeita o Relógio calmo.

## 6. Coleções e casa

| No Kena | No Echoes |
|---|---|
| Lembranças em fragmentos "1 de 3" | As **doze conchas que falam** do capítulo 6 já são isso. Mostrar o contador no diário de Anil com desenho, e não em lista de texto. |
| Carta para devolver ao morador | **Devolver as conchas:** no epílogo, cada concha achada aparece com o dono dela no porto (o pescador, a avó, a criança). Dá motivo para andar pelo porto no amanhecer. |
| Mapa que se revela aos poucos | O mapa de Iara se completa ilha por ilha. Ela deixa espaços em branco de propósito (capítulo 10, já previsto). |
| Ponto de descanso que reúne os companheiros | O farol já é a casa. Cada volta ao farol deve mostrar uma mudança: quem chegou, o que foi pendurado na janela. |

## Próximos passos sugeridos

1. ~~Levar as cores, os quadros, a aquarela e as regras de ritmo para os docs oficiais.~~ Feito em 14/12/2026.
2. Testar o **toque que lava a aquarela** na cena de teste (game/tests/cenas/cena_teste.tscn), e não na de produção.
3. ~~Decidir a placa opcional no capítulo 6.~~ Entrou no roteiro (mudança 20).
4. Estudar uma referência de **puzzle com gravação de si mesmo**, porque o Kena não cobre: The Gardens Between, Braid (mundo 5) ou P.B. Winterbottom.

## Limites deste estudo

Vídeo em 360p, quadros a cada 20 s e quatro leitores diferentes. Textos pequenos, cores finas e cenas de acalmar não ficaram claros. Os tempos podem ter erro de alguns segundos. Os campos `analogo_echoes` de [puzzles.json](puzzles.json) são ideias brutas dos leitores: alguns falam em "flecha de eco" ou em mecânicas que o Echoes não tem. Use este documento, e não esses campos, como a tradução revisada.
