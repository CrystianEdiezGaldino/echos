extends TestCase
## RenderVfxCatalog e RenderFlipbook: catálogo completo, avanço de quadros pelo fps, fim e laço,
## pool, efeitos de chão deitados e pivô no pé dos efeitos em pé.

const ABILITY_DIR := "res://shared/data/abilities"
const EXPECTED_EFFECTS := 45          # 44 do manifesto + 1 derivado tingido (estado-fortalecido)
const MARK_HEIGHT := 1.9              # m acima do pé: a marca fica sobre a cabeça
const TINT_EMPOWER := "#FFC85C"
const LAYOUT_CHECK := 0.001

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _flipbook() -> RenderFlipbook:
	var fb := RenderFlipbook.new()
	tree.root.add_child(fb)
	_nodes.append(fb)
	return fb


func test_catalog_loads_all_effects_with_textures() -> void:
	var entries := RenderVfxCatalog.load_entries()
	check_eq(entries.size(), EXPECTED_EFFECTS, "catálogo com todos os efeitos")
	for nome in entries:
		var entry: Dictionary = entries[nome]
		check(ResourceLoader.exists(str(entry["textura"])), "textura de %s importada" % nome)
		check(int(entry["quadros"]) > 0, "%s tem quadros" % nome)


func test_every_ability_has_a_launch_effect() -> void:
	var entries := RenderVfxCatalog.load_entries()
	var found := 0
	for file in DirAccess.get_files_at(ABILITY_DIR):
		if not file.ends_with(".tres"):
			continue
		var def := load(ABILITY_DIR.path_join(file)) as AbilityDef
		if def == null:
			continue
		found += 1
		var nome := RenderVfxCatalog.effect_for_ability(def.id, RenderVfxCatalog.FASE_LANCAR)
		check(entries.has(nome), "técnica %s tem efeito de lançamento (%s)" % [def.id, nome])
	check(found >= 12, "as 12 técnicas foram lidas")


func test_frames_advance_at_fps() -> void:
	var fb := _flipbook()
	var handle := fb.play("mare-arco", Vector3.ZERO)
	fb._process(0.0)
	check_eq(fb.frame_of(handle), 0, "começa no quadro 0")
	fb._process(0.13)  # 0,13 s a 24 fps -> quadro 3
	check_eq(fb.frame_of(handle), 3, "avança 24 quadros por segundo")


func test_one_shot_releases_at_end_and_signals() -> void:
	var fb := _flipbook()
	var seen := {"handle": 0}
	fb.playback_finished.connect(func(h: int) -> void: seen["handle"] = h)
	var handle := fb.play("mare-arco", Vector3.ZERO)  # 18 quadros a 24 fps = 0,75 s
	fb._process(0.5)
	check(fb.is_active(handle), "ainda tocando antes do fim")
	fb._process(0.3)
	check(not fb.is_active(handle), "liberado ao fim do clipe")
	check_eq(seen["handle"], handle, "playback_finished avisa o handle")


func test_loop_keeps_playing_until_stop() -> void:
	var fb := _flipbook()
	var handle := fb.play("mare-lago", Vector3.ZERO)  # em laço
	fb._process(10.0)
	check(fb.is_active(handle), "laço continua depois do fim do ciclo")
	check(fb.frame_of(handle) < 24, "quadro volta ao início no laço")
	fb.stop(handle)
	check(not fb.is_active(handle), "stop encerra o laço")


func test_pool_reuses_slots_and_steals_when_full() -> void:
	var fb := _flipbook()
	for i in 200:
		var handle := fb.play("golpe-acerto", Vector3.ZERO, Vector3.RIGHT, {"laco": false})
		fb._process(1.0)
		check(not fb.is_active(handle), "golpe %d libera o quad" % i)
	check(fb.pool_size() <= 2, "pool não cresce com golpes sequenciais")
	for i in RenderFlipbook.MAX_SLOTS + 5:
		fb.play("estado-queimando", Vector3.ZERO)
	check(fb.active_count() <= RenderFlipbook.MAX_SLOTS, "tocadas acima do limite reaproveitam slot")
	check(fb.pool_size() <= RenderFlipbook.MAX_SLOTS, "pool limitado")


func test_ground_effect_lies_flat_facing_up() -> void:
	var fb := _flipbook()
	var handle := fb.play("perigo-faixa", Vector3(1.0, 0.0, 2.0), Vector3.RIGHT)
	var slot := fb.slot_of(handle)
	check(slot.transform.basis.z.is_equal_approx(Vector3.UP), "normal do quad aponta para cima")
	check(slot.transform.basis.x.is_equal_approx(Vector3.RIGHT), "+X do efeito segue a direção")
	check_near(slot.position.y, GameConst.RENDER_FX_LIFT, LAYOUT_CHECK, "efeito de chão fica acima do piso")


func test_ground_effect_follows_direction() -> void:
	var fb := _flipbook()
	var handle := fb.play("perigo-faixa", Vector3.ZERO, Vector3.BACK)
	var slot := fb.slot_of(handle)
	check(slot.transform.basis.x.is_equal_approx(Vector3.BACK), "faixa segue o golpe em -Z")


func test_standing_effect_is_billboard_with_feet_pivot() -> void:
	var fb := _flipbook()
	var handle := fb.play("eco-ativar", Vector3.ZERO)  # pivô a 80% da altura
	var slot := fb.slot_of(handle)
	var material := slot.material_override as StandardMaterial3D
	check_eq(material.billboard_mode, BaseMaterial3D.BILLBOARD_FIXED_Y, "em pé gira só em Y")
	var quad := slot.mesh as QuadMesh
	check(quad.center_offset.y > 0.0, "pivô no pé: o quadro fica acima da origem")
	check_near(quad.center_offset.x, 0.0, LAYOUT_CHECK, "pivô centrado no eixo X")


func test_material_is_unshaded_alpha_never_additive() -> void:
	var fb := _flipbook()
	var slot := fb.slot_of(fb.play("golpe-acerto", Vector3.ZERO))
	var material := slot.material_override as StandardMaterial3D
	check_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED, "sem luz da cena")
	check_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "alfa normal")
	check_eq(material.blend_mode, BaseMaterial3D.BLEND_MODE_MIX, "mistura normal, nunca aditiva")
	check_eq(material.render_priority, RenderFlipbook.RENDER_PRIORITY, "prioridade dos sinais")
	check_eq(slot.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra")


func test_unknown_effect_returns_no_handle() -> void:
	var fb := _flipbook()
	check_eq(fb.play("nao-existe", Vector3.ZERO), RenderFlipbook.NO_HANDLE, "efeito inexistente não toca")


func test_empower_is_tinted_derivative_of_burning_flames() -> void:
	var entries := RenderVfxCatalog.load_entries()
	check(entries.has("estado-fortalecido"), "estado-fortalecido existe no catálogo")
	var fortalecido: Dictionary = entries["estado-fortalecido"]
	var base: Dictionary = entries["estado-queimando"]
	check(fortalecido["cor"].is_equal_approx(Color(TINT_EMPOWER)), "tingido em dourado (#FFC85C)")
	check(fortalecido["textura"] == base["textura"], "mesma textura de estado-queimando")
	check(float(fortalecido["escala_m"]) > float(base["escala_m"]), "maior que a chama base")


func test_mark_has_height_above_feet() -> void:
	var entries := RenderVfxCatalog.load_entries()
	check(entries.has("estado-marcado"), "estado-marcado existe no catálogo")
	check_near(float(entries["estado-marcado"]["altura"]), MARK_HEIGHT, LAYOUT_CHECK, "altura sobre a cabeça")
	check_near(float(entries["eco-ativar"]["altura"]), 0.0, LAYOUT_CHECK, "efeito comum não ganha altura")


func test_flipbook_paints_catalog_color_unless_overridden() -> void:
	var fb := _flipbook()
	var tingido := fb.play("estado-fortalecido", Vector3.ZERO)
	var material := fb.slot_of(tingido).material_override as StandardMaterial3D
	check(material.albedo_color.is_equal_approx(Color(TINT_EMPOWER)), "pinta com a cor do catálogo")
	var forcado := fb.play("estado-fortalecido", Vector3.ZERO, Vector3.RIGHT, {"cor": Color.WHITE})
	var outro := fb.slot_of(forcado).material_override as StandardMaterial3D
	check(outro.albedo_color.is_equal_approx(Color.WHITE), "opção cor sobrepõe o catálogo")
	var sem_tinta := fb.play("estado-queimando", Vector3.ZERO)
	var neutro := fb.slot_of(sem_tinta).material_override as StandardMaterial3D
	check(neutro.albedo_color.is_equal_approx(Color.WHITE), "sem cor no catálogo fica branco")
