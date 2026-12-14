# Combate, controles e tempo

Câmera vista de cima, com os modos descritos em [Câmera](#câmera). WASD relativo à tela, cursor projetado no chão. Clique esquerdo encadeia três pulsos de 0,8 / 0,9 / 1,3 vezes o poder a cada 0,4 s. Direito mantém guarda frontal de 120°, reduz 60% do dano e consome 20 de vigor por segundo. Shift rola 4 m em 0,3 s com 0,18 s de invulnerabilidade por 30 de vigor. Espaço pula e Ctrl dá o dash (ver [Movimento de combate](#movimento-de-combate)). Movimento de 5,5 m/s. E interage. Q, R, F e C usam técnicas. T desperta. V ativa o eco. Tab abre inventário sem pausar o grupo. Remapeamento disponível. Os atalhos das artes são ilustrativos.

Base de nível 1 • 300 PV, 50 de poder, 100 mana, 100 vigor. Mana recupera 6/s, vigor 18/s após 1 s de repouso. Dano final arredondado = poder × coeficiente × 100 / (100 + defesa). Defesa mínima zero. Exemplo com poder 50, coeficiente 2 e defesa 25 resulta em 80 PV. Sem crítico no primeiro teste.

## Movimento de combate

O personagem pula, rola, dá o dash e encadeia o básico. O servidor decide tudo. O cliente prevê com a mesma simulação (`CharacterSim`), então a tecla responde no mesmo quadro e a reconciliação continua valendo. Todos os números ficam em `GameConst`, bloco Movimento. São hipóteses para o primeiro teste.

### Teclas padrão

Todas podem ser trocadas em Opções › Controles.

| Tecla | Ação |
|---|---|
| Espaço | Pulo |
| Shift | Rolamento (esquiva) |
| Ctrl, ou dois toques na mesma direção em até 0,25 s | Dash |
| Clique esquerdo | Básico em corrente de três golpes |
| Clique direito | Guarda |

### Números

| Movimento | Números | Custo e recarga | Proteção |
|---|---|---|---|
| Rolamento | 4 m em 0,3 s (13,3 m/s) | 30 de vigor | Invulnerável nos primeiros 0,18 s |
| Dash | 3,5 m em 0,2 s (17,5 m/s) | Sem vigor. 2 cargas, cada uma volta em 1,6 s, uma de cada vez | Nenhuma |
| Pulo | Altura de 1,0 m, gravidade de 26 m/s², cerca de 0,55 s no ar | Grátis | Passa por cima de perigo rasteiro enquanto estiver a 0,3 m ou mais do chão (cerca de 0,46 s) |
| Básico | Pulsos de 0,8, 0,9 e 1,3 vezes o poder a cada 0,4 s. A corrente volta ao primeiro golpe depois de 1,0 s sem golpear | — | — |

**Detalhes do básico.** Cada golpe vira o personagem para a mira e dá um passo curto à frente: 0,3 m, 0,3 m e 0,6 m, em 0,1 s. Durante os 0,28 s do golpe, o personagem anda a 35% da velocidade.

**Detalhes da sensação** (só na apresentação):

| Efeito | Golpes 1 e 2 | Golpe 3 |
|---|---|---|
| Pausa no impacto | 0,06 s | 0,10 s |
| Tremor de câmera (trauma) | 0,2 | 0,3 |

O tremor é multiplicado pela opção Tremor de câmera, e zero desliga. O alvo recua com uma leve inclinação de 0,2 rad (0,34 rad no golpe 3) e volta em 0,28 s.

**Entrada antecipada.** Pulo, dash e rolamento apertados um pouco cedo esperam até 4 passos (0,13 s) pelo momento em que podem sair. Os três têm prioridade sobre a guarda segurada.

### Regras

- **Rolamento.** Cancela o dash, o golpe em andamento e a recuperação do básico. Vale também no ar. Sem vigor, não sai: o anel de vigor pisca em âmbar e toca um som curto.
- **Dash.** Serve para reposicionar e não protege. Sai na direção do movimento, ou para a frente se não houver direção. Funciona no ar: segura a altura enquanto dura e depois o personagem cai. Sem carga, não sai e o anel pisca. Não pode começar no meio de um rolamento.
- **Pulo.** Só sai do chão. Não sai no meio de um rolamento ou de um dash. No ar, o personagem anda na velocidade normal e não pode usar a guarda. A posição lógica continua no piso: placas, eco e alcance não mudam. A altura vai à parte, em `CharacterSim.height`.
- **Perigos rasteiros.** Ondas do treino e anéis no chão são rasteiros. Quem estiver a 0,3 m ou mais de altura na hora do golpe passa por cima e recebe a esquiva por pulo. A regra está em `CombatantState.clears_ground_hazard()`. Cada perigo pode sair dessa regra com `"ground": false` (golpe alto, que acerta no ar).
- **Golpe durante o dash.** É permitido. O golpe só não sai durante o rolamento, a mesma regra do combate.

### Apresentação

O modelo só tem os clipes Idle, Walk e Run. Os movimentos são feitos por código, girando o corpo em volta de um pivô na cintura:

- **Rolamento:** cambalhota para a frente, com o corpo encolhido.
- **Dash:** corpo inclinado e esticado.
- **Pulo:** compressão na saída e no pouso.
- **Golpes 1 e 2:** torção do tronco.
- **Golpe 3:** giro inteiro com um pulinho.

Uma sombra redonda no piso mostra a altura do pulo. Um brilho claro aparece enquanto a esquiva protege.

**Efeitos em aquarela:**

- **Rolamento:** rastro de manchas azul-água.
- **Dash:** traços creme.
- **Pulo e pouso:** poeira de papel.
- **Golpes:** arco claro. O golpe 3 faz uma volta inteira dourada.

**Sons macios:**

- **Rolamento:** "esquiva" da forja.
- **Dash, pulo e pouso:** gerados por código, em volume baixo.
- **Golpes:** "basico-pulso" e "basico-final".
- **Acerto:** "acerto".

**Anel de vigor.** Fica no piso, em volta dos pés, e aparece só durante o gasto. O arco mostra o vigor, e os tracinhos marcam o custo de cada rolamento. Abaixo de um rolamento, o arco fica âmbar. Dois pontos mostram as cargas do dash.

## Câmera

O jogo é vista de cima. A referência de ângulo enviada pelo criador mostra a câmera alta e na diagonal, o grupo pequeno perto do centro e o chão ocupando a maior parte da tela. Em pontos marcados do cenário a câmera desce para a altura de um RPG em terceira pessoa, como na referência da vila com lago e ponte, ou fica parada num quadro fixo, como na referência da escadaria, e depois volta ao normal. A câmera se adapta ao cenário. Os números abaixo são hipóteses para o primeiro teste.

| Modo | Quando | Inclinação | Campo vertical | Distância ao avatar | Altura do avatar na tela |
|---|---|---:|---:|---:|---:|
| Vista de cima | Padrão em expedições, combate e quebra-cabeças | 55° | 40° | 16 m | 9–12% (7–9% no chefe) |
| Passeio | Porto público e trechos sem inimigos | 40° | 45° | 11 m | 13–16% |
| Cena | Zonas marcadas: chegada a uma área, mirante, ponte, praça, conversa e apresentação do chefe | 8–15° | 50° | 5–7 m, atrás e acima do ombro | 18–25% |
| Quadro fixo | Passagens como escadarias, pontes e becos do porto | 15–30°, definida no quadro | 35–45° | Fixa, a câmera não segue | 5–9% |

- Cada sala define a direção fixa da câmera, escolhida no level design para mostrar a saída e o objetivo. O jogador não gira a câmera nas expedições. WASD continua relativo à tela em todos os modos.
- A troca de modo vem de zonas de câmera colocadas no cenário. Entrar na zona leva a câmera ao modo dela em 1,2 s, com aceleração suave. Sair devolve a vista de cima no mesmo tempo.
- Quadro fixo segue a referência da escadaria enviada pelo criador. A câmera para num enquadramento composto como uma ilustração, com o cenário inteiro à vista, e o personagem percorre a passagem dentro do quadro. Ao chegar ao fim, por exemplo ao pé da escada, a zona seguinte assume e a câmera passa ao modo dela. Cada quadro guarda posição, ângulo e campo de visão próprios, ajustados à mão no cenário. Se o avatar sair da margem segura do quadro, a câmera acompanha só o necessário.
- Inimigo em alerta, aviso de perigo ou dano recebido devolve a vista de cima em 0,4 s. Passeio, Cena e Quadro fixo nunca aparecem em combate. Zonas de cena e quadros fixos só valem no porto e em salas sem inimigos.
- Cada jogador tem a própria câmera e segue o próprio avatar com suavização de 0,15 s. Aliados fora da tela aparecem como marcadores na borda.
- Na vista de cima, dissolver telhados, copas e paredes entre a câmera e os personagens. No modo Cena, mostrar fachadas, céu e horizonte pintados.
- A opção Reduzir movimento de câmera troca a viagem entre modos por um corte com fusão curta. Tremor zero continua disponível.

## Doze técnicas do lançamento

| Afinidade e técnica | Forma e resultado | Mana | Recarga |
|---|---|---:|---:|
| Maré • Arco | Cone de 6 m, 1,6× e molhado por 4 s | 12 | 4 s |
| Maré • Corrente | Linha de 10 m, 1,2× e puxa pequenos 2 m | 18 | 8 s |
| Maré • Lago | Área de raio 3 m, cura 0,4× por segundo durante 4 s | 28 | 16 s |
| Maré • Cúpula | Aliados em 4 m recebem escudo 2× por 5 s | 30 | 20 s |
| Brasa • Faísca | Projétil de 12 m, 1,5× | 10 | 3 s |
| Brasa • Rastro | Avanço de 5 m, deixa fogo 0,5×/s por 3 s | 18 | 9 s |
| Brasa • Fornalha | Círculo de 3 m, 2,6× após 0,8 s | 24 | 12 s |
| Brasa • Estopim | Marca alvo a 8 m, explode em 3 s por 3× | 30 | 18 s |
| Vendaval • Lâmina | Linha de 9 m, 1,4× perfurante | 10 | 4 s |
| Vendaval • Salto | Avanço de 6 m, próxima técnica em 3 s ganha 20% | 16 | 8 s |
| Vendaval • Vórtice | Raio 3 m, agrupa pequenos, 1,8× | 22 | 12 s |
| Vendaval • Monção | Cone de 8 m, três ondas de 1× | 30 | 18 s |

Uma técnica de Brasa em alvo molhado consome a marca e gera vapor de 0,6× em raio de 2 m uma vez por alvo a cada 4 s. Chefes resistem a deslocamento. Escudos iguais mantêm o maior valor. Cura usa poder sem defesa. Alvo inválido antes do lançamento não consome recurso. Esquiva cancela a recuperação do básico. O servidor confirma alcance, custos, recarga e colisão.

## Eco pessoal

1. O servidor guarda quatro segundos de posição, orientação e contato com placas em uma janela circular. O HUD acende V quando há histórico e uma posição segura.
2. Ao ativar, gastar uma das duas cargas da sala e reposicionar o usuário no início do trecho. Se o ponto está bloqueado, procurar o primeiro ponto válido no trecho com pelo menos 1 s restante. Se nenhum servir, negar sem custo.
3. A silhueta azul repete o trecho até o fim. Pode pressionar placas marcadas com espiral. Não ataca, revive, recolhe itens, aciona o sino ou gera outro eco. Só um eco ativo por pessoa.
4. Preservar vida, mana, vigor, recargas, inimigos, saque, relógio e aliados. Repor cargas ao entrar numa nova sala ou reiniciar um desafio. A placa de treino recarrega quando a grade fecha. Remover ecos ao trocar de sala.

**Exemplo de teste.** Segure a placa por 4 s, use V e corra os 12 m até a grade em cerca de 2,2 s. Ao cruzar, a trava abre para todos. Uma falha retorna o jogador à borda. A ponte se recompõe por animação de cenário acionada pela trava.

## Combos por afinidade

Cada afinidade tem a sua corrente de golpes básicos, um golpe no ar, um golpe de dash e um contra-golpe. Os números vêm de `game/shared/data/combos/<afinidade>.json`, que o servidor e a previsão do cliente leem. O dano de cada golpe é `dano = poder × coeficiente × 100 / (100 + defesa)`. O DPS de cada corrente fica em 2,4 (dentro de 10% entre as três afinidades), e o teste `test_combo_data` prova isso.

Regras comuns: contra-golpe vale por 0,5 s depois de uma esquiva de verdade; o golpe logo após o dash vale por 0,35 s; uma técnica usada dentro da janela do combo corta 0,12 s da recuperação do básico e dá +10% de dano no próximo golpe. Nenhuma das doze técnicas muda.

### Vendaval (Aria)

| Golpe | Clipe | Tempo (s) | Coef. | Forma | Avanço (m) | Efeito |
|---|---|---|---|---|---|---|
| 1 | `vendaval_golpe_1` | 0.25 | 0.65 | cone 2.8 m, 100° | 0.25 | - |
| 2 | `vendaval_golpe_2` | 0.25 | 0.7 | cone 2.8 m, 100° | 0.25 | - |
| 3 | `vendaval_golpe_3` | 0.25 | 0.75 | cone 3.0 m, 110° | 0.3 | - |
| 4 | `vendaval_golpe_4` | 0.5 | 0.9 | linha 3.6 m, largura 1.2 m | 0.4 | empurra 1.5 m |
| Ar | `vendaval_aereo` | 0.45 | 0.8 | cone 2.6 m, 140° | 0.2 | - |
| Dash | `vendaval_dash_golpe` | 0.4 | 0.9 | linha 3.2 m, largura 1.4 m | 0.5 | - |
| Contra | `vendaval_contra` | 0.4 | 1.2 | cone 3.0 m, 120° | 0.3 | empurra 1.0 m |

### Maré (Bram)

| Golpe | Clipe | Tempo (s) | Coef. | Forma | Avanço (m) | Efeito |
|---|---|---|---|---|---|---|
| 1 | `mare_golpe_1` | 0.6 | 1.35 | cone 3.0 m, 140° | 0.2 | - |
| 2 | `mare_golpe_2` | 0.6 | 1.45 | cone 3.0 m, 140° | 0.2 | - |
| 3 | `mare_golpe_3` | 0.9 | 2.24 | círculo de raio 3.4 m, 1.6 m à frente | 0.5 | molhado 4.0 s |
| Ar | `mare_aereo` | 0.6 | 1.2 | círculo de raio 2.2 m, 0.0 m à frente | 0.0 | - |
| Dash | `mare_dash_golpe` | 0.6 | 1.4 | cone 3.0 m, 120° | 0.6 | molhado 2.0 s |
| Contra | `mare_contra` | 0.7 | 1.8 | círculo de raio 3.0 m, 1.2 m à frente | 0.0 | molhado 4.0 s |

### Brasa (Íris)

| Golpe | Clipe | Tempo (s) | Coef. | Forma | Avanço (m) | Efeito |
|---|---|---|---|---|---|---|
| 1 | `brasa_golpe_1` | 0.4 | 0.8 | cone 2.6 m, 90° | 0.3 | - |
| 2 | `brasa_golpe_2` | 0.4 | 0.9 | cone 2.6 m, 90° | 0.3 | - |
| 3 | `brasa_golpe_3` | 0.4 | 1.0 | cone 2.8 m, 90° | 0.35 | - |
| 4 | `brasa_golpe_4` | 0.6 | 0.82 | círculo de raio 1.8 m, 1.0 m à frente | 0.4 | marca 3.0 s |
| Ar | `brasa_aereo` | 0.45 | 0.9 | cone 2.4 m, 120° | 0.2 | - |
| Dash | `brasa_dash_golpe` | 0.45 | 1.0 | cone 2.8 m, 90° | 0.4 | marca 2.0 s |
| Contra | `brasa_contra` | 0.5 | 1.3 | cone 2.8 m, 120° | 0.3 | marca 3.0 s |

