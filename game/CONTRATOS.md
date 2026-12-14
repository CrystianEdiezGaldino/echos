# Echoes of Fate · contratos do projeto Godot

Projeto em GDScript tipado, Godot 4.7.2. Planos de cada feature: `../Producao`. Regras de jogo: `../Echoes_of_Fate_Docs/Docs`.

## Rodar

```
G="C:/Users/Administrador/Documents/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe"
"$G" --headless --path game --import                                  # após criar arquivos novos ou assets
"$G" --headless --path game -s res://tests/run_tests.gd -- --filter=combat   # só os testes de uma feature
```

## Donos (cada frente só escreve nas suas pastas)

| Frente | Pastas e arquivos | Testes |
|---|---|---|
| Núcleo (Servidor + Jogador) | `server/net/`, `server/session*.gd`, `server/character_sim*.gd`, `client/net/`, `client/player/`, `world/rooms/`, `main.tscn`, `main.gd`, `project.godot` (só `run/main_scene`) | `tests/core/` |
| Ecos | `server/echo/` | `tests/echo/` |
| Expedições | `server/objectives/`, `world/components/` | `tests/expedition/` |
| Combate | `server/combat/`, `shared/data/abilities/` | `tests/combat/` |
| IA | `server/ai/`, `shared/data/encounters/` | `tests/ai/` |
| Câmera | `client/camera/` | `tests/camera/` |
| Interface | `client/ui/`, `client/settings/`, `art/ui/` | `tests/ui/` |
| Áudio | `client/audio/`, `art/audio/` | `tests/audio/` |
| Missões e NPCs | `server/missions/`, `client/dialogue/`, `shared/data/missions/`, `shared/data/dialogue/` | `tests/missions/` |
| Progressão e Persistência | `server/progression/`, `server/persistence/`, `shared/data/items/` | `tests/progression/` |

Arquivos compartilhados — `shared/event_bus.gd` e `shared/game_const.gd`: só acrescentar no fim, num bloco `# --- <Frente> ---`, em uma edição, sem alterar linhas alheias.

## Regras

1. O servidor decide regra, o cliente apresenta. Lógica de servidor em `RefCounted` determinístico com `step(dt)` e entradas explícitas, testável sem cena nem rede. Aleatoriedade só com `RandomNumberGenerator` semeado.
2. O cliente escuta `EventBus` e `Settings`. Nunca concede dano, abre grade ou conclui missão por conta própria.
3. Valores de balanceamento em constantes nomeadas (GameConst ou constantes da própria frente), nunca literais soltos.
4. Funções até ~50 linhas, arquivos até ~800 linhas, sem aninhamento profundo, erros tratados com `push_error` e retorno explícito.
5. Comentários e textos de interface em português.
6. Nada de banco real nem rede externa. Persistência local em `user://` com chaves únicas.
7. Arquivos de arte originais ficam onde estão; copiar o necessário para `game/art/`.
8. **A barra de técnicas está trancada.** O criador aprovou a barra (Q, R, F, C, despertar T, eco V) e os 12 ícones de técnica, e pediu que não sejam mexidos em hipótese nenhuma. Nenhuma frente altera, sem pedido explícito do criador:
   - os arquivos `client/ui/hud/ui_skill_art.gd`, `ui_ability_bar.gd`, `ui_ability_slot.gd` e `ui_echo_widget.gd`;
   - as peças da barra em `art/ui/hud` e `art/ui/icones`;
   - as fontes `_skillbar.ts` e `_tecnicas.ts` na forja.

   Mudanças no resto do HUD se ajustam em volta da barra. O teste `tests/ui/test_skillbar_lock.gd` falha se algo da barra mudar.
9. **Foco no jogo solo; multiplayer pausado** (pedido do criador, 13/12/2026). Nenhuma frente cria recurso novo de multiplayer (grupo, chat, pings, latência, reconexão, telas de grupo). O que já existe continua funcionando e com testes passando, mas não cresce. Mecânicas novas são feitas e testadas para um jogador; onde o desenho pede parceiro, o eco cumpre o papel.
10. **Testes só na cena de teste** (pedido do criador, 13/12/2026). Mecânicas, combate, diálogos e missões são demonstrados, testados e gravados na cena de teste padrão: chão simples, luz padrão, um cenário por mecânica. Nunca na cena de produção. A cena de produção (ilhas e terreno da forja) só recebe arte e é conferida com passeio de câmera, sem mecânica.
