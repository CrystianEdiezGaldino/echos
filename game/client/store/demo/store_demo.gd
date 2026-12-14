extends Node
## Demo da Loja e do Passe (ambiente simulado, sem cobrança real). Navega sozinha pelo fluxo:
## prévia, compra com "Verificando pagamento", equipar, passe com adesão tardia e estorno.
## Rodar: godot --path game --resolution 1280x720 res://client/store/demo/store_demo.tscn -- --capture
## Com --capture salva tests/_captures/store_*.png e sai.

const CAPTURE_DIR := "res://tests/_captures"
const PAUSE_CAPTURE := 0.5
const PAUSE_VIDEO := 1.05
const ACCOUNT := "demo_conta"
const CROSSINGS_TO_TIER_20 := 50

var capture_mode := false
var view: StoreView
var session: StoreSession


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture":
			capture_mode = true
	var dir := "user://test_runs/store_demo_%d" % Time.get_unix_time_from_system()
	var repo := PersistStore.new(dir)
	var prog := ProgressionService.new(repo)
	prog.create_account(ACCOUNT)
	prog.create_character(ACCOUNT, "demo_personagem", "Aiko")
	var ctx := StoreContext.new(repo, StoreCatalog.load_default(), prog)
	ctx.bias_minutes = StoreRules.system_bias_minutes()
	var service := StoreService.new(ctx)
	for i in CROSSINGS_TO_TIER_20:
		service.passe.award_stage(ACCOUNT, "run%d" % i, "templo")
		service.passe.award_stage(ACCOUNT, "run%d" % i, "ponte")
	session = StoreSession.new(service, ACCOUNT, SimPlatform.new(), get_node_or_null("/root/EventBus"))
	view = StoreView.new(session)
	add_child(view)
	_run.call_deferred()


func _run() -> void:
	await _beat("store_list", func() -> void: pass)
	await _beat("store_preview_combat", func() -> void:
		view.store_page.cards[1].grab_focus()
		view.store_page.preview.set_mode(StorePreview.MODE_COMBAT))
	await _beat("store_confirm", func() -> void:
		view.store_page.buy_button.pressed.emit())
	await _beat("store_verifying", func() -> void:
		view.store_page.confirm_button.pressed.emit())
	await _beat("store_owned", func() -> void:
		view.store_page.sim_confirm_button.pressed.emit()
		view.store_page.equip_button.pressed.emit())
	await _beat("store_pass_tier20", func() -> void: view.show_tab(StoreView.TAB_PASS))
	await _beat("store_pass_premium", func() -> void:
		view.pass_page.buy_button.pressed.emit()
		view.pass_page.confirm_button.pressed.emit()
		view.pass_page.sim_confirm_button.pressed.emit()
		session.toggle_equip("t1_prem_20"))
	await _beat("store_pass_refund", func() -> void:
		view.pass_page.sim_refund_button.pressed.emit())
	if capture_mode:
		get_tree().quit()


func _beat(shot: String, action: Callable) -> void:
	action.call()
	await get_tree().create_timer(PAUSE_CAPTURE if capture_mode else PAUSE_VIDEO).timeout
	if capture_mode:
		await _capture(shot)


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(CAPTURE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var err := get_viewport().get_texture().get_image().save_png(dir.path_join(shot + ".png"))
	if err != OK:
		push_error("store_demo: falha ao salvar %s (%d)" % [shot, err])
