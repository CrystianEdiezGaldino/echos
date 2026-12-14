# Câmera • enquadramento por sala

**Depende de** PlayerView, direção de cada sala e volumes CameraZone no mapa. CameraRig é local. Ver [modos e controles](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md) e [arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md).

| Modo | Inclinação | Campo vertical | Distância | Altura do avatar |
|---|---|---|---|---|
| Vista de cima | 55° | 40° | 16 m | 9–12%, chefe 7–9% |
| Passeio | 40° | 45° | 11 m | 13–16% |
| Cena | 8–15° | 50° | 5–7 m | 18–25% |
| Quadro fixo | 15–30° | 35–45° | definida à mão | 5–9% |

## Tarefas

- [ ] P0 · Definir eixo fixo da sala, suavização de 0,15 s e zona Cena na entrada. Interpolar entrada e saída em 1,2 s. Manter WASD relativo à tela e o objetivo visível.
- [ ] P0 · Dar prioridade à vista de cima em 0,4 s após alerta, perigo ou dano. Impedir reentrada em câmera baixa durante combate. Comunicar a mudança ao [HUD](../Interface/README.md).
- [ ] P1 · Dissolver obstáculos entre câmera e jogadores. Em quadro fixo, usar Camera3D de referência e corrigir apenas a saída da margem segura. Em Cena, preservar horizonte e fachadas.
- [ ] P1 · Adicionar corte com fusão curta para movimento reduzido e opção sem tremor.

## Como verificar

Capturar a entrada, a escadaria e a arena em 720p e 1080p. Medir a proporção do avatar na tela antes de ajustar distâncias. Provocar perigo no meio da transição e verificar a volta da barra de técnicas. Com dois clientes, só quem entrou na zona muda de câmera.
