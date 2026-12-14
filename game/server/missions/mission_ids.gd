class_name MissionIds
extends RefCounted
## Identificadores e constantes do capítulo 1 (02-Mundo, 05-Expedicoes).

const M01 := "M01"
const M02 := "M02"
const M03 := "M03"
const M04 := "M04"
const M05 := "M05"
const S01 := "S01"
const ALL: Array[String] = ["M01", "M02", "M03", "M04", "M05", "S01"]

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

# Estados de missão por personagem.
const STATE_LOCKED := "locked"
const STATE_AVAILABLE := "available"
const STATE_ACTIVE := "active"
const STATE_COMPLETED := "completed"
const STATE_FAILED := "failed"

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
const KIND_ITEM := "item"
const KIND_STAMP := "stamp"
const KIND_REPEAT := "repeat_reward"

const BRIDGE_METHODS: Array = ["echo", "partner"]
const ALTARS_REQUIRED := 3
