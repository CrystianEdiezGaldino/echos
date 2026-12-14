# Direção de arte • aquarela sobre volumes simples

Versão 0.4 · 14/12/2026. O acabamento do jogo é **aquarela sobre papel**: aguadas diluídas e contidas, grão de papel, pigmento acumulado nas bordas e traço fino sépia. As cenas saturadas continuam valendo como metas de composição, mas a cor, a linha e a textura seguem a ficha de aquarela.

## Referências

As imagens ficam na raiz do projeto. Cada uma governa uma coisa só.

| Referência | Governa |
|---|---|
| [Estudo em aquarela](../Referencias/AriAquarela.png) | Grão, transparência, bordas e linha de desenho. O figurino segue a base simplificada. |
| [Personagens](<../../Personagens de Ecos do Destino.png>) | Elenco, silhuetas e as cinco cores de cada pessoa |
| [Bestiário](<../../Bestiário de Ecos do Destino.png>) | Guardiões e quatro adversários comuns |
| [Quatro cenários](<../../Ecos do destino_ quatro cenários.png>) | Formas, arquitetura, luz e profundidade de cada ambiente |
| Templo inundado | Separar a água navegável dos altares por valor e silhueta |
| [Eclipse](<../../Reversão do tempo no porto eclipsado-2.png>) | Distinguir a trajetória azul da restauração dourada |
| Cervo da Maré em combate (sem cópia local) | Ler a faixa de ataque sob o chefe |
| [Estudo do Kena](../../Producao/Referencias/Kena/para-echoes.md) | Só princípios: guiar o olhar, ensinar mecânica e mostrar a cura. Nunca arte, área ou criatura |

Os originais continuam na biblioteca da conta que gerou as artes: [Cervo](https://chatgpt.com/library?file_id=libfile_0c511968ad44819195200167e65e8cf5&account_id=personal), [Templo](https://chatgpt.com/library?file_id=libfile_ea325dae47308191936765bc0bb89c98&account_id=personal), [Eclipse](https://chatgpt.com/library?file_id=libfile_a745ce8026788191ae963b552fb26b7e&account_id=personal), [Porto](https://chatgpt.com/library?file_id=libfile_c4e86e34ebd881918e50b0e27155952e&account_id=personal).

Quando duas referências discordarem, a ficha de aquarela decide o acabamento e as cenas decidem a composição. As cenas orientam o enquadramento. A ficha do elenco orienta as proporções e o capítulo 03 define a roupa inicial.

## Do conceito ao jogo

O elenco e o bestiário orientam o desenho expressivo, com mãos e pés legíveis, massas de cor bem recortadas e ornamentos pintados. Nos inimigos, testar a leitura da postura de ataque sem depender da cor. Nos cenários, separar primeiro plano, área de circulação e horizonte pela perda gradual de contraste. No eclipse, preservar o contraste entre a trajetória fria e a restauração quente. Não aplicar o papel da prancha como filtro sobre textos ou indicadores.

**Orçamento de Ari.** Até 4.000 quads por conjunto equipado, incluindo um cabelo. Contar também os triângulos residuais e limitar o resultado triangulado a 8.000. Planejar 3.400 faces para a base e 600 para o cabelo. Conferir a exportação real e redistribuir se necessário. Manter UV, pesos Mixamo e pescoço alinhados ao trocar peças. Conservar a textura mestre 4K e avaliar a versão 2K na câmera de jogo.

## Regras da aquarela

1. **Papel.** A base é um papel quente e claro, que aparece nas luzes. Nada de branco puro nem de preto puro.
2. **Aguada.** Cada forma recebe uma cor diluída e quase chapada. A variação vem de manchas largas e de florações mais claras com a borda um pouco mais escura.
3. **Granulação.** O pigmento assenta no grão do papel. O ruído é fino e irregular, mais visível nas cores escuras.
4. **Borda de pigmento.** A tinta acumula onde a forma termina. A beirada de uma pedra, de uma dobra ou de uma tábua fica mais escura e mais saturada que o miolo.
5. **Traço.** Linha fina sépia, de espessura variável e interrompida. Nunca contorno preto grosso.
6. **Sombra.** Dois patamares suaves. O segundo é um violeta acinzentado ou índigo diluído. Sem degradê liso de aerógrafo e sem brilho especular forte.
7. **Saturação.** Paleta contida. Grandes áreas em creme, cáqui, azul-denim e pedra lilás. Cor pura só em áreas pequenas e nos sinais de jogo.
8. **Ornamento.** A espiral incompleta e os ramos bordados, em creme ou dourado fosco.

### Tradução para o 3D

- A cor base carrega a luz pintada, a granulação e a borda de pigmento. O mapa de normal é fraco e a rugosidade é alta, perto de 0,9.
- Metal é cor chapada com um brilho pintado. Latão e bronze não usam reflexo de ambiente.
- Contorno, se usado, é uma casca invertida fina em sépia. Testar antes de adotar: a câmera alta pode torná-lo ruído.
- Um grão de papel em tela cheia é opcional e precisa de chave para desligar.
- Limitar bloom a símbolos ativos.

### Linha de estilo para gerar imagens

Para manter um conjunto inteiro com cara de uma pintura só, toda geração de imagem termina com a mesma frase. Vale para Higgsfield, Tripo, a forja ou qualquer outro gerador. A ideia vem da [referência Beaconsworn](../../Producao/Referencias/Beaconsworn/README.md). Os geradores entendem melhor em inglês:

> hand-painted watercolor on warm cream paper, restrained diluted washes, visible paper grain, pigment pooling at the edges of each shape, fine broken sepia linework, two soft shadow steps in diluted indigo-violet, muted palette of cream, khaki, denim blue and lilac stone, no pure black, no pure white, saturated color only in small game signals, highly detailed

- **Personagens e chefes:** repintar o T-pose do esqueleto de animação na mesma pose e enquadramento, em vista frontal ortográfica, com dedos separados, mãos vazias, luz chapada e fundo cinza liso. Depois de passar para 3D, transferir os pesos do manequim em vez de refazer o rig.
- **Telhas de chão e parede:** vista ortográfica sem perspectiva, luz chapada, sem sombra, sem objetos e sem texto, com bordas que emendam.
- **Sprites e peças soltas:** fundo liso, peças afastadas numa folha só e recorte por script.

## Composição

Seguir os três modos de câmera do capítulo 04. Na vista de cima, usar inclinação de 55°, campo vertical de 40° e avatar com 9–12% da altura da tela, 7–9% no chefe, como na referência de ângulo enviada pelo criador. Nesse ângulo o chão pintado ocupa a maior parte do quadro, então calçamento, grama, lajes e degraus carregam a composição. Suavizar seguimento em 0,15 s. Dissolver telhados que bloqueiem o herói. Conservar espaço para ver o chão além dos alvos.

Nas zonas de cena a câmera desce para a altura de um RPG em terceira pessoa, como na referência da vila com lago e ponte. Pintar fachadas, árvores, céu e fundo distante para essa leitura baixa só nesses pontos, e manter o resto do cenário econômico para a vista de cima.

Nos quadros fixos, como na referência da escadaria, compor o enquadramento como uma ilustração: escada ou caminho em diagonal guiando o olhar, luz quente vinda de um lado, primeiro plano escuro emoldurando a base e fundo com construções em camadas. O personagem ocupa 5–9% da altura, então a silhueta e a cor do traje precisam continuar legíveis nesse tamanho. Validar em 1280 × 720 e 1920 × 1080, nas duas alturas.

## Guiar o olhar e mostrar a cura

Regras de 14/12/2026, tiradas do [estudo do Kena](../../Producao/Referencias/Kena/para-echoes.md) como inspiração. O jogador encontra o caminho pela luz, pela cor e pela forma, sem seta.

**Uma cor para cada pergunta.** Nunca trocar os papéis abaixo.

| Pergunta | Resposta na tela |
|---|---|
| Por onde eu vou? | Luz quente dourada da família do Tempo (#FFC85C), pequena: o próximo marco, o altar ativo, o caminho que se abre depois do chefe |
| O que eu posso usar com o eco? | Ciano saturado do Eco (#54E5EE). A placa do eco é o único objeto dessa cor na sala. A água do mar fica turquesa diluído (#5E9C8F), nunca saturado |
| O que me machuca? | Faixa hachurada de Perigo (#FF694D), sempre no chão e antes do golpe |
| O que está doente? | Corrupção (#673E83) e a hachura escura do eclipse |
| O resto | Tons médios de aquarela. Onde se pisa e o que se usa têm o contraste mais alto do quadro. A decoração fica no meio |

**O destino aparece antes do caminho.** Todo trecho termina com o próximo marco à vista: sino, farol, ilha ou torre, no terço de cima do quadro, recortado contra o céu ou a névoa. O Sino da Maré aparece do cais desde o primeiro minuto.

**Gargalo e abertura.** A passagem estreita diz "é por aqui" e o espaço que se abre depois diz "chegou". Na Maré, o gargalo é a ponte de 72 m. Em Cinza, escadarias e arcos de pedra. Em Vento, as correntes de vento. Assim não se repete a sequência de pontes.

**A arena é desenhada pelo chão.** O limite da luta é uma linha de maré molhada na areia, um anel de lajes ou uma fileira de lanternas, nunca parede invisível.

**Quadro de antes e de depois.** Cada ilha do caminho principal tem um quadro fixo pintado em dois estados de céu. O mesmo enquadramento volta depois do sino. O capítulo 4 já faz isso com o prólogo. O diário de Anil guarda os pares e o epílogo os mostra lado a lado.

**O toque do sino lava a aquarela.** Ao tocar, um anel de som sai do bronze. Por onde ele passa, a cor volta como tinta molhada se espalhando no papel, na ordem chão, depois água, depois céu. A espuma volta a ser branca, os barcos se acendem e gaivotas, siris calmos e peixes reaparecem. Testar primeiro na cena de teste.

**O que falta fica no horizonte.** A cura é parcial: do alto de um sino tocado, a próxima região continua sem cor ao longe. Exemplo: a coluna de cinza das Falésias vista do Sino da Maré.

## Paleta

As cores de sinalização ficam saturadas de propósito. São as únicas áreas de cor pura na tela e por isso se leem sobre a aquarela.

| Uso | Cor | Forma e material |
|---|---|---|
| Profundidade | #182641 | Índigo nas sombras, sem preto puro |
| Vila | #F1D8A7 | Reboco com manchas largas e bordas quentes |
| Identidade | #C53E32 | Faixa vermelha, tecido fosco |
| Eco | #54E5EE | Contorno duplo e rastro descontínuo |
| Tempo | #FFC85C | Anéis concêntricos e algarismos |
| Perigo | #FF694D | Faixa hachurada com limite sólido |
| Corrupção | #673E83 | Fissuras angulares, brilho no interior |

Cores de material da aquarela. São aproximações lidas na ficha, a confirmar com conta-gotas quando o arquivo estiver na pasta.

| Uso | Cor aproximada |
|---|---|
| Papel | #F4ECDC |
| Traço sépia | #5B4636 |
| Azul-denim | #4E5F8F |
| Turquesa do lenço | #5E9C8F |
| Cáqui | #B5A999 |
| Couro | #7A5A44 |
| Tecido creme | #EFE6D2 |
| Latão fosco | #B08D4F |

## Receita visual

Começar com massas grandes de pedra, vegetação em tufos e copas em dois ou três volumes. Pintar luz superior, variações de matiz e bordas gastas na cor base, sempre como aguada e não como degradê. Reduzir contraste no piso jogável. Aplicar dois patamares suaves de sombra nos personagens, luz de recorte fina e sombra de contato sob os pés. Evitar detalhes fotográficos e contorno preto grosso.

Porto • sol lateral, tecidos listrados, telhados inclinados, água turquesa diluída. Templo • luz fria de cima, três ilhas de fogo quente apontando o caminho. Eclipse • reaproveitar os módulos do porto, trocar céu e iluminação, animar tábuas da ponte em posições predeterminadas. Não simular destruição física em rede.

## Chão em aquarela

Oito materiais sem emenda, feitos na forja para o capítulo 1. Ficam em [Texturas/Terreno/orla-aquarela](<../../Texturas/Terreno/orla-aquarela/previa.png>).

| Material | Onde usar |
|---|---|
| harbor_cobble | Praça e vias do Porto das Sete Velas. Pedras creme, pêssego, rosa e lilás |
| harbor_mosaic | Espirais e faixas azuis da praça. Tem o mesmo desenho de pedras do calçamento, então pintar a mistura troca só a cor |
| temple_flagstone | Templo das Marés. Lajes azul-violeta com musgo nas juntas |
| shell_sand | Costa das Conchas. Areia clara com ondulação e conchas |
| salt_cliff | Falésias do Sal. Rocha lilás em camadas com crosta branca |
| coast_grass | Encostas e canteiros. Grama em manchas com flores miúdas |
| path_dirt | Trilhas de terra batida ocre |
| pier_planks | Tábuas do cais |

Cada material tem dois arquivos de 1024 px. `<material>_albedo_height.png` leva a cor no RGB e a altura no alfa. `<material>_normal_roughness.png` leva a normal em padrão OpenGL no RGB e a rugosidade no alfa. É o empacotamento que o Terrain3D lê. Na Godot, importar como VRAM Compressed, Normal Map desligado e Mipmaps ligado.

Registro da exportação, como pede a regra da forja abaixo.

| Campo | Valor |
|---|---|
| Fonte | Noct Asset Forge 2.5.0, gerado por código, sem imagem de terceiros |
| Licença | A licença da forja diz que as saídas pertencem a quem as gera e podem ser vendidas dentro de jogos |
| Comando | `npm run godot -- materials echoes-of-fate --set coast --style watercolor` |
| Semente | `echoes-of-fate` |
| Tamanho | 1024 px |
| Data | 13/12/2026 |
| Validação | Os arquivos carregam na Godot 4.7.2 da forja. Ainda não foram aplicados num terreno do jogo |

O conjunto `coast` e o estilo `watercolor` foram acrescentados à forja nesta data. As pastas `realistic`, `painted` e `pixel` em Texturas/Terreno são a primeira tentativa genérica e não seguem esta direção.

### Solo pintado à mão

Em 13/12/2026 o criador mandou uma grama em aquarela como modelo de solo: tufos de folhas pontudas em camadas, sombra embaixo e luz amarelada em cima, borda de pigmento, grão de tinta e manchas de terra entre os tufos. O conjunto `orla-aquarela` é feito de ruído por pixel e fica liso perto dela. Por isso foi feito um segundo conjunto, pintado pincelada por pincelada com o pincel da forja. Fica em [Texturas/Terreno/solo-pintado](<../../Texturas/Terreno/solo-pintado/_revisao.png>).

| Textura | Onde usar |
|---|---|
| grama | Encostas, campos e canteiros |
| grama-florida | Clareiras e beira de caminho, com flores brancas, rosa, azuis e amarelas |
| terra | Trilhas de terra batida com pedrinhas e capim |
| areia | Costa das Conchas, com ondulação de vento, conchas e seixos |
| calcada | Vias do Porto das Sete Velas, pedras arredondadas com musgo nas juntas |

Cada textura tem 1024 px, emenda sem costura e só tem cor (albedo). Ainda não tem altura nem normal, então no Terrain3D ela entra como cor com relevo plano até ganhar esses mapas. Fonte: `source/solo/*.ts` no projeto `echoes-of-fate` da forja, exportado com `npm run export -- echoes-of-fate solo`. Ainda não foi aplicada num terreno do jogo.

## Metas iniciais de produção

| Asset | Triângulos LOD0 | Textura principal |
|---|---:|---|
| Avatar inicial com cabelo e traje | Até 8 mil | 2048 |
| NPC de fundo | 4–8 mil | 1024 |
| Cervo | 20–32 mil | 2048 |
| Árvore | 600–1800 | Atlas 1024 |
| Pequeno adereço | 100–800 | Atlas compartilhado |
| Material de chão | — | 1024, sem emenda |

Usar 1 unidade por metro. Avatar com 1,75 m, porta livre de 2,4 m e via principal de 6 m. LODs de teste a 50% e 20% do original. Medir antes de fixar limites. Nome sugerido CHR_Ari_Base_A, ENV_Porto_Ponte_03, FX_Eco_Trilha.

## Noct Asset Forge 2.5

Usar os dois humanoides Mixamo apenas para testar movimento. Corrigir a escala das bases de cerca de 0,83 m na importação e validar o pé no chão. Reaproveitar corrida, salto, conjuração e reação. Criar esquiva, toque do sino e rig quadrúpede separadamente. Gerar materiais no estilo `watercolor` e relevo por semente, testar navegação com navcheck, gerar LOD e conferir importação na Godot. Registrar fonte, licença, versão, semente e parâmetros de cada exportação. Manter substituto simples para efeitos que dependam de extensão.

Primeiro kit • piso, degrau, parede, telhado, arco, ponte inteira e quebrada, três barracas, caixa, bandeira, sino, placa, altar e pinheiro. Montar uma esquina com dois avatares, um eco e uma faixa de perigo. Aprovar se a faixa continuar legível em movimento e em escala de cinza, e se a esquina parecer pintada na mesma folha de papel que a ficha de Ari.

Retratos de diálogo • busto em aquarela, 1024 × 1280 px, PNG com fundo transparente, olhando para a direita. Especificação, enquadramento e caminhos no capítulo 08, seção "Retratos de diálogo".
