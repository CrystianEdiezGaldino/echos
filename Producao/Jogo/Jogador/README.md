# Jogador • controle e apresentação

**Entrada** — [Ari atual](../../../AriMare/Ari.glb), [controles](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md) e [câmera](../Camera/README.md). O protótipo antigo AriP2 fica fora da integração.

## Tarefas

- [ ] P0 · Usar CharacterSim no servidor e PlayerView no cliente. Manter a colisão separada da roupa e do cabelo. Posicionar os pés no piso. Verificar a escala de referência de 1,75 m.
- [ ] P0 · Mapear WASD relativo à tela e projetar a mira no piso. Normalizar diagonais, limitar a velocidade normal a 5,5 m/s e permitir remapeamento. Enviar sequência, direção e intenção ao servidor.
- [ ] P0 · Alternar Idle, Walk e Run pela velocidade real, com repetição e transição suave. Ajustar a passada à distância percorrida e evitar que o clipe mova a colisão uma segunda vez.
- [ ] P0 · Ao usar E, priorizar reanimação, objetivo, NPC e coleta. Exibir o alvo antes de iniciar e cancelar ao perder alcance. O servidor confere distância e estado antes de aplicar o efeito.
- [ ] P1 · Integrar esquiva, impacto, conjuração, queda e gesto do sino quando disponíveis. No criador, persistir corpo, pele, rosto, cabelo, cor e voz separados dos atributos.

## Como verificar

Percorrer 11 m em linha reta e em diagonal sem obstáculos. Ambos os trajetos devem levar cerca de 2 s. Trocar de câmera mantendo W e conferir a direção na tela. Sobrepor um aliado caído ao sino e confirmar a prioridade de ajuda. Repetir com penteados diferentes e verificar a mesma colisão e velocidade.
