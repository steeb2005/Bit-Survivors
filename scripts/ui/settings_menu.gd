class_name SettingsScreen
extends Control
## Settings overlay: music/SFX toggles + volume sliders, damage numbers,
## plus a "?" Evolution Guide popup showing all weapon + passive evolution recipes.

var _music_check: Button
var _music_slider: HSlider
var _sfx_check: Button
var _sfx_slider: HSlider
var _windowed_btn: Button
var _fullscreen_btn: Button
var _dmg_check: Button
var _cheats_check: Button
var _evo_guide: Control
var _credits_modal: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.8))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiKit.flourish("flourish_light"))

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	v.add_child(title_row)
	var left_spacer := Control.new()
	left_spacer.custom_minimum_size = Vector2(44, 0)
	title_row.add_child(left_spacer)
	var title_lbl := UiText.label(L.t("settings.title"), 32, UiText.COL_GOLD, 5)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_lbl)
	var help_btn := UiKit.button("?", 20, "blue")
	help_btn.custom_minimum_size = Vector2(44, 38)
	help_btn.tooltip_text = "Evolution Guide"
	help_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_evo_guide.visible = true
	)
	title_row.add_child(help_btn)

	v.add_child(UiKit.divider())

	_music_check = UiKit.toggle_button(L.t("settings.music_on"), 18)
	_music_check.toggled.connect(func(on: bool) -> void: Sfx.set_music_enabled(on))
	v.add_child(_music_check)
	_music_slider = _make_slider_row(v, L.t("settings.music_vol"), func(val: float) -> void: Sfx.set_music_volume(val))

	_sfx_check = UiKit.toggle_button(L.t("settings.sfx_on"), 18)
	_sfx_check.toggled.connect(func(on: bool) -> void: Sfx.set_sfx_enabled(on))
	v.add_child(_sfx_check)
	_sfx_slider = _make_slider_row(v, L.t("settings.sfx_vol"), func(val: float) -> void: Sfx.set_sfx_volume(val))

	var display_row := HBoxContainer.new()
	display_row.add_theme_constant_override("separation", 8)
	var display_lbl := UiText.label(L.t("settings.display_mode"), 16, UiText.COL_TEXT, 2)
	display_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	display_lbl.custom_minimum_size = Vector2(140, 0)
	display_row.add_child(display_lbl)
	_windowed_btn = UiKit.toggle_button(L.t("settings.windowed"), 17)
	_windowed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_windowed_btn.pressed.connect(func() -> void: _apply_display_mode(false))
	display_row.add_child(_windowed_btn)
	_fullscreen_btn = UiKit.toggle_button(L.t("settings.fullscreen"), 17)
	_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen_btn.pressed.connect(func() -> void: _apply_display_mode(true))
	display_row.add_child(_fullscreen_btn)
	v.add_child(display_row)

	_dmg_check = UiKit.toggle_button(L.t("settings.dmg_nums"), 18)
	_dmg_check.toggled.connect(func(on: bool) -> void:
		G.damage_numbers = on
		G._save()
	)
	v.add_child(_dmg_check)

	_cheats_check = UiKit.toggle_button(L.t("settings.allow_cheats"), 18)
	_cheats_check.toggled.connect(func(on: bool) -> void: G.set_allow_cheats(on))
	v.add_child(_cheats_check)

	v.add_child(UiKit.divider())
	var back := UiKit.button(L.t("settings.back"), 19, "dark")
	back.pressed.connect(close)
	v.add_child(back)

	# Subtle, understated Credits link tucked neatly below Back.
	var credits_wrap := CenterContainer.new()
	v.add_child(credits_wrap)
	var credits_btn := Button.new()
	credits_btn.text = "Credits"
	credits_btn.flat = true
	credits_btn.focus_mode = Control.FOCUS_NONE
	credits_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	credits_btn.add_theme_font_size_override("font_size", 13)
	credits_btn.add_theme_color_override("font_color", Color(UiText.COL_DIM.r, UiText.COL_DIM.g, UiText.COL_DIM.b, 0.72))
	credits_btn.add_theme_color_override("font_hover_color", UiText.COL_TEXT)
	credits_btn.add_theme_color_override("font_pressed_color", UiText.COL_GOLD)
	credits_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_credits_modal.visible = true
	)
	credits_wrap.add_child(credits_btn)

	_evo_guide = _build_evo_guide()
	add_child(_evo_guide)
	_credits_modal = _build_credits_modal()
	add_child(_credits_modal)


func _build_evo_guide() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	root.add_child(UiText.dim_overlay(0.75))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(740, 540)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label("EVOLUTION GUIDE", 28, UiText.COL_GOLD, 4))
	v.add_child(UiText.label("Requires Weapon Lv 8  +  Linked Passive Rank %d+" % DB.EVO_PASSIVE_MIN, 15, UiText.COL_DIM, 0))
	v.add_child(UiKit.divider())

	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)

	for wid in DB.WEAPONS:
		var wdata: Dictionary = DB.WEAPONS[wid]
		if not wdata.has("evo"):
			continue
		var evo: Dictionary = wdata["evo"]
		var pid := str(evo.get("passive", ""))
		var pdata: Dictionary = DB.PASSIVES.get(pid, {})

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)

		row.add_child(_make_icon(DB.weapon_icon_path(str(wid))))
		var w_lbl := UiText.label(str(wdata.get("name", wid)), 16, UiText.COL_TEXT, 0)
		w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		w_lbl.custom_minimum_size = Vector2(130, 0)
		row.add_child(w_lbl)

		var plus := UiText.label("+", 16, UiText.COL_DIM, 0)
		plus.custom_minimum_size = Vector2(18, 0)
		row.add_child(plus)

		row.add_child(_make_icon(DB.passive_icon_path(pid)))
		var p_lbl := UiText.label(str(pdata.get("name", pid)), 16, UiText.COL_XP, 0)
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		p_lbl.custom_minimum_size = Vector2(120, 0)
		row.add_child(p_lbl)

		var arrow := UiText.label("→", 16, UiText.COL_DIM, 0)
		arrow.custom_minimum_size = Vector2(22, 0)
		row.add_child(arrow)

		var e_lbl := UiText.label("★ " + str(evo.get("name", "")), 16, UiText.COL_GOLD, 2)
		e_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		e_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(e_lbl)

	v.add_child(UiKit.divider())
	var close_btn := UiKit.button(L.t("settings.back"), 18, "dark")
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		root.visible = false
	)
	v.add_child(close_btn)
	return root


func _build_credits_modal() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	root.add_child(UiText.dim_overlay(0.75))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(640, 490)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label("CREDITS", 28, UiText.COL_GOLD, 4))
	v.add_child(UiText.label("Third-party assets used in Bit Survivors", 14, UiText.COL_DIM, 0))
	v.add_child(UiKit.divider())

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	v.add_child(list)

	var entries := [
		["BoldPixels (Font)", "Yūki (@yukipixels)", "CC BY-SA 4.0  ·  yukipixels.itch.io/boldpixels"],
		["Crystal Caves", "pastellie", "Custom Asset License (© 2026 pastellie)"],
		["Dark Ages UI v1.0", "Hypnobius", "Custom Asset License  ·  hypnobius.itch.io"],
		["PVFX Foundry 1.2", "Pixel VFX Studio", "CC0 1.0 Universal"],
		["Background Music (10 8 Bit Music Loops)", "SamPixelz", "Music Loops"],
		["Survivors Starter Kit v1.0", "Sneznyj 3D", "Custom Asset License"],
	]
	for e in entries:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		var asset_lbl := UiText.label(str(e[0]), 16, UiText.COL_TEXT, 0)
		asset_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		asset_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var author_lbl := UiText.label("by " + str(e[1]), 15, UiText.COL_XP, 0)
		author_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(asset_lbl)
		top.add_child(author_lbl)
		var lic_lbl := UiText.label(str(e[2]), 13, UiText.COL_DIM, 0)
		lic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(top)
		box.add_child(lic_lbl)
		list.add_child(box)

	v.add_child(UiKit.divider())
	var close_btn := UiKit.button(L.t("settings.back"), 18, "dark")
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		root.visible = false
	)
	v.add_child(close_btn)
	return root


func _make_icon(path: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(24, 24)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not path.is_empty():
		tr.texture = load(path)
	return tr


func _make_slider_row(parent: VBoxContainer, label_text: String, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl := UiText.label(label_text, 16, UiText.COL_DIM, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := UiText.label("100%", 15, UiText.COL_TEXT, 0)
	pct.custom_minimum_size = Vector2(48, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(val: float) -> void:
		pct.text = "%d%%" % int(round(val * 100.0))
		on_change.call(val)
	)
	row.add_child(slider)
	row.add_child(pct)
	return slider


func open() -> void:
	_music_check.set_pressed_no_signal(G.music_on)
	_music_slider.set_value_no_signal(G.music_vol)
	_music_slider.value_changed.emit(G.music_vol)
	_sfx_check.set_pressed_no_signal(G.sfx_on)
	_sfx_slider.set_value_no_signal(G.sfx_vol)
	_sfx_slider.value_changed.emit(G.sfx_vol)
	_sync_display_mode(G.is_fullscreen())
	_dmg_check.set_pressed_no_signal(G.damage_numbers)
	_cheats_check.set_pressed_no_signal(G.allow_cheats)
	if _evo_guide != null:
		_evo_guide.visible = false
	if _credits_modal != null:
		_credits_modal.visible = false
	visible = true
	Sfx.play("click", -6.0)


func _apply_display_mode(is_fs: bool) -> void:
	G.set_fullscreen(is_fs)
	_sync_display_mode(is_fs)
	Sfx.play("click", -6.0)


func _sync_display_mode(is_fs: bool) -> void:
	_windowed_btn.set_pressed_no_signal(not is_fs)
	_fullscreen_btn.set_pressed_no_signal(is_fs)


func close() -> void:
	if _evo_guide != null:
		_evo_guide.visible = false
	if _credits_modal != null:
		_credits_modal.visible = false
	visible = false
	Sfx.play("click", -6.0)
