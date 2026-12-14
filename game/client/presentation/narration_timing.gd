class_name NarrationTiming
extends RefCounted
## Tempos e cores da narração (roteiro do clima de paz): tudo lento e macio, sem corte seco.
## Só apresentação: nenhum valor aqui decide regra de jogo.

const LAYER := 20                       # CanvasLayer da narração, acima do HUD
const LEGEND_FADE_SECONDS := 1.2        # legenda entra e sai em fade
const LEGEND_CHARS_PER_SECOND := 34.0   # mais lenta que a caixa de diálogo (46)
const CARD_FADE_SECONDS := 2.2          # cartão de capítulo entra e sai em fade
const CARD_HOLD_SECONDS := 4.0          # tempo com o cartão parado na tela
const SEA_FADE_IN_SECONDS := 3.0
const SEA_FADE_OUT_SECONDS := 3.5
const SEA_VOLUME_DB := -16.0
const SEA_SILENT_DB := -60.0
const PROLOGUE_BLACK_HOLD_SECONDS := 2.5  # tela preta com o mar antes da primeira fala
const DISSOLVE_SECONDS := 6.0           # aguada das bordas até o papel branco
const AFTER_DISSOLVE_SECONDS := 1.0     # papel parado antes do cartão
const PROLOGUE_TOPIC := "prologo"
const PROLOGUE_CHAPTER := 1
const BLACK_COLOR := Color("#14121F")   # índigo bem escuro, sem preto puro
const PAPER_COLOR := Color("#F4ECDC")
