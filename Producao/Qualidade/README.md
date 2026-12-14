# Qualidade · como aprovar cada etapa

A prova de jogo começa com uma sala, um servidor local e dois clientes. [O registro atual do teste de Ari](../../ariTest/test.log) mostra que a Godot encontrou 66 ossos e movimentou ossos nos clipes Idle, Run e Walk. Essa evidência cobre a importação do avatar. Jogabilidade, rede, arte em cena e loja continuam sem resultado registrado neste plano.

| Etapa | Trabalho e critério de avanço |
|---|---|
| P0 | [Protótipo](Prototipo/README.md) e [Rede](Rede/README.md). Abrir a grade sozinho com eco e em dupla com a mesma trava nos dois clientes |
| P1 | Concluir treino, canais, ponte, Cervo e sino em grupos de um a quatro sem intervenção externa. Verificar [câmera e leitura visual](Apresentacao/README.md) |
| P2 | Confirmar retorno após desconexão, durabilidade dos finais, repetição de entrega e 100 sementes por versão |
| P3 | Medir carga, retenção, denúncias, catálogo e passe com transações simuladas |
| P4 | Repetir entrega, estorno, atualização e restauração antes de liberar vendas |

## Registrar um resultado

Copiar a linha abaixo por execução e salvar o registro datado na pasta do ensaio. Usar identificadores de teste sem nomes reais. Distinguir **pendente**, **bloqueado**, **falhou** e **passou**. Manter falhas e repetições em linhas diferentes.

| Caso | Data e versão | Mapa, semente e grupo | Passos e condições | Esperado | Observado | Evidência | Estado |
|---|---|---|---|---|---|---|---|
| T02 | A preencher | Sala de prova, solo | Segurar placa 4 s, usar V e cruzar | Trava aberta | — | — | Pendente |

Para cada falha, registrar o primeiro passo divergente, o ambiente e a menor sequência que a reproduz. Refazer o mesmo cenário após a correção. Guardar a gravação dos dois clientes e o trecho correspondente do servidor quando houver divergência.

A numeração T01–T14 segue [Produção](../../Echoes_of_Fate_Docs/Docs/12-Producao.md). As tarefas de implementação estão em [Online](../Online/README.md).
