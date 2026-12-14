# Efeitos visuais e sinalização

[Arte](../README.md) · [Porto no eclipse](<../../../Reversão do tempo no porto eclipsado-2.png>) · [Acessibilidade e som](../../../Echoes_of_Fate_Docs/Docs/08-Interface-Audio.md) · [Regras do eco](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md)

Pintar cada efeito como tinta se abrindo na água, com miolo claro e borda escura. A forma permanece legível sem cor. Manter a faixa de perigo acima da decoração.

| Efeito sugerido | Evento | Leitura e término |
|---|---|---|
| FX_Eco_Trilha | Ativação confirmada | Silhueta ciano #54E5EE, contorno duplo e pontos descontínuos. Usar o trecho válido de até 4 s e remover ao trocar de sala |
| FX_Placa_Ativa | Contato aceito | Acender a espiral apenas quando o servidor confirma contato. Encerrar ao soltar, salvo trava já confirmada |
| FX_Tempo_Ponte | Trava acionada | Anéis dourados #FFC85C sobre as tábuas em restauração. Parar na posição final |
| FX_Perigo_Faixa | Aviso do Cervo | Limite sólido e hachuras #FF694D em 3 × 12 m. Preencher em 1,2 s e iniciar novo aviso para a segunda investida |
| FX_Perigo_Anel | Fase intermediária | Mostrar centro seguro por 1,5 s. Desfazer no instante da interrupção pela placa lateral |
| FX_Altar_Ativo | Ativação única | Coluna de água breve e espiral persistente. Alinhar com nota e contador |
| FX_Corrupcao | Guardião corrompido | Fissuras angulares #673E83 com luz interna. Dissolver ao libertar o Cervo e destacar o sino |

## Ensaios

- [ ] Testar em piso claro e escuro, em cinza e com som desligado. Confirmar que o eco azul e o retorno dourado continuam distinguíveis.
- [ ] Fazer coincidir três efeitos e reduzir pela metade as partículas de aliados. Repetir T10 com quatro efeitos cosméticos sobre o Cervo. A faixa e o aviso sonoro precisam continuar perceptíveis.
- [ ] Repetir T14 com interface a 150%, redução de flashes e tremor zero. Desligar grão e contorno para verificar leitura sem esses recursos.
- [ ] Conferir pausa, cancelamento, reconexão e fim de sala. Não deixar rastros de um evento cancelado. Manter origem, duração e limites de cada variante cosmética iguais aos do efeito padrão.
