class_name UiMotion
extends RefCounted
## Biblioteca de movimentos da interface. Estilo: tinta e papel — o elemento assenta
## suave, sem elástico. Todas as funções são estáticas, recebem o nó e devolvem o Tween.
##
## Regras que valem para tudo aqui:
##  - cada nó tem no máximo um tween por canal; começar outro mata o anterior;
##  - o estado final é exato (escala, posição, modulate voltam ao repouso gravado);
##  - `reduce_camera_motion` troca deslocamento e escala por fade puro;
##  - `reduce_flashes` remove todo pulso de brilho (clarear).

const META_TWEEN := "_uim_tw_"
const META_REST := "_uim_rest_"
const META_SELF_TOGGLE := "_uim_self_toggle"
const META_VISIBLE := "_uim_vis"
const META_GHOST := "_uim_ghost"
const META_HOVER := "_uim_hover"
const META_FOCUS := "_uim_focus"
const META_DOWN := "_uim_down"

const CH_BUTTON := "button"
const CH_VISIBILITY := "visibility"
const CH_MODAL := "modal"
const CH_PULSE := "pulse"
const CH_SHAKE := "shake"

# Botões
const HOVER_SCALE := 1.03
const PRESS_SCALE := 0.97
const HOVER_TINT := Color(1.1, 1.08, 1.03, 1.0)   # self_modulate: "clarear"
const DISABLED_TINT := Color(0.72, 0.7, 0.67, 0.8)
const HOVER_SECONDS := 0.12
const PRESS_SECONDS := 0.06
const RELEASE_SECONDS := 0.14
# Modal de papel
const MODAL_OPEN_SECONDS := 0.22
const MODAL_CLOSE_SECONDS := 0.16
const BACKDROP_SECONDS := 0.2
const MODAL_SLIDE_PX := 16.0
const MODAL_POP_SCALE := 0.96   # quando o papel está dentro de um Container e não pode deslizar
# Painéis, telas, prompt e legenda
const PANEL_SECONDS := 0.18
const PANEL_SLIDE_PX := 10.0
const SCREEN_FADE_SECONDS := 0.18
const PROMPT_SECONDS := 0.14
const PROMPT_POP_SCALE := 0.94
const CAPTION_SECONDS := 0.16
const CAPTION_SLIDE_PX := 6.0
const EXIT_SLIDE_FACTOR := 0.6
const EXIT_SPEED_FACTOR := 0.8
# Pulso de atenção e recusa
const PULSE_SECONDS := 0.3
const PULSE_SCALE := 1.06
const PULSE_TINT := Color(1.25, 1.2, 1.0, 1.0)
const DIP_ALPHA := 0.6
const DIP_SECONDS := 0.36
const SHAKE_SECONDS := 0.24
const SHAKE_PX := 6.0
const SHAKE_OFFSETS: Array[float] = [1.0, -1.0, 0.66, -0.66, 0.33]
const SHAKE_DIP_SECONDS := 0.2


# --- Acessibilidade ---

static func reduced_motion() -> bool:
	return bool(UiTheme.setting("reduce_camera_motion", false))


static func reduced_flashes() -> bool:
	return bool(UiTheme.setting("reduce_flashes", false))


# --- Tweens por canal ---

static func is_animating(node: Node, channel: String = "") -> bool:
	for key in node.get_meta_list():
		var name := str(key)
		if not name.begins_with(META_TWEEN):
			continue
		if channel != "" and name != META_TWEEN + channel:
			continue
		var tw: Variant = node.get_meta(key)
		if tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running():
			return true
	return false


static func kill(node: Node, channel: String) -> void:
	var key := META_TWEEN + channel
	if node.has_meta(key):
		var old: Variant = node.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		node.remove_meta(key)


## Termina na hora todo tween do nó (estado final exato; dispara os callbacks de fim).
static func settle(node: Node) -> void:
	for key in node.get_meta_list():
		if not str(key).begins_with(META_TWEEN):
			continue
		var tw: Variant = node.get_meta(key)
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).custom_step(100.0)


static func _begin(node: Node, channel: String) -> Tween:
	kill(node, channel)
	var tw := node.create_tween()
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_QUAD)
	node.set_meta(META_TWEEN + channel, tw)
	return tw


## Valor de repouso de uma propriedade: o gravado enquanto algo anima o nó, senão o atual.
static func rest(node: CanvasItem, prop: String, owner: Node = null) -> Variant:
	var key := META_REST + prop
	if node.has_meta(key) and is_animating(owner if owner != null else node):
		return node.get_meta(key)
	var current: Variant = node.get(prop)
	node.set_meta(key, current)
	return current


static func _restore(node: CanvasItem, rest_modulate: Color, rest_pos: Vector2, rest_scale: Vector2) -> void:
	if not is_instance_valid(node):
		return
	node.modulate = rest_modulate
	if node is Control and (node as Control).get_parent() is Container:
		node.scale = rest_scale   # a posição é do Container: não gravar a de repouso (pode ser de quando estava escondido)
		return
	node.position = rest_pos
	node.scale = rest_scale


static func can_offset(node: Control) -> bool:
	return not (node.get_parent() is Container)


static func _center_pivot(node: Control) -> void:
	node.pivot_offset = node.size * 0.5


## Visibilidade que o binder não interpreta como pedido externo.
static func hide_silently(node: CanvasItem) -> void:
	node.set_meta(META_SELF_TOGGLE, true)
	node.set_meta(META_VISIBLE, false)
	node.visible = false
	node.set_meta(META_SELF_TOGGLE, false)


static func show_silently(node: CanvasItem) -> void:
	node.set_meta(META_SELF_TOGGLE, true)
	node.visible = true
	node.set_meta(META_SELF_TOGGLE, false)


# --- Botões ---

## Leva o botão ao visual do estado atual (hover/foco, pressionado, desabilitado).
## O estado vem dos metas gravados pelo binder; `snap` aplica sem animar.
static func button_refresh(btn: BaseButton, snap: bool = false) -> Tween:
	var hot := bool(btn.get_meta(META_HOVER, false)) or bool(btn.get_meta(META_FOCUS, false))
	var down := bool(btn.get_meta(META_DOWN, false))
	var target_scale := 1.0
	var target_tint := Color.WHITE
	if btn.disabled:
		target_tint = DISABLED_TINT
	elif down:
		target_scale = PRESS_SCALE
	elif hot:
		target_scale = HOVER_SCALE
	if not btn.disabled and hot and not reduced_flashes():
		target_tint = HOVER_TINT
	if reduced_motion():
		target_scale = 1.0
	var target := Vector2(target_scale, target_scale)
	if snap:
		kill(btn, CH_BUTTON)
		btn.scale = target
		btn.self_modulate = target_tint
		return null
	_center_pivot(btn)
	var seconds := PRESS_SECONDS if down else (HOVER_SECONDS if hot else RELEASE_SECONDS)
	var tw := _begin(btn, CH_BUTTON)
	tw.set_parallel(true)
	tw.tween_property(btn, "scale", target, seconds)
	tw.tween_property(btn, "self_modulate", target_tint, seconds)
	return tw


static func button_set_flag(btn: BaseButton, flag: String, value: bool) -> void:
	btn.set_meta(flag, value)


## Volta o botão ao repouso (sem animar) e limpa os estados.
static func button_reset(btn: BaseButton) -> void:
	btn.set_meta(META_HOVER, false)
	btn.set_meta(META_FOCUS, false)
	btn.set_meta(META_DOWN, false)
	button_refresh(btn, true)


# --- Entrada/saída genérica (painel, prompt, legenda) ---

## Aparece: fade + leve deslize (ou, dentro de Container, leve assentar de escala).
## Com movimento reduzido, só fade.
static func appear(c: Control, seconds: float = PANEL_SECONDS, slide_px: float = PANEL_SLIDE_PX,
		pop_scale: float = MODAL_POP_SCALE) -> Tween:
	var rest_mod: Color = rest(c, "modulate")
	var rest_pos: Vector2 = rest(c, "position")
	var rest_scale: Vector2 = rest(c, "scale")
	var resume := is_animating(c, CH_VISIBILITY)
	show_silently(c)
	c.set_meta(META_VISIBLE, true)
	c.remove_meta(META_GHOST)
	var tw := _begin(c, CH_VISIBILITY)
	tw.set_parallel(true)
	if not resume:
		c.modulate = Color(rest_mod.r, rest_mod.g, rest_mod.b, 0.0)
	tw.tween_property(c, "modulate:a", rest_mod.a, seconds)
	if not reduced_motion():
		if can_offset(c) and slide_px > 0.0:
			if not resume:
				c.position = rest_pos + Vector2(0.0, slide_px)
			tw.tween_property(c, "position", rest_pos, seconds)
		elif not can_offset(c):
			_center_pivot(c)
			if not resume:
				c.scale = rest_scale * pop_scale
			tw.tween_property(c, "scale", rest_scale, seconds)
	tw.finished.connect(_restore.bind(c, rest_mod, rest_pos, rest_scale))
	return tw


## Some: fade + deslize curto de volta; ao fim esconde e deixa o nó no repouso.
static func disappear(c: Control, seconds: float = PANEL_SECONDS, slide_px: float = PANEL_SLIDE_PX,
		hide_at_end: bool = true) -> Tween:
	var rest_mod: Color = rest(c, "modulate")
	var rest_pos: Vector2 = rest(c, "position")
	var rest_scale: Vector2 = rest(c, "scale")
	var tw := _begin(c, CH_VISIBILITY)
	tw.set_parallel(true)
	var out_seconds := seconds * EXIT_SPEED_FACTOR
	tw.tween_property(c, "modulate:a", 0.0, out_seconds)
	if not reduced_motion() and can_offset(c) and slide_px > 0.0:
		tw.tween_property(c, "position", rest_pos + Vector2(0.0, slide_px * EXIT_SLIDE_FACTOR), out_seconds)
	tw.finished.connect(_finish_exit.bind(c, rest_mod, rest_pos, rest_scale, hide_at_end))
	return tw


static func _finish_exit(c: Control, rest_mod: Color, rest_pos: Vector2, rest_scale: Vector2,
		hide_at_end: bool) -> void:
	if not is_instance_valid(c):
		return
	if hide_at_end:
		hide_silently(c)
	c.remove_meta(META_GHOST)
	_restore(c, rest_mod, rest_pos, rest_scale)


## Cancela uma saída "fantasma" em andamento: o nó fica visível e no repouso.
static func cancel_exit(c: Control) -> void:
	if not c.has_meta(META_GHOST):
		return
	kill(c, CH_VISIBILITY)
	c.remove_meta(META_GHOST)
	_restore(c, c.get_meta(META_REST + "modulate", c.modulate), c.get_meta(META_REST + "position", c.position),
		c.get_meta(META_REST + "scale", c.scale))


## Esconde com animação um nó que já foi escondido por fora: reexibe, anima a saída e esconde.
static func ghost_hide(c: Control, seconds: float = PANEL_SECONDS, slide_px: float = PANEL_SLIDE_PX) -> Tween:
	show_silently(c)
	c.set_meta(META_GHOST, true)
	return disappear(c, seconds, slide_px, true)


static func prompt_in(c: Control) -> Tween:
	return appear(c, PROMPT_SECONDS, 0.0, PROMPT_POP_SCALE)


static func prompt_out(c: Control) -> Tween:
	return disappear(c, PROMPT_SECONDS, 0.0, true)


static func caption_in(c: Control) -> Tween:
	return appear(c, CAPTION_SECONDS, CAPTION_SLIDE_PX)


static func caption_out(c: Control) -> Tween:
	return disappear(c, CAPTION_SECONDS, CAPTION_SLIDE_PX, true)


static func panel_enter(c: Control) -> Tween:
	return appear(c, PANEL_SECONDS, PANEL_SLIDE_PX)


static func panel_exit(c: Control) -> Tween:
	return disappear(c, PANEL_SECONDS, PANEL_SLIDE_PX, true)


## Troca de tela: fusão curta (sempre fade, mesmo com movimento reduzido).
static func screen_in(c: Control) -> Tween:
	var rest_mod: Color = rest(c, "modulate")
	var tw := _begin(c, CH_VISIBILITY)
	c.modulate = Color(rest_mod.r, rest_mod.g, rest_mod.b, 0.0)
	tw.tween_property(c, "modulate:a", rest_mod.a, SCREEN_FADE_SECONDS)
	tw.finished.connect(func() -> void:
		if is_instance_valid(c):
			c.modulate = rest_mod)
	return tw


static func screen_out(c: Control) -> Tween:
	return disappear(c, SCREEN_FADE_SECONDS, 0.0, true)


# --- Modal de papel ---

static func backdrop_of(modal: Control) -> Control:
	for child in modal.get_children():
		if child is Control and str(child.get_meta("ui_motion_role", "")) == "backdrop":
			return child as Control
	for child in modal.get_children():
		if child is ColorRect:
			return child as Control
	return null


## O papel é o filho direto marcado `ui_motion_role = "paper"` ou o primeiro que não é o fundo;
## sem filhos de Control, o próprio modal faz o papel.
static func paper_of(modal: Control) -> Control:
	var backdrop := backdrop_of(modal)
	for child in modal.get_children():
		if child is Control and str(child.get_meta("ui_motion_role", "")) == "paper":
			return child as Control
	for child in modal.get_children():
		if child is Control and child != backdrop and not child.has_meta("_uim_overlay"):
			return child as Control
	return modal


static func modal_open(modal: Control) -> Tween:
	var backdrop := backdrop_of(modal)
	var paper := paper_of(modal)
	var resume := is_animating(modal, CH_MODAL)
	var back_mod: Color = rest(backdrop, "modulate", modal) if backdrop != null else Color.WHITE
	var paper_mod: Color = rest(paper, "modulate", modal)
	var paper_pos: Vector2 = rest(paper, "position", modal)
	var paper_scale: Vector2 = rest(paper, "scale", modal)
	show_silently(modal)
	modal.set_meta(META_VISIBLE, true)
	modal.remove_meta(META_GHOST)
	var tw := _begin(modal, CH_MODAL)
	tw.set_parallel(true)
	if backdrop != null:
		if not resume:
			backdrop.modulate = Color(back_mod.r, back_mod.g, back_mod.b, 0.0)
		tw.tween_property(backdrop, "modulate:a", back_mod.a, BACKDROP_SECONDS)
	if not resume:
		paper.modulate = Color(paper_mod.r, paper_mod.g, paper_mod.b, 0.0)
	tw.tween_property(paper, "modulate:a", paper_mod.a, MODAL_OPEN_SECONDS * EXIT_SPEED_FACTOR + 0.04)
	if not reduced_motion():
		if can_offset(paper) and paper != modal:
			if not resume:
				paper.position = paper_pos + Vector2(0.0, MODAL_SLIDE_PX)
			tw.tween_property(paper, "position", paper_pos, MODAL_OPEN_SECONDS)
		else:
			_center_pivot(paper)
			if not resume:
				paper.scale = paper_scale * MODAL_POP_SCALE
			tw.tween_property(paper, "scale", paper_scale, MODAL_OPEN_SECONDS)
	tw.finished.connect(_restore_modal.bind(backdrop, back_mod, paper, paper_mod, paper_pos, paper_scale))
	return tw


static func modal_close(modal: Control, hide_at_end: bool = true) -> Tween:
	var backdrop := backdrop_of(modal)
	var paper := paper_of(modal)
	var back_mod: Color = rest(backdrop, "modulate", modal) if backdrop != null else Color.WHITE
	var paper_mod: Color = rest(paper, "modulate", modal)
	var paper_pos: Vector2 = rest(paper, "position", modal)
	var paper_scale: Vector2 = rest(paper, "scale", modal)
	var tw := _begin(modal, CH_MODAL)
	tw.set_parallel(true)
	if backdrop != null:
		tw.tween_property(backdrop, "modulate:a", 0.0, MODAL_CLOSE_SECONDS)
	tw.tween_property(paper, "modulate:a", 0.0, MODAL_CLOSE_SECONDS)
	if not reduced_motion() and can_offset(paper) and paper != modal:
		tw.tween_property(paper, "position", paper_pos + Vector2(0.0, MODAL_SLIDE_PX * EXIT_SLIDE_FACTOR),
			MODAL_CLOSE_SECONDS)
	tw.finished.connect(_finish_modal_close.bind(modal, backdrop, back_mod, paper, paper_mod, paper_pos,
		paper_scale, hide_at_end))
	return tw


static func _restore_modal(backdrop: Control, back_mod: Color, paper: Control, paper_mod: Color,
		paper_pos: Vector2, paper_scale: Vector2) -> void:
	if backdrop != null and is_instance_valid(backdrop):
		backdrop.modulate = back_mod
	if is_instance_valid(paper):
		_restore(paper, paper_mod, paper_pos, paper_scale)


static func _finish_modal_close(modal: Control, backdrop: Control, back_mod: Color, paper: Control,
		paper_mod: Color, paper_pos: Vector2, paper_scale: Vector2, hide_at_end: bool) -> void:
	if not is_instance_valid(modal):
		return
	if hide_at_end:
		hide_silently(modal)
	modal.remove_meta(META_GHOST)
	_restore_modal(backdrop, back_mod, paper, paper_mod, paper_pos, paper_scale)


## Modal escondido por fora: reexibe, fecha animando e esconde (opt-in `ui_motion_ghost_close`).
static func modal_ghost_close(modal: Control) -> Tween:
	show_silently(modal)
	modal.set_meta(META_GHOST, true)
	return modal_close(modal, true)


## Volta o modal/painel ao repouso sem animar (útil quando escondido por fora).
static func reset(c: Control) -> void:
	for channel in [CH_MODAL, CH_VISIBILITY, CH_PULSE, CH_SHAKE]:
		var key: String = META_TWEEN + channel
		if c.has_meta(key):
			kill(c, channel)
	for node in [c, backdrop_of(c), paper_of(c)]:
		if node == null:
			continue
		for prop in ["modulate", "position", "scale"]:
			var rkey: String = META_REST + prop
			if (node as Node).has_meta(rkey) and not is_animating(c):
				(node as Node).set(prop, (node as Node).get_meta(rkey))
	c.remove_meta(META_GHOST)


# --- Pulso de atenção e recusa ---

## Chama a atenção (objetivo novo, T pronto, carga de eco): escala + clarear, ou só fade.
static func pulse(c: Control) -> Tween:
	var rest_mod: Color = rest(c, "modulate")
	var rest_scale: Vector2 = rest(c, "scale")
	var rest_pos: Vector2 = rest(c, "position")
	var rest_tint: Color = c.self_modulate
	if reduced_motion():
		return _dip(c, CH_PULSE, DIP_SECONDS, rest_mod, rest_pos, rest_scale)
	_center_pivot(c)
	var half := PULSE_SECONDS * 0.4
	var tw := _begin(c, CH_PULSE)
	tw.tween_property(c, "scale", rest_scale * PULSE_SCALE, half)
	if not reduced_flashes():
		tw.parallel().tween_property(c, "self_modulate", PULSE_TINT, half)
	tw.tween_property(c, "scale", rest_scale, PULSE_SECONDS - half).set_trans(Tween.TRANS_SINE)
	if not reduced_flashes():
		tw.parallel().tween_property(c, "self_modulate", rest_tint, PULSE_SECONDS - half).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(func() -> void:
		if is_instance_valid(c):
			c.scale = rest_scale
			c.self_modulate = rest_tint
			c.modulate = rest_mod)
	return tw


## Tremor curto de recusa (ação negada). Com movimento reduzido: só um fade curto.
static func shake(c: Control) -> Tween:
	var rest_mod: Color = rest(c, "modulate")
	var rest_pos: Vector2 = rest(c, "position")
	var rest_scale: Vector2 = rest(c, "scale")
	if reduced_motion():
		return _dip(c, CH_SHAKE, SHAKE_DIP_SECONDS, rest_mod, rest_pos, rest_scale)
	var step := SHAKE_SECONDS / float(SHAKE_OFFSETS.size() + 1)
	var tw := _begin(c, CH_SHAKE)
	tw.set_trans(Tween.TRANS_SINE)
	for k in SHAKE_OFFSETS:
		tw.tween_property(c, "position", rest_pos + Vector2(SHAKE_PX * k, 0.0), step)
	tw.tween_property(c, "position", rest_pos, step)
	tw.finished.connect(func() -> void:
		if is_instance_valid(c):
			c.position = rest_pos)
	return tw


static func _dip(c: Control, channel: String, seconds: float, rest_mod: Color, rest_pos: Vector2,
		rest_scale: Vector2) -> Tween:
	var tw := _begin(c, channel)
	tw.set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "modulate:a", rest_mod.a * DIP_ALPHA, seconds * 0.5)
	tw.tween_property(c, "modulate:a", rest_mod.a, seconds * 0.5)
	tw.finished.connect(_restore.bind(c, rest_mod, rest_pos, rest_scale))
	return tw


# --- Números ---

## Anima um número de `from` a `to`; `on_step` recebe o valor a cada quadro.
static func tween_number(node: Node, from: float, to: float, seconds: float, on_step: Callable) -> Tween:
	var tw := _begin(node, "number")
	tw.tween_method(on_step, from, to, seconds)
	return tw
