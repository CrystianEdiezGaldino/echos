class_name AffinityPresenter
extends Node
## Afinidade do personagem na barra de técnicas (apresentação). O servidor manda a afinidade ao entrar
## (character_affinity_changed); aqui só chama UiAbilityBar.set_affinity no HUD. A barra não é editada.

var hud: UiHud


func _ready() -> void:
	EventBus.character_affinity_changed.connect(_on_affinity_changed)


func _on_affinity_changed(_character_id: String, affinity: String) -> void:
	if hud == null or hud.abilities == null:
		push_error("AffinityPresenter: HUD sem barra de técnicas")
		return
	hud.abilities.set_affinity(affinity)
