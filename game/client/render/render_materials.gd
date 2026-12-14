class_name RenderMaterials
extends RefCounted
## Materiais em aquarela prontos e funções para aplicá-los. O Núcleo chama:
##   RenderMaterials.apply_to_character(modelo_do_jogador)   # Ari: corpo com a textura da malha, cabelo marrom
##   RenderMaterials.apply_to_prop(adereco, RenderMaterials.PROP_STONE)  # liga também o meta de dissolução da Câmera
##   piso.material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_FLOOR)

const BODY := "res://art/shaders/materials/ari_body.tres"
const HAIR := "res://art/shaders/materials/ari_hair.tres"
const PROP_STONE := "res://art/shaders/materials/prop_stone.tres"
const PROP_WOOD := "res://art/shaders/materials/prop_wood.tres"
const PROP_CLOTH := "res://art/shaders/materials/prop_cloth.tres"
const HARBOR_FLOOR := "res://art/shaders/materials/harbor_floor.tres"
const HARBOR_PIER := "res://art/shaders/materials/harbor_pier.tres"
const HARBOR_GRASS := "res://art/shaders/materials/harbor_grass.tres"
const TEMPLE_FLOOR := "res://art/shaders/materials/temple_floor.tres"
const TERRAIN_DIR := "res://art/terrain/"
const TERRAIN_SHADER := "res://art/shaders/watercolor_terrain.gdshader"
const OCCLUDER_PARAM_META := "occluder_shader_param"   # lido por client/camera/camera_occlusion.gd
const DISSOLVE_PARAM := "dissolve"
const HAIR_TOKEN := "hair"


static func load_material(path: String) -> ShaderMaterial:
	var m := load(path) as ShaderMaterial
	if m == null:
		push_error("RenderMaterials: não carregou %s" % path)
	return m


## Troca os materiais de cada malha do personagem por cópias aquareladas: cabelo (nome com "hair") usa a cor do
## material de cabelo; o resto herda a textura e a cor do material original. Devolve quantas superfícies trocou.
static func apply_to_character(root: Node) -> int:
	var count := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var is_hair := String(mi.name).to_lower().contains(HAIR_TOKEN)
		for s in mi.mesh.get_surface_count():
			var mat := _character_surface_material(mi.mesh.surface_get_material(s), is_hair)
			if mat != null:
				mi.set_surface_override_material(s, mat)
				count += 1
		mi.set_meta(OCCLUDER_PARAM_META, DISSOLVE_PARAM)
	return count


## Material aquarela em todas as malhas de um adereço (cada uma com cópia própria) e meta de dissolução.
static func apply_to_prop(root: Node, material_path: String = PROP_STONE) -> int:
	var template := load_material(material_path)
	if template == null:
		return 0
	var count := 0
	var list: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		list.append(root)
	for node in list:
		var mi := node as MeshInstance3D
		mi.material_override = template.duplicate()
		mi.set_meta(OCCLUDER_PARAM_META, DISSOLVE_PARAM)
		count += 1
	return count


## Manifesto da forja: nome do material -> uvScale (1 / uvScale = metros por repetição).
static func terrain_uv_scales() -> Dictionary:
	var out := {}
	var file := FileAccess.open(TERRAIN_DIR + "materials.json", FileAccess.READ)
	if file == null:
		push_error("RenderMaterials: materials.json ausente em %s" % TERRAIN_DIR)
		return out
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("materials"):
		push_error("RenderMaterials: materials.json inválido")
		return out
	for entry in (parsed as Dictionary)["materials"]:
		out[String(entry["name"])] = float(entry["uvScale"])
	return out


## Chão misturando dois materiais da forja (b opcional). `mix_amount` 0..1 = quanto do material b aparece em manchas.
static func terrain_material(a: String, b: String = "", mix_amount: float = 0.0) -> ShaderMaterial:
	var scales := terrain_uv_scales()
	if not scales.has(a) or (b != "" and not scales.has(b)):
		push_error("RenderMaterials: material de chão desconhecido (%s, %s)" % [a, b])
		return null
	var m := ShaderMaterial.new()
	m.shader = load(TERRAIN_SHADER)
	_set_terrain_pair(m, "a", a, scales[a])
	if b != "":
		_set_terrain_pair(m, "b", b, scales[b])
		m.set_shader_parameter("mix_amount", clampf(mix_amount, 0.0, 1.0))
	return m


static func _set_terrain_pair(m: ShaderMaterial, slot: String, name: String, uv_scale: float) -> void:
	m.set_shader_parameter("albedo_height_" + slot, load("%s%s_albedo_height.png" % [TERRAIN_DIR, name]))
	m.set_shader_parameter("normal_rough_" + slot, load("%s%s_normal_roughness.png" % [TERRAIN_DIR, name]))
	m.set_shader_parameter("uv_scale_" + slot, uv_scale)


static func _character_surface_material(original: Material, is_hair: bool) -> ShaderMaterial:
	var out: ShaderMaterial = load_material(HAIR if is_hair else BODY).duplicate()
	if is_hair or not (original is BaseMaterial3D):
		return out
	var bm := original as BaseMaterial3D
	if bm.albedo_texture != null:
		out.set_shader_parameter("albedo_tex", bm.albedo_texture)
	out.set_shader_parameter("base_color", bm.albedo_color)
	return out
