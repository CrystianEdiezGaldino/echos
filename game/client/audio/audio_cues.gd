class_name AudioCues
extends RefCounted
## Tabelas que ligam eventos do jogo a efeitos e músicas: tipos de aviso, altares, chefe,
## tempo da expedição, recompensas e sons de interface. Sem nós, testável.

const GENERIC_WARNING := {"cue": "ping-perigo", "text": "Perigo"}
## kind do aviso (vindo do servidor) -> efeito e legenda. Kinds desconhecidos usam o genérico.
const WARNING_CUES := {
	"cervo_investida": {"cue": "cervo-aviso-corrida", "text": "Investida"},
	"cervo_chifrada": {"cue": "cervo-aviso-chifrada", "text": "Chifrada"},
	"cervo_anel": {"cue": "cervo-aviso-anel", "text": "Anel de maré"},
}

const ALTAR_CUES: Array[String] = ["altar-primeiro", "altar-segundo", "altar-terceiro"]
const BELL_MOTIF_CUE := "sino-motivo"
const BELL_TOLL_CUE := "sino-toque"
const BELL_VICTORY_CUE := "sino-vitoria"

const TIMER_WARNING_CUE := "tempo-aviso"
const TIMER_PULSE_CUE := "tempo-pulso"
const TIMER_ENDED_CUE := "tempo-esgotado"
## Momentos do aviso de tempo (5 min, 2 min, 30 s), na ordem das variações 01, 02 e 03.
const TIMER_WARNING_MARKS: Array[float] = [300.0, 120.0, 30.0]
const TIMER_PULSE_SECONDS := 30.0

## Chefe (id do servidor) -> área de música. Chefe sem entrada usa a área padrão.
const BOSS_AREAS := {"cervo_da_mare": "boss"}
const DEFAULT_BOSS_AREA := "boss"
const BOSS_ALERT_PHASE := 2
const BOSS_COMBAT_PHASE := 3

const REWARD_LEVEL_CUE := "nivel"
const REWARD_ITEM_CUE := "item-comum"
const REWARD_STAMP_CUE := "item-reliquia"
const PURCHASE_CUE := "compra-entregue"
const OBJECTIVE_CUE := "objetivo"
const VICTORY_CUE := "sino-vitoria"
const DEFEAT_CUE := "derrota"
const GATE_OPEN_CUE := "grade-abre"
const PLATE_CUE := "placa"
const CHANNEL_CUE := "canal-girar"
const DOWN_CUE := "caido"
const REVIVE_CUE := "reanimar"
const DAMAGE_CUE := "dano-recebido"

## Sons de interface: não vêm do EventBus, a UI pede por AudioDirector.ui_sound(nome).
const UI_CUES: Array[String] = [
	"clique", "foco", "aba", "pagina", "voltar", "painel-abrir", "painel-fechar",
	"alternador-liga", "alternador-desliga", "deslizante", "erro",
]


## {cue, text} do aviso; o kind desconhecido cai no aviso genérico.
static func warning_info(kind: String) -> Dictionary:
	return WARNING_CUES.get(kind, GENERIC_WARNING)


static func boss_area(boss_id: String) -> String:
	return String(BOSS_AREAS.get(boss_id, DEFAULT_BOSS_AREA))


## Fase 1 explora, fase 2 alerta, dali em diante combate.
static func boss_intensity(phase: int) -> String:
	if phase >= BOSS_COMBAT_PHASE:
		return "combat"
	if phase >= BOSS_ALERT_PHASE:
		return "alert"
	return "explore"


## Índice da variação 01/02/03 do aviso de tempo mais próxima dos momentos de aviso.
static func timer_warning_variant(seconds_left: float) -> int:
	var best := 0
	for i in TIMER_WARNING_MARKS.size():
		if absf(seconds_left - TIMER_WARNING_MARKS[i]) < absf(seconds_left - TIMER_WARNING_MARKS[best]):
			best = i
	return best


## Efeito de recompensa: nível, relíquia (estampa) ou item comum. Vazio se não há o que tocar.
static func reward_cue(summary: Dictionary) -> String:
	if summary.has("level"):
		return REWARD_LEVEL_CUE
	var grants: Variant = summary.get("grants", [])
	if not grants is Array:
		return ""
	var has_item := false
	for grant in grants:
		if not grant is Dictionary:
			continue
		var kind := str((grant as Dictionary).get("kind", ""))
		if kind == "stamp":
			return REWARD_STAMP_CUE
		if kind == "item":
			has_item = true
	return REWARD_ITEM_CUE if has_item else ""
