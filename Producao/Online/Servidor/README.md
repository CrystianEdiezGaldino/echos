# Servidor Godot · sala de prova

**Dependência** — piso de 24 × 16 m, placa de 2 m com espiral, grade a 12 m e trava após a passagem. Usar formas simples até validar a mecânica.

## Construir em ordem

- [ ] Criar uma sessão local com dois perfis descartáveis. Enviar versão, mapa, semente, identificador da partida e relógio. Rejeitar versão incompatível antes da entrada.
- [ ] Começar com 30 passos por segundo e 15 envios de estado por segundo. Cada entrada traz sequência, direção no mundo, mira e intenção. Ignorar comandos já processados.
- [ ] Confirmar sequência aceita, posição, orientação e recursos. Prever apenas o movimento local. Corrigir divergências reaplicando comandos ainda não aceitos. Descartar posições antigas e confirmar recebimento de mudanças de sala e objetivos.
- [ ] Guardar os últimos 120 passos por jogador. Gravar orientação, posição e contato com placas. Ao receber V, validar histórico, cargas, sala, eco ativo e ponto inicial. Se houver bloqueio, escolher o primeiro ponto seguro com ao menos um segundo restante. Sem ponto elegível, preservar as cargas.
- [ ] Ao aceitar V, descontar uma das duas cargas, restaurar a posição e replicar identificador, instante e trajetória com contatos. Só a simulação do servidor pode pressionar a placa. A réplica visual não coleta itens, revive, ataca nem toca o sino.
- [ ] Fixar a trava ao primeiro cruzamento válido. Na placa de treino, repor cargas quando a grade fechar. Eliminar ecos ao sair da sala e restaurar os ativos ao reconectar.

## Verificar

Com 4 s na placa e velocidade de 5,5 m/s, há cerca de 2,2 s de deslocamento até a grade. Registrar o passo da ativação, o da travessia e a mudança de trava. Comparar servidor e dois clientes. Repetir com trecho inicial bloqueado e com todo o histórico inválido.

Entregar registros de T01–T04 e da simulação de atraso em [Rede e carga](../../Qualidade/Rede/README.md). Regras em [Combate e eco](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md).
