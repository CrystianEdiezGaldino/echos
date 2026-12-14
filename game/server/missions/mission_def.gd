class_name MissionDef
extends Resource
## Definição de missão (dado puro). A lógica fica em MissionTracker.
##
## bindings: Array[Dictionary]. Cada item liga um evento confirmado a um passo:
##   event        tipo do evento ("dodge", "altar_lit", ...)
##   step         id do passo que o evento satisfaz
##   scope        "actor" (só quem agiu) ou "all" (todos os participantes)
##   require      {campo: [valores aceitos]} — filtra o evento
##   distinct_key campo do evento contado como valor distinto (ex.: "altar_id")
##   count        quantos valores distintos completam o passo (padrão 1)
##   requires_run / forbids_run   flags da instância exigidas / proibidas
## on_complete: {grants:[{kind,id,amount,once}], unlocks:[String], run_flags:[String]}
##   "once": só na primeira conclusão da conta (chave kind:id).

@export var id: String = ""
@export var title: String = ""
@export var summary: String = ""
@export var prerequisites: Array[String] = []
@export var repeatable: bool = false
@export var steps: Array[String] = []
@export var bindings: Array[Dictionary] = []
@export var on_complete: Dictionary = {}
## Missão paralela: fora da linha principal do diário.
@export var optional: bool = false
## Dentro da mesma instância, concluir de novo ao refazer os passos (treino).
@export var loop_in_run: bool = false




