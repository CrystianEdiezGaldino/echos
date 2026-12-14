# Mundo, campanha e missões

O arquipélago de Orla guarda lembranças em sinos de bronze. A cada eclipse, o mar apaga das ilhas tudo o que ninguém mais recorda. Os Cartógrafos desenham rotas para salvar viajantes. A Ordem do Horizonte quer fixar uma única versão do passado, mesmo que parte da população desapareça. Os jogadores são Retornantes, pessoas capazes de ouvir duas versões do mesmo toque.

Todo sino de Orla toca duas vezes: o primeiro toque chama a lembrança, o segundo a deixa ir. Só os Retornantes ouvem os dois. A história completa, com os segredos de Sálvia, Nilo e Tain, está no [capítulo 13](13-Historia.md). O roteiro jogável está no [capítulo 14](14-Roteiro.md).

## Três atos

Na campanha solo, os três capítulos abaixo viraram os três atos (capítulo 13). O resumo continua válido.

1. **Maré • O sino que não tocou.** No Porto das Sete Velas, falta uma badalada. A cartógrafa descobre que o guardião absorveu o som para conter uma onda. Libertá-lo salva a enseada, mas revela marcas de sabotagem.
2. **Cinza • O nome sob a lava.** Uma fundição fabrica sinos com lembranças roubadas. O Retornante escolhe evacuar o arquivo ou recuperar os moldes. Cada caminho revela uma parte da história de Sálvia.
3. **Vento • A última manhã.** Ilhas suspensas convergem na torre. O Guardião é uma gravação das escolhas descartadas. O Retornante, com Iara, Tain e Nilo, toca os três sinos em sequência. Sálvia toca o último com ele ou fica na manhã guardada. Os resgates vistos no diário definem quem aparece nos créditos.

## Roteiro jogável do Ato I

IDs do Ato I. As missões M00 e M06 a M15 e as secundárias S02 a S04 estão no capítulo 14.

| ID | Pré-requisito e ação | Conclusão e retorno |
|---|---|---|
| M01 | Novo personagem. Falar com Iara no mapa azul | Receber bússola e marcar M02 |
| M02 | Desviar, acertar o alvo, gravar a placa | Abrir grade e liberar fila. Treino repetível |
| M03 | Entrar no Templo das Marés e ativar três altares | Gravar conclusão do templo e abrir ponte |
| M04 | Cruzar a ponte com o eco e libertar o Cervo | Sino fica interativo |
| M05 | O Retornante toca o sino. Sálvia cala o segundo toque | Fim do Ato I, diário e lenço bordado. Na DLC, qualquer membro toca e a vitória é coletiva |
| S01 | Ouvir assobio na passagem lateral e soltar o barqueiro antes do sino | Barqueiro aparece no epílogo e entrega estampa única |

No protótipo, templo e ponte são salas consecutivas da mesma partida. Na campanha, também, ligadas pelo relógio do eclipse. Na DLC, o templo e a travessia podem ser repetidos separadamente. Quem concluiu M03 mantém o acesso a M04. Quem ajuda amigos recebe recompensas de repetição, sem avançar etapas que ainda não liberou.

## Falas de referência

**Iara, antes da partida** — “Desenhei essa ponte ontem. Hoje o rio passa onde ficava a minha casa.”

**Nilo, na grade** — “Pisa na pedra até ouvir dois toques. Agora volta. Viu quem ficou lá?”

**Iara, após S01** — “Meu pai voltou com o barco. E trouxe um mapa com a sua letra.”

## Continuidade online • DLC

No jogo base, o mundo é só do jogador e o diário guarda os finais vistos de forma cumulativa. O texto abaixo vale para a DLC.

O cais público permanece habitável. Incêndio, ruína e amanhecer pertencem à instância. O diário registra finais descobertos de forma cumulativa. Repetir sem resgatar Nilo não desfaz uma conquista anterior. O resumo mostra o resultado desta partida e o que mudou na conta.


## Blocagem e portões das ilhas

Frente Ilhas. A blocagem fica em `game/world/ilhas/blocagem/`: uma cena por ilha (`porto`, `templo`, `arena`, `sino`, `farol`), `pontes.tscn` e o portão (`portao_ilha.tscn`). Tudo é greybox para legibilidade de cima, não arte final. As zonas são translucentes e marcam o uso de cada área: caminho (areia, opaco), puzzle (azul), encontro (vermelho), chefe (vinho) e reserva (verde, espaço livre para puzzle ou encontro futuro). Os nós `Zonas` podem ser ocultados de uma vez.

Os marcadores ficam em `Pontos` e são `Marker3D` com os nomes abaixo. A frente de puzzles e encontros e a de chefes usam esses nomes. Os pontos seguem o chão da ilha (grupo `assentar`), e os marcos de entrada e saída têm colisão.

### Porto (cais)

| Item | Conteúdo |
|---|---|
| Caminhos | Cais ao sul, praça com casas, saída leste para a ponte 1 |
| Marcadores | `ponto_bussola` (Iara), `chegada_cais`, `puzzle_1` (treino do cais), `encontro_1` e `encontro_2` (Siris de Sal), `reserva_puzzle_2`, `saida_ponte` |
| Portão | `Portao_porto`, na ponte 1 (x 36). Abre com M02 · Treino do cais |

### Templo

| Item | Conteúdo |
|---|---|
| Caminhos | Passagem leste-oeste, da ponte 1 à ponte 2 |
| Marcadores | `entrada_ponte`, `puzzle_1` (três altares, ordem livre), `puzzle_2` (canais que giram com E), `encontro_1` (Água-viva), `encontro_2` (Musgo Vivo no segundo altar), `sino_templo`, `reserva_puzzle_3`, `saida_ponte` |
| Portão | `Portao_templo`, na ponte 2 (x 108). Abre com M03 · Templo das Marés |

### Arena

| Item | Conteúdo |
|---|---|
| Caminhos | Entrada oeste até a arena |
| Marcadores | `entrada_ponte`, `chefe_arena` (zona de chefe, Cervo da Maré), `puzzle_1` (placa lateral contra o anel), `reserva_puzzle_2`, `saida_ponte` |
| Portão | `Portao_arena`, na ponte 3 (x 180). Abre com M04 · A ponte e o Cervo |

### Sino

| Item | Conteúdo |
|---|---|
| Caminhos | Passagem ao norte da torre, da ponte 3 à ponte 4. Escadaria e porta sul da torre |
| Marcadores | `entrada_ponte`, `escadaria`, `puzzle_1` (segurar E no sino), `npc_salvia`, `reserva_puzzle_2`, `saida_ponte` |
| Portão | `Portao_sino`, na ponte 4 (x 252). Abre com M05 · O primeiro sino |

### Farol

| Item | Conteúdo |
|---|---|
| Caminhos | Entrada oeste e caminho diagonal ao cais de barco, a sudeste |
| Marcadores | `entrada_ponte`, `puzzle_1` (lâmpada da lente), `bancada_tain`, `diario_anil`, `mapa_farol`, `reserva_puzzle_2`, `saida_barco` |
| Portão | Ainda não existe. A saída do farol é de barco, para a Costa das Conchas (Ato II), que não está no mundo. Quando o cais de barco for feito, o portão vai ali e abre com M06 · A luz do farol |

### Pontes

`pontes.tscn` marca o capítulo 3 na ponte 2: `placa_ponte_2` (placa do eco), `encontro_ponte_2_gaivota` e `encontro_ponte_2_enguia_1` e `_2` (enguias nos vãos).

### Como o portão funciona

- **Cena de produção:** só geometria. `portao_ilha.tscn` tem a moldura, a folha e a colisão, e não tem script. Quatro portões ficam nas pontes, no meio de cada uma.
- **Mecânica:** `portao_ilha.gd`, ligada só na cena de teste (cenário `portao_ilha`) e nos testes de `tests/world/test_blocagem_ilhas.gd`. Ao receber `EventBus.island_completed(island_id)` com o id da própria ilha, a folha desce 2,6 m em 1,8 s e a colisão some. Ids em `GameConst.ISLAND_IDS`.
- **Barreira no servidor:** a folha fechada é um obstáculo de sala (`PortaoIlha.barreira_folha`). Ela segura o personagem no servidor e na previsão do cliente. Hoje só o cenário de teste a aplica.
- **Quem emite o sinal:** a frente de missões, ao concluir M02 a M06 (tabela acima). Até essa ligação, no jogo real nada abre o portão.
