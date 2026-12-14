# Cena de teste (tests/cenas)

Cena padrão para mostrar, testar e gravar mecânicas. Não é a cena de produção: a produção continua em `main.tscn`.

## Como rodar

    godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=<nome> [--personagem=aria|bram|iris]

Cenários: `treino`, `templo`, `dialogo`, `ponte`, `sino`. Sem `--cenario`, roda `treino`.

Gravar (só a cena de teste, pela ferramenta da casa):

    game/tools/gravar_cena.sh <frente> res://tests/cenas/cena_teste.tscn <segundos> "<texto>" -- --cenario=<nome>

## O que a cena tem

- Servidor solo e cliente do jogo (herda `main.gd`): mesmo HUD, diálogo, efeitos e missões.
- Chão neutro com grade leve no lugar do piso de produção. A sala de prova fica (a placa e o portão vêm dela).
- `--personagem` escolhe a afinidade do solo (Aria = Vendaval, Bram = Maré, Íris = Brasa).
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
| `{"dodge": Vector2}` | esquiva na direção |
| `{"attack": Vector3}` | golpe básico com mira |
| `{"wait": segundos}` | fica parado |
| `{"talk": true}` | conversa com a Iara |
| `{"log": "texto"}` | escreve no log |

O roteiro só produz entradas. Quem decide é o servidor.

## Cenários

- `treino`: porta, esquiva, golpe no alvo, placa com eco (roteiro do treino).
- `templo`: Iara, expedição, placa, três altares, sino trancado (roteiro do templo).
- `dialogo`: chega perto da Iara e conversa.
- `ponte`: M01 a M03 feitos pelo servidor. Entra na ponte, vai além de z 16, volta à porta de saída, aperta V na sala de prova; o eco cruza a ponte. Depois entra na arena e troca golpes com o Cervo.
- `sino`: M01 a M04 feitos, expedição começada, solo no templo. Segura E no sino por 2 s: M05 completa.
