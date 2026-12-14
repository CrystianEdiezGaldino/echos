# Combate • treino e resolução

**Depende de** [Jogador](../Jogador/README.md), simulação do servidor e definições de técnica. Consultar [coeficientes e recargas](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md) e [derrota em grupo](../../../Echoes_of_Fate_Docs/Docs/09-Online.md).

## Tarefas

- [ ] P0 · Colocar uma onda sinalizada e um alvo. Iniciar com 300 PV, 50 de poder, 100 mana e 100 vigor. Espaço desloca 4 m em 0,3 s, com 0,18 s invulnerável por 30 de vigor. Marcar início e fim no relógio da simulação.
- [ ] P1 · Clique esquerdo encadeia 0,8×, 0,9× e 1,3× a cada 0,4 s. Permitir esquiva na recuperação. Clique direito mantém defesa frontal de 120°, reduz 60% e custa 20 de vigor/s. Recuperar vigor a 18/s após 1 s de repouso e mana a 6/s.
- [ ] P1 · Implementar Maré em Q/R/F/C. Conceder só os espaços liberados por [Progressão](../Progressao/README.md). Validar alvo, alcance, recarga, custo e colisão no servidor antes do gasto.
- [ ] P1 · Queda por 20 s, E por 3 s para restaurar 40% de PV. Dano interrompe o auxílio. Se solo ou todos caírem, usar uma segunda chance compartilhada. Reiniciar sala e inimigos, mantendo o relógio.
- [ ] P2 · Adicionar Brasa e Vendaval. Consumir molhado ao gerar vapor, no máximo uma vez por alvo em 4 s. Impedir deslocamento de chefes e manter o maior escudo idêntico.

## Como verificar

Poder 50, coeficiente 2 e defesa 25 devem causar 80 PV de dano antes da guarda. Testar o mesmo golpe pela frente e pelas costas. Negar lançamento sem alvo e confirmar saldo intacto. Em T06, forçar duas quedas coletivas, registrando uma retomada e uma derrota.
