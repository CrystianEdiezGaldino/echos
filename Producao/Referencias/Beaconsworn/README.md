# Referência • Beaconsworn (jogo de navegador pintado à mão)

[Referências](../Kena/README.md) · [07-Arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md) · [14-Roteiro](../../../Echoes_of_Fate_Docs/Docs/14-Roteiro.md)

Fonte: post "Fable 5.2 Coded It, 21 Prompts Painted It: A Hand-Inked Game", de @adilinthewildtempo no blog da Higgsfield (9/11/2026), lido em 14/12/2026. É um jogo de navegador em three.js, com cerca de 3.100 linhas em 27 arquivos. Toda a arte veio de 21 prompts de imagem, com 35 imagens aproveitadas por cerca de 100 créditos.

**Regra de uso.** Igual à do Kena: só princípios e fluxo de trabalho. O jogo deles é um cavaleiro em tinta sumi-e com vermelho. O nosso é aquarela calma sobre papel, com ilhas, maré e sinos. Não copiar personagem, fase nem paleta.

## 1. Consistência de arte: uma linha de estilo em todo prompt

Eles colam a mesma frase de estilo no fim de todos os prompts, e isso basta para 35 imagens parecerem um conjunto só. Só os personagens usam imagem de referência. Cenário, céu, telhas e sprites saem só de texto.

**No Echoes:** a linha de estilo oficial está no [07-Arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md), seção "Linha de estilo para gerar imagens". Ela vale para a forja, a Higgsfield, o Tripo e qualquer gerador.

## 2. Personagem pintado por cima do T-pose do esqueleto

1. Renderizar o manequim do esqueleto de animação em T-pose.
2. Anexar como referência e pedir "repinte este manequim como <personagem> na MESMA pose, proporções e enquadramento", em vista frontal ortográfica, com dedos separados, mãos vazias, luz chapada e fundo cinza liso.
3. Imagem para 3D: o modelo sai na pose e nas proporções do esqueleto.
4. No Blender, escalar pela envergadura dos braços até o manequim, reduzir para o orçamento (eles usaram 50 mil triângulos e uma textura 2048) e **transferir os pesos do manequim** em vez de fazer rig. Exportar GLB e renderizar a pose de descanso e mais seis poses para conferir braços, tecido e pés.

**No Echoes:** é o encaixe que falta no fluxo do Tripo, onde os rigs automáticos trazem surpresas (pinças caídas, root motion). Para Ari, Aria, Bram, Íris e o elenco, gerar a ficha sobre o T-pose do esqueleto Mixamo que já usamos e transferir pesos. Inimigos e chefes usam o mesmo prompt com outros substantivos. Guardar o manequim renderizado em `Producao/Arte/Personagens/manequim_tpose.png` quando for feito.

## 3. Texturas de cenário prontas para jogo

- Telhas: vista frontal ortográfica, sem perspectiva, luz chapada, sem sombra, sem objetos e sem texto, com bordas que emendam.
- Um script curto em Python faz as telhas emendarem, tira o fundo branco dos sprites e corta uma folha com três peças em três arquivos.

**No Echoes:** a forja já faz chão sem emenda. Para os sprites e as peças soltas (bandeiras, placas, ícones de mapa), seguir o mesmo padrão: fundo liso, peças afastadas numa folha só e recorte por script (já existe `Producao/scripts/recortar_turnaround.py` para turnarounds).

## 4. Mecânicas que eles têm, traduzidas para o nosso mundo

| No Beaconsworn | Ideia para o Echoes | Onde caberia |
|---|---|---|
| Corda para balançar sobre a ponte quebrada | Corda de sino solta que o eco segura enquanto o jogador atravessa | Ilha do Sino ou Ilhas Suspensas |
| Hera e escadas para escalar, com poses por IK em apoios reais | Subida curta por rede de pesca ou cordame de barco, com os apoios marcados em dourado | Falésias do Sal (capítulo 7) |
| Três sinos na ordem gravada numa placa | Já temos sinos e a ordem das faces no templo (puzzle T2). Não repetir a ideia deles | — |
| Espelhos que levam um raio de luz até um selo | A luz do farol refletida por lentes até um altar apagado | Farol (capítulo 5) ou Forja Baixa |
| Bloco empurrado que segura o contrapeso de um elevador | O eco segura o contrapeso enquanto o jogador sobe no elevador de carga | Forja Baixa (capítulo 8) |
| Tirolesa sobre a muralha | Já temos as correntes de vento entre ilhas | Ilhas Suspensas (capítulo 11) |
| Chefe em duas fases | Já temos fases nos três chefes | — |

Escalada e corda pedem poses de personagem (IK). A parte de movimento (`client/player`) está com outra frente agora. Antes de implementar, combinar com ela e testar na cena de teste.

## 5. Sensação e robustez

- **Queda longa não mata:** volta ao último chão seguro e perde 10 PV. O nosso jogo já tem essa regra (05-Expedições: última plataforma e 10% dos PV máximos).
- **Resolução automática:** em GPU fraca, o jogo baixa a própria resolução. É uma boa ideia para o nosso pós-processamento de aquarela, que é caro.
- **Um robô que joga tudo depois de cada mudança:** um bot joga o jogo inteiro com teclas reais, em cerca de 2,5 min. Nós já temos roteiros na cena de teste (`ato1_campanha`, `ato1_sequencia`). O próximo passo é um roteiro único que atravessa o Ato I inteiro e falha se travar.

## 6. Três bugs que eles contam

1. A câmera escorregava porque um vetor temporário era reaproveitado para duas coisas.
2. A cabeça girava na corda porque uma rotação era somada sobre ela mesma a cada quadro.
3. O personagem grudava no elevador até o elevador virar um colisor sem corpo físico.

Vale conferir os três no nosso `client/camera` e em qualquer plataforma móvel (plataformas de eco, correntes de vento).
