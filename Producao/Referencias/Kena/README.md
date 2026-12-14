# Referência • Kena: Bridge of Spirits

[Produção](../../README.md) · [Cenários](../../Arte/Cenarios/README.md) · [Blocagem da Maré](../../Arte/Cenarios/BlocagemMare.md)

Estudo de composição de cenário, puzzles e ritmo a partir de um walkthrough completo e sem comentário (YouTube `GXBJXnExl0U`, 6 h 30, assistido em 360p). Kena é o jogo mais parecido com o nosso na ideia de acalmar em vez de matar.

**Regra de uso.** Daqui saem princípios: como guiar o olhar, ensinar uma mecânica e dosar o ritmo. Não copiar arte, fases, personagens nem o visual do Kena. O Echoes continua em aquarela, com ilhas, eco e sinos próprios.

## O que tem aqui

| Arquivo | Conteúdo |
|---|---|
| [para-echoes.md](para-echoes.md) | **Comece aqui.** Cada lição ligada a um ponto do nosso jogo |
| [mapa.json](mapa.json) | O vídeo inteiro em trechos: tempo, área, tipo, composição e mecânica |
| [puzzles.json](puzzles.json) | Cada puzzle: problema, solução, pista visual e duração |
| [docs/](docs/) | Composição de cenário, ensino de mecânica, ritmo, chefes e o mundo que se cura |
| [prints/](prints/) | Quadros que mostram bem cada lição, nomeados pelo tempo do vídeo |
| [trechos/](trechos/) | Trabalho bruto de cada subagente, uma parte do vídeo por arquivo |

## Formato dos trechos

Cada item de `mapa.json` (e de `trechos/parte-N.json`):

```json
{
  "inicio": "00:42:00",
  "fim": "00:51:00",
  "area": "nome descritivo da área",
  "tipo": "exploracao | puzzle | combate | chefe | historia | coleta | travessia | hub",
  "resumo": "o que o jogador faz",
  "composicao": ["como o cenário guia o olhar, enquadra o destino ou separa caminho de decoração"],
  "mecanica": ["mecânica usada ou ensinada aqui"],
  "ensino": "se uma mecânica nova aparece: como o jogo ensina sem texto",
  "ritmo": "tensão, alívio ou recompensa",
  "prints": ["prints/00-44-20_ponto-de-vista.jpg"],
  "licao_echoes": "o que isso sugere para o nosso jogo, em uma frase"
}
```

Cada item de `puzzles.json`:

```json
{
  "tempo": "01:12:40",
  "area": "...",
  "problema": "...",
  "solucao": "...",
  "pista_visual": "como o cenário mostra a resposta",
  "mecanicas": ["..."],
  "duracao_seg": 90,
  "dificuldade": "1-5",
  "prints": ["..."],
  "analogo_echoes": "puzzle nosso que poderia usar a mesma ideia com o eco"
}
```

## Como foi feito

Quadros a cada 20 s do vídeo em 360p, juntados em 130 folhas 3×3 com o tempo escrito em cada quadro. Cada folha cobre 3 minutos. Quatro subagentes analisaram um quarto do vídeo cada e salvaram 60 prints nos momentos-chave. Os prints de 04:54 em diante são recortes das folhas e mostram o tempo no canto. O vídeo e as folhas ficaram fora do repositório.

Resultado: 197 trechos em `mapa.json` e 21 puzzles em `puzzles.json`, ordenados pelo tempo. O campo `parte` diz de que leitor veio cada um. Os tempos podem ter erro de alguns segundos. Os campos `licao_echoes` e `analogo_echoes` são ideias brutas: a tradução revisada está em [para-echoes.md](para-echoes.md).

## Docs por tema

1. [Composição e guia do olhar](docs/01-composicao-e-guia-do-olhar.md)
2. [Ensino de mecânica](docs/02-ensino-de-mecanica.md)
3. [Ritmo](docs/03-ritmo.md)
4. [Chefes e acalmar](docs/04-chefes-e-acalmar.md)
5. [Corrupção e cura](docs/05-corrupcao-e-cura.md)
6. [Opcionais e interface](docs/06-opcionais-e-interface.md)
