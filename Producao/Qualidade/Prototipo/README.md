# Protótipo · roteiro de homologação

## P0 · começar pela grade

1. Usar uma sala de 24 × 16 m, placa de 2 m, grade a 12 m e trava. Confirmar que a porta fecha sem contato antes de validar o eco.
2. Rodar primeiro em solo e depois com dois clientes e um servidor. No segundo ensaio, trocar os papéis de quem segura a placa e quem atravessa.
3. Filmar as duas tentativas. Registrar posição, cargas e evento de trava. Testar também um bloqueio parcial e um total do trajeto gravado.
4. Após a passagem funcionar, acrescentar aviso de perigo, esquiva, alvo e sino. Observar cinco pessoas novas sem instrução externa. A meta experimental é que quatro expliquem a placa e resolvam em até três tentativas. Se falhar, rever a sinalização e repetir antes de ampliar o mapa.

## Casos funcionais

| Caso | Ação | Resultado a comparar |
|---|---|---|
| T01 | Pressionar V logo ao entrar | Sem eco nem perda de carga |
| T02 | Manter a placa por 4 s, ativar V e correr até a grade | O eco sustenta a passagem. A trava permanece aberta para todos após a travessia |
| T03 | Gastar mana, receber dano e usar V | A posição volta. Vida, mana, vigor, recargas, saque e tempo não voltam ao estado anterior |
| T04 | Dois clientes acionam o mesmo altar simultaneamente | Um único incremento |
| T05 | Desconectar o líder e retornar após 60 s | Líder substituído, mesma etapa, estado atual e último ponto seguro |
| T06 | Provocar duas derrotas coletivas | Uma retomada com relógio correndo e, depois, encerramento |
| T07 | Concluir os 2 s de interação do sino um passo antes, exatamente no limite e um passo depois | Só o primeiro caso vence |
| T08 | Reenviar a mesma entrega dez vezes | Uma alteração de saldo no [registro durável](../../Online/Persistencia/README.md) |
| T09 | Comprar o passe simulado após o patamar 20 e estornar | Prêmios premium revistos, gratuitos preservados. Seguir [Loja](../../Online/Loja/README.md) |
| T10 | Sobrepor quatro cosméticos ao Cervo | Faixa e áudio distinguíveis. Seguir [Apresentação](../Apresentacao/README.md) |
| T11 | Executar 100 sementes e forçar uma inválida | Entrada, altares, placa, sino e saída conectados. Máximo de 14 m até a trava. Mapa fixo após cinco falhas |
| T12 | Salvar Nilo e repetir a rota sem salvá-lo | Primeiro final preservado no diário |
| T13 | Trocar de escola e terminar o templo solo | As três escolas podem operar os canais sem bônus de tempo |
| T14 | Desligar o som e usar interface a 150% | Alertas, objetivos e interações permanecem legíveis |

## P1 · rota completa

Repetir o cais, três altares, desvio opcional, ponte, Cervo e sino com 1, 2, 3 e 4 participantes. No protótipo o relógio cobre a rota inteira por 12 minutos. Confirmar avisos com 5 minutos, 2 minutos e 30 segundos restantes. Registrar o tempo por trecho e o motivo de cada desistência. O desvio de Nilo não impede a conclusão.

Consultar [Expedições](../../../Echoes_of_Fate_Docs/Docs/05-Expedicoes.md) e [Multiplayer](../../Online/Multiplayer/README.md).
