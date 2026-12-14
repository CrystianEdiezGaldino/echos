# Multiplayer · grupos e reentrada

**Entrada** — sala local com autoridade do servidor comprovada. Em P1 usar seleção local de participantes. Em P2 integrar os convites, a fila e a persistência.

## Montar o grupo

- [ ] Formar grupos por região e atividade, sem exigência de classe. Informar quem ainda precisa de M02 ou M03. Permitir o retorno de veteranos.
- [ ] Aos 45 s de espera, oferecer iniciar com os presentes ou aguardar mais. Abrir confirmação de 20 s. Cancelamento devolve o grupo à preparação sem consumo de entrada.
- [ ] Reservar lugar para todo o grupo no canal. Se faltar espaço, escolher outro em conjunto. Emitir ingresso individual temporário e iniciar a contagem da rota somente após as confirmações.
- [ ] Congelar os participantes no início. Impedir reposição e expulsão durante o chefe. Ao sair o líder, promover o conectado mais antigo. Reiniciar por maioria absoluta.
- [ ] Separar chat local e do grupo. Testar pings de objetivo, ajuda e perigo, bloqueio, silêncio, restrição de convites e limite de repetição. Em P3, emitir protocolo privado de denúncia e registrar revisão e recurso separadamente.

## Manter a partida

| Situação | Comportamento a verificar |
|---|---|
| PV zerados | Queda por 20 s. Aliado segura E por 3 s para recuperar 40% dos PV. Dano interrompe a ajuda. Após o prazo, observar até a próxima sala |
| Primeira queda coletiva ou solo | Uma retomada da sala com inimigos restaurados e relógio em curso |
| Segunda queda coletiva ou tempo esgotado | Encerrar sem nova retomada |
| Desconexão | Reservar vaga por 90 s. Ausente não age nem conta como sobrevivente. Se todos caírem da conexão, manter o relógio e respeitar a janela |
| Retorno em 60 s | Reenviar objetivos, tempo, ecos ativos, novo líder e último ponto seguro. Não restaurar estado antigo do cliente |
| Retorno após 90 s | Confirmar fim da reserva e não inserir substituto |

Para conferir a escala fixa do Cervo, testar grupos de 1, 2, 3 e 4 com respectivamente 3.600, 5.940, 8.280 e 10.620 PV. Uma saída não recalcula a vida inicial.

Registrar T05–T07 no [roteiro](../../Qualidade/Prototipo/README.md). Consultar [regras online](../../../Echoes_of_Fate_Docs/Docs/09-Online.md).
