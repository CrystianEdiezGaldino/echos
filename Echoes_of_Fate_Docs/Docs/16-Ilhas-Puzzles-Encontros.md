# Ilhas • puzzles, minijogos e encontros

Versão 0.1 · 14/12/2026 · Proposta com implementação parcial na cena de teste. Segue o roteiro do [capítulo 14](14-Roteiro.md), o bestiário do [capítulo 05](05-Expedicoes.md) e as regras de [CONTRATOS](../../game/CONTRATOS.md). Puzzles e combates ficam na cena de teste (regra 10): aqui não há mecânica na cena de produção.

## Como ler este capítulo

- **Novo** • componente criado nesta frente, com teste automatizado e cenário na cena de teste.
- **Existente** • mecânica que já está no jogo (fora desta frente). Entra só para a conta da ilha.
- **Desenho** • proposta sem componente nem cenário. Quando for implementada, usa os componentes listados.
- **Obrigatório** entra na conta de "ilha completa". **Opcional** não entra.

Durações são estimativas para o primeiro teste com jogadores novos, no mesmo critério do capítulo 14.

## Regras de puzzle (valem para todas as ilhas)

- **Calma.** Errar não castiga: nenhuma queda tira PV, nenhuma sequência termina a partida, nenhum inimigo mata. O que cai volta à última plataforma, como na expedição.
- **Eco.** O eco grava 4 s (`ECHO_SECONDS`). Um eco só conta se estiver autorizado. Regras de placa: `echo` (só o eco), `person` (só a pessoa) ou `any` (qualquer um).
- **Determinismo.** Lógica no servidor, sem aleatoriedade: o mesmo passo de simulação dá o mesmo resultado. O vento alterna por relógio fixo.
- **Resolvido é para sempre.** Puzzle resolvido não volta a fechar.

## Componentes

| Componente | Arquivo | Uso no roteiro | Estado |
|---|---|---|---|
| Regras de área | `server/integration/puzzle_rules.gd` | base de todos | Novo |
| Placa dupla | `server/integration/puzzle_double_plate.gd` | amarras, corda e sino, portões da falésia | Novo |
| Plataforma de eco | `server/integration/puzzle_echo_platform.gd` | tábuas da ponte, viga da forja | Novo |
| Corrente de vento | `server/integration/puzzle_wind_current.gd` | atalho do arco nas falésias (e Ato III) | Novo |
| Concha que fala | `server/integration/puzzle_talking_shell.gd` | conchas da costa, conchas do farol | Novo |
| Ordem de pedras | `server/integration/puzzle_sequence.gd` | faces do templo, degraus do sino | Novo |
| Diretor de encontros | `server/integration/encounter_director.gd` | encontros de todas as ilhas | Novo |
| Dados de encontro | `server/integration/encounter_data.gd`, `shared/data/encounters/*.json` | onde, quais e em que ordem | Novo |
| Conclusão de ilha | `server/integration/island_completion.gd` | sinal de "ilha completa" | Novo |
| Apresentação | `world/components/puzzle_view.gd`, `encounter_view.gd` | cores, tábuas, cápsulas com nome | Novo |

O relógio de simulação da cena de teste (`sim_ticker.gd`) só faz o tempo passar; quem decide é o componente.

## Cais (Porto das Sete Velas) • capítulo 1

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| C1 | Placa de treino | Existente (M02) | Ficar na placa até ouvir dois toques, gravar com V e cruzar a grade enquanto o eco pisa a placa | 2 min | Obrigatório |
| C2 | Grade dupla das amarras | Novo · `puzzle_grade_dupla` | Gravar o eco na amarra A (4 s); a pessoa chega à amarra B dentro desse tempo. As duas juntas abrem a grade | 1 min | Obrigatório |

Encontro: `siris_da_grade` (2 Siris de Sal), disparado por `cais_grade` quando C2 resolve. Obrigatório.

## Templo das Marés • capítulo 2

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| T1 | Três canais | Existente (M03) | Segurar E 1,5 s em cada canal, em qualquer ordem | 4 min | Obrigatório |
| T2 | Ordem das faces | Novo · `puzzle_sequencia_faces` | Três pedras, pisadas na ordem: a 3ª, depois a 1ª e por último a 2ª (a ordem é cantada no templo). Pisar fora da ordem reinicia a sequência, sem castigo | 1 min | Obrigatório |
| D1 | O assobio (desvio) | Existente (S01) | Seguir a legenda direcional, acalmar o Vigia Oco e abrir a cela de bronze | 8 min | Opcional |

Encontros: `agua_do_canal` (1 Água-viva, início); `musgo_do_altar` (1 Musgo Vivo, disparado por `altar_2` quando o segundo altar acende, cura a Água-viva ferida); `desvio_do_assobio` (1 Vigia Oco, disparado por `assobio`, opcional, ligado a D1).

## Ponte e arena do Cervo • capítulo 3

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| B1 | Tábuas da ponte | Novo · `puzzle_tabuas_ponte` | As tábuas só existem enquanto o eco ou a pessoa segura a placa de gatilho (regra `any`). O eco segura a placa, você atravessa | 1 min | Obrigatório |
| B2 | Placa lateral do anel | Existente (Cervo) | Eco na placa interrompe o anel. Parte da arena, fora desta frente | — | Não entra |

Encontros: `enguias_dos_vaos` (2 Enguias, início) e `gaivota_da_placa` (1 Gaivota de Vidro, início). Ambos obrigatórios. A arena do Cervo é outra frente e envia `cervo_acalmado`.

## Ilha do Sino • capítulo 4

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| S1 | Corda e sino | Novo · `puzzle_corda_sino` | O eco segura a corda (4 s) enquanto a pessoa chega ao sino. As duas juntas dão o segundo toque | 1 min | Obrigatório |
| S2 | Degraus do sino | Desenho | Três degraus de bronze, pisados na ordem do toque (`PuzzleSequence`). Sem cenário | 1 min | Opcional |

Encontros: nenhum. O roteiro deste capítulo é só conversa. O toque do sino é o M05 (missão, outra frente).

## Farol • capítulos 5 e 10

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| F1 | Lente do farol | Desenho (reaproveita canais) | Três canais giram a lente (mesma regra de segurar E 1,5 s). O feixe chega às Falésias quando os três estão girados. A regra do feixe fica para a frente do farol | 3 min | Obrigatório |
| F2 | Conchas do farol | Desenho | Duas conchas do grupo `farol` (`PuzzleTalkingShell`), lembranças curtas de Anil | 2 min | Opcional |

Encontros: nenhum (roteiro: o farol é a casa da campanha).

## Costa das Conchas • capítulo 6

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| K1 | Três conchas do sino | Novo · `puzzle_concha_que_fala` | E perto de cada uma das três conchas do grupo `sino` toca a lembrança (legenda) e registra no diário. Ao ouvir as três, a areia vibra no rumo das Falésias | 4 min | Obrigatório |
| K2 | Conchas que contam | Desenho (mesmo componente) | Doze conchas opcionais, grupo vazio. Vozes de gente de Orla. Sem cenário próprio (a cena mostra uma) | 6 min | Opcional |
| K2b | Concha da piscina | Novo · `puzzle_concha_guardada` | Uma das doze conchas (marisqueira) fica numa piscina de maré atrás de uma grade de placa de eco. Grave o eco na placa, atravesse nos 4 s e ouça a concha com E | 1 min | Opcional |
| K3 | Vapor na poça | Desenho | Brasa sobre alvo molhado cria vapor. Usa habilidades existentes, sem componente novo | 1 min | Opcional |

Encontros: `praia_dos_corais` (2 Caranguejos Corais, início), `piscinas_de_mare` (2 Caramujos e 1 Siri de Sal, disparado quando a praia acaba), `ecos_da_ultima_area` (2 Ecos Perdidos, disparado por `ultima_area`). Os três são obrigatórios.

## Falésias do Sal • capítulo 7

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| L1 | Três portões de placa dupla | Novo · `puzzle_portoes_falesias` | Três placas duplas em sequência. Em cada uma, o eco grava a placa A (4 s) e a pessoa corre à B. Resolvido quando os três abrem | 3 min | Obrigatório |
| L2 | Vento do arco | Novo · `puzzle_vento_arco` | Corrente que sopra 6 s e pausa 6 s. Quem está na faixa é levado ao outro lado (atalho para a passarela de cima) | 1 min | Opcional |
| L3 | Diapasões de Tain | Desenho (roteiro S02) | Três desvios com placa dupla cada um, devolvem os diapasões. Usa `PuzzleDoublePlate` | 6 min | Opcional |

Encontros: `vigias_das_passarelas` (2 Vigias Ocos, início), `musgo_dos_arcos` (1 Musgo Vivo, início), `topo_e_sineiro` (1 Gaivota de Vidro e 1 Sineiro Vazio, disparado quando as passarelas acabam). Os três são obrigatórios.

## Forja Baixa • capítulo 8

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| G1 | Válvulas do trilho | Desenho (reaproveita canais) | Três válvulas de vapor, seguradas com E 1,5 s, no caminho do arquivo | 3 min | Obrigatório |
| G2 | Viga que só fica de pé com o eco | Novo · `puzzle_viga_forja` | A viga sobre o vão só é sólida enquanto o eco segura a pedra de apoio (regra `echo`: a pessoa na pedra não conta). O corredor não desaba | 1 min | Obrigatório |

Encontros: `tanques_de_resfriamento` (2 Águas-vivas, início), `rampas_da_forja` (2 Caramujos e 1 Vigia Oco, início), `reforco_dos_moldes` (2 Sineiros Vazios, disparado por `escolta_moldes` no caminho dos moldes, opcional). Os dois primeiros são obrigatórios.

## Ninho da Garça e Sino de Cinza • capítulo 9

| Id | Nome | Tipo | Regra e solução | Duração | Conta |
|---|---|---|---|---|---|
| N1 | Baú do ninho | Existente (S03) | Baú opcional, estampa de pena | — | Opcional |

Sem puzzle nem encontro novos nesta frente. O roteiro só põe a Garça de Cinza, que é chefe e fica com a frente de arenas.

## Ilha completa • o que conta

A frente das ilhas usa `IslandCompletion` (uma instância por ilha) e marca cada item abaixo. Quando o último obrigatório entra, `mark()` devolve verdadeiro uma vez, e a frente emite `island_completed(island_id)`. Itens de outras frentes entram com o nome indicado.

| Ilha | Obrigatórios |
|---|---|
| cais | `treino_cais` (C1), `grade_dupla_cais` (C2), `siris_da_grade` |
| templo | `tres_canais` (T1), `ordem_das_faces` (T2), `agua_do_canal`, `musgo_do_altar` |
| ponte | `tabuas_da_ponte` (B1), `enguias_dos_vaos`, `gaivota_da_placa`, `cervo_acalmado` (arena) |
| sino | `corda_e_sino` (S1), `sino_tocado` (M05, missão) |
| farol | `lente_do_farol` (F1) |
| costa | `tres_conchas_do_sino` (K1), `praia_dos_corais`, `piscinas_de_mare`, `ecos_da_ultima_area` |
| falésias | `portoes_falesias` (L1), `vigias_das_passarelas`, `musgo_dos_arcos`, `topo_e_sineiro` |
| forja | `valvulas_do_trilho` (G1), `viga_da_forja` (G2), `tanques_de_resfriamento`, `rampas_da_forja` |
| ninho | `garca_acalmada` (chefe, outra frente), `sino_de_cinza` (M10) |

Opcionais (D1, S2, F2, K2, K3, L2, L3, N1 e `reforco_dos_moldes`) não entram.

## Sinais que a frente das ilhas dispara

Os gatilhos de encontro usam estes nomes. Quem dispara é a frente das ilhas, quando o evento acontece no mundo.

| Nome | Dispara quando |
|---|---|
| `cais_grade` | C2 resolve (a grade do cais abriu) |
| `altar_2` | o segundo altar do templo acende |
| `assobio` | o desvio S01 começa |
| `ultima_area` | o jogador entra na última área da costa |
| `escolta_moldes` | a escolta dos moldes começa na forja |

## Implementação e testes (esta frente)

- Servidor: `server/integration/` (componentes acima). Testes: `tests/puzzles/` (regras, placa dupla, plataforma, vento, conchas, ordem) e `tests/encounters/` (dados de cada ilha, diretor, conclusão, cenários).
- Cena de teste: `tests/cenas/cenarios/puzzle_*.gd` (C2, S1, B1, K1, K2b, T2, L1, L2, G2) e `encontro_*.gd` (cais, templo, ponte, costa, falésias, forja). Comando: `godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=<nome>`.
- Sem cenário nesta entrega: D1, S2, F2, K2, K3, L3, N1, F1 e G1, e os existentes (C1, T1, B2). Os desenhos entram quando a frente das ilhas pedir.
- Sem encontro: sino, farol e ninho (o roteiro não põe inimigo comum neles).

Gravações: `Historico/` (uma de puzzle e uma de encontro, ver a linha correspondente no README do histórico).
