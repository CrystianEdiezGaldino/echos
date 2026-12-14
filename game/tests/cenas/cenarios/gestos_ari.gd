extends CenaCenario
## Vitrine dos gestos da Ari (Higgsfield): a Ari (Ari.glb) fica parada em Idle e toca cada um dos
## 12 clipes de Ari_gestos.glb em sequência, com uma pausa de Idle entre eles. Log [gestos] por clipe.
## Só apresentação: não mexe em missão, diálogo nem encontro.

const ARI := "res://art/models/ari/Ari.glb"
const GESTOS := "res://art/models/ari/Ari_gestos.glb"
const BIBLIOTECA := "gestos"
const CLIPE_PARADO := "Idle"
const PAUSA_ENTRE := 0.6  # s de Idle entre um clipe e o próximo
const DESLOCAMENTO := Vector3(0.0, 0.0, 3.0)


func build(cena: CenaTeste) -> void:
	var origem := GameConst.IARA_POS + DESLOCAMENTO
	var ari := (load(ARI) as PackedScene).instantiate() as Node3D
	ari.name = "Ari"
	cena.add_child(ari)
	ari.global_position = origem
	var player := ari.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var gestos := (load(GESTOS) as PackedScene).instantiate()
	var player_gestos := gestos.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.add_animation_library(BIBLIOTECA, player_gestos.get_animation_library(""))
	gestos.free()
	var reprodutor := ReprodutorGestos.new()
	reprodutor.setup(player, _nomes_de_gestos(player))
	cena.add_child(reprodutor)
	_camera(cena, origem)
	cena._hud.hide()


func _nomes_de_gestos(player: AnimationPlayer) -> Array:
	var nomes: Array = []
	for nome in player.get_animation_list():
		if nome.begins_with(BIBLIOTECA + "/"):
			nomes.append(nome)
	return nomes


func _camera(cena: CenaTeste, origem: Vector3) -> void:
	var camera := Camera3D.new()
	cena.add_child(camera)
	var centro := origem + Vector3(0.0, 0.95, 0.0)
	camera.fov = 45.0
	camera.global_position = centro + Vector3(0.0, 0.4, 4.2)
	camera.look_at(centro)
	camera.make_current()


## Toca os clipes em sequência: Idle, gesto, Idle, próximo gesto. Escreve uma linha por clipe.
class ReprodutorGestos extends Node:
	var _player: AnimationPlayer
	var _clipes: Array = []
	var _indice := 0
	var _espera := 0.5
	var _em_gesto := false

	func setup(player: AnimationPlayer, clipes: Array) -> void:
		_player = player
		_clipes = clipes
		_player.play(CLIPE_PARADO)
		print("[gestos] %d clipes na biblioteca %s" % [clipes.size(), BIBLIOTECA])

	func _process(delta: float) -> void:
		_espera -= delta
		if _espera > 0.0:
			return
		if _em_gesto:
			_em_gesto = false
			_player.play(CLIPE_PARADO)
			_espera = PAUSA_ENTRE
			return
		if _indice >= _clipes.size():
			print("[gestos] fim: %d clipes tocados" % _indice)
			set_process(false)
			return
		_tocar(_clipes[_indice])
		_indice += 1

	func _tocar(nome: String) -> void:
		var duracao := _player.get_animation(nome).length
		_player.play(nome)
		_em_gesto = true
		_espera = duracao
		print("[gestos] %d/%d %s %.2f s" % [_indice + 1, _clipes.size(), nome, duracao])
