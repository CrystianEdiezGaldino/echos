extends SceneTree
## Captura de olho humano dos flipbooks (precisa de janela, não roda no executor de testes):
##   godot --path game --resolution 1280x720 -s res://tests/render/capture_vfx.gd
## Grava tests/_captures/vfx_pagina_N.png, uma por página da vitrine (3 x 3 efeitos).

const OUT_DIR := "res://tests/_captures/"
const DEMO_SCENE := "res://client/render/demo/render_vfx_demo.tscn"
const WARMUP_FRAMES := 60
const SHOT_FRAMES := 30


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var demo := (load(DEMO_SCENE) as PackedScene).instantiate() as RenderVfxDemo
	root.add_child(demo)
	for i in WARMUP_FRAMES:
		await process_frame
	for page in demo.page_count():
		demo.show_page(page)
		for i in SHOT_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("%svfx_pagina_%d.png" % [OUT_DIR, page + 1]))
	quit()
