# Cena de teste (tests/cenas)

Cena padrão para mostrar, testar e gravar mecânicas. Não é a cena de produção: a produção continua em `main.tscn`.

## Como rodar

    godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=<nome> [--personagem=aria|bram|iris]

Cenários: `treino`, `movimento`, `templo`, `dialogo`, `ponte`, `sino`, `narrador`, `chefe_cervo`, `chefe_garca`, `chefe_guardiao`, `anil_objetos`. Sem `--cenario`, roda `treino`.

Gravar (só a cena de teste, pela ferramenta da casa):

    game/tools/gravar_cena.sh <frente> res://tests/cenas/cena_teste.tscn <segundos> "<texto>" -- --cenario=<nome>

## O que a cena tem

- Servidor solo e cliente do jogo (herda `main.gd`): mesmo HUD, diálogo, efeitos e missões.
- Chão neutro com grade leve no lugar do piso de produção. A sala de prova fica (a placa e o portão vêm dela).
- `--personagem` escolhe a afinidade do solo (Aria = Vendaval, Bram = Maré, Íris = Brasa).
- O Cervo da Maré aparece com o modelo animado `art/models/cervo/MOB_CervoMare.glb` (só aqui; a produção ainda usa o corpo provisório). O `CervoModelView` escolhe o clipe pelos eventos do servidor: aviso de investida, chifrada e anel, corrida, tranco, atordoado e libertação.
- No cenário `bestiario`, todos os dez adversários do bestiário (Água-viva, Enguia, Vigia Oco, Eco Perdido, Musgo Vivo, Gaivota de Vidro, Caramujo, Caranguejo Coral, Sineiro Vazio, Garça de Cinza) e o Siri de Sal (no fim da fila) aparecem com os modelos animados de `art/models/` (só aqui). O `MobModelView` toca parado/andar e, pelos eventos da IA, ataque (esticado até o fim do aviso), cura (Musgo; o Sineiro toca o próprio sino na canalização), pouso (Garça), dano e morte.
- O cenário `anil_objetos` mostra a Anil (narradora; ciclo parado → falar → andar ida e volta) e, em pedestais que giram, a Bússola da Iara e o Sino Mudo. Só mostruário: não mexe em missão nem diálogo.
- A cada segundo, o servidor imprime uma linha `[estado]` (ponte atravessada, arena, M04, M05), e o roteiro imprime `[roteiro] t=... pos=...`. Os dois servem para a verificação headless.

## Como acrescentar um cenário

1. Crie `tests/cenas/cenarios/<nome>.gd` estendendo `CenaCenario`.
2. Sobrescreva o que precisar:
   - `server_ready(cena)`: servidor pronto, antes de o personagem entrar. Use para pôr missões ou sala no estado inicial (`cena._server.session.player_joined` com `CONNECT_ONE_SHOT`). `complete_m03(cena, pid)` já faz M01 a M03.
   - `build(cena)`: cliente pronto. O roteiro vai em `cena.run_script([...])`.
3. Rode com `--cenario=<nome>`.

Passos de roteiro (um por item do array):

| Passo | Efeito |
|---|---|
| `{"walk": Vector3}` | anda até o ponto (chão, xz) |
| `{"press": "interact"}` / `"echo"` / `"ability_q"` ... | uma intenção |
| `{"dodge": Vector2}` | esquiva (rolamento, Shift) na direção |
| `{"dash": Vector2}` | dash (Ctrl) na direção; `Vector2.ZERO` = para a frente |
| `{"jump": Vector2}` | pulo (Espaço), andando na direção no mesmo passo |
| `{"until": Callable}` | fica parado até a função devolver true (ex.: fim de um aviso de perigo no servidor) |
| `{"attack": Vector3}` | golpe básico com mira |
| `{"wait": segundos}` | fica parado |
| `{"talk": true}` | conversa com a Iara |
| `{"log": "texto"}` | escreve no log |

O roteiro só produz entradas. Quem decide é o servidor.

## Cenários

- `treino`: porta, esquiva, golpe no alvo, placa com eco (roteiro do treino).
- `movimento`: circuito do movimento de combate na sala de treino. Pulo sobre o anel e sobre a faixa da onda, rolamento através do cone (invulnerável), dois dash seguidos (as cargas somem e voltam no anel de vigor) e duas correntes de três golpes no boneco (pausa no impacto, recuo, tremor suave). Log `[movimento]` com cada ação prevista e cada resultado do servidor.
- `templo`: Iara, expedição, placa, três altares, sino trancado (roteiro do templo).
- `dialogo`: chega perto da Iara e conversa.
- `ponte`: M01 a M03 feitos pelo servidor. Entra na ponte, vai além de z 16, volta à porta de saída, aperta V na sala de prova; o eco cruza a ponte. Depois entra na arena e troca golpes com o Cervo.
- `sino`: M01 a M04 feitos, expedição começada, solo no templo. Segura E no sino por 2 s: M05 completa.
- `chefe_cervo`: arena do Cervo da Maré (`world/arenas/cervo_da_mare.tscn`) no lugar da apresentação provisória. Roteiro da ponte e luta com o Cervo no servidor do capítulo 3.
- `chefe_garca`: arena da Garça de Cinza (`world/arenas/garca_de_cinza.tscn`). Demonstração: válvulas, fumaça que bloqueia o dano, leque e pouso. Dano de demonstração, sem golpe no jogador.
- `chefe_guardiao`: arena do Guardião do Eclipse (`world/arenas/guardiao_eclipse.tscn`). Demonstração: espelho depois de um avanço, anel com duas placas, sineiros na fase 3. Dano de demonstração.
- `narrador`: prólogo (tela preta, som de mar, narração de Anil com E, aguada das bordas até o papel, cartão do Capítulo 1), depois a abertura do capítulo 1 e o cartão do capítulo 2. Dispara tudo pelo EventBus (`prologue_requested`, `narration_requested`, `chapter_card_requested`). O driver aperta E sozinho quando a legenda termina de escrever.

## Elenco

Use `--cenario=elenco` para revisar Iara, Nilo, Tain e Sálvia em repouso. O cenário verifica escala, esqueleto e movimento da cabeça. O rig provisório de Nilo exige revisão antes de receber novas animações.

## Quebra-cabeças e encontros (frente Puzzles)

Cada cenário abaixo demonstra um componente de `server/integration/` (puzzle_*, encounter_*) com a apresentação de `world/components/` (puzzle_view, encounter_view). Os eventos do servidor passam pela apresentação; a regra fica no componente.

| Cenário | Ilha · puzzle ou encontro |
|---|---|
| `puzzle_grade_dupla` | Cais · C2 (placa dupla, eco na A) |
| `puzzle_corda_sino` | Sino · S1 (placa dupla, corda e sino) |
| `puzzle_tabuas_ponte` | Ponte · B1 (plataforma de eco, regra any) |
| `puzzle_concha_que_fala` | Costa · K1 (três conchas do sino e uma opcional) |
| `puzzle_sequencia_faces` | Templo · T2 (ordem de pedras, erro reinicia) |
| `puzzle_portoes_falesias` | Falésias · L1 (três placas duplas) |
| `puzzle_vento_arco` | Falésias · L2 (corrente de vento, corpo de teste) |
| `puzzle_viga_forja` | Forja · G2 (plataforma de eco, regra echo) |
| `encontro_cais`, `encontro_templo`, `encontro_ponte`, `encontro_costa`, `encontro_falesias`, `encontro_forja` | Encontros da ilha, montados de `shared/data/encounters/<ilha>.json` |

Bases: `puzzle_cenario.gd` (PuzzleCenario) e `encontro_cenario.gd` (EncontroCenario). Os cenários de encontro têm uma `timeline()` com `evento:<nome>` (dispara o gatilho) e `acalmar:<encontro>` (leva o encontro a zero PV, o papel do Combate na demonstração).

Passo novo no roteiro: `{"do": Callable}` chama uma ação no meio da caminhada (por exemplo, apertar E numa concha) e segue sem gastar tempo.

Na cena de teste, a grade e a placa reais da sala de prova ficam em x = +6 e x = -6: os layouts dos cenários ficam em |x| ≤ 4 para não serem bloqueados.

### Ritmo de combate

Execute `godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=ritmo` na raiz. A câmera lateral mostra a guarda, dois combos de três golpes, esquivas, avanços e salto. Confira no console os eventos hit, guarded e dodged. A distância inicial deixa espaço para o avanço do último golpe. O cenário envia comandos programados. Para testar a repetição manual na partida, mantenha o botão esquerdo pressionado e solte para interromper.

## Estudo do Kena e cenários v2 (14/12/2026)

Mudanças 18 a 23 do 14-Roteiro e regras de "Guiar o olhar e mostrar a cura" do 07-Arte. Cada uma tem cenário próprio:

| Cenário | O que mostra |
|---|---|
| `sino_lavagem` | O mundo começa sem cor, sob um véu de papel. Segurar E no sino faz um anel sair do bronze: a cor volta no chão, depois na água, depois no céu. Além do raio da ilha fica um véu fraco: o que falta fica no horizonte (`RenderBellWash`) |
| `quadros_ilhas` | Marcos de horizonte das cinco ilhas e o quadro fixo de cada uma. O próximo destino aparece no terço de cima, com luz dourada. Mostra o antes (véu) e o depois (lavagem) no mesmo enquadramento. Com janela, grava `Producao/Arte/Cenarios/quadros/` |
| `cenarios_v2` | O arquipélago de produção (só lido) com as peças remodeladas no Blender (`art/world/cenario_v2/`) no lugar da blocagem. Câmera de jogo e quadro fixo por ilha, antes e depois. Com janela, grava `Producao/Arte/Cenarios/v2/jogo/` |
| `eco_dica` | A dica do V aparece perto da placa e some ao se afastar. Quando o eco pisa a placa, ela pulsa e toca dois sinos |
| `chefe_cervo`, `chefe_garca` | Ao zerar os PV, o chefe acalma em vez de ser derrotado. O objetivo vira "Soltar a máscara" ou "Limpar a cinza do peito", e o jogador segura E por 2,5 s perto dele. No Cervo, a água rasa sobe na fase do anel, deixando seca só a placa lateral, e uma linha de maré desenha a arena |
| `puzzle_concha_guardada` | Costa · K2b: uma concha opcional da piscina, atrás de uma grade de eco |
| `epilogo_conchas` | Os donos das conchas achadas esperam no porto. A frase de cada um aparece em legenda quando o jogador chega perto |
| `refazer_eco` | A sala do treino refeita com meta de passos, nunca de tempo: "Refazer com o eco · passos N/meta" |
| `gestos_ari` | Vitrine dos 12 clipes de gesto e movimento da Ari (`art/models/ari/Ari_gestos.glb`, feitos no Higgsfield) |
