class_name ChestRewardMenu
extends Control
## Center-screen chest reward reveal modal.
## Briefly pauses the run and pops 1 (or up to 3 in Endless) golden reward
## card(s) with a rotating sunburst halo, icon pop flash, and clear delta text.

const SINGLE_SIZE := Vector2(290, 320)
const MULTI_SIZE := Vector2(226, 282)
const LOCK_DURATION := 0.35
const AUTO_CLOSE_NORMAL := 2.4

var main: Node = null
var _dim: ColorRect
var _cards_row: HBoxContainer
var _hint_lbl: Label
var _card_wraps: Array[Control] = []
var _halos: Array[SunburstHalo] = []
var _any_evo := false
var _elapsed := 0.0
var _closing := false
var _tweens: Array[Tween] = []


class SunburstHalo extends Control:
	var is_evo := false
	var _ang := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(116, 116)

	func _process(delta: float) -> void:
		_ang += delta * (0.95 if is_evo else 0.55)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r_out := minf(c.x, c.y)
		var rays := 10 if is_evo else 8
		var col := Color(1.0, 0.90, 0.38, 0.24 if is_evo else 0.16)
		var step := TAU / float(rays)
		for i in rays:
			var a0 := _ang + float(i) * step
			var a1 := a0 + step * 0.42
			var pts := PackedVector2Array([
				c,
				c + Vector2.from_angle(a0) * r_out,
				c + Vector2.from_angle(a1) * r_out,
			])
			draw_colored_polygon(pts, col)
		draw_circle(c, r_out * 0.38, Color(1.0, 0.94, 0.62, 0.22 if is_evo else 0.14))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_dim = UiText.dim_overlay(0.50)
	add_child(_dim)

	var click_bg := Button.new()
	click_bg.flat = true
	click_bg.focus_mode = Control.FOCUS_NONE
	click_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_bg.pressed.connect(_on_dismiss)
	add_child(click_bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 22)
	_cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_cards_row)

	_hint_lbl = UiText.label("SPACE / TAP TO CONTINUE", 14, UiText.COL_DIM, 2)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_hint_lbl)


func open(cards: Array) -> void:
	if cards.is_empty():
		return
	_kill_tweens()
	_elapsed = 0.0
	_closing = false
	_any_evo = false
	_card_wraps.clear()
	_halos.clear()
	for ch in _cards_row.get_children():
		ch.queue_free()

	var is_multi := cards.size() > 1
	var c_size := MULTI_SIZE if is_multi else SINGLE_SIZE
	for i in cards.size():
		var data: Dictionary = cards[i]
		if bool(data.get("is_evo", false)):
			_any_evo = true
		var wrap := _make_card(data, c_size)
		_card_wraps.append(wrap)
		_cards_row.add_child(wrap)

	_hint_lbl.modulate.a = 0.0
	_dim.modulate.a = 0.0
	visible = true
	get_tree().paused = true

	var tw_dim := create_tween()
	tw_dim.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_dim.tween_property(_dim, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	_tweens.append(tw_dim)

	for i in _card_wraps.size():
		var wrap := _card_wraps[i]
		var delay := float(i) * 0.07
		wrap.pivot_offset = c_size * 0.5
		wrap.scale = Vector2.ONE * 0.55
		wrap.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(wrap, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(wrap, "modulate:a", 1.0, 0.16)
		_tweens.append(tw)

		var icon_node: TextureRect = wrap.get_meta("icon_node", null)
		if icon_node != null:
			icon_node.scale = Vector2.ONE * 0.30
			icon_node.modulate = Color(1.85, 1.80, 1.55)
			var tw_i := create_tween()
			tw_i.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw_i.tween_interval(delay + 0.10)
			tw_i.set_parallel(true)
			tw_i.tween_property(icon_node, "scale", Vector2.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw_i.tween_property(icon_node, "modulate", Color.WHITE, 0.22)
			tw_i.chain().tween_property(icon_node, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)
			_tweens.append(tw_i)

	var tw_h := create_tween()
	tw_h.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_h.tween_interval(LOCK_DURATION)
	tw_h.tween_property(_hint_lbl, "modulate:a", 0.92, 0.22)
	_tweens.append(tw_h)


func _make_card(data: Dictionary, c_size: Vector2) -> Control:
	var is_evo := bool(data.get("is_evo", false))
	var panel := UiKit.panel("ornament_frame_dark", 2.0, 2)
	panel.custom_minimum_size = c_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_evo:
		panel.tint = Color(1.22, 1.06, 0.64)
		panel.accent_color = Color(1.0, 0.86, 0.32, 0.98)
		panel.ornament_tint = Color(1.0, 0.92, 0.50, 0.95)
	else:
		panel.tint = Color(1.04, 0.96, 0.80)
		panel.accent_color = Color(0.98, 0.80, 0.36, 0.92)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)

	var header := "EVOLVED!" if is_evo else "TREASURE"
	var h_lbl := UiText.label(header, 16 if is_evo else 14, UiText.COL_GOLD if is_evo else UiText.COL_DIM, 3 if is_evo else 2)
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h_lbl)

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(104, 104)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_center := CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.add_child(icon_box)
	v.add_child(icon_center)

	var halo := SunburstHalo.new()
	halo.is_evo = is_evo
	halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_box.add_child(halo)
	_halos.append(halo)

	var icon := TextureRect.new()
	var tex: Texture2D = data.get("icon", null)
	if tex != null:
		icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(76, 76)
	icon.size = Vector2(76, 76)
	icon.position = Vector2(14, 14)
	icon.pivot_offset = Vector2(38, 38)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(icon)
	panel.set_meta("icon_node", icon)

	var name_lbl := UiText.label(str(data.get("name", "")), 20 if c_size == SINGLE_SIZE else 17, UiText.COL_GOLD if is_evo else Color.WHITE, 4)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.custom_minimum_size = Vector2(c_size.x - 48.0, 0)
	v.add_child(name_lbl)

	var delta_lbl := UiText.label(str(data.get("delta", "")), 16, UiText.COL_XP if not is_evo else Color(1.0, 0.92, 0.56), 2)
	delta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(delta_lbl)

	return panel


func _process(delta: float) -> void:
	if not visible or _closing:
		return
	_elapsed += delta
	# Gentle vertical float bob while open.
	var bob := sin(_elapsed * 3.2) * 2.5
	_cards_row.position.y = bob
	# Normal (non-evolution) chests auto-close after AUTO_CLOSE_NORMAL s.
	if not _any_evo and _elapsed >= AUTO_CLOSE_NORMAL:
		_on_dismiss()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing or _elapsed < LOCK_DURATION:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_ESCAPE:
			_on_dismiss()
			get_viewport().set_input_as_handled()


func _on_dismiss() -> void:
	if not visible or _closing or _elapsed < LOCK_DURATION:
		return
	_close_animated()


func _close_animated() -> void:
	_closing = true
	_kill_tweens()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 0.0, 0.16)
	tw.tween_property(_cards_row, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		_finish_close()
	)
	_tweens.append(tw)


func _finish_close() -> void:
	visible = false
	_closing = false
	_cards_row.modulate.a = 1.0
	_cards_row.position.y = 0.0
	if main != null and main.has_method("_on_chest_reward_closed"):
		main._on_chest_reward_closed()
	elif get_tree() != null:
		get_tree().paused = false


func _kill_tweens() -> void:
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()


## Instant close helper for UI/smoke tests.
func debug_close() -> void:
	if not visible:
		return
	_kill_tweens()
	_finish_close()
