# Interface, acessibilidade, VFX e áudio

## Aquarela na interface e nos efeitos

Proposta para alinhar com o capítulo 07, a validar na primeira tela.

- Painéis como papel quente com moldura fina dourada e espiral nos cantos, como nas fichas de personagens e do bestiário. Texto em tinta índigo ou sépia, nunca preto puro.
- Todo papel da interface é pergaminho feito à mão: creme quente, fibra fina, manchas de umidade suaves e borda que escurece em sépia em direção ao corte. Painéis grandes têm a borda rasgada, mostrando uma base escura dentro da moldura dourada, e um canto dobrado. Cartões, abas e espaços de item têm o corte levemente irregular, nunca reto.
- Ícones de técnica pintados como aguada sobre fundo índigo, com a cor da afinidade em área pequena.
- Efeitos como tinta na água: mancha que se abre, borda mais escura e miolo claro. Sem partícula fotográfica.
- As cores de sinalização do capítulo 07 continuam saturadas e chapadas. Perigo, eco e tempo precisam se destacar da aquarela, e não se misturar a ela.
- Testar contraste de todo texto sobre o papel, inclusive no modo de alto contraste e com a interface a 150%.

## Percurso de telas

Entrada → seleção do avatar → porto → mapa de expedição → grupo pronto → partida → resumo → porto. No mapa mostrar região, objetivo, duração, recompensas já recebidas e botões Solo e Encontrar grupo. Falta de conexão abre Reconectar com retorno seguro ao porto. O resumo separa progresso do personagem, diário e passe.

## HUD de combate

- Canto superior esquerdo com retrato, PV e mana numéricos, equipe, estado caído e objetivo atual. Exemplo “Ative os altares · 2/3”.
- Topo central com tempo e vida do chefe. Nos últimos 30 s, mostrar ícone de sino pulsante e legenda. Direita com mapa circular orientado como a câmera. Marcar a rota principal e o ponto de reunião.
- Base central com Q, R, F, C e recargas numéricas. T se expande quando pronto. V mostra duas cargas e uma linha de quatro segundos. Abaixo do avatar, vigor só durante gasto.
- E junto ao alvo destaca a ação mais próxima. Prioridade para reanimar, objetivo, NPC e coleta. Mostrar o nome do alvo antes de segurar. Se o alvo sair de alcance, interromper e explicar.
- No modo de câmera Cena, esconder minimapa e barra de técnicas e manter retrato e objetivo. Tudo volta junto com a vista de cima.
- A loja fica no porto. O painel de derrota oferece Repetir e Voltar, sem oferta paga.

## Peças feitas na forja

Primeira versão das telas e componentes, feita na Noct Asset Forge (projeto `echoes-of-fate`, pasta `source/ui`) e copiada para `Interface/` na raiz do jogo. As imagens oficiais não têm texto. Nomes, números e letras de tecla são escritos pelo jogo. As prévias com texto de exemplo ficam em `Interface/previas`. Exportação em dobro do tamanho lógico. As telas inteiras têm 1280 × 720 e servem de referência de montagem.

| Pasta | Conteúdo |
|---|---|
| `Interface/telas` | Entrada, avatar, mapa de expedição, grupo pronto, resumo, derrota, reconectar, inventário, passe, loja e opções |
| `Interface/menu` | Painel de papel, faixa de título, divisor, abas, campo de texto, alternador, deslizante, botões e botão fechar |
| `Interface/mapa` | Mapa pintado de Orla, sem nomes, e pinos aberto, atual e bloqueado |
| `Interface/grupo` | Cartão de membro e marcas pronto e aguardando |
| `Interface/inventario` | Espaços de item comum, raro e relíquia, conchas e fragmentos |
| `Interface/passe` | Medalhas bloqueada, alcançada e resgatada |

Pendências • conferir contraste do texto sobre o papel, testar a escala de 150% e substituir a área de prévia da loja por imagens dos cosméticos.

## Feedback por evento

| Evento | Imagem | Som e legenda |
|---|---|---|
| Eco pronto | Duas espirais completas | Dois estalos de vidro |
| Eco usado | Silhueta com atraso e trilha de pontos | Arpejo invertido e “Eco ativo” |
| Corrida do Cervo | Faixa hachurada preenchendo até a borda | Casco e “Investida” |
| Altar ligado | Coluna de água e espiral permanente | Nota ascendente e contador |
| Vitória | Dissolver sombra, abrir luz quente | Acorde de sino e nome do final |

Manter a área de dano acima da decoração. Limitar partículas dos aliados a metade quando três efeitos coincidirem. Nunca ocultar sinais de perigo. Todo cosmético herda duração, origem e limites do efeito padrão.

## Trilha adaptativa

Clima geral leve, suave e de paz, pedido pelo criador em 13/12/2026: harmonia consonante, dinâmica baixa, melodias com respiro e instrumentos delicados (harpa, piano suave, cordas em legato, flauta, glockenspiel discreto). O motivo do sino volta em todas as faixas. Combate e perigo sobem a tensão com mais camadas e movimento, nunca com tambores pesados, dissonância áspera ou volume alto. Os efeitos sonoros seguem o mesmo clima: macios, quentes e sem estridência.

Porto em 92 BPM com cordas dedilhadas e flauta. Templo em 84 com gotas e piano. Chefe em torno de 112 com percussão macia, cordas em movimento e harpa, mais intenso que a exploração sem ficar agressivo. Gerar três camadas sincronizadas de 16 compassos por ambiente. Mudar na virada do compasso entre exploração, alerta e combate. No toque final, silenciar percussão e sustentar a nota do terceiro altar.

Oferecer controles independentes de música, voz e efeitos, legendas com direção, redução de flashes, tremor zero, escala de 80 a 150%, alto contraste, alternância para segurar e remapeamento. Testar textos longos, teclado sem mouse nos menus e leitura sem áudio.
