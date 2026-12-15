class_name TitleScreen
extends Control
## Main menu: Symmetrical Everpath-inspired layout over the misty gothic citadel
## backdrop — centered moonlit-silver GRIMBYTE title at top, balanced centered
## menu + Hero Selector panels in the middle, and records/controls below.

const HERO_ORDER := ["Knight", "Wizard", "Ranger", "Cleric"]

## Explicit preload instead of a global class_name: the tooltip has to work on
## a fresh checkout, where Godot's global class cache has not been rebuilt yet.
const UiTooltipScript = preload("res://scripts/ui/ui_tooltip.gd")
const SettingsScreenScript = preload("res://scripts/ui/settings_menu.gd")
const BestiaryScreenScript = preload("res://scripts/ui/bestiary.gd")

var _selected := 0
var _hero_pips: Array[ColorRect] = []
var _hero_name_lbl: Label
var _hero_bonus_lbl: Label
var _hero_desc_lbl: Label
var _weapon_icon: TextureRect
var _weapon_name_lbl: Label
var _start_btn: Button
var _best_label: Label
var _preview: AnimatedSprite2D
var _preview_wrap: Control
var _shop: ShopScreen
var _settings: Control
var _bestiary: Control
var _tooltip: Control
var _menu_btns: Array[Button] = []
var _menu_focus := 0


class MistMoteOverlay extends Control:
	var _motes: Array = []
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 22:
			_motes.append({
				"x": randf(),
				"y": randf(),
				"spd_y": randf_range(0.010, 0.026),
				"spd_x": randf_range(-0.008, 0.008),
				"phase": randf() * TAU,
				"sz": randf_range(2.0, 3.2),
				"cool": randf() < 0.78,
			})

	func _process(delta: float) -> void:
		_t += delta
		for m in _motes:
			m["y"] = float(m["y"]) - float(m["spd_y"]) * delta
			m["x"] = float(m["x"]) + float(m["spd_x"]) * delta + sin(_t * 0.9 + float(m["phase"])) * 0.004 * delta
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
			var alpha := (0.20 + 0.24 * (0.5 + 0.5 * sin(_t * 1.9 + float(m["phase"])))) * clampf(1.0 - absf(float(m["y"]) - 0.5) * 1.4, 0.15, 1.0)
			var col := Color(0.76, 0.86, 0.94, alpha) if bool(m["cool"]) else Color(0.84, 0.44, 0.30, alpha)
			var sz := float(m["sz"])
			draw_rect(Rect2(px, py, sz, sz), col)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_center_layout()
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

	_select(_initial_hero_index(), true)
	_set_menu_focus(0)
	# The menu is silent: music only starts once the player has picked a map.
	Sfx.stop_music()


func _initial_hero_index() -> int:
	var i := HERO_ORDER.find(G.hero_id)
	return i if i >= 0 else 0


func _build_background() -> void:
	var bg_col := ColorRect.new()
	bg_col.color = Color(0.05, 0.06, 0.08)
	bg_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_col)

	var backdrop := TextureRect.new()
	backdrop.texture = load("res://assets/sprites/ui/Title_Backdrop.png")
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	# Light atmospheric dimming so centered UI and moonlit lettering stay crisp.
	var vignette := ColorRect.new()
	vignette.color = Color(0.03, 0.04, 0.06, 0.24)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var motes := MistMoteOverlay.new()
	motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(motes)


## Centered symmetrical layout:
##   Top:    Moonlit-silver tall-bookend GRIMBYTE title
##   Middle: Balanced centered pair [Menu Panel | Hero Selector Panel]
##   Bottom: Run records line
func _build_center_layout() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	add_child(col)

	var title_wrap := CenterContainer.new()
	col.add_child(title_wrap)
	title_wrap.add_child(_build_title_emblem())

	# Centered horizontal row holding the Menu box and Hero Selector together
	# so neither panel is jammed against a screen edge.
	var center_row := HBoxContainer.new()
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center_row.add_theme_constant_override("separation", 22)
	col.add_child(center_row)

	center_row.add_child(_build_menu_panel())
	center_row.add_child(_build_hero_panel())

	_best_label = UiText.label("", 15, Color(0.84, 0.88, 0.92), 3)
	col.add_child(_best_label)


## Everpath-inspired bookend letter orientation:
## Oversized tall "G" and "E" bookending compact "RIMBYT" in between,
## colored in luminous pale moonlit-silver to match the stormy slate backdrop.
func _build_title_emblem() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)

	var col_bookend := Color(0.92, 0.96, 1.0)
	var col_inner := Color(0.82, 0.89, 0.95)
	var parts := [
		{"t": "G", "sz": 108, "col": col_bookend},
		{"t": "RIMBYT", "sz": 76, "col": col_inner},
		{"t": "E", "sz": 108, "col": col_bookend},
	]
	for p in parts:
		var lbl := Label.new()
		lbl.text = str(p["t"])
		var ls := LabelSettings.new()
		ls.font_size = int(p["sz"])
		ls.font_color = p["col"]
		ls.outline_size = 9
		ls.outline_color = Color(0.05, 0.07, 0.10, 0.96)
		ls.shadow_size = 5
		ls.shadow_color = Color(0.02, 0.03, 0.05, 0.72)
		ls.shadow_offset = Vector2(3, 5)
		lbl.label_settings = ls
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lbl)
	return row


func _build_menu_panel() -> Control:
	var menu_panel := UiKit.panel("frame_large", 2.0, 16, Color(0.88, 0.91, 0.95, 0.92))
	menu_panel.custom_minimum_size = Vector2(316, 336)

	var menu_box := VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_box)

	_start_btn = _add_menu_item(menu_box, L.t("title.start").to_upper(), _start_selected, "blue")
	_add_menu_item(menu_box, L.t("title.upgrades").to_upper(), _open_shop, "dark")
	_add_menu_item(menu_box, L.t("title.bestiary").to_upper(), func() -> void: _bestiary.open(), "dark")
	_add_menu_item(menu_box, L.t("settings.button").to_upper(), func() -> void: _settings.open(), "dark")
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		_add_menu_item(menu_box, L.t("title.quit").to_upper(), func() -> void: get_tree().quit(), "dark")
	return menu_panel


func _add_menu_item(parent: VBoxContainer, text: String, callback: Callable, kind := "dark") -> Button:
	var idx := _menu_btns.size()
	var b := UiKit.button(text, 20, kind)
	b.custom_minimum_size = Vector2(236, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	b.mouse_entered.connect(func() -> void: _set_menu_focus(idx))
	parent.add_child(b)
	_menu_btns.append(b)
	return b


func _set_menu_focus(idx: int) -> void:
	if _menu_btns.is_empty():
		return
	_menu_focus = wrapi(idx, 0, _menu_btns.size())
	for i in _menu_btns.size():
		var b := _menu_btns[i]
		var is_sel := (i == _menu_focus)
		b.modulate = Color(1.12, 1.14, 1.18, 1.0) if is_sel else Color(0.80, 0.83, 0.88, 0.94)


func _build_hero_panel() -> Control:
	var panel := UiKit.panel("frame_large", 2.0, 16, Color(0.88, 0.91, 0.95, 0.92))
	panel.custom_minimum_size = Vector2(316, 336)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	# Clean < HERO > switcher so tabs never overflow.
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 8)
	v.add_child(nav)

	var prev_btn := UiKit.button("<", 16, "dark", 1.5)
	prev_btn.custom_minimum_size = Vector2(36, 32)
	prev_btn.focus_mode = Control.FOCUS_NONE
	prev_btn.pressed.connect(func() -> void: _select(wrapi(_selected - 1, 0, HERO_ORDER.size())))
	nav.add_child(prev_btn)

	_hero_name_lbl = UiText.label("Knight", 22, UiText.COL_GOLD, 3)
	_hero_name_lbl.custom_minimum_size = Vector2(140, 0)
	nav.add_child(_hero_name_lbl)

	var next_btn := UiKit.button(">", 16, "dark", 1.5)
	next_btn.custom_minimum_size = Vector2(36, 32)
	next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.pressed.connect(func() -> void: _select(wrapi(_selected + 1, 0, HERO_ORDER.size())))
	nav.add_child(next_btn)

	# 4 hero selection pips.
	var pip_row := HBoxContainer.new()
	pip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_row.add_theme_constant_override("separation", 6)
	v.add_child(pip_row)
	_hero_pips.clear()
	for i in HERO_ORDER.size():
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(18, 4)
		pip.color = Color(0.42, 0.48, 0.56, 0.65)
		pip_row.add_child(pip)
		_hero_pips.append(pip)

	# Animated hero sprite stage.
	_preview_wrap = Control.new()
	_preview_wrap.custom_minimum_size = Vector2(0, 96)
	v.add_child(_preview_wrap)
	_preview = AnimatedSprite2D.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.position = Vector2(118, 52)
	_preview_wrap.add_child(_preview)

	# Starter weapon row (with hover tooltip).
	var w_row := HBoxContainer.new()
	w_row.alignment = BoxContainer.ALIGNMENT_CENTER
	w_row.add_theme_constant_override("separation", 6)
	v.add_child(w_row)

	_weapon_icon = TextureRect.new()
	_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_icon.custom_minimum_size = Vector2(22, 22)
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_weapon_icon.mouse_entered.connect(func() -> void:
		var w_id := str(DB.HEROES[HERO_ORDER[_selected]]["weapon"])
		_tooltip.show_weapon(w_id, 1, false)
	)
	_weapon_icon.mouse_exited.connect(func() -> void: _tooltip.hide_tip())
	w_row.add_child(_weapon_icon)

	_weapon_name_lbl = UiText.label("", 16, UiText.COL_TEXT, 2)
	w_row.add_child(_weapon_name_lbl)

	_hero_bonus_lbl = UiText.label("", 15, UiText.COL_GOLD, 2)
	v.add_child(_hero_bonus_lbl)

	_hero_desc_lbl = UiText.label("", 14, UiText.COL_DIM, 2)
	_hero_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_desc_lbl.custom_minimum_size = Vector2(232, 36)
	v.add_child(_hero_desc_lbl)

	return panel


func _build_footer() -> void:
	var ctrl := UiText.label(L.t("title.controls"), 13, Color(0.76, 0.82, 0.88, 0.80), 2)
	ctrl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl.offset_bottom = -12
	ctrl.offset_top = -34
	ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ctrl)


func _open_shop() -> void:
	_shop.open()


func _select(index: int, silent := false) -> void:
	_selected = clampi(index, 0, HERO_ORDER.size() - 1)
	var hero_id: String = HERO_ORDER[_selected]
	var hero: Dictionary = DB.HEROES[hero_id]
	var w_id: String = str(hero["weapon"])

	_preview.sprite_frames = SpriteLib.hero_frames(hero_id)
	_preview.play("Idle")
	_preview.scale = Vector2(3.8, 3.8)

	_hero_name_lbl.text = hero_id
	_hero_name_lbl.label_settings.font_color = hero["color"]
	_weapon_icon.texture = SpriteLib.weapon_icon(w_id)
	_weapon_name_lbl.text = str(DB.WEAPONS[w_id]["name"])
	_hero_bonus_lbl.text = L.t("hero.bonus." + hero_id)
	_hero_desc_lbl.text = str(hero["desc"])

	for i in _hero_pips.size():
		_hero_pips[i].color = Color(0.88, 0.94, 1.0, 0.95) if i == _selected else Color(0.36, 0.42, 0.50, 0.55)

	if not silent:
		Sfx.play("click", -10.0)


func _start_selected() -> void:
	start_run(HERO_ORDER[_selected])


## Entry point for the Start button: the hero is picked, the map comes next.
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
	elif event.is_action_pressed("ui_left"):
		_select(wrapi(_selected - 1, 0, HERO_ORDER.size()))
		if vp != null:
			vp.set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_select(wrapi(_selected + 1, 0, HERO_ORDER.size()))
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
	if _preview != null and _preview_wrap != null:
		_preview.position.x = floorf(_preview_wrap.size.x * 0.5)
		_preview.position.y = floorf(_preview_wrap.size.y * 0.54)
		_preview.modulate = Color(1, 1, 1, 0.90 + 0.10 * sin(Time.get_ticks_msec() / 400.0))
