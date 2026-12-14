# Rede e grupo · resultados de 2026-12-13

Versão: protocolo 0.1.0, Godot 4.7.2 (console), Windows 11. Servidor e clientes em localhost, porta livre (porta 0). Sem ferramenta externa de atraso: o atraso e a perda são aplicados pelo próprio cliente (`NetImpairment`), por sentido. Como o atraso vale em cada sentido do cliente, a ida e a volta somam ≈ 2× o valor (ex.: 180 ms → ≈ 360 ms de ida e volta).

Saída bruta dos testes: `C:/Users/Administrador/AppData/Local/Temp/claude/s/063206241723/scratchpad/full2.txt` (linhas `MATRIZ`, `FILA`, `PENDENTE`).

## Matriz de transporte (T02, dois clientes, 0 % e 2 % de perda)

Cenário: Ari segura a placa 4 s, usa V e cruza a grade; Bia observa. Medido por `tests/multiplayer/test_latency_matrix.gd`.
Trechos do V: **ida** = envio no cliente até o servidor processar a intenção; **volta** = confirmação do servidor até o cliente receber. Atraso por sentido do cliente: ida e volta ≈ 2× o valor.

Variante **atual** (RoomClient como está): janela = os 10 comandos pendentes mais antigos.
Variante **janela_larga** (correção proposta): envia todos os pendentes até `COMMAND_BATCH_MAX` (30).

| Variante | Atraso | Perda | Convergiu | V ida (ms) | V volta (ms) | V total (ms) | Passo p95 (ms) | Duplicados |
|---|---|---|---|---|---|---|---|---|
| janela_larga | 50 ms | 0 % | sim | 182 | 74 | 256 | 42,8 | 0 |
| janela_larga | 50 ms | 2 % | sim | 102 | 72 | 174 | 41,9 | 0 |
| janela_larga | 100 ms | 0 % | sim | 138 | 117 | 255 | 43,3 | 0 |
| janela_larga | 100 ms | 2 % | sim | 185 | 148 | 333 | 43,6 | 0 |
| janela_larga | 180 ms | 0 % | sim | 299 | 232 | 532 | 51,2 | 0 |
| janela_larga | 180 ms | 2 % | sim | 247 | 222 | 469 | 47,3 | 0 |
| atual | 50 ms | 0 % | sim (rodada anterior, sem decomposição) | — | — | 178 | 41,9 | 0 |
| atual | 180 ms | 0 % | **não** | 1567 | 207 | 1774 | 41,4 | 0 |
| atual | 180 ms | 2 % | **não** | 1849 | 227 | 2076 | 41,6 | 0 |

Saída bruta: `C:/Users/Administrador/AppData/Local/Temp/claude/s/063206241723/scratchpad/matrix3.txt`.

### Causa da falha a 180 ms

O atraso de ida era quase todo fila de envio, não rede. `PlayerPrediction.window()` (client/player) manda os **10 comandos pendentes mais antigos**, e `NetServer._on_commands` também só aceita o `COMMAND_WINDOW` (10). Com RTT de ~360 ms a 30 Hz há ~11–12 comandos sem confirmação, então o comando mais novo (o que carrega o V) só sai depois que os antigos são confirmados: ~1,5 s a mais. A volta (~210 ms) é o atraso de 180 ms esperado, o que confirma que o problema estava só na ida.

### Correção

- Servidor (feito, `server/net/net_server.gd`): `_on_commands` aceita até `GameConst.COMMAND_BATCH_MAX` (30).
- Cliente (NÃO editado, `client/player/player_prediction.gd`, Integração/Núcleo de previsão): trocar o limite de `window()` por `COMMAND_BATCH_MAX`:
  `for i in range(mini(_pending.size(), GameConst.COMMAND_BATCH_MAX)):`
  O teste `tests/core/test_prediction.gd:46` (janela limitada) precisa passar a comparar com `COMMAND_BATCH_MAX`.
- Os testes usam `WideWindowClient` (em `test_latency_matrix.gd`), que aplica essa mesma regra por fora. O cenário "atual" a 180 ms fica como PENDENTE até a correção entrar no `window()`.

Ponto em aberto: o passo p95 sobe de ~42 para ~51 ms na variante larga a 180 ms (mais comandos por pacote). A meta de 33 ms é para 4 jogadores e não foi medida aqui (só 2 clientes).

Não medido: correções de movimento (contador não existe no cliente).

## Reconexão e grupo (T05 e T06, nível de rede e de sessão)

| Caso | Como | Esperado | Observado | Estado |
|---|---|---|---|---|
| T05 retorno em 60 s | Ari cai, sessão avança 60 s, Ari volta por ENet | mesma identidade, vaga reservada, sem substituto | passou (sessão e ENet real) | Passou |
| T05 líder cai | Ari líder cai; Bia vira líder; Ari volta em 60 s | líder continua Bia; Ari não retoma a liderança | passou | Passou |
| Retorno após 90 s | Bia cai; 90 s de simulação; volta por ENet | recusa `reserve_ended`, nenhum substituto | passou (ENet real) | Passou |
| Ausente fora dos sistemas | Bia cai; sistema observa `ctx["players"]` | Bia não aparece nos sistemas | passou | Passou |
| Queda antes de congelar | Ari cai na preparação | vaga liberada, sem reserva | passou | Passou |
| Relógio com todos fora | os dois caem; 10 s de simulação | relógio segue | passou | Passou |
| Tomada sem queda prévia | Ari reconecta com a conexão antiga aberta | uma vaga só; conexão antiga encerrada | passou (ENet real) | Passou |
| Token errado | hello com token falso | `unknown_session` | passou | Passou |
| Lista inicial congelada | entrada após congelar | `party_frozen` | passou | Passou |
| Maioria para reiniciar | 4 congelados | 2 votos não bastam, 3 bastam; ausente não vota | passou | Passou |
| Chefe bloqueia expulsão e reposição | `set_boss_active(true)` | expulsão recusada | passou | Passou |
| Grupo local (1–4, 20 s, 45 s) | máquina de estados `LocalGroup` | limite 4, cancelamento sem consumo, expiração aos 20 s, oferta aos 45 s | passou | Passou (só lógica; sem tela) |
| T06 com um ausente | Bia ausente, Ari segue | ausente não age nem conta | coberto no nível de sessão e de sistema; **sem teste de objetivo (placa) com ausente** | Parcial |
| T04 altar simultâneo | — | — | a sala de prova não tem altar | Bloqueado |
| Retorno com estado de objetivos e eco | — | objetivos, tempo, eco ativo reenviados | depende do gancho `player_resumed` na sala (Integração) | Pendente |

## Pendências deste ensaio

- Aplicar a correção de `window()` em client/player (acima) e revalidar a variante atual.
- Gancho `player_resumed` na sala de prova para reenviar objetivos e eco ativo (Integração).
- Tela de grupo local, confirmação de 20 s e oferta de 45 s na interface; estado "Reconectando" via UiFlow e opção `--reconnect` no cliente.
- Chat local e de grupo, pings de objetivo/ajuda/perigo, bloqueio e limite de repetição: não iniciados.
- Vídeo de dois clientes (`gravar_cena.sh`): não gravado; precisa de modo de demonstração em `main.gd`.
- Denúncia, convites e fila real: fora deste escopo (P2/P3).
