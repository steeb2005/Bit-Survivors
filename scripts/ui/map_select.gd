class_name MapSelectScreen
extends Control
## Map select: pick the arena for the next run. The choice is stored in
## G.map_id and the run then starts on the chosen map.
##
## Sits between the title screen (hero select) and the run itself, so the
## flow reads: Title -> Hero -> Map -> Run.

const HERO_ORDER := ["Knight", "Wizard", "Ranger", "Cleric"]
const UiTooltipScript = preload("res://scripts/ui/ui_tooltip.gd")
const LiveTitleBackdropScript = preload("res://scripts/ui/live_title_backdrop.gd")

var _selected := 0
var _hero_idx := 0
var _mode := "classic"          # "classic" or "gauntlet"
var _cards: Dictionary = {}     # map id -> UiKit.PatchPanel
var _hero_cards: Dictionary = {} # hero_id -> UiKit.PatchPanel
var _hero_label: Label
var _tooltip: Control
var _live_bg: Control
var _classic_btn: Button
var _gauntlet_btn: Button
var _cards_scroll: ScrollContainer
var _scroll_left_btn: Button
var _scroll_right_btn: Button

# Card geometry. Every card is exactly the same size, whatever its
# description says: an autowrap Label reports a minimum height that depends
# on the width it currently has, so a longer description used to make the
# frame grow -- and re-grow again every time a map was clicked.
#
#   width  = DESC_WIDTH (170) + 2 * (frame margin 12 * 2 + pad 10) = 238
#   height = gem 17 + sep 5 + thumb 128 + sep 5 + name 19 + sep 5
#            + desc 3 lines * 15 + 2 * (frame margin 12 * 2 + pad 10) = 292
const CARD_SIZE := Vector2(238, 292)
const DESC_WIDTH := 170.0
const DESC_LINES := 2
const DESC_LINE_HEIGHT := 18.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	# Header.
	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label(L.t("map.title"), 48, Color(0.90, 0.94, 0.98), 7))
	# Mode toggle: Classic Survival vs Gauntlet Hunt.
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	v.add_child(mode_row)
	_classic_btn = UiKit.button(L.t("map.mode_classic"), 18, "blue")
	_classic_btn.custom_minimum_size = Vector2(220, 0)
	_classic_btn.pressed.connect(func() -> void: _set_mode("classic"))
	mode_row.add_child(_classic_btn)
	_gauntlet_btn = UiKit.button(L.t("map.mode_gauntlet"), 18, "dark")
	_gauntlet_btn.custom_minimum_size = Vector2(220, 0)
	_gauntlet_btn.pressed.connect(func() -> void: _set_mode("gauntlet"))
	mode_row.add_child(_gauntlet_btn)
	v.add_child(UiKit.divider())
	# Horizontally scrollable map cards row with left/right buttons + mouse wheel support.
	var cards_margin := MarginContainer.new()
	cards_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_margin.add_theme_constant_override("margin_left", 24)
	cards_margin.add_theme_constant_override("margin_right", 24)
	v.add_child(cards_margin)

	var cards_bar := HBoxContainer.new()
	cards_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_bar.add_theme_constant_override("separation", 8)
	cards_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_margin.add_child(cards_bar)

	_scroll_left_btn = UiKit.button("<", 24, "dark")
	_scroll_left_btn.custom_minimum_size = Vector2(44, 72)
	_scroll_left_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scroll_left_btn.pressed.connect(func() -> void: _scroll_cards_by(-int(CARD_SIZE.x + 12)))
	cards_bar.add_child(_scroll_left_btn)

	_cards_scroll = ScrollContainer.new()
	_cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_scroll.custom_minimum_size = Vector2(0, CARD_SIZE.y + 10)
	_cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_cards_scroll.follow_focus = true
	_cards_scroll.gui_input.connect(_on_cards_scroll_gui_input)
	_style_thin_scrollbar(_cards_scroll.get_h_scroll_bar())
	cards_bar.add_child(_cards_scroll)

	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.add_theme_constant_override("separation", 12)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_scroll.add_child(cards)
	for i in DB.MAP_ORDER.size():
		var map_id: String = DB.MAP_ORDER[i]
		var card := _make_card(map_id, i)
		cards.add_child(card)
		_cards[map_id] = card

	_scroll_right_btn = UiKit.button(">", 24, "dark")
	_scroll_right_btn.custom_minimum_size = Vector2(44, 72)
	_scroll_right_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scroll_right_btn.pressed.connect(func() -> void: _scroll_cards_by(int(CARD_SIZE.x + 12)))
	cards_bar.add_child(_scroll_right_btn)
	# Compact Hero Selector cards with visible pixel-art sprites & weapon icons.
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 10)
	v.add_child(hero_row)
	for i in HERO_ORDER.size():
		var hid: String = HERO_ORDER[i]
		var hcard := _make_hero_card(hid, i)
		hero_row.add_child(hcard)
		_hero_cards[hid] = hcard
	_hero_label = UiText.label("", 15, UiText.COL_DIM, 2)
	v.add_child(_hero_label)
	# Back / start.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var back := UiKit.button(L.t("map.back"), 22, "dark")
	back.custom_minimum_size = Vector2(170, 0)
	back.pressed.connect(_go_back)
	row.add_child(back)
	var start := UiKit.button(L.t("map.start"), 27, "blue")
	start.custom_minimum_size = Vector2(240, 0)
	start.pressed.connect(_start)
	row.add_child(start)
	_tooltip = UiTooltipScript.new()
	add_child(_tooltip)
	_mode = G.run_mode
	_hero_idx = maxi(0, HERO_ORDER.find(G.hero_id))
	_select_hero(_hero_idx, true)
	_select(_initial_index(), true)
	_refresh_mode()
	# Still no music here: the chosen map's track starts with the run itself.
	Sfx.stop_music()


## Live in-engine pixel-art backdrop that pans across the selected map's real
## biome tiles, props, and monsters (and cycles across biomes in Gauntlet mode).
func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.z_index = -20
	bg.z_as_relative = false
	add_child(bg)
	_live_bg = LiveTitleBackdropScript.new()
	add_child(_live_bg)
	var vignette := ColorRect.new()
	vignette.color = Color(0.03, 0.04, 0.07, 0.42)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)


func _make_card(map_id: String, index: int) -> UiKit.PatchPanel:
	var map: Dictionary = DB.MAPS[map_id]
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = CARD_SIZE
	var btn := UiKit.overlay_button()
	btn.pressed.connect(func() -> void:
		if _mode == "classic":
			_select(index)
	)
	btn.mouse_entered.connect(func() -> void:
		if _mode == "classic":
			panel.tint = Color(1.07, 1.07, 1.12)
	)
	btn.mouse_exited.connect(func() -> void: _refresh_cards())
	panel.add_child(btn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	# Selection gem (visible on the active map).
	var gem := TextureRect.new()
	gem.texture = UiKit.tex("ui_015")
	gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.custom_minimum_size = Vector2(0, 17)
	gem.visible = false
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gem)
	panel.set_meta("gem", gem)
	# Preview thumbnail (preserve 1:1 pixel aspect ratio inside the card width).
	var thumb := TextureRect.new()
	thumb.texture = load(str(map["preview"]))
	thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thumb.custom_minimum_size = Vector2(104, 104)
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(thumb)
	# Name + description.
	var name_label := UiText.label(str(map["name"]), 21, UiText.COL_GOLD, 4)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_label)
	# The description lives in a fixed-height, clipped box: the text wraps
	# inside it, but it can never change the size of the card.
	var desc := UiText.label(str(map["desc"]), 16, UiText.COL_DIM, 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(DESC_WIDTH, DESC_LINE_HEIGHT * float(DESC_LINES))
	desc.clip_text = true
	desc.max_lines_visible = DESC_LINES
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc)
	# Fixed-height per-map completion / mastery line so all cards stay uniform.
	var cleared := G.map_is_cleared(map_id)
	var best_t := G.map_best_run_time(map_id)
	var best_lp := G.map_best_endless_loop(map_id)
	var parts: PackedStringArray = []
	if cleared:
		parts.append(L.t("map.cleared"))
	if best_t > 0.0:
		parts.append(L.f("map.best_fmt", [DB.format_time(best_t)]))
	if best_lp > 0:
		parts.append(L.f("map.loop_fmt", [best_lp]))
	var stat_text := " · ".join(parts) if not parts.is_empty() else L.t("map.uncleared")
	var stat_lbl := UiText.label(stat_text, 13, UiText.COL_GOLD if cleared else UiText.COL_DIM, 2)
	stat_lbl.custom_minimum_size = Vector2(DESC_WIDTH, 18)
	stat_lbl.clip_text = true
	stat_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(stat_lbl)
	panel.set_meta("stat_lbl", stat_lbl)
	panel.set_meta("classic_stat_text", stat_text)
	panel.set_meta("classic_stat_cleared", cleared)
	return panel


## Preselect the map used last, so returning to the screen keeps the choice.
func _initial_index() -> int:
	var i := DB.map_index(G.map_id)
	return i if i >= 0 else 0


func _make_hero_card(hero_id: String, index: int) -> UiKit.PatchPanel:
	var hdata: Dictionary = DB.HEROES[hero_id]
	var w_id := str(hdata["weapon"])
	var panel := UiKit.panel("frame_large", 1.25, 6)
	panel.custom_minimum_size = Vector2(210, 62)
	var btn := UiKit.overlay_button()
	btn.pressed.connect(func() -> void: _select_hero(index))
	btn.mouse_entered.connect(func() -> void:
		panel.tint = Color(1.12, 1.12, 1.18)
		if _tooltip != null:
			_tooltip.show_weapon(w_id, 1, false)
	)
	btn.mouse_exited.connect(func() -> void:
		_refresh_hero_cards()
		if _tooltip != null:
			_tooltip.hide_tip()
	)
	panel.add_child(btn)
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hbox)
	var sprite := TextureRect.new()
	sprite.texture = SpriteLib.strip_first_frame(hdata["file"], DB.HERO_CELL, DB.HERO_CELL)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.custom_minimum_size = Vector2(36, 36)
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(sprite)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(info)
	var name_lbl := UiText.label(hero_id, 16, hdata["color"], 3)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_lbl)
	var w_row := HBoxContainer.new()
	w_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	w_row.add_theme_constant_override("separation", 4)
	w_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(w_row)
	var w_icon := TextureRect.new()
	w_icon.texture = SpriteLib.weapon_icon(w_id)
	w_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w_icon.custom_minimum_size = Vector2(15, 15)
	w_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	w_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w_row.add_child(w_icon)
	var w_lbl := UiText.label(str(DB.WEAPONS[w_id]["name"]), 13, UiText.COL_DIM, 2)
	w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	w_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w_row.add_child(w_lbl)
	return panel


func _refresh_hero_cards() -> void:
	for id in _hero_cards:
		var hc: UiKit.PatchPanel = _hero_cards[id]
		var is_sel: bool = (id == G.hero_id)
		hc.tint = Color(1.16, 1.12, 1.16) if is_sel else Color(0.68, 0.70, 0.76)


func _select_hero(index: int, silent := false) -> void:
	_hero_idx = clampi(index, 0, HERO_ORDER.size() - 1)
	G.hero_id = HERO_ORDER[_hero_idx]
	_refresh_hero_cards()
	_refresh_mode()
	if not silent:
		Sfx.play("click", -10.0)


func _select(index: int, silent := false) -> void:
	_selected = clampi(index, 0, DB.MAP_ORDER.size() - 1)
	_refresh_cards()
	call_deferred("_ensure_selected_card_visible")
	if _live_bg != null and _mode == "classic" and not silent:
		_live_bg.set_biome(DB.MAP_ORDER[_selected], true)
	if not silent:
		Sfx.play("click", -10.0)


func _scroll_cards_by(delta_px: int) -> void:
	if _cards_scroll == null:
		return
	var target := maxi(0, _cards_scroll.scroll_horizontal + delta_px)
	var tw := create_tween()
	tw.tween_property(_cards_scroll, "scroll_horizontal", target, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Sfx.play("click", -12.0)


func _ensure_selected_card_visible() -> void:
	if _cards_scroll == null or DB.MAP_ORDER.is_empty():
		return
	var map_id: String = DB.MAP_ORDER[_selected]
	var card: Control = _cards.get(map_id)
	if card == null or not is_instance_valid(card):
		return
	var view_w := _cards_scroll.size.x
	if view_w <= 1.0:
		return
	var left := card.position.x
	var right := left + card.size.x
	var cur := float(_cards_scroll.scroll_horizontal)
	var target := cur
	if left < cur:
		target = maxf(0.0, left - 8.0)
	elif right > cur + view_w:
		target = right - view_w + 8.0
	if absf(target - cur) > 1.0:
		var tw := create_tween()
		tw.tween_property(_cards_scroll, "scroll_horizontal", int(target), 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_cards_scroll_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cards_scroll.scroll_horizontal = maxi(0, _cards_scroll.scroll_horizontal - 90)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cards_scroll.scroll_horizontal += 90
			accept_event()


func _style_thin_scrollbar(sb: HScrollBar) -> void:
	if sb == null:
		return
	sb.custom_minimum_size = Vector2(0, 5)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.09, 0.12, 0.45)
	track.set_corner_radius_all(3)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.55, 0.60, 0.72, 0.65)
	grab.set_corner_radius_all(3)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = Color(0.86, 0.76, 0.46, 0.90)
	grab_hi.set_corner_radius_all(3)
	sb.add_theme_stylebox_override("scroll", track)
	sb.add_theme_stylebox_override("scroll_focus", track)
	sb.add_theme_stylebox_override("grabber", grab)
	sb.add_theme_stylebox_override("grabber_highlight", grab_hi)
	sb.add_theme_stylebox_override("grabber_pressed", grab_hi)


func _set_mode(mode: String) -> void:
	_mode = "gauntlet" if mode == "gauntlet" else "classic"
	G.set_run_mode(_mode)
	_refresh_mode()
	Sfx.play("click", -8.0)


func _refresh_mode() -> void:
	var is_g := _mode == "gauntlet"
	if _live_bg != null:
		_live_bg.auto_cycle = is_g
		if not is_g:
			_live_bg.set_biome(DB.MAP_ORDER[_selected], true)
	if _classic_btn != null:
		_classic_btn.modulate = Color(0.68, 0.68, 0.74) if is_g else Color.WHITE
	if _gauntlet_btn != null:
		_gauntlet_btn.modulate = Color.WHITE if is_g else Color(0.68, 0.68, 0.74)
	if _hero_label != null:
		var hero_txt := L.f("map.hero_fmt", [G.hero_id]) + "  ·  " + L.t("hero.bonus." + G.hero_id)
		if is_g:
			if G.gauntlet_cleared:
				hero_txt += "  |  " + L.f("map.gauntlet_cleared_fmt", [DB.format_time(G.gauntlet_best_time)])
			elif G.gauntlet_best_stage > 0:
				hero_txt += "  |  " + L.f("map.gauntlet_best_stage_fmt", [G.gauntlet_best_stage])
		_hero_label.text = hero_txt
	_refresh_cards()


## Selected card: full brightness + gem marker; the rest dim down.
func _refresh_cards() -> void:
	var is_g := _mode == "gauntlet"
	var map_id: String = DB.MAP_ORDER[_selected]
	for id in _cards:
		var card: UiKit.PatchPanel = _cards[id]
		var gem: TextureRect = card.get_meta("gem")
		var stat_lbl: Label = card.get_meta("stat_lbl")
		if is_g:
			var sec_n := DB.gauntlet_section_of_map(id)
			gem.visible = (sec_n == 1)
			card.tint = Color.WHITE if sec_n == 1 else (Color(0.86, 0.88, 0.94) if sec_n == 2 else Color(0.92, 0.82, 0.98))
			if stat_lbl != null:
				if sec_n == 1:
					stat_lbl.text = L.t("map.gauntlet_sec1")
					stat_lbl.add_theme_color_override("font_color", UiText.COL_GOLD)
				elif sec_n == 2:
					stat_lbl.text = L.t("map.gauntlet_sec2")
					stat_lbl.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
				elif sec_n == 3:
					stat_lbl.text = L.t("map.gauntlet_sec_iii")
					stat_lbl.add_theme_color_override("font_color", Color(0.84, 0.56, 1.0))
				else:
					stat_lbl.text = L.t("map.gauntlet_sec3")
					stat_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.18))
		else:
			var sel: bool = id == map_id
			gem.visible = sel
			card.tint = Color.WHITE if sel else Color(0.78, 0.78, 0.84)
			if stat_lbl != null:
				stat_lbl.text = str(card.get_meta("classic_stat_text", ""))
				var cleared := bool(card.get_meta("classic_stat_cleared", false))
				stat_lbl.add_theme_color_override("font_color", UiText.COL_GOLD if cleared else UiText.COL_DIM)


func _start() -> void:
	G.set_run_mode(_mode)
	if _mode == "classic":
		G.select_map(DB.MAP_ORDER[_selected])
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _go_back() -> void:
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	# Mark the event handled BEFORE changing the scene: `change_scene_to_file`
	# detaches the current scene from the tree right away, so `get_viewport()`
	# returns null afterwards and calling into it crashes the script.
	var vp := get_viewport()
	if event.is_action_pressed("ui_cancel"):
		if vp != null:
			vp.set_input_as_handled()
		_go_back()
	elif event.is_action_pressed("ui_left"):
		if vp != null:
			vp.set_input_as_handled()
		_select(_selected - 1)
	elif event.is_action_pressed("ui_right"):
		if vp != null:
			vp.set_input_as_handled()
		_select(_selected + 1)
	elif event.is_action_pressed("ui_accept"):
		if vp != null:
			vp.set_input_as_handled()
		_start()
