# Texturas e materiais

[Arte](../README.md) · [Amostra de chão](../../../Texturas/Terreno/orla-aquarela/previa.png) · [Manifesto da forja](../../../Texturas/Terreno/orla-aquarela/materials.json) · [Receita de pintura](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md)

O conjunto de trabalho é `Texturas/Terreno/orla-aquarela`. Há oito pares de mapas de 1024 px. A pasta `orla-aquarela-revisao` traz amostras para comparação. Os estudos `painted`, `pixel` e `realistic` são históricos.

| Material | Destino | uvScale no manifesto |
|---|---|---:|
| harbor_cobble | Praça e vias | 0.20 |
| harbor_mosaic | Espirais da praça | 0.20 |
| temple_flagstone | Lajes do templo | 0.14 |
| shell_sand | Costa das Conchas | 0.12 |
| salt_cliff | Falésias do Sal | 0.07 |
| coast_grass | Encostas e canteiros | 0.12 |
| path_dirt | Trilhas | 0.12 |
| pier_planks | Cais | 0.25 |

## Integração de terreno

- [ ] Copiar os pares e o manifesto para `res://art/terrain` quando o terreno for integrado. Usar o mesmo alinhamento UV para as duas variantes da praça.
- [ ] Preservar o alfa. Em `_albedo_height.png`, RGB guarda a cor e A guarda altura. Em `_normal_roughness.png`, RGB guarda a normal OpenGL e A guarda a rugosidade.
- [ ] Para esses pares do Terrain3D, usar VRAM Compressed, mipmaps ligados e Normal Map desligado. Conferir o alfa após a importação. Não tratar a altura como transparência.
- [ ] Repetir cada mapa em uma grade 3 × 3. Conferir emendas, brilho em ângulo rasante e cintilação ao mover a câmera. Misturar calçamento e mosaico. As juntas das pedras devem permanecer alinhadas.
- [ ] Comparar com Ari sob luz neutra e no eclipse. Testar baixa intensidade de normal e rugosidade próxima de 0,9. Registrar a amostra na cena real.

## Pintura de modelos

Aplicar aguadas amplas, pigmento mais escuro nas bordas, linha sépia interrompida e duas faixas suaves de sombra violeta. Guardar o brilho do metal na pintura. Conferir a leitura antes e depois da compressão. No avatar, preservar a fonte 4K e comparar com uma cópia 2K.

Para reproduzir os pisos, usar Noct Asset Forge 2.5.0 com `npm run godot -- materials echoes-of-fate --set coast --style watercolor` na instalação da forja. A semente registrada é `echoes-of-fate`. Exportar a revisão em destino separado e comparar antes de substituir os pares atuais.
