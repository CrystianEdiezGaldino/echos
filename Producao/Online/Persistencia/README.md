# Persistência · progresso e recompensas

Antes de usar contas reais, substituir os perfis descartáveis por uma API e um banco durável. Validar com dados fictícios.

## Modelar na ordem de dependência

| Registros | Identidade e regra |
|---|---|
| Character, Loadout | Vincular personagem à conta. Separar aparência de nível, XP, escolas, quatro técnicas, passivas e equipamento |
| Run, Participation | Guardar partida, versão, mapa, semente, etapa, fim previsto e estado. Identificar participação por partida e personagem, com contribuição e reserva |
| Reward, Ledger | Uma recompensa por partida, etapa e personagem. Cada evento financeiro do jogo tem identificador único, proprietário, moeda, variação e motivo |
| Journal | Preservar a primeira conclusão por conta e final alcançado |
| Purchase, Entitlement, Season | Distinguir transação da plataforma, licença por conta e cosmético e progresso por conta e temporada |

## Entregar sem duplicação

- [ ] O servidor registra em fila durável o evento de conclusão por etapa. Incluir presentes e desconectados dentro da reserva que contribuíram com combate, cura, placa ou objetivo. Cada participante recebe o próprio saque.
- [ ] Verificar vínculo entre conta, personagem e partida. Gravar recompensa, saldo e progresso em uma transação. Impedir repetição com a chave única do banco. Para um evento já aplicado, devolver o resultado original.
- [ ] Confirmar somente após gravar. Em falha, reenviar o mesmo identificador. Mostrar pendência e recuperar entregas offline no próximo acesso.
- [ ] Sem registro durável da sala interrompida, preservar o que foi confirmado e oferecer reentrada no início da etapa perdida.

## Ensaios de aceite

T08 exige uma alteração de saldo após dez reenvios. Repetir em paralelo e também interrompendo a resposta após a gravação. Em T12, concluir com Nilo livre e depois sem o resgate. O diário deve conservar o final anterior. Restaurar uma cópia em ambiente separado antes da beta e comparar recompensas, saldos e licenças com o conjunto de origem.

Fontes — [Progressão](../../../Echoes_of_Fate_Docs/Docs/06-Progressao.md) e [Arquitetura](../../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md).
