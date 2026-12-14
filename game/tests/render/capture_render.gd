extends SceneTree
## Captura de olho humano (precisa de janela, não roda no executor de testes):
##   godot --path game --resolution 1280x720 -s res://tests/render/capture_render.gd
## Grava tests/_captures/render_{ligado,desligado}_{cor,cinza}.png da vitrine.

const OUT_DIR := "res://tests/_captures/"
const WARMUP_FRAMES := 75
const SETTLE_FRAMES := 12


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scene := load("res://client/render/demo/render_demo.tscn") as PackedScene
	var demo := scene.instantiate()
	root.add_child(demo)
	for i in WARMUP_FRAMES:
		await process_frame
	await _shot("ligado")
	var settings := root.get_node("Settings")
	settings.call("set_value", "paper_grain", false)
	settings.call("set_value", "sepia_outline", false)
	await _shot("desligado")
	settings.call("set_value", "paper_grain", true)
	settings.call("set_value", "sepia_outline", true)
	root.get_node("EventBus").emit_signal("danger_warning", "cone_teste", "cervo_cone", {"shape": "cone",
			"origin": Vector3(1.0, 0.0, 6.0), "dir": Vector3(0.3, 0.0, -1.0), "radius": 5.0, "angle_deg": 70.0}, 4.0)
	for i in 80:
		await process_frame
	await _shot("cone")
	for mi in demo.get_node("Ari").find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_instance_shader_parameter("dissolve", 0.45)
	await _shot("dissolve")
	quit()


func _shot(tag: String) -> void:
	for i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("%srender_%s_cor.png" % [OUT_DIR, tag]))
	var gray := img.duplicate() as Image
	gray.convert(Image.FORMAT_L8)
	gray.save_png(ProjectSettings.globalize_path("%srender_%s_cinza.png" % [OUT_DIR, tag]))
