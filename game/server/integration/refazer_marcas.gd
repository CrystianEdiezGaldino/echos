class_name RefazerMarcas
extends RefCounted
## Melhor marca de cada sala refeita (menos passos), guardada em user:// com ConfigFile. Chave única: seção
## "refazer" e chave = id da sala. Grava só quando não há marca ou quando a nova tem menos passos.
## Nunca apaga outras salas: cada escrita lê o arquivo antes.

const DEFAULT_PATH := "user://refazer_marcas.cfg"
const SECTION := "refazer"
const NONE := -1

var path: String


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


## Melhor marca da sala em passos, ou NONE.
func best(room_id: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return NONE
	return int(cfg.get_value(SECTION, room_id, NONE))


## Registra uma tentativa. Devolve true só se virou a melhor marca e foi gravada.
func record(room_id: String, steps: int) -> bool:
	var current := best(room_id)
	if current != NONE and steps >= current:
		return false
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value(SECTION, room_id, steps)
	var err := cfg.save(path)
	if err != OK:
		push_error("RefazerMarcas: falha ao gravar '%s' (erro %d)" % [path, err])
		return false
	return true
