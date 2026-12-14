# Online · sequência de implementação

O primeiro objetivo é provar que uma pessoa consegue abrir a grade com um eco e que duas pessoas veem a mesma grade. A sala deve iniciar localmente com perfis descartáveis, mesmo sem API, banco ou loja. As pastas abaixo são planos de trabalho. As caixas abertas indicam entregas ainda sem comprovação.

| Ordem | Pasta | Entrega que libera a próxima etapa |
|---|---|---|
| P0 | [Servidor](Servidor/README.md) | Dois clientes recebem a mesma trava do servidor Godot |
| P1 | [Multiplayer](Multiplayer/README.md) | Uma a quatro pessoas concluem a rota com a lista inicial preservada |
| P2 | [Persistência](Persistencia/README.md) | Reentrada e reenvio de recompensas não perdem nem duplicam progresso |
| P3–P4 | [Loja](Loja/README.md) | Compra, cancelamento e estorno passam em simulação antes de qualquer cobrança |

## Divisão de responsabilidades

- **Cliente Godot** coleta entrada, converte a direção relativa à câmera, apresenta o HUD e interpola aliados. Cada jogador controla o próprio enquadramento.
- **Servidor Godot sem janela** resolve movimento, colisões, dano, IA, relógio, placas, ecos e vitória. Envia o resultado de cada etapa.
- **API Laravel proposta** gerencia conta, grupo, sessão, inventário e validação de compras. A física continua na instância.
- **PostgreSQL proposto** guarda os registros duráveis. Redis é opcional para presença, reserva temporária e fila.

A instalação do cliente deve usar a mesma versão de mapa e balanceamento da instância. Para atualizar, encaminhar novos grupos à nova versão e deixar as partidas antigas terminarem.

Consultar [multiplayer](../../Echoes_of_Fate_Docs/Docs/09-Online.md), [arquitetura](../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md) e [plano de testes](../Qualidade/README.md).
