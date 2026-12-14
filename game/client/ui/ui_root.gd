class_name UiRoot
extends Control
## Raiz de uma camada de UI: aplica tema (alto contraste) e escala (80–150%)
## e reage a Settings.changed e ao redimensionamento da janela.

var kind: String = "hud"
var _contrast_applied: bool = false
var _theme_built: bool = false


func _ready() -> void:
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting_changed):
		settings.changed.connect(_on_setting_changed)
	get_viewport().size_changed.connect(refresh_layout)
	refresh_layout()
	UiSfx.watch(self)


func refresh_layout() -> void:
	var contrast: bool = bool(UiTheme.setting("high_contrast", false))
	if not _theme_built or contrast != _contrast_applied:
		theme = UiTheme.build(kind, contrast)
		_contrast_applied = contrast
		_theme_built = true
	var vp := get_viewport_rect().size
	UiScale.apply(self, vp, float(UiTheme.setting("ui_scale", 1.0)))


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "ui_scale" or key == "high_contrast":
		refresh_layout()
