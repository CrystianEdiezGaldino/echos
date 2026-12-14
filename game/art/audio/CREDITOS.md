# Créditos de áudio

Tudo gerado offline pela Noct Asset Forge v2.5 (projeto `echoes-of-fate`, fontes em `projects/echoes-of-fate/audio` e `projects/echoes-of-fate/music`). Música e sons são composições e montagens originais; só o material bruto abaixo vem de terceiros.

## Material bruto

| Material | Origem | Licença |
|---|---|---|
| Gravações `sfx-100` (vidro) | https://opengameart.org/content/100-cc0-sfx, autor rubberduck | CC0-1.0 |
| Gravações `rpg-sfx-80` (madeira, pedra, metal, livros, magia de fogo, gemas, correntes, fechaduras) | https://opengameart.org/content/80-cc0-rpg-sfx, autor rubberduck | CC0-1.0 |
| Gravações `sfx-100` (vidro, água, papel, madeira, metal, impactos, portas, sinos e gongo) | https://opengameart.org/content/100-cc0-sfx, autor rubberduck | CC0-1.0 |
| Receitas de som do catálogo plinkfx 0.3.0 (`ring`, `heal`, `step-heavy`) | pacote plinkfx | motor MIT, receitas CC0-1.0 |
| Instrumentos gravados da música e dos sons (cordas, piano, violino, harpa, baixo, glockenspiel, trompa, bateria) | VSCO-2-CE, https://github.com/sgossner/VSCO-2-CE | CC0 |

## Arquivos

Os efeitos ficam em `sfx/<grupo>/<cue>_NN.wav` (WAV mono 44,1 kHz, variações `_01`, `_02`...). Grupos: `chefe`, `combate`, `eventos`, `interface`, `partida`, `tecnicas` e `memoria` (assobio da memória). Cada cue é um som de evento do jogo; o catálogo que o áudio usa está em `client/audio/audio_sfx_catalog.gd`.

| Arquivo | Como foi feito |
|---|---|
| `sfx/<grupo>/<cue>_NN.wav` (114 cues, 393 arquivos) | script de cada som na forja (`audio/sfx/<grupo>/<nome>.ts`) sobre o kit `audio/sfx/_kit.ts`: gravações CC0 acima, filtros para tirar aspereza, nivelamento por loudness de curto prazo e teto de pico de -2 dBFS |
| `sfx/memoria/memoria-assobio_01.wav` | script `memoria/assobio`: síntese pura (não há assobio gravado na biblioteca) |
| `music/<area>_{explore,alert,combat}.ogg` (13 faixas, 39 arquivos) | intensidades 1, 2 e 3 da forja do mesmo trecho (`<nome>_intensity-1.wav`, `_intensity-2.wav` e `<nome>.wav`), convertidas com `ffmpeg -c:a libvorbis -q:a 5` |
| `music/<area>.json` | manifesto da forja (andamento, compassos, acordes, camadas e loop) |

Faixas: entrada, porto, mapa, templo, costa, falésias, farol, chefe (Cervo), chefe-garça, eclipse, vitória (tem final, sem loop), resumo e derrota. Os stems (`stems/*.wav`) não entram: o mixer atual tem só as três camadas de intensidade.

Andamentos e compassos vêm de cada manifesto (ex.: porto 92 BPM, templo 84 BPM, chefe 112 BPM, chefe-garça 104 BPM, vitória 72 BPM). O volume de cada faixa segue a sugestão da forja para igualar a -16 LUFS e está em `client/audio/audio_library.gd`.
