# Jogo • plano de implementação

O primeiro teste é a travessia da grade. Começar com uma sala de blocos, um servidor local e dois clientes. A malha [Ari.glb](../../AriMare/Ari.glb) já serve como referência visual. O projeto de teste de importação não comprova os sistemas abaixo. Todas as caixas começam abertas.

| Quando | Pasta | Resultado observável |
|---|---|---|
| P0 | [Jogador](Jogador/README.md) | Andar na direção da tela e interagir com um alvo |
| P0 | [Câmera](Camera/README.md) | Entrar pela zona Cena e voltar à vista de cima |
| P0 | [Expedições](Expedicoes/README.md) | A placa abre a grade e a trava mantém a passagem |
| P0 | [Ecos](Ecos/README.md) | Repetir uma tentativa sozinho ou cruzar com parceiro |
| P0 → P1 | [Interface](Interface/README.md) e [Áudio](Audio/README.md) | Entender a placa, o perigo e as cargas, inclusive sem som |
| P0 → P1 | [Combate](Combate/README.md) | Esquivar da onda e acertar um alvo de treino |
| P1 | [NPCs](NPCs/README.md) e [Missões](Missoes/README.md) | Reconhecer a voz de Nilo e terminar o arco do primeiro sino |
| P1 → P2 | [IA](IA/README.md) | Enfrentar os Siris, libertar o Cervo e ampliar o bestiário |
| P1 → P3 | [Progressão](Progressao/README.md) | Receber uma única recompensa por etapa e evoluir a ficha |

## Como fechar uma tarefa

1. Implementar nos destinos da [arquitetura](../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md). Estas pastas guardam instruções. O servidor Godot resolve a simulação e o cliente apresenta a resposta. Adotar perfis descartáveis em P0.
2. Executar a verificação indicada e anotar versão, sala, semente, composição, ações, resultado real e evidência. Os IDs T01–T14 vêm da [matriz de homologação](../../Echoes_of_Fate_Docs/Docs/12-Producao.md).
3. Só então marcar a caixa. Filmar a travessia solo e em dupla. Observar cinco iniciantes, sem orientá-los. Meta experimental de P0 — quatro explicam a placa e passam em até três tentativas. Se falhar, revisar os sinais antes de ampliar a área.

Em P1, concluir a aventura do primeiro sino com uma, duas, três e quatro pessoas. Conferir o [GDD](../../Echoes_of_Fate_Docs/Docs/01-GDD.md) antes de ampliar escopo. Valores de combate, câmera e duração são hipóteses de teste.
