# Interface, acessibilidade, VFX e áudio

## Aquarela na interface e nos efeitos

Proposta para alinhar com o capítulo 07, a validar na primeira tela.

- Painéis como papel quente com moldura fina dourada e espiral nos cantos, como nas fichas de personagens e do bestiário. Texto em tinta índigo ou sépia, nunca preto puro.
- Todo papel da interface é pergaminho feito à mão: creme quente, fibra fina, manchas de umidade suaves e borda que escurece em sépia em direção ao corte. Painéis grandes têm a borda rasgada, mostrando uma base escura dentro da moldura dourada, e um canto dobrado. Cartões, abas e espaços de item têm o corte levemente irregular, nunca reto.
- Ícones de técnica pintados como aguada sobre fundo índigo, com a cor da afinidade em área pequena.
- Efeitos como tinta na água: mancha que se abre, borda mais escura e miolo claro. Sem partícula fotográfica.
- As cores de sinalização do capítulo 07 continuam saturadas e chapadas. Perigo, eco e tempo precisam se destacar da aquarela, e não se misturar a ela.
- Testar contraste de todo texto sobre o papel, inclusive no modo de alto contraste e com a interface a 150%.

## Percurso de telas

Entrada → seleção do avatar → porto → mapa de expedição → grupo pronto → partida → resumo → porto. No mapa mostrar região, objetivo, duração, recompensas já recebidas e botões Solo e Encontrar grupo. Falta de conexão abre Reconectar com retorno seguro ao porto. O resumo separa progresso do personagem, diário e passe.

## HUD de combate

- Canto superior esquerdo com retrato, PV e mana numéricos, equipe, estado caído e objetivo atual. Exemplo “Ative os altares · 2/3”.
- Topo central com tempo e vida do chefe. Nos últimos 30 s, mostrar ícone de sino pulsante e legenda. Direita com mapa circular orientado como a câmera. Marcar a rota principal e o ponto de reunião.
- Base central com Q, R, F, C e recargas numéricas. T se expande quando pronto. V mostra duas cargas e uma linha de quatro segundos. O vigor aparece só no anel de aquarela nos pés do personagem, enquanto não está cheio (decisão do criador, 14/12/2026); o HUD não tem barra de vigor.
- E junto ao alvo destaca a ação mais próxima. Prioridade para reanimar, objetivo, NPC e coleta. Mostrar o nome do alvo antes de segurar. Se o alvo sair de alcance, interromper e explicar.
- Dica só quando serve. Perto de uma placa, válvula ou plataforma que pede eco, um ícone pequeno do V aparece no mundo, sobre o objeto, e some ao se afastar. Ele não substitui nada na barra de técnicas, que continua como está. Fora desses pontos, a tela fica limpa.
- Painel de ensino só na primeira vez: imagem pequena e no máximo três frases, fora do combate ou ao lado do objeto. Na repetição, nada de painel (estudo do Kena, capítulo 07).
- Ao acalmar um chefe, a etiqueta de objetivo troca para um gesto curto, como "Soltar a máscara". O último gesto é segurar E, nunca um golpe.
- No modo de câmera Cena, esconder minimapa e barra de técnicas e manter retrato e objetivo. Tudo volta junto com a vista de cima.
- A loja fica no porto. O painel de derrota oferece Repetir e Voltar, sem oferta paga.

## Peças feitas na forja

Primeira versão das telas e componentes, feita na Noct Asset Forge (projeto `echoes-of-fate`, pasta `source/ui`) e copiada para `Interface/` na raiz do jogo. As imagens oficiais não têm texto. Nomes, números e letras de tecla são escritos pelo jogo. As prévias com texto de exemplo ficam em `Interface/previas`. Exportação em dobro do tamanho lógico. As telas inteiras têm 1280 × 720 e servem de referência de montagem.

| Pasta | Conteúdo |
|---|---|
| `Interface/telas` | Entrada, avatar, mapa de expedição, grupo pronto, resumo, derrota, reconectar, inventário, passe, loja e opções |
| `Interface/menu` | Painel de papel, faixa de título, divisor, abas, campo de texto, alternador, deslizante, botões e botão fechar |
| `Interface/mapa` | Mapa pintado de Orla, sem nomes, e pinos aberto, atual e bloqueado |
| `Interface/grupo` | Cartão de membro e marcas pronto e aguardando |
| `Interface/inventario` | Espaços de item comum, raro e relíquia, conchas e fragmentos |
| `Interface/passe` | Medalhas bloqueada, alcançada e resgatada |
| `Interface/hud` | Retratos, barras, relógio, chefe, minimapa e a barra de técnicas: painel, espaço, moldura, véu de recarga, placa de tecla, despertar (T) e eco (V) com cargas e pontos |
| `Interface/icones` | As 12 técnicas: Maré (arco, corrente, lago, cúpula), Brasa (faísca, rastro, fornalha, estopim) e Vendaval (lâmina, salto, vórtice, monção), sobre placa índigo |

Montagem da barra de técnicas a 1280 × 720: o canto superior esquerdo do painel fica em (210, 586). Centros dos espaços Q, R, F e C em x 342, 426, 510 e 594, todos em y 652. T em (702, 650). V em (810, 652). Cargas do eco em (858, 650) e (882, 650). Pontos do eco em x 934, 962, 990 e 1018, em y 658. Placas de tecla em y 690. Ordem em cada espaço: espaço, ícone, véu de recarga com máscara radial no sentido horário a partir das 12 h, moldura, placa de tecla com a letra e, por último, o número da recarga. O jogo escreve as letras e números em creme, com serifa: cerca de 14 px nas teclas e 26 px na recarga.

No projeto Godot a barra já usa essas peças (`game/art/ui/hud` e `game/art/ui/icones`). O HUD do jogo tem 1920 × 1080, então as medidas acima são multiplicadas por 1,5. As medidas e o desenho ficam em `client/ui/hud/ui_skill_art.gd`. O eco (V) fica dentro do painel e some junto com as técnicas no modo Cena. Acima do V aparece uma legenda curta só quando há algo a dizer: o resultado do último V, ponto seguro ou falta de cargas. Os ícones de Q, R, F e C seguem a afinidade do personagem (`UiAbilityBar.set_affinity`), e Maré é o padrão.

O resto do HUD seguiu o mesmo padrão: pedra azul-marinho com filete dourado e texto creme com serifa. As peças são:
- painel do jogador, com retrato, placa de nome, vida, mana e aliados;
- etiqueta de objetivo;
- relógio com sino;
- moldura e barra do chefe;
- minimapa com zoom;
- aviso de interação com progresso;
- faixas de perigo e de legenda;
- painel da legenda dos sinais;
- seta de aliado fora da tela;
- marca de caído.

Os símbolos ficam em `Interface/simbolos` (71 ícones) e no jogo em `game/art/ui/simbolos`. As molduras com nine-slice e as barras cortadas estão em `client/ui/hud/ui_hud_art.gd`, `ui_art_meter.gd` e `ui_hud_theme.gd`. No alto contraste, as molduras viram caixas lisas.

Menus, telas, abas, espaços de item, cartões, medalhas e pinos usam a mesma arte, com os nomes antigos. As abas de pedra levam texto claro.

Áudio no jogo:
- Os 113 efeitos da forja estão em `game/art/audio/sfx/<grupo>`, com variações sorteadas sem repetir a anterior.
- As 13 músicas estão em `game/art/audio/music`, em OGG, cada uma em três camadas.
- `client/audio/audio_director.gd` liga os sinais do EventBus aos sons.
- Os sons da interface saem sozinhos (`client/ui/ui_sfx.gd`, ligado em cada `UiRoot`):
  - botão: clique;
  - passar o cursor: foco;
  - aba: aba;
  - alternador: liga ou desliga;
  - deslizante: deslizante;
  - trocar de tela: página;
  - Esc: voltar;
  - entrar na partida: painel fechando.

  O foco fica calado logo depois de um clique, e a página não toca por cima do clique.

**Barra de técnicas trancada.** O criador aprovou a barra (Q, R, F, C, despertar T, eco V e os 12 ícones) e pediu que ela não seja mexida em hipótese nenhuma. A regra 8 do `game/CONTRATOS.md`, um aviso no topo de cada arquivo da barra e o teste `tests/ui/test_skillbar_lock.gd` (impressão digital do código e das peças) garantem isso. O resto da interface se ajusta em volta dela.

Revisão de UX/UI de 13/12/2026, com capturas em `Interface/previas/revisao-ux`:
- **Menus:**
  - painéis, texto (corpo de 22 px, títulos de 30 px) e botões maiores, cabendo de 80% a 150%;
  - serifa nos títulos e botões, e faixa de título que cresce com o texto;
  - fundo pintado (`art/ui/telas/fundo-menu.png`);
  - cartões de personagem com retrato (`art/ui/retratos`);
  - halo no pino escolhido do mapa;
  - cartões de membro em "Grupo pronto";
  - opções em três abas;
  - resumo sem repetição;
  - ação principal destacada.
- **HUD:**
  - painel do jogador compacto com retrato pintado;
  - nome do chefe em placa e fase em selo;
  - legenda de fala com largura pelo texto;
  - aviso de interação centrado;
  - zoom do minimapa fora do anel;
  - setas de aliado com zona proibida sobre a barra e os painéis;
  - inventário com tinta escura sobre o papel.
- **Loja e passe:**
  - aba ativa evidente;
  - cartões com nome, preço e estado com símbolo;
  - compra em botão grande;
  - preço final destacado;
  - prévia sobre a praia pintada;
  - barra do passe com trilho;
  - medalhas com estado escrito;
  - painel do prêmio do patamar.
- **Ainda aberto:**
  - a aparência e a afinidade de Aria (Vendaval), Bram (Maré) e Íris (Brasa) foram aprovadas pelo criador (capítulo 03);
  - os estilos da loja não seguem o alto contraste;
  - a 150% a barra do chefe fica estreita.

Efeitos visuais no jogo:
- Os 43 efeitos em aquarela estão em `game/art/vfx/flipbooks`.
- O tocador fica em `client/render/render_vfx.gd`. Efeitos de chão vão deitados, e os outros ficam virados para a câmera, sempre em mistura normal.
- Perigo, tempo, eco, altar, sino e golpes disparam sozinhos.
- Técnicas, estados, inimigos e coleta têm API pronta (`RenderVfx.play_ability`, `AudioDirector.play_ability`), mas esperam sinais que o EventBus ainda não tem.

Pendências • conferir contraste do texto sobre o papel, testar a escala de 150% e substituir a área de prévia da loja por imagens dos cosméticos.

## Feedback por evento

| Evento | Imagem | Som e legenda |
|---|---|---|
| Eco pronto | Duas espirais completas | Dois estalos de vidro |
| Eco usado | Silhueta com atraso e trilha de pontos | Arpejo invertido e “Eco ativo” |
| Corrida do Cervo | Faixa hachurada preenchendo até a borda | Casco e “Investida” |
| Altar ligado | Coluna de água e espiral permanente | Nota ascendente e contador |
| Eco pisa a placa no tempo certo | A placa acende em ciano | Dois toques baixinhos do sino, para o ouvido aprender a janela |
| Chefe acalmado | O ponto claro do corpo se apaga devagar, e o objetivo vira o gesto final | Motivo do sino em uma voz e "Acalmado" |
| Sino tocado | Anel de som que lava a aquarela: a cor volta no chão, depois na água, depois no céu (capítulo 07) | Motivo do sino inteiro e o nome do sino |
| Vitória | Dissolver sombra, abrir luz quente | Acorde de sino e nome do final |

Manter a área de dano acima da decoração. Limitar partículas dos aliados a metade quando três efeitos coincidirem. Nunca ocultar sinais de perigo. Todo cosmético herda duração, origem e limites do efeito padrão.

## Trilha adaptativa

Clima geral leve, suave e de paz, pedido pelo criador em 13/12/2026: harmonia consonante, dinâmica baixa, melodias com respiro e instrumentos delicados (harpa, piano suave, cordas em legato, flauta, glockenspiel discreto). O motivo do sino volta em todas as faixas. Combate e perigo sobem a tensão com mais camadas e movimento, nunca com tambores pesados, dissonância áspera ou volume alto. Os efeitos sonoros seguem o mesmo clima: macios, quentes e sem estridência.

Porto em 92 BPM com cordas dedilhadas e flauta. Templo em 84 com gotas e piano. Chefe em torno de 112 com percussão macia, cordas em movimento e harpa, mais intenso que a exploração sem ficar agressivo. Gerar três camadas sincronizadas de 16 compassos por ambiente. Mudar na virada do compasso entre exploração, alerta e combate. No toque final, silenciar percussão e sustentar a nota do terceiro altar.

Oferecer controles independentes de música, voz e efeitos, legendas com direção, redução de flashes, tremor zero, escala de 80 a 150%, alto contraste, alternância para segurar e remapeamento. Testar textos longos, teclado sem mouse nos menus e leitura sem áudio.

## Retratos de diálogo

Tela de diálogo (13/12/2026): retrato grande em busto à esquerda, cortado pela borda de baixo; placa do nome em tinta índigo, inclinada sobre a base do retrato; faixa de papel rasgado embaixo com o texto letra por letra; escolhas à direita do retrato, a escolha em foco em papel quente com borda de eco; fundo escurecido para o índigo e desfocado. Código em `game/client/dialogue/`, peças da forja em `source/ui/dialogo` (copiadas para `game/art/ui/dialogo`).

Os retratos são pintados à mão pelo criador. Até chegarem, o jogo usa rascunhos (silhueta em aquarela com a inicial) já no tamanho e no caminho finais. Trocar é só substituir o PNG, sem mexer em código.

**Arquivo**

- 1024 × 1280 px, proporção 4:5, um personagem por arquivo.
- PNG RGBA com fundo transparente, sRGB, 8 bits por canal, sem perfil de cor embutido.
- Sem sombra projetada nem moldura: a tela desenha o resto. Pode ter o traço fino sépia da aquarela no contorno, nunca contorno preto.
- Tamanho escolhido pela tela: a 1920 × 1080 o retrato aparece com 648 px de altura (60% da tela); na escala de interface de 150% chega a 810 px. O arquivo de 1280 px cobre os dois com folga e não perde nitidez. Proporção diferente é recortada pelo centro.

**Enquadramento** (ver `game/art/ui/dialogo/guia_retrato.png`, no mesmo tamanho, com as zonas marcadas)

```
y    0 ┌──────────────────────────┐
y   77 │ topo da cabeça abaixo    │  margem de 6% (adereços podem subir até 2%)
y  384 │- - linha dos olhos - - - │  30% da altura
       │  busto frontal, olhar    │  margem lateral de 6% (61 px)
       │  direto para o jogador   │
y  760 ├──────────────────────────┤
       │  placa do nome cobre     │  sem rosto, mãos ou detalhe importante
y  950 ├──────────────────────────┤
y 1088 ├──────────────────────────┤
       │  fora da tela: cortado   │  o busto continua até a borda, sem fade
y 1280 └──────────────────────────┘
```

- Busto da cintura alta para cima, ombros e rosto de frente, olhar direto para o jogador. A faixa de texto passa por trás do retrato, então nada do retrato fica escondido por ela; só a placa do nome cobre a faixa entre y 760 e 950.
- Inimigos e chefes seguem o mesmo enquadramento. Criaturas sem busto humano ocupam a mesma caixa, com a cabeça perto da linha dos olhos.

**Estilo** • aquarela sobre papel conforme o capítulo 07: aguada contida, grão de papel, pigmento acumulado na borda, traço fino sépia, sombra em dois patamares com índigo diluído, sem preto puro. As cinco cores de cada pessoa vêm do capítulo 03. Fundo transparente, sem papel atrás da figura.

**Pastas e nomes**

| Falante | Caminho |
|---|---|
| NPC | `game/client/dialogue/portraits/npc/<id>.png` |
| Inimigo ou chefe | `game/client/dialogue/portraits/mob/<id>.png` |
| Expressão (opcional) | `…/<tipo>/<id>_<expressão>.png`, ex. `iara_feliz.png`, `iara_bravo.png` |

O `<id>` é o `npc_id` do arquivo de diálogo em minúsculas, sem acento nem espaço. Cada fala pode trazer `"expression": "bravo"`; sem o arquivo da expressão, o jogo usa o neutro `<id>.png`; sem o neutro, mostra o provisório genérico com a inicial, sem erro. Uma fala dita por outro falante usa `"speaker_id"` e `"speaker_kind": "npc" | "mob"`. Nenhuma fala usa expressão hoje, então só o neutro é necessário.

**Retratos necessários hoje**

| Personagem | Caminho | Situação |
|---|---|---|
| Iara | `game/client/dialogue/portraits/npc/iara.png` | rascunho |
| Nilo | `game/client/dialogue/portraits/npc/nilo.png` | rascunho |
| Sálvia | `game/client/dialogue/portraits/npc/salvia.png` | rascunho |
| Tain | `game/client/dialogue/portraits/npc/tain.png` | rascunho |

Nenhum inimigo fala nos dados atuais. O primeiro que falar entra em `portraits/mob/`. Depois de soltar um PNG novo, abrir o projeto no editor (ou rodar `--import`) para a Godot importar o arquivo; numa execução de desenvolvimento o jogo também lê o PNG ainda não importado.
