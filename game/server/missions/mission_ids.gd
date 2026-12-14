class_name MissionIds
extends RefCounted
## Identificadores e constantes do capítulo 1 (02-Mundo, 05-Expedicoes).

const M00 := "M00"
const M01 := "M01"
const M02 := "M02"
const M03 := "M03"
const M04 := "M04"
const M05 := "M05"
const M06 := "M06"
const S01 := "S01"
const ALL: Array[String] = ["M00", "M01", "M02", "M03", "M04", "M05", "M06", "S01"]

# Tipos de evento confirmado de entrada.
const EV_TALK_NPC := "talk_npc"            # {actor, npc}
const EV_DODGE := "dodge"                  # {actor}
const EV_TARGET_HIT := "target_hit"        # {actor, target_id}
const EV_PLATE_ENGRAVED := "plate_engraved"  # {actor, plate_id}
const EV_ALTAR_LIT := "altar_lit"          # {altar_id}
const EV_BRIDGE_CROSSED := "bridge_crossed"  # {method: "echo"|"partner"}
const EV_DEER_FREED := "deer_freed"        # {}
const EV_NILO_FREED := "nilo_freed"        # {}
const EV_BELL_RUNG := "bell_rung"          # {actor}
const EV_TIME_EXPIRED := "time_expired"    # {}
const EV_BELL_MUTE := "bell_muted"         # {actor}: o sino do prólogo, sem som (M00)
const EV_LIGHT_LIT := "light_lit"          # {actor}: a lente do farol acesa (M06)

## Eventos aceitos depois do sino (o Ato I continua no farol). Os demais encerram a instância.
const POST_END_EVENTS: Array[String] = [EV_LIGHT_LIT, EV_TALK_NPC]

# Estados de missão por personagem.
const STATE_LOCKED := "locked"
const STATE_AVAILABLE := "available"
const STATE_ACTIVE := "active"
const STATE_COMPLETED := "completed"

# Finais registrados no diário.
const FINAL_NILO_LIVRE := "nilo_livre"
const FINAL_SEM_NILO := "sem_nilo"

# Recompensas e destravamentos.
const ITEM_BUSSOLA := "bussola"
const ITEM_LENCO := "lenco_bordado"
const STAMP_NILO := "estampa_nilo"
const UNLOCK_GRID := "grade_aberta"
const UNLOCK_QUEUE := "fila_liberada"
const UNLOCK_BRIDGE := "ponte_acesso"
const UNLOCK_BELL := "sino_interativo"
const UNLOCK_BANCADA := "bancada_aberta"
const UNLOCK_DIARIO := "diario_aberto"
const UNLOCK_VIAGEM := "viagem_aberta"
const KIND_ITEM := "item"
const KIND_STAMP := "stamp"
const KIND_REPEAT := "repeat_reward"

const BRIDGE_METHODS: Array = ["echo", "partner"]
const ALTARS_REQUIRED := 3

# Marcas de história gravadas na conta por escolha de diálogo (pedido "story_choice:<marca>").
# Lista fechada: o servidor recusa qualquer marca fora dela. Só acrescentar, nunca apagar.
const STORY_CHOICE_PREFIX := "story_choice:"
const STORY_FLAGS: Array[String] = [
	"contou_iara", "ouviu_salvia_1", "ouviu_salvia_2", "ouviu_salvia_3", "salvia_aceita", "salvia_fica",
	"forja_arquivo", "forja_moldes", "diapasoes_tain", "pena_garca"]
const CHARACTER_FLAG_PREFIX := "personagem_"
