class_name AiDemoEncounter
extends Node
## Ticker de demonstração para a cena de teste. Roda adversários (AiEnemyBase) em passos de
## GameConst.SIM_DT e devolve os eventos. Não decide regra de jogo: o cenário escolhe quem existe,
## quem são os alvos e converte os avisos para o barramento (danger_warning / danger_cleared).

signal events_emitted(events: Array)
signal ticked(sim_time: float)

const MAX_STEPS_PER_FRAME := 10

var enemies: Array = []
var targets_provider: Callable
var sim_time := 0.0
var _accumulator := 0.0


func _process(delta: float) -> void:
	_accumulator += delta
	var steps := 0
	while _accumulator >= GameConst.SIM_DT and steps < MAX_STEPS_PER_FRAME:
		_accumulator -= GameConst.SIM_DT
		steps += 1
		_tick()


func _tick() -> void:
	sim_time += GameConst.SIM_DT
	var targets: Array = targets_provider.call() if targets_provider.is_valid() else []
	var events: Array = []
	for enemy in enemies.duplicate():
		events.append_array((enemy as AiEnemyBase).step(GameConst.SIM_DT, targets))
	if not events.is_empty():
		events_emitted.emit(events)
	ticked.emit(sim_time)
