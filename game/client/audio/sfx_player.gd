class_name SfxPlayer
extends Node
## Pool de vozes para efeitos curtos no barramento Efeitos. Rouba a voz mais antiga se estiver cheio.

const VOICES := 8

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = AudioBuses.SFX
		add_child(p)
		_players.append(p)


## Toca uma variação (0 = _01) de um efeito do catálogo.
func play(cue: String, variant: int = 0, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if _players.is_empty():
		return
	var chosen: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _players[_next]
		_next = (_next + 1) % _players.size()
	chosen.stream = AudioLibrary.load_sfx(cue, variant)
	chosen.pitch_scale = pitch
	chosen.volume_db = volume_db
	chosen.play()
