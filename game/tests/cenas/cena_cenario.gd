class_name CenaCenario
extends RefCounted
## Base dos cenários da cena de teste (tests/cenas/cena_teste.tscn). Cada cenário é um arquivo em
## tests/cenas/cenarios/<nome>.gd que estende esta classe e sobrescreve, se precisar:
##   server_ready(cena)  servidor pronto, antes de o cliente entrar (estado inicial de missões, por exemplo)
##   build(cena)         cliente pronto: geometria simples extra, e o roteiro (cena.run_script(passos))
## cena é o CenaTeste (cena_teste.gd): traz _chapter (sistemas do capítulo), _server, _local, _dialogue.

const DIR := "res://tests/cenas/cenarios"


## Cenário pelo nome (sem .gd). Nome desconhecido: erro e cenário vazio (o jogo abre sem roteiro).
static func named(scenario_name: String) -> CenaCenario:
	var path := "%s/%s.gd" % [DIR, scenario_name]
	if not ResourceLoader.exists(path):
		push_error("cena de teste: cenário desconhecido '%s' (esperado %s)" % [scenario_name, path])
		return CenaCenario.new()
	var script := load(path) as GDScript
	return script.new() as CenaCenario


func server_ready(_cena: CenaTeste) -> void:
	pass


func build(_cena: CenaTeste) -> void:
	pass


## M01 a M03 feitos pelo servidor, com a mesma sequência dos testes de integração (test_cervo_flow.gd).
## A ponte e o sino só liberam depois disso; o roteiro não precisa fazer as missões à mão.
static func complete_m03(cena: CenaTeste, pid: String) -> void:
	var missions: MissionSystem = cena._chapter["missions"]
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in GameConst.TEMPLE_ALTAR_IDS:
		missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": str(altar)})
