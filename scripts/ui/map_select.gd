class_name MapSelectScreen
extends Control
## Map select: pick the arena for the next run. The choice is stored in
## G.map_id and the run then starts on the chosen map.
##
## Sits between the title screen (hero select) and the run itself, so the
## flow reads: Title -> Hero -> Map -> Run.

var _selected := 0
var _mode := "classic"          # "classic" or "gauntlet"
var _cards: Dictionary = {}     # map id -> UiKit.PatchPanel
var _hero_label: Label
var _subtitle_label: Label
var _classic_btn: Button
var _gauntlet_btn: Button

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
	v.add_child(UiText.label(L.t("map.title"), 50, UiText.COL_GOLD, 7))
	_subtitle_label = UiText.label(L.t("map.subtitle"), 18, UiText.COL_DIM, 0)
	v.add_child(_subtitle_label)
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
	# Map cards.
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 12)
	v.add_child(cards)
	for i in DB.MAP_ORDER.size():
		var map_id: String = DB.MAP_ORDER[i]
		var card := _make_card(map_id, i)
		cards.add_child(card)
		_cards[map_id] = card
	# Hero carried over from the title screen.
	_hero_label = UiText.label(L.f("map.hero_fmt", [G.hero_id]), 17, UiText.COL_DIM, 0)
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
	_mode = G.run_mode
	_select(_initial_index(), true)
	_refresh_mode()
	# Still no music here: the chosen map's track starts with the run itself.
	Sfx.stop_music()


## Dark vignette + the dungeon floor tiled behind the cards, matching the
## title screen so the two screens feel like one menu.
func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tiles := TextureRect.new()
	tiles.texture = load(DB.SPRITES_DIR + "/Tiles/Tiles_Dungeon_16px.png")
	tiles.stretch_mode = TextureRect.STRETCH_TILE
	tiles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tiles.modulate = Color(0.5, 0.5, 0.62, 0.25)
	add_child(tiles)
	var vignette := ColorRect.new()
	vignette.color = Color(0.02, 0.01, 0.04, 0.45)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	# Preview thumbnail.
	var thumb := TextureRect.new()
	thumb.texture = load(str(map["preview"]))
	thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thumb.custom_minimum_size = Vector2(104, 104)
	thumb.stretch_mode = TextureRect.STRETCH_SCALE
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


func _select(index: int, silent := false) -> void:
	_selected = clampi(index, 0, DB.MAP_ORDER.size() - 1)
	_refresh_cards()
	if not silent:
		Sfx.play("click", -10.0)


func _set_mode(mode: String) -> void:
	_mode = "gauntlet" if mode == "gauntlet" else "classic"
	G.set_run_mode(_mode)
	_refresh_mode()
	Sfx.play("click", -8.0)


func _refresh_mode() -> void:
	var is_g := _mode == "gauntlet"
	if _subtitle_label != null:
		_subtitle_label.text = L.t("map.gauntlet_subtitle") if is_g else L.t("map.subtitle")
	if _classic_btn != null:
		_classic_btn.modulate = Color(0.68, 0.68, 0.74) if is_g else Color.WHITE
	if _gauntlet_btn != null:
		_gauntlet_btn.modulate = Color.WHITE if is_g else Color(0.68, 0.68, 0.74)
	if _hero_label != null:
		var hero_txt := L.f("map.hero_fmt", [G.hero_id])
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
				else:
					stat_lbl.text = L.t("map.gauntlet_sec3")
					stat_lbl.add_theme_color_override("font_color", Color(0.96, 0.55, 0.85))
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
	elif event.is_action_pressed("ui_accept"):
		if vp != null:
			vp.set_input_as_handled()
		_start()
