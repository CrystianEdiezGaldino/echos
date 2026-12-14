class_name RenderFlipbook
extends Node3D
## Tocador de flipbooks em aquarela. Cada tocada usa um quad de um pool (sem alocar a cada golpe), com
## StandardMaterial3D sem luz, sem sombra e em alfa normal (nunca aditivo), na prioridade de transparência
## dos sinais de jogo (10), depois do grão de papel. A tira de quadros anda pelo uv1 a cada fps.
## Efeito de chão fica deitado; em pé e projétil giram em Y (billboard). O pivô do efeito fica na origem do nó.
## Tocado "uma vez": libera o quad no fim e avisa playback_finished. "Laço": fica até stop() ou até a vida acabar.

signal playback_finished(handle: int)  # só quando o clipe termina sozinho (não em stop nem em vida expirada)

const MAX_SLOTS := 96                 # quads do pool; ao faltar, o mais antigo é reaproveitado
const RENDER_PRIORITY := 10           # mesmo nível dos sinais de jogo em art/vfx
const NO_HANDLE := 0
const NO_LIFE := 0.0                  # vida 0 = até o fim do clipe (ou stop)
const CENTER := 0.5
const LAY_FLAT_ANGLE := -PI * 0.5     # quad no plano do chão (normal para cima)

var catalog: Dictionary = {}          # nome -> entrada de RenderVfxCatalog
var _textures: Dictionary = {}        # caminho -> Texture2D
var _free_slots: Array[MeshInstance3D] = []
var _slot_count := 0
var _active: Dictionary = {}          # handle -> estado (slot, nome, quadros, fps, laco, vida, elapsed, frame, ...)
var _next_handle := 1


func _ready() -> void:
	if catalog.is_empty():
		catalog = RenderVfxCatalog.load_entries()


func _process(delta: float) -> void:
	for handle in _active.keys():
		_advance(handle, delta)


## Toca um efeito na posição (mundo, metros). Opções: "laco" (bool), "vida" (s), "tamanho" (Vector2 em m:
## largura e comprimento do quad), "cor" (Color que tinge a textura; padrão: a cor do catálogo, branco = sem tinta). Devolve o handle
## para stop()/move(); NO_HANDLE se o nome não existe.
func play(nome: String, posicao: Vector3, direcao: Vector3 = Vector3.RIGHT, opcoes: Dictionary = {}) -> int:
	if not catalog.has(nome):
		push_error("RenderFlipbook: efeito '%s' não está no catálogo" % nome)
		return NO_HANDLE
	var entry: Dictionary = catalog[nome]
	var slot := _take_slot()
	var size: Vector2 = opcoes.get("tamanho", Vector2.ZERO)
	if size == Vector2.ZERO:
		size = RenderVfxCatalog.default_size(entry)
	_configure(slot, entry, size)
	(slot.material_override as StandardMaterial3D).albedo_color = opcoes.get("cor", entry.get("cor", Color.WHITE))
	var handle := _next_handle
	_next_handle += 1
	var state := {
		"slot": slot,
		"nome": nome,
		"quadros": int(entry["quadros"]),
		"fps": float(entry["fps"]),
		"laco": bool(opcoes.get("laco", entry["laco"])),
		"vida": float(opcoes.get("vida", NO_LIFE)),
		"chao": bool(entry["chao"]),
		"yaw": _yaw_for(direcao),
		"elapsed": 0.0,
		"frame": -1,
	}
	_active[handle] = state
	_place(state, posicao)
	slot.visible = true
	return handle


## Muda a posição de um efeito tocando (ex.: preso a um personagem ou a um eco).
func move(handle: int, posicao: Vector3) -> void:
	if _active.has(handle):
		_place(_active[handle], posicao)


## Para o efeito agora, sem aviso de fim. Handle inexistente é ignorado.
func stop(handle: int) -> void:
	if _active.has(handle):
		_release(handle)


func is_active(handle: int) -> bool:
	return _active.has(handle)


func frame_of(handle: int) -> int:
	return int(_active[handle]["frame"]) if _active.has(handle) else -1


func active_count() -> int:
	return _active.size()


func pool_size() -> int:
	return _slot_count


## Quad usado por um handle (para testes e para vitrines). Null se o handle não está tocando.
func slot_of(handle: int) -> MeshInstance3D:
	return _active[handle]["slot"] if _active.has(handle) else null


## Nomes dos efeitos tocando agora.
func active_names() -> Array[String]:
	var names: Array[String] = []
	for state in _active.values():
		names.append(String(state["nome"]))
	return names


func _advance(handle: int, delta: float) -> void:
	var state: Dictionary = _active[handle]
	state["elapsed"] = float(state["elapsed"]) + delta
	var vida := float(state["vida"])
	if vida > NO_LIFE and float(state["elapsed"]) >= vida:
		_release(handle)
		return
	var frames := int(state["quadros"])
	var frame := int(floor(float(state["elapsed"]) * float(state["fps"])))
	if bool(state["laco"]):
		frame = frame % frames
	elif frame >= frames:
		_release(handle)
		playback_finished.emit(handle)
		return
	if frame != int(state["frame"]):
		state["frame"] = frame
		_set_frame(state["slot"], frame, frames)


func _release(handle: int) -> void:
	var slot: MeshInstance3D = _active[handle]["slot"]
	slot.visible = false
	_free_slots.append(slot)
	_active.erase(handle)


func _take_slot() -> MeshInstance3D:
	if not _free_slots.is_empty():
		return _free_slots.pop_back()
	if _slot_count < MAX_SLOTS:
		_slot_count += 1
		return _new_slot()
	_release(_oldest_handle())
	return _free_slots.pop_back()


func _oldest_handle() -> int:
	var oldest := NO_HANDLE
	var oldest_age := -1.0
	for handle in _active:
		var age := float(_active[handle]["elapsed"])
		if age > oldest_age:
			oldest_age = age
			oldest = handle
	return oldest


func _new_slot() -> MeshInstance3D:
	var slot := MeshInstance3D.new()
	slot.name = "Quad_%d" % _slot_count
	slot.mesh = QuadMesh.new()
	slot.material_override = _new_material()
	slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slot.visible = false
	add_child(slot)
	return slot


func _new_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.disable_receive_shadows = true
	material.render_priority = RENDER_PRIORITY
	return material


## Ajusta quad, textura, billboard e pivô para o efeito. O pivô é deslocado no próprio quad, então o billboard gira em torno dele.
func _configure(slot: MeshInstance3D, entry: Dictionary, size: Vector2) -> void:
	var quad := slot.mesh as QuadMesh
	quad.size = size
	quad.center_offset = _pivot_offset(entry["pivo"], size)
	var material := slot.material_override as StandardMaterial3D
	var frames := int(entry["quadros"])
	material.albedo_texture = _texture(str(entry["textura"]))
	material.uv1_scale = Vector3(1.0 / frames, 1.0, 1.0)
	material.uv1_offset = Vector3.ZERO
	material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if bool(entry["chao"]) else BaseMaterial3D.BILLBOARD_FIXED_Y


## Pivô em fração do quadro (0,0 = canto superior esquerdo) -> deslocamento do centro do quad em metros.
static func _pivot_offset(pivo: Vector2, size: Vector2) -> Vector3:
	return Vector3(-(pivo.x - CENTER) * size.x, -(CENTER - pivo.y) * size.y, 0.0)


func _place(state: Dictionary, posicao: Vector3) -> void:
	var slot: MeshInstance3D = state["slot"]
	if bool(state["chao"]):
		var orientation := Basis(Vector3.UP, float(state["yaw"])) * Basis(Vector3.RIGHT, LAY_FLAT_ANGLE)
		slot.transform = Transform3D(orientation, posicao + Vector3.UP * GameConst.RENDER_FX_LIFT)
	else:
		slot.transform = Transform3D(Basis.IDENTITY, posicao)


## Ângulo em Y que leva +X do efeito para a direção do golpe (efeitos direcionais apontam para +X).
static func _yaw_for(direcao: Vector3) -> float:
	var plana := Vector3(direcao.x, 0.0, direcao.z)
	if plana.length_squared() < 0.000001:
		return 0.0
	return atan2(-plana.z, plana.x)


func _set_frame(slot: MeshInstance3D, frame: int, frames: int) -> void:
	(slot.material_override as StandardMaterial3D).uv1_offset = Vector3(float(frame) / float(frames), 0.0, 0.0)


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var texture := load(path) as Texture2D
		if texture == null:
			push_error("RenderFlipbook: textura não carregou %s" % path)
		_textures[path] = texture
	return _textures[path]
