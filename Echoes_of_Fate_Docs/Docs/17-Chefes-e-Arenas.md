# Chefes e arenas • blocagem da luta

Versão 0.3 · 14/12/2026 · Blocagem na cena de teste (`game/tests/cenas`). A ligação com a ilha de produção fica para outra frente. Regra: combate só na cena de teste (CONTRATOS, regra 10).

A história e as falas estão nos capítulos [13](13-Historia.md) e [15](15-Dialogos-Narracao.md). Este capítulo trata da luta: onde acontece, o que muda e como se termina.

## Lista de chefes da campanha

| Chefe | Capítulo | Lugar | Situação |
|---|---|---|---|
| Cervo da Maré | 3 · A ponte e o Cervo | Ponte e arena da Maré | IA e servidor já existem. Arena blocada agora |
| Garça de Cinza | 9 · A Garça e o segundo sino | Ninho no alto das Falésias | IA já existe. Arena blocada agora |
| Guardião do Eclipse | 13 · O terceiro toque | Alto da Torre do Horizonte | Proposta do roteiro. IA nova e arena blocada agora |

**Atos sem chefe.** Os capítulos 1, 2, 5, 6, 7, 8, 10, 11 e 12 não têm luta de chefe. O roteiro os trata como encontros, exploração ou conversa. A Forja Baixa (capítulo 8) é uma escolha entre o Arquivo e os Moldes, sem chefe por desenho. Cada ato já termina com um chefe (Maré, Cinza e Vento).

**Chefes novos propostos: nenhum.** O limite de dois não precisou ser usado, porque nenhum ato importante ficou sem a luta que o fecha.

## Regras comuns das arenas

- Cada arena é uma cena em `game/world/arenas/<chefe>.tscn`, feita de primitivas (caixas e cilindros) com colisão em toda peça sólida.
- Marcadores fixos, lidos pelos cenários: `Entrada`, `Chefe`, a câmera (`CameraCena` ou `CameraQuadro`, com `mira` no metadado) e os pontos de cada mecânica.
- Metadado `leitura` na raiz: o que a arena faz diferente das outras (`eco_e_agua`, `verticalidade`, `terreno_que_muda`).
- A Garça e o Guardião cabem em 22 × 15 m, dentro da sala de prova de 24 × 16 m, que é onde a cena de teste deixa o jogador andar. O Cervo segue `GameConst.CERVO_BOUNDS` do servidor (z 8 a 40).
- Cenários de cada luta em `game/tests/cenas/cenarios/chefe_<nome>.gd`, com o helper `game/tests/cenas/chefe_demo.gd`.

## Chefe 1 • Cervo da Maré

**Arena** (`world/arenas/cervo_da_mare.tscn`). Coordenadas do servidor, em metros, vistas de cima:

```
 x     -8         -2   0   2          8
 z  8  ┌──────────┬────┬────┬──────────┐   sala de prova (parede norte em z 8)
        │  água    │ ponte  │   água    │   ponte: x -2..2, z 8..16 (CERVO_BRIDGE_*)
 z 16  ├──────────┴────────┴──────────┤   chegada além de z 16
        │                              │
 z 24  │ [P]                          │   placa lateral em (-5, 24) (CERVO_PLATE_POS)
        │                              │
 z 30  │             C                │   Cervo em (0, 30) (CERVO_BOSS_START)
        │                              │
 z 40  └──────────────────────────────┘   muro sul
```

**Mecânica que torna a luta única: o eco na placa.** A água nos dois lados obriga a ponte. O anel do Cervo (fase 2 em diante) é interrompido quando o eco ou uma pessoa ocupa a placa lateral. Cada luta usa um recurso do lugar; esta usa o eco.

**Fases** (IA existente, sem mudança):

| Fase | Vida | Golpes |
|---|---|---|
| 1 | acima de 65% | investida de 12 m (65), chifrada de 90° (45) |
| 2 | 65% ou menos | ciclo da fase 1 e anel a cada 15 s (55). Placa interrompe |
| 3 | abaixo de 30% | duas investidas seguidas |

**Duração.** O capítulo 3 inteiro tem 14 min no roteiro, com a travessia. A luta sozinha ainda não foi medida. Hipótese para o primeiro teste: 4 a 5 min.

**Ao acalmar.** A cabeça abaixa, as galhadas voltam ao azul e a máscara de sal cai. Anel de bronze da Ordem gravado na máscara. O caminho para o sino fica dourado. O Cervo é acalmado, nunca morto (evento `liberation` do servidor).

**Ligação.** Não há mudança na IA nem no `CervoSystem`. O cenário `chefe_cervo` usa o roteiro da ponte e troca o chão provisório da apresentação pela arena.

## Chefe 2 • Garça de Cinza

**Arena** (`world/arenas/garca_de_cinza.tscn`). Vista de cima. A Garça fica no alto do ninho e as válvulas no chão, longe dele:

```
 x    -11              0               11
 z 7.5 ┌───────────────────────────────────┐
       │ P    [Entrada (-3, 6)]        P   │   P = pilar de pedra (altura 6 m)
       │        ▲ rampa (sobe 2,5 m)       │
   4   │      ╭───────────────╮           │   ninho: cilindro de raio 4, topo em 2,5
       │      │  ◉ sino (0,-2.5)│          │   Garça começa em (0, -1)
   0   │ V1 ✕ │               │       ✕ V2 │   válvulas no chão: (-7, -4) e (7, 4)
  -4   │      ╰───────────────╯           │
 -7.5  │ P                             P  │
       └───────────────────────────────────┘
       abismo abaixo do patamar (y -7)
```

**Mecânica que torna a luta única: a verticalidade.** A Garça fica no alto e a fumaça bloqueia o dano abaixo de metade da vida. Para dissipar a fumaça, alguém precisa descer a rampa e segurar cada válvula por 2 s, a 6 m. A luta sai do alto e vai para o chão e volta.

**Fases** (IA existente, sem mudança):

| Estado | Regra |
|---|---|
| Vida acima de 50% | leque de cinzas (cone de 70°, 60 de dano, aviso de 1,4 s) e pouso (círculo de 3 m, 80 de dano, aviso de 2 s), alternados |
| Vida de 50% para baixo | o mesmo ciclo, com fumaça: dano bloqueado até as duas válvulas abertas |

**Duração.** O capítulo 9 tem 13 min no roteiro, com o baú opcional. A luta sozinha não foi medida. Hipótese: 4 a 5 min.

**Ao acalmar.** A Garça levanta voo, as cinzas se abrem e as Ilhas Suspensas e a Torre aparecem ao longe (roteiro, capítulo 9). O baú do ninho (S03) continua opcional.

**Ligação.** Não há mudança na IA. A rampa é só visual nesta cena: o servidor de teste anda no plano, então o jogador não sobe a rampa de verdade. Subir a rampa é trabalho da produção.

## Chefe 3 • Guardião do Eclipse (novo)

**Arena** (`world/arenas/guardiao_eclipse.tscn`). Alto da Torre, com parapeito baixo e saída no sul:

```
 x   -11              0              11
 z -7.5 ┌─── parapeito norte ───────────┐
        │ |   ▌ sino do vento (0,-5.5) ▐ |  |   |: postes de sino nos cantos
   -1   │          ◯ Guardião (0, -1)    │
    2.5 │ [A]  (-5, 2.5)     [B] (5, 2.5)│   placa A e placa B (placa dupla)
    6.5 │ |                              |│
  7.5   └────── parapeito sul ───┐ ┌─────┘
                                 entrada (abertura x -1,5 a 1,5)
```

**Mecânica que torna a luta única: o espelho e a placa dupla.** O espelho repete, 1,5 s depois, o avanço do jogador: uma faixa de 8 × 2 m que começa onde o avanço começou. O anel só para com as duas placas ocupadas ao mesmo tempo (uma pessoa e o eco). O chão muda de cor a cada fase, e é a leitura visual da luta.

**Fases** (ficha `shared/data/enemies/guardiao_eclipse.json`):

| Fase | Vida | Golpes |
|---|---|---|
| 1 · Espelho | 100% a 60% | espelho (faixa de 8 × 2 m, 50 de dano, aviso de 1,5 s) e chifre de sombra (cone de 90°, 45, aviso de 1 s) |
| 2 · Três placas | 60% a 25% | a fase 1 e o anel a cada 15 s (60 de dano, aviso de 1,5 s). Interromper exige as duas placas ao mesmo tempo |
| 3 · Sineiros | 25% a 0% | a cada 20 s chama dois Sineiros Vazios (evento `summon`). Avanço duplo: duas investidas em sequência, faixa de 2,5 m, 40 de dano. Deixa 2 m livres de cada lado. O anel continua |

Vida: 4.800 solo, com escala de grupo de 65% por participante extra (4 pessoas: 14.160). Defesa 20.

**Regras e decisões de projeto:**

- **Avanço** é um deslocamento de 3 m numa janela de 0,3 s (o avanço de 4 m do jogador cabe nisso). Andar (5,5 m/s) dá 1,65 m e não conta. Um salto isolado de posição, como uma correção da previsão local, não conta. Eco não dispara o espelho.
- **Técnica** entra no espelho quando o servidor manda o campo `tecnica` (direção do lançamento) no alvo do passo. Quem lançou é o ponto da faixa.
- **Espelho em fila.** Se o chefe já está no meio de outro golpe, o espelho espera a recuperação e depois avisa com o aviso cheio de 1,5 s. Por isso o espelho não sai exatamente 1,5 s depois do avanço.
- **Anel com gatilho por borda.** Quem já estava nas duas placas quando o anel começou precisa sair e voltar para interromper.
- **Sineiros** não são criados pela IA. A IA só emite o evento `summon` com as posições. Quem cria é o cenário ou o servidor.
- **Fase 3 mantém o anel.** O roteiro não fala do anel na fase 3. Mantive, porque é uma ameaça a mais e não conflita com o avanço duplo.
- **Derrota** emite `defeated` e para tudo. A silhueta azul que fica no lugar é trabalho da apresentação, não da IA.

**Duração.** O capítulo 13 tem 11 min no roteiro, com a luta, o final e o epílogo. Hipótese para a luta: 5 a 6 min.

**Ao acalmar.** Chega a zero, se desfaz em ecos e fica a silhueta azul do prólogo, segurando a corda. O toque final depende da escolha A ou B do capítulo 13.

## Pulo contra os chefes

O pulo passa por cima de golpe rasteiro enquanto o personagem estiver a 0,3 m ou mais do chão (`GameConst.GROUND_HAZARD_CLEARANCE`, regra em [04 · Combate](04-Combate.md#movimento-de-combate)). Golpe alto ou corporal acerta quem pula. A lista de golpes rasteiros fica em `game/server/combat/ground_strikes.gd` (`GroundStrikes.KINDS`), porque a IA é de outra frente. Quem decidiu o que é rasteiro foi a blocagem deste capítulo.

| Chefe | Golpe | Pula? | Motivo |
|---|---|---|---|
| Cervo da Maré | Investida (faixa de 12 m) | Não | Atropela na altura do peito |
| Cervo da Maré | Chifrada (cone de 90°, 5 m) | Não | Galhada na altura do tronco |
| Cervo da Maré | Anel (fase 2 em diante) | Sim | Anel de sal no chão |
| Garça de Cinza | Leque de cinzas (cone de 70°, 6 m) | Não | Sopro do alto do ninho, na altura do peito |
| Garça de Cinza | Pouso (círculo de 3 m) | Sim | Onda de impacto no chão |
| Guardião do Eclipse | Espelho (faixa de 8 × 2 m) | Sim | Faixa no chão que repete o avanço |
| Guardião do Eclipse | Chifre de sombra (cone de 90°, 5 m) | Não | Golpe alto, de chifre |
| Guardião do Eclipse | Avanço duplo (faixa de 8 × 2,5 m) | Não | Investida do corpo |
| Guardião do Eclipse | Anel com placa dupla | Sim | Anel no chão |

**Ligação.** A altura do pulo vai da simulação do jogador ao combate a cada passo (`air_height`). Quando a sala reinicia, a previsão do jogador volta ao começo (`reset_combat`), como no treino.

## Cenários de teste

Todos rodam com `game/tests/cenas/cena_teste.tscn`, com `--cenario=<nome>`:

| Cenário | Arena | O que mostra |
|---|---|---|
| `chefe_cervo` | `cervo_da_mare.tscn` | travessia com eco, luta e fases do Cervo na arena blocada |
| `chefe_garca` | `garca_de_cinza.tscn` | eco nas válvulas, fumaça que bloqueia e se dissipa, leque e pouso |
| `chefe_guardiao` | `guardiao_eclipse.tscn` | espelho depois de um avanço, anel interrompido pelas duas placas, dois golpes a cada rodada com a mira no chefe e recuo |

**Os vídeos** estão em `Historico/` (um por chefe, com linha no `Historico/README.md`). Descrições e resultados estão na seção de vídeos abaixo.

## Testes

- `game/tests/chefes/test_guardiao_eclipse.gd`: fases, espelho, anel com placa dupla, sineiros, avanço duplo e derrota.
- `game/tests/chefes/test_arenas.gd`: marcadores, consistência do Cervo com o servidor, rampa da Garça chegando ao topo do ninho, válvulas no chão e área de jogo.
- `game/tests/chefes/test_cenarios.gd`: cenários carregam, arenas existem, forma de aviso desenhada.
- `game/tests/chefes/test_chefes_pulo.gd`: tabela de golpes rasteiros (ligada às fichas), pulo que passa por cima, altura copiada ao combate e reinício que zera a previsão.
- `game/tests/combat/test_training_areas.gd`: avisos da onda de treino com dados reais, aceitos pelo mapeador de áreas (anel e cone com a forma certa).
- A IA da Garça (`game/tests/ai/`) segue como estava.

## Limites desta blocagem

- A luta da Garça e do Guardião roda no servidor da cena de teste, pelo `game/server/integration/arena_fight_system.gd`. O chefe ataca com a IA da casa, golpes acertam o jogador e o jogador acerta o chefe. Morte do jogador reinicia a sala.
- Para a demonstração, a Garça e o Guardião começam com 55% de PV (atalho do cenário para chegar mais rápido à fase 2). Isso não é a regra de produção.
- O acerto do jogador depende de estar na frente do chefe, dentro do alcance do golpe básico (2,5 m, cone de 120°). O roteiro segue o Guardião ao vivo (passo `follow`, até 1,8 m dele) e mira no chefe a cada golpe. Na gravação nova do Guardião (`Historico/2026-12-14_0348_chefes_cena_teste.mp4`, 23 s) o chefe vai de 2640 a 2465 PV e o jogador de 300 a 5 PV. O vídeo termina antes da queda. Um jogador comum não aguenta a luta inteira de 55% sem guarda nem cura; o ritmo e o dano ficam para o criador decidir.
- Os sineiros são criados de verdade pelo `summon`, mas atacam só pela própria IA contra os alvos do jogador. Não há teste de combate deles na cena.
- A arena é blocagem. Não há ligação com a ilha de produção, nem com o mundo, nem com a câmera de produção.
- O Cervo é a exceção: a luta roda no servidor do capítulo 3, e o cenário só troca o chão provisório pela arena. Na cena de teste, o chefe do Cervo também é o servidor.

## O que outra frente precisa ligar

1. **Regra de produção**: tirar o atalho de 55% de PV, levar a arena para a ilha de produção e ajustar o ritmo das fases ao capítulo 13.
2. **Ajuste de mira**: o roteiro de teste não segue o Guardião; a produção precisa de um alvo travado ou de um cone mais largo, a decidir pelo design.
3. **Sineiros**: testar o combate deles contra o jogador em cena.
4. **Ligação das arenas com a ilha de produção**: o Cervo sai da arena de teste para a ilha da Arena; a Garça e o Guardião pedem a ilha do ninho e a Torre. O servidor de produção usa as posições de `GameConst`, que já batem com a arena do Cervo.
5. **Subir a rampa** do ninho da Garça na produção (altura do chão), que a cena de teste não faz.

## Registro de mudanças

- 0.1 · Primeira blocagem: três arenas, IA do Guardião do Eclipse, cenários, testes e vídeos de demonstração.
- 0.2 · Luta real no servidor da cena de teste para a Garça e o Guardião (`arena_fight_system.gd`, instalado no `MatchAssembler` em bloco próprio). Testes em `game/tests/integration/test_arena_fights.gd`. Vídeos regravados (0252 Garça, 0247 Guardião).
- 0.3 · Pulo contra os chefes (tabela acima; `ground_strikes.gd`). Cervo, Garça e Guardião copiam a altura do pulo e reiniciam a previsão do jogador ao reiniciar a sala. Cenário do Guardião: mira ao vivo, recuo e vídeo novo (0348). A onda de treino manda anel e cone no formato que o mapeador de áreas lê (antes saíam sem forma).
