# Animações e rig

[Arte](../README.md) · [Ari no Blender](../../../AriMare/Ari.blend) · [Prévia dos ciclos](../../../AriMare/Ari.mp4) · [Tempos de combate](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md)

O [GLB de Ari](../../../AriMare/Ari.glb) contém `Idle`, `Walk` e `Run`. Conferir o movimento no personagem controlado antes de liberar cada ciclo.

## Ordem de produção

| Etapa | Clipes ou ação | Teste de aceitação |
|---|---|---|
| Base | Repouso, caminhada e corrida | Alternar parado, aceleração e parada. Ajustar passada à velocidade de referência de 5,5 m/s. Sem salto na emenda e sem deslocar o avatar duas vezes |
| Treino | Esquiva e reação | Cobrir 4 m em 0,3 s. Conferir a janela de 0,18 s de invulnerabilidade com a simulação |
| Treino | Três pulsos e guarda | Iniciar pulsos a cada 0,4 s, permitir esquiva na recuperação e alinhar a guarda ao setor frontal de 120° |
| Eco | Ativação e reprodução | O jogador volta enquanto a cópia percorre o histórico confirmado. Conferir placa e troca de sala |
| Templo | Conjuração, canais e altares | Manter a mesma duração da interação com qualquer afinidade |
| Farol | Queda, reanimação e toque do sino | Cancelar ao perder alcance. Sincronizar a mão e o sino na interação de 2 s |
| NPCs e chefes | Repouso, fala, gestos, avisos e recuperação | Revisar [elenco](../Personagens/README.md) e [Cervo](../Bestiario/CervoDaMare/README.md) no contexto de cada encontro |

## Antes de exportar

- [ ] Conferir pose de repouso, orientação da raiz e escala. Preservar nomes dos ossos e o vínculo do penteado. Testar pesos em ombros, pulsos, pescoço e joelhos.
- [ ] Escolher uma única fonte de deslocamento. Para controle pela simulação, exportar os ciclos no lugar e deixar o corpo físico aplicar a trajetória.
- [ ] Exportar cada clipe com nome estável e duração documentada. Marcar os ciclos de locomoção para repetição na importação. Usar reprodução única para ações de duração fixa.
- [ ] Reimportar em cena limpa. Conferir o primeiro e o último quadro, a troca de estados e a ausência de deslizamento dos pés. Filmar perfil e câmera alta.
- [ ] Fazer o cliente reagir a eventos da simulação. Nenhum quadro de animação deve conceder dano, abrir a grade ou concluir a missão sozinho.
