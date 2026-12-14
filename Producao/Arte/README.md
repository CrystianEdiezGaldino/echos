# Arte 3D de Echoes of Fate

Comece pela sala de treino e pelo teste da placa. Uma pasta descreve uma frente de trabalho. Os arquivos de referência continuam nos caminhos originais. As caixas em aberto indicam tarefas e testes, inclusive quando já há uma versão em produção.

| Ordem | Entrega | Como decidir se avançamos |
|---|---|---|
| P0 | [Ari](Personagens/Ari/README.md), [animações](Animacoes/README.md) e [uma esquina do porto](Cenarios/README.md) | Identificar Ari, a saída e a placa em movimento |
| P0 | [Materiais](Texturas/README.md) e [sinais de eco e perigo](VFX/README.md) | Distinguir jogador, eco e perigo em escala de cinza e sem áudio |
| P1 | [Iara e Nilo](Personagens/README.md), [Siri de Sal](Bestiario/README.md), ponte e sino | Completar o trajeto do cais ao farol em grupo e sozinho |
| P1 | [Cervo da Maré](Bestiario/CervoDaMare/README.md) | Mostrar o aviso de cada golpe e a libertação do guardião |
| P2 | Demais NPCs, inimigos comuns e Garça | Revisar as silhuetas e testar a segunda expedição |
| A classificar | [Gato mago](Personagens/GatoMago/README.md) | Conferir o GLB entregue antes de definir seu papel |

## Como entregar uma peça

1. Registrar referência, autoria, licença, ferramenta e versão. Quando houver geração, registrar parâmetros, semente ou ID disponível. Guardar a fonte editável junto à exportação.
2. Fazer uma prova de silhueta com 1 unidade por metro. Comparar com o avatar de 1,75 m. Conferir pivô, frente, piso e altura de passagem.
3. Medir a malha após exportar. Registrar faces da fonte, triângulos do GLB, materiais, dimensões das texturas, esqueleto e clipes. Testar versões com 50% e 20% dos triângulos em objetos vistos à distância.
4. Reimportar o GLB em cena limpa. Comparar em 720p e 1080p. Anexar uma captura da câmera de jogo e um vídeo curto quando houver animação. Documentar qualquer desvio.
5. Entregar recursos de uso em jogo para `res://art` e cenas montadas para `res://world`, conforme a [arquitetura proposta](../../Echoes_of_Fate_Docs/Docs/11-Arquitetura.md). Manter fontes Blender, estudos e vídeos fora da importação automática do jogo.

## Referências gerais

- [Direção de arte e limites](../../Echoes_of_Fate_Docs/Docs/07-Arte.md)
- [Câmera e combate](../../Echoes_of_Fate_Docs/Docs/04-Combate.md)
- [Marcos P0 a P4 e testes T01 a T14](../../Echoes_of_Fate_Docs/Docs/12-Producao.md)

P2 na tabela significa a fase alfa. Tripo P2 é o gerador de malhas.
