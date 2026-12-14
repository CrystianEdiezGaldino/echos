# Ecos • histórico e placas

**Depende de** CharacterSim e Plate/Gate da [sala de teste](../Expedicoes/README.md). Regras em [Combate](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md) e [Arquitetura](../../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md).

## Tarefas de P0

- [ ] Registrar no servidor os últimos 120 passos a 30 Hz por pessoa, com posição, orientação e contato. Exibir quatro segundos de histórico e duas cargas por sala.
- [ ] Processar V com histórico, carga e posição segura. Se o início estiver ocupado, procurar o primeiro ponto válido com ao menos 1 s restante. Recusar sem custo se não houver ponto. Impedir mais de um eco ativo por pessoa.
- [ ] Reposicionar apenas o dono e gastar uma carga após validação. Transmitir ID, início e trajetória compactada. Apenas a cópia do servidor aciona placas com espiral. Impedir ataque, coleta, reanimação, sino e novo eco pela cópia.
- [ ] Preservar PV, mana, vigor, recargas, saque, relógio, inimigos e aliados. Remover ecos na troca de sala. Repor cargas na nova sala ou no reinício do desafio. No treino, recarregar ao fechar a grade.
- [ ] P1 · Reconstruir em reconexão a parte restante do eco ativo. Conferir a mesma grade com 50, 100 e 180 ms de latência e 2% de perda.

## Como verificar

| Caso | Ação | Resultado |
|---|---|---|
| T01 | Usar V sem histórico ou com percurso todo bloqueado | Duas cargas preservadas |
| T02 | Ficar 4 s na placa, usar V e correr 12 m | Travessia em cerca de 2,2 s e trava para todos |
| T03 | Perder PV e gastar mana antes de V | Recursos continuam gastos |
| Dupla | Um segura a placa e outro cruza | Trava abre sem gastar cargas |
| Autoridade | Exibir apenas a silhueta local sobre a placa | Nenhuma alteração na grade |
