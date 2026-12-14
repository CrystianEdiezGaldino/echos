# Rede e carga · ensaios reproduzíveis

**Preparação** — usar a mesma versão e semente em dois clientes e um servidor local. Registrar a versão da Godot, CPU, RAM, região se aplicável, quantidade de clientes, duração e ferramenta de simulação. Conservar os mesmos comandos e a mesma rota para comparar resultados.

## Matriz de transporte

- [ ] Medir a execução local sem atraso artificial. Registrar a latência observada e o tempo do passo do servidor.
- [ ] Aplicar 50, 100 e 180 ms separadamente, primeiro sem perda e depois com 2% de perda. Para comparar execuções, anotar se a ferramenta aplica atraso por direção ou à ida e volta e registrar o tempo de ida e volta observado.
- [ ] Em cada cenário repetir T02, T04 e T05. Comparar identificador do eco, contato com placa, carga restante, contador de altares, líder, prazo do relógio e trava. Ao reconectar, conferir o estado atual mesmo que o eco já tenha terminado.
- [ ] Simular desconexão de todos e verificar que o relógio continua. Medir retorno dentro e após a reserva de 90 s. Confirmar que um avatar ausente não age nem sustenta a partida.
- [ ] Interromper a resposta da entrega após a gravação e repetir T08. Atualizações antigas de posição podem ser descartadas. Objetivos e inventário precisam convergir sem perda nem duplicação.

## Escalar depois da prova

Começar com um jogador e avançar até quatro na expedição. Para cada perfil calcular o percentil 95 dos tempos por passo e registrar o número de amostras. A meta inicial com quatro é ficar abaixo de 33 ms por passo a 30 passos/s. Registrar também correções de movimento, atraso de confirmação e eventos em duplicidade.

Somente depois testar até 20 por área aberta e 30 por canal do porto. São hipóteses de carga. Tentar entrar com um grupo maior que o número de vagas restantes e observar se ele muda de canal inteiro. Separar métricas de instância, presença e API.

**Evidência** — guardar amostras por condição, versão, semente e participantes pseudonimizados. Excluir mensagens privadas. Uma divergência de objetivo exige correção antes de ampliar a carga.

Ver [Servidor](../../Online/Servidor/README.md) e [Arquitetura](../../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md).
