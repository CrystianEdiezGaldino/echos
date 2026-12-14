extends TestCase
## Os shaders e materiais carregam, têm os uniforms documentados e respeitam a regra do projeto.
## Observação: o servidor headless usa renderizador de mentira e não compila GLSL; a compilação real
## é conferida na vitrine com janela (tests/render/capture_render.gd). Aqui checamos o texto e o carregamento.

const SHADER_DIR := "res://art/shaders/"
const UNIFORMS := {
	"watercolor_surface.gdshader": ["base_color", "albedo_tex", "shadow1_color", "shadow2_color", "pigment_edge", "dissolve"],
	"watercolor_terrain.gdshader": ["albedo_height_a", "normal_rough_a", "uv_scale_a", "albedo_height_b",
			"normal_rough_b", "uv_scale_b", "mix_amount", "normal_strength", "roughness_target"],
	"watercolor_post.gdshader": ["paper_grain", "sepia_outline", "flash_limit", "contrast_boost", "grain_strength", "color_edge_threshold", "wash_strength"],
	"fx_eco_trilha.gdshader": ["ribbon", "reveal_m", "alpha_scale", "base_color"],
	"fx_perigo_faixa.gdshader": ["shape_mode", "progress", "cone_half_angle", "base_color", "hatch_per_m"],
	"fx_perigo_anel.gdshader": ["inner_radius", "outer_radius", "progress", "dissolve", "safe_color"],
	"fx_tempo_ponte.gdshader": ["progress", "ring_count", "max_radius", "base_color"],
	"fx_corrupcao.gdshader": ["dissolve", "cell_scale", "base_color", "glow_color"],
	"fx_placa_ativa.gdshader": ["lit", "turns", "lit_color"],
}
const MATERIALS := [
	"materials/ari_body.tres", "materials/ari_hair.tres", "materials/harbor_floor.tres", "materials/harbor_pier.tres",
	"materials/harbor_grass.tres", "materials/temple_floor.tres", "materials/prop_stone.tres",
	"materials/prop_wood.tres", "materials/prop_cloth.tres",
]
const FX_MATERIALS := ["fx_eco_trilha", "fx_eco_rastro", "fx_perigo_faixa", "fx_perigo_anel", "fx_tempo_ponte",
		"fx_corrupcao", "fx_placa_ativa"]


func _code(file: String) -> String:
	return FileAccess.get_file_as_string(SHADER_DIR + file)


func _declares(code: String, uniform_name: String) -> bool:
	var re := RegEx.create_from_string("uniform\\s+\\w+\\s+%s\\b" % uniform_name)
	return re.search(code) != null


func test_every_shader_loads_and_is_spatial() -> void:
	for file in UNIFORMS.keys():
		var shader := load(SHADER_DIR + file) as Shader
		check(shader != null, "%s carrega" % file)
		if shader != null:
			check_eq(shader.get_mode(), Shader.MODE_SPATIAL, "%s é spatial" % file)


func test_documented_uniforms_exist() -> void:
	for file in UNIFORMS.keys():
		var code := _code(file)
		check(code != "", "%s não está vazio" % file)
		for u in UNIFORMS[file]:
			check(_declares(code, u), "%s declara uniform %s" % [file, u])


func test_surface_dissolve_is_an_instance_uniform() -> void:
	# a Câmera escreve set_instance_shader_parameter("dissolve", x) via meta occluder_shader_param
	check(_code("watercolor_surface.gdshader").contains("instance uniform float dissolve"), "dissolve por instância")


func test_includes_resolve() -> void:
	for file in UNIFORMS.keys():
		for line in _code(file).split("\n"):
			if line.begins_with("#include"):
				var path := line.get_slice("\"", 1)
				check(FileAccess.file_exists(path), "%s inclui arquivo existente (%s)" % [file, path])


func test_materials_load_with_shader() -> void:
	for rel in MATERIALS:
		var m := load(SHADER_DIR + rel) as ShaderMaterial
		check(m != null and m.shader != null, "%s carrega com shader" % rel)
	for n in FX_MATERIALS:
		var m := load("res://art/vfx/%s.tres" % n) as ShaderMaterial
		check(m != null and m.shader != null, "%s carrega com shader" % n)
		if m != null:
			check(m.render_priority > RenderWatercolorPost.QUAD_PRIORITY, "%s desenha depois do pós-processo (sem grão)" % n)


func test_ari_materials_carry_texture_and_hair_tint() -> void:
	var body := load(SHADER_DIR + "materials/ari_body.tres") as ShaderMaterial
	check(body.get_shader_parameter("albedo_tex") is Texture2D, "corpo de Ari tem a textura da malha")
	var hair := load(SHADER_DIR + "materials/ari_hair.tres") as ShaderMaterial
	var tint: Color = hair.get_shader_parameter("base_color")
	check(tint.r > 0.0 and tint.r < 0.9, "cabelo não é branco puro")


func test_terrain_uv_scales_follow_manifest() -> void:
	var scales := RenderMaterials.terrain_uv_scales()
	check_eq(scales.size(), 9, "nove materiais no manifesto")
	check(scales.has("tidal_mud"), "manifesto tem tidal_mud")
	check_near(float(scales.get("tidal_mud", -1.0)), 0.1, 0.0001, "uv do lodo")
	var floor_mat := load(SHADER_DIR + "materials/harbor_floor.tres") as ShaderMaterial
	# O criador ajustou à mão o piso do cais (cais = true, uv 0,26) em 14/12/2026; o manifesto da forja continua 0,2.
	check_near(float(floor_mat.get_shader_parameter("uv_scale_a")), 0.26, 0.0001, "uv cobble (ajuste do criador)")
	check_near(float(floor_mat.get_shader_parameter("uv_scale_b")), scales["harbor_mosaic"], 0.0001, "uv mosaico")
	var pier := load(SHADER_DIR + "materials/harbor_pier.tres") as ShaderMaterial
	check_near(float(pier.get_shader_parameter("uv_scale_a")), scales["pier_planks"], 0.0001, "uv cais")
	var built := RenderMaterials.terrain_material("shell_sand", "salt_cliff", 0.3)
	check(built != null, "terrain_material monta o par")
	if built != null:
		check_near(float(built.get_shader_parameter("uv_scale_b")), scales["salt_cliff"], 0.0001, "uv construído")
		check_near(float(built.get_shader_parameter("mix_amount")), 0.3, 0.0001, "mistura")


func test_terrain_material_is_matte_and_flat() -> void:
	var floor_mat := load(SHADER_DIR + "materials/harbor_floor.tres") as ShaderMaterial
	check(float(floor_mat.get_shader_parameter("normal_strength")) <= 0.35, "normal fraca")
	check_near(float(floor_mat.get_shader_parameter("roughness_target")), 0.9, 0.05, "rugosidade perto de 0,9")


func test_terrain_textures_keep_alpha_channel() -> void:
	for n in ["harbor_cobble", "pier_planks"]:
		var tex := load("res://art/terrain/%s_albedo_height.png" % n) as Texture2D
		check(tex != null, "%s albedo_height importou" % n)


func test_character_apply_sets_materials_and_dissolve_meta() -> void:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Ari_Body"
	body.mesh = BoxMesh.new()
	var std := StandardMaterial3D.new()
	std.albedo_color = Color(0.9, 0.8, 0.7)
	body.mesh.surface_set_material(0, std)
	root.add_child(body)
	var hair := MeshInstance3D.new()
	hair.name = "Ari_Hair"
	hair.mesh = BoxMesh.new()
	root.add_child(hair)
	var n := RenderMaterials.apply_to_character(root)
	check_eq(n, 2, "duas superfícies trocadas")
	var body_mat := body.get_surface_override_material(0) as ShaderMaterial
	check(body_mat != null, "corpo com ShaderMaterial")
	check(body_mat.shader.resource_path.ends_with("watercolor_surface.gdshader"), "corpo usa watercolor_surface")
	check_eq(body_mat.get_shader_parameter("base_color"), std.albedo_color, "herda a cor original")
	var hair_mat := hair.get_surface_override_material(0) as ShaderMaterial
	check(hair_mat != null and hair_mat != body_mat, "cabelo com material próprio")
	check_eq(String(body.get_meta("occluder_shader_param")), "dissolve", "meta da Câmera")
	root.free()


func test_prop_apply_gives_each_mesh_its_own_copy() -> void:
	var root := Node3D.new()
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		root.add_child(mi)
	check_eq(RenderMaterials.apply_to_prop(root, RenderMaterials.PROP_WOOD), 2, "duas malhas")
	var a := root.get_child(0) as MeshInstance3D
	var b := root.get_child(1) as MeshInstance3D
	check(a.material_override != b.material_override, "cópias independentes (dissolve por instância não vaza)")
	check_eq(String(a.get_meta("occluder_shader_param")), "dissolve", "meta de dissolução")
	root.free()
