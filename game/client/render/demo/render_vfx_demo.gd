class_name RenderVfxDemo
extends Node3D
## Vitrine dos 43 efeitos em flipbook sobre o chão de aquarela, em páginas de 3 x 3 (show_page).
## Câmera alta a 55°, como a vitrine de sinais. A legenda mostra os nomes da página.
## Captura: tests/render/capture_vfx.gd (grava tests/_captures/vfx_pagina_N.png).

const PAGE_COLUMNS := 3
const PER_PAGE := 9
const CELL := 12.0                     # m entre centros (perigo-faixa tem 12,5 m)
const CAMERA_PITCH := 55.0
const CAMERA_DISTANCE := 44.0
const CAMERA_FOV := 40.0
const FLOOR_SIZE := Vector2(60.0, 50.0)
const SUN_PITCH := -48.0
const SUN_YAW := 38.0
const SUN_ENERGY := 0.9

var flipbook: RenderFlipbook
var names: Array[String] = []
var _post: RenderWatercolorPost
var _label: Label
var _handles: Array[int] = []
var _page := 0


func _ready() -> void:
	flipbook = RenderFlipbook.new()
	add_child(flipbook)
	names.assign(flipbook.catalog.keys())
	_build_world()
	_build_camera()
	_build_hud()
	show_page(0)


func page_count() -> int:
	return ceili(float(names.size()) / float(PER_PAGE))


func current_page() -> int:
	return _page


## Para os efeitos da página atual e toca os 9 seguintes, em laço, na grade 3 x 3.
func show_page(index: int) -> void:
	for handle in _handles:
		flipbook.stop(handle)
	_handles.clear()
	_page = posmod(index, page_count())
	var inicio := _page * PER_PAGE
	var nesta_pagina: Array[String] = []
	for k in PER_PAGE:
		var i := inicio + k
		if i >= names.size():
			break
		var coluna := k % PAGE_COLUMNS
		var linha := k / PAGE_COLUMNS
		var posicao := Vector3((coluna - 1) * CELL, 0.0, (linha - 1) * CELL)
		_handles.append(flipbook.play(names[i], posicao, Vector3.RIGHT, {"laco": true}))
		nesta_pagina.append(names[i])
	_label.text = "página %d/%d  ·  %s" % [_page + 1, page_count(), ", ".join(PackedStringArray(nesta_pagina))]


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(SUN_PITCH, SUN_YAW, 0.0)
	sun.light_color = Color("#FFF1DA")
	sun.light_energy = SUN_ENERGY
	add_child(sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = FLOOR_SIZE
	var floor_node := MeshInstance3D.new()
	floor_node.name = "Chao"
	floor_node.mesh = floor_mesh
	floor_node.material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_FLOOR)
	add_child(floor_node)
	_post = RenderWatercolorPost.new()
	add_child(_post)


func _build_camera() -> void:
	var cam := Camera3D.new()
	cam.fov = CAMERA_FOV
	var pitch := deg_to_rad(CAMERA_PITCH)
	cam.position = Vector3(0.0, sin(pitch), cos(pitch)) * CAMERA_DISTANCE
	cam.rotation_degrees = Vector3(-CAMERA_PITCH, 0.0, 0.0)
	cam.current = true
	add_child(cam)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16.0, 12.0)
	layer.add_child(_label)
