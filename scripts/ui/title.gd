class_name TitleScreen
extends Control
## Main menu: Clean, frameless indie title screen (Arco / Hollow Knight style).
## Zero clunky boxes or panels — just the luminous BIT SURVIVORS title and crisp
## text-only navigation floating over the open left side while the Cursed
## Monolith Crossroads artwork breathes unobstructed across the right.

const UiTooltipScript = preload("res://scripts/ui/ui_tooltip.gd")
const SettingsScreenScript = preload("res://scripts/ui/settings_menu.gd")
const BestiaryScreenScript = preload("res://scripts/ui/bestiary.gd")
const LiveTitleBackdropScript = preload("res://scripts/ui/live_title_backdrop.gd")

var _start_btn: Button
var _best_label: Label
var _shop: ShopScreen
var _settings: Control
var _bestiary: Control
var _tooltip: Control
var _menu_btns: Array[Button] = []
var _menu_labels: Array[String] = []
var _menu_focus := 0


class AmbientMotes extends Control:
	var _motes: Array = []
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 28:
			_motes.append({
				"x": randf(),
				"y": randf(),
				"spd_y": randf_range(0.008, 0.022),
				"spd_x": randf_range(-0.006, 0.008),
				"phase": randf() * TAU,
				"sz": randf_range(2.0, 3.2),
				"crimson": randf() < 0.35,
			})

	func _process(delta: float) -> void:
		_t += delta
		for m in _motes:
			m["y"] = float(m["y"]) - float(m["spd_y"]) * delta
			m["x"] = float(m["x"]) + float(m["spd_x"]) * delta + sin(_t * 0.8 + float(m["phase"])) * 0.003 * delta
			if float(m["y"]) < -0.04:
				m["y"] = 1.04
				m["x"] = randf()
			if float(m["x"]) < -0.02:
				m["x"] = 1.02
			elif float(m["x"]) > 1.02:
				m["x"] = -0.02
		queue_redraw()

	func _draw() -> void:
		var s := size
		for m in _motes:
			var px := float(m["x"]) * s.x
			var py := float(m["y"]) * s.y
			var alpha := (0.16 + 0.26 * (0.5 + 0.5 * sin(_t * 1.8 + float(m["phase"])))) * clampf(1.0 - absf(float(m["y"]) - 0.5) * 1.35, 0.15, 1.0)
			var col := Color(0.92, 0.24, 0.30, alpha) if bool(m["crimson"]) else Color(0.80, 0.88, 0.96, alpha)
			var sz := float(m["sz"])
			draw_rect(Rect2(px, py, sz, sz), col)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_center_menu()
	_build_footer()

	# Overlays (hidden until opened).
	_shop = ShopScreen.new()
	add_child(_shop)
	_bestiary = BestiaryScreenScript.new()
	add_child(_bestiary)
	_settings = SettingsScreenScript.new()
	add_child(_settings)
	_tooltip = UiTooltipScript.new()
	add_child(_tooltip)

	_set_menu_focus(0)
	# The menu is silent: music only starts once the player has picked a map.
	Sfx.stop_music()


func _build_background() -> void:
	var bg_col := ColorRect.new()
	bg_col.color = Color(0.04, 0.05, 0.07)
	bg_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_col.z_index = -20
	bg_col.z_as_relative = false
	add_child(bg_col)

	var backdrop: Control = LiveTitleBackdropScript.new()
	add_child(backdrop)

	# Subtle radial vignette so the centered frameless title & buttons stay
	# crisp over bright biomes while keeping the live world vivid around them.
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.02, 0.03, 0.05, 0.28),
		Color(0.02, 0.03, 0.05, 0.14),
		Color(0.02, 0.03, 0.05, 0.36),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.48)
	grad_tex.fill_to = Vector2(1.0, 0.5)
	grad_tex.width = 256
	grad_tex.height = 144
	var scrim := TextureRect.new()
	scrim.texture = grad_tex
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var motes := AmbientMotes.new()
	motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(motes)


func _build_center_menu() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	add_child(col)

	# Tall-bookend BIT SURVIVORS title centered over the live world backdrop.
	col.add_child(_build_title_emblem())

	# Delicate crimson accent hairline centered under the title.
	var line_wrap := HBoxContainer.new()
	line_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	line_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line_wrap)
	var hairline := ColorRect.new()
	hairline.custom_minimum_size = Vector2(440, 2)
	hairline.color = Color(0.84, 0.22, 0.28, 0.85)
	hairline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_wrap.add_child(hairline)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 52)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	# Centered frameless text-only menu stack.
	var menu_box := VBoxContainer.new()
	menu_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_box.add_theme_constant_override("separation", 12)
	col.add_child(menu_box)

	_start_btn = _add_menu_item(menu_box, "PLAY", _start_selected)
	_add_menu_item(menu_box, L.t("title.upgrades").to_upper(), _open_shop)
	_add_menu_item(menu_box, L.t("title.bestiary").to_upper(), func() -> void: _bestiary.open())
	_add_menu_item(menu_box, L.t("settings.button").to_upper(), func() -> void: _settings.open())
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		_add_menu_item(menu_box, L.t("title.quit").to_upper(), func() -> void: get_tree().quit())


## Tall-bookend title lettering: oversized "B" and "S" framing "IT SURVIVOR".
func _build_title_emblem() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)

	var col_bookend := Color(0.95, 0.97, 1.0)
	var col_inner := Color(0.84, 0.90, 0.96)
	var parts := [
		{"t": "B", "sz": 84, "col": col_bookend},
		{"t": "IT SURVIVOR", "sz": 60, "col": col_inner},
		{"t": "S", "sz": 84, "col": col_bookend},
	]
	for p in parts:
		var lbl := Label.new()
		lbl.text = str(p["t"])
		var ls := LabelSettings.new()
		ls.font_size = int(p["sz"])
		ls.font_color = p["col"]
		ls.outline_size = 9
		ls.outline_color = Color(0.03, 0.04, 0.06, 0.98)
		ls.shadow_size = 6
		ls.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
		ls.shadow_offset = Vector2(3, 5)
		lbl.label_settings = ls
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lbl)
	return row


func _add_menu_item(parent: VBoxContainer, text: String, callback: Callable) -> Button:
	var idx := _menu_btns.size()
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(320, 42)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.98))
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.pressed.connect(callback)
	b.mouse_entered.connect(func() -> void: _set_menu_focus(idx))
	parent.add_child(b)
	_menu_btns.append(b)
	_menu_labels.append(text)
	return b


func _set_menu_focus(idx: int) -> void:
	if _menu_btns.is_empty():
		return
	_menu_focus = wrapi(idx, 0, _menu_btns.size())
	for i in _menu_btns.size():
		var b := _menu_btns[i]
		var is_sel := (i == _menu_focus)
		b.text = ("◆ " + _menu_labels[i]) if is_sel else _menu_labels[i]
		b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95) if is_sel else Color(0.86, 0.90, 0.96, 0.96))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.95))
		b.add_theme_color_override("font_pressed_color", Color(0.92, 0.28, 0.34))


func _build_footer() -> void:
	_best_label = UiText.label("", 13, Color(0.72, 0.78, 0.86, 0.80), 3)
	_best_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_best_label.offset_left = 28
	_best_label.offset_bottom = -16
	_best_label.offset_top = -38
	_best_label.offset_right = 620
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_best_label)


func _open_shop() -> void:
	_shop.open()


func _start_selected() -> void:
	start_run(G.hero_id if DB.HEROES.has(G.hero_id) else "Knight")


## Entry point for Play: opens the Run Setup (Hero, Mode & Map select).
func start_run(hero_id: String) -> void:
	G.hero_id = hero_id
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/map_select.tscn")


## Entry point for the headless smoke test: skips the map screen and goes
## straight into a run (the biome falls back to the old random roll).
func debug_start_run(hero_id: String) -> void:
	G.hero_id = hero_id
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if (_shop != null and _shop.visible) or (_bestiary != null and _bestiary.visible) or (_settings != null and _settings.visible):
		return
	var vp := get_viewport()
	if event.is_action_pressed("ui_down"):
		_set_menu_focus(_menu_focus + 1)
		Sfx.play("click", -12.0)
		if vp != null:
			vp.set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_set_menu_focus(_menu_focus - 1)
		Sfx.play("click", -12.0)
		if vp != null:
			vp.set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		if vp != null:
			vp.set_input_as_handled()
		if _menu_focus >= 0 and _menu_focus < _menu_btns.size():
			_menu_btns[_menu_focus].pressed.emit()


func _process(_delta: float) -> void:
	_best_label.text = L.f("title.best_fmt", [
		DB.format_time(G.best_time) if G.best_time > 0.0 else L.t("title.time_none"),
		G.total_gold,
		G.runs_played,
	])
