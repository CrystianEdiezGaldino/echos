# Créditos de áudio

Tudo gerado offline pela Noct Asset Forge v2.5 (projeto `echoes-of-fate`, fontes em `projects/echoes-of-fate/audio` e `projects/echoes-of-fate/music`). Música e sons são composições e montagens originais; só o material bruto abaixo vem de terceiros.

## Material bruto

| Material | Origem | Licença |
|---|---|---|
| Gravações `sfx-100` (vidro) | https://opengameart.org/content/100-cc0-sfx, autor rubberduck | CC0-1.0 |
| Gravações `rpg-sfx-80` (madeira, pedra, metal) | https://opengameart.org/content/80-cc0-rpg-sfx, autor rubberduck | CC0-1.0 |
| Receitas de som do catálogo plinkfx 0.3.0 (`ring`, `heal`, `step-heavy`) | pacote plinkfx | motor MIT, receitas CC0-1.0 |
| Instrumentos gravados da música (cordas, piano, violino, harpa, baixo, glockenspiel, bateria) | VSCO-2-CE, https://github.com/sgossner/VSCO-2-CE | CC0 |

## Arquivos

| Arquivo | Como foi feito |
|---|---|
| `sfx/eco_pronto.wav` | `npm run new-sound -- echoes-of-fate eco/pronto` + script: dois vidros gravados + sino do catálogo |
| `sfx/eco_usado.wav` | script `eco/usado`: arpejo de vidros gravados tocados em reverso |
| `sfx/cervo_casco_{1,2,3}.wav` | script `cervo/casco` (3 variações): madeira e pedra gravadas + pancada sintetizada |
| `sfx/altar_nota.wav` | script `altar/nota`: sino do catálogo + parciais de seno + vidro; o jogo afina para os três altares |
| `sfx/memoria_assobio.wav` | script `memoria/assobio`: síntese pura (não há assobio gravado na biblioteca) |
| `sfx/sino_sustentada.wav` | script `sino/sustentada`: sol 784 Hz, nota do terceiro altar |
| `sfx/perigo_aviso.wav` | script `perigo/aviso`: metal gravado + pancadas sintetizadas |
| `music/<area>_{explore,alert,combat}.ogg` | `npm run new-music -- echoes-of-fate <area> --mood town|mystic|battle`, `npm run export-music -- echoes-of-fate`; intensidades 1, 2 e 3 do mesmo loop de 16 compassos, convertidas com ffmpeg (libvorbis q5) |
| `music/<area>.json` | manifesto da forja (andamento, acordes, camadas) |

Porto 92 BPM (re mixolídio), templo 84 BPM (la dórico), chefe 140 BPM (mi menor harmônico). 16 compassos cada. Sem flauta gravada na biblioteca: a "flauta" do porto é o violino em oitava aguda.
