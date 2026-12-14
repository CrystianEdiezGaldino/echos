class_name SimTicker
extends Node
## Relógio de simulação da cena de teste: chama step_fn(dt) em passos fixos de GameConst.SIM_DT, como o
## servidor. Não decide regra: quem decide é o puzzle ou o diretor de encontros passado em step_fn.

const MAX_STEPS_PER_FRAME := 10

var step_fn: Callable
var sim_time := 0.0
var _accumulator := 0.0


func _process(delta: float) -> void:
	_accumulator += delta
	var steps := 0
	while _accumulator >= GameConst.SIM_DT and steps < MAX_STEPS_PER_FRAME:
		_accumulator -= GameConst.SIM_DT
		steps += 1
		sim_time += GameConst.SIM_DT
		if step_fn.is_valid():
			step_fn.call(GameConst.SIM_DT)
