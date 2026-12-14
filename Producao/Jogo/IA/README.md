# IA • inimigos e guardiões

**Depende de** EncounterDirector no servidor, área navegável, [Combate](../Combate/README.md) e sinais de [Áudio](../Audio/README.md). Usar [Bestiário](../../../Echoes_of_Fate_Docs/Docs/05-Expedicoes.md) e [vistas do Cervo](<../../../Turnaround do Cervo da Maré.png>).

## Tarefas

- [ ] P1 · Implementar preparação, execução, recuperação e interrupção. Replicar instante e área do golpe para todos. No cais, dois Siris de Sal levantam a pinça antes de atacar. Manter espaço para contornar.
- [ ] P1 · Fixar ao iniciar os PV do Cervo por participantes iniciais. Usar 3.600, 5.940, 8.280 ou 10.620 para 1–4 pessoas e defesa 20. Não recalcular após abandono.
- [ ] P1 · De 100% a 65%, alternar investida em faixa de 3 × 12 m com aviso de 1,2 s, dano 65 e recuperação de 2 s, e chifrada de 90° com aviso de 0,9 s e dano 45.
- [ ] P1 · De 65% a 30%, iniciar anel a cada 15 s com aviso de 1,5 s, centro seguro e dano 55. Pessoa ou eco na placa lateral interrompe e atordoa por 3 s.
- [ ] P1 · Abaixo de 30%, anunciar as duas corridas separadamente e garantir uma saída. Com zero PV, cancelar danos pendentes, baixar cabeça, devolver o azul às galhadas e habilitar o sino.
- [ ] P2 · Criar os outros nove adversários do capítulo 05 e a Garça de Cinza. Testar a abertura solo das válvulas a 6 m por 2 s com eco. Manter a Garça em desvio opcional.

## Como verificar

T10. Sobrepor quatro efeitos à investida, conferir limites da faixa e aviso de casco. Repetir a fase do anel com um aliado e com um eco. Desconectar um participante no meio do combate e confirmar a escala inicial. Testar a derrota do Cervo durante uma investida e verificar que nenhum golpe posterior acerta.
