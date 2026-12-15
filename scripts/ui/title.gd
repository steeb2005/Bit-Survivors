class_name TitleScreen
extends Control
## Main menu: animated hero select (4 heroes), best-time display, upgrades shop,
## start/quit. Skinned with the fantasy UI kit (nine-patch frames + buttons).

const HERO_ORDER := ["Knight", "Wizard", "Ranger", "Cleric"]

## Explicit preload instead of a global class_name: the tooltip has to work on
## a fresh checkout, where Godot's global class cache has not been rebuilt yet.
const UiTooltipScript = preload("res://scripts/ui/ui_tooltip.gd")
const SettingsScreenScript = preload("res://scripts/ui/settings_menu.gd")
const BestiaryScreenScript = preload("res://scripts/ui/bestiary.gd")

var _selected := 0
var _hero_cards: Dictionary = {}
var _start_btn: Button
var _best_label: Label
var _preview: AnimatedSprite2D
var _preview_wrap: Control
var _shop: ShopScreen
var _settings: Control
var _bestiary: Control
var _tooltip: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	# Shovel Knight-inspired chiseled gold pixel-art title emblem.
	var logo_wrap := CenterContainer.new()
	v.add_child(logo_wrap)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/sprites/ui/Title_Grimbyte.png")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.custom_minimum_size = Vector2(528, 156)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_wrap.add_child(logo)
	v.add_child(_spacer(2))
	# Hero cards.
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	v.add_child(cards)
	for i in HERO_ORDER.size():
		var card := _make_hero_card(HERO_ORDER[i], i)
		cards.add_child(card)
		_hero_cards[HERO_ORDER[i]] = card
	# Preview of selected hero. (Node2D child — centered manually in _process.)
	var preview_wrap := Control.new()
	preview_wrap.custom_minimum_size = Vector2(0, 90)
	v.add_child(preview_wrap)
	_preview = AnimatedSprite2D.new()
	_preview.position = Vector2(0, 40)
	preview_wrap.add_child(_preview)
	_preview_wrap = preview_wrap
	# Start / shop / quit.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_start_btn = UiKit.button(L.t("title.start"), 20, "blue")
	_start_btn.custom_minimum_size = Vector2(230, 0)
	_start_btn.pressed.connect(_start_selected)
	row.add_child(_start_btn)
	var shop_btn := UiKit.button(L.t("title.upgrades"), 17, "dark")
	shop_btn.custom_minimum_size = Vector2(150, 0)
	shop_btn.pressed.connect(_open_shop)
	row.add_child(shop_btn)
	var bestiary_btn := UiKit.button(L.t("title.bestiary"), 17, "dark")
	bestiary_btn.custom_minimum_size = Vector2(130, 0)
	bestiary_btn.pressed.connect(func() -> void: _bestiary.open())
	row.add_child(bestiary_btn)
	var settings_btn := UiKit.button(L.t("settings.button"), 17, "dark")
	settings_btn.custom_minimum_size = Vector2(130, 0)
	settings_btn.pressed.connect(func() -> void: _settings.open())
	row.add_child(settings_btn)
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		var quit := UiKit.button(L.t("title.quit"), 17, "dark")
		quit.custom_minimum_size = Vector2(110, 0)
		quit.pressed.connect(func() -> void: get_tree().quit())
		row.add_child(quit)
	_best_label = UiText.label("", 17, UiText.COL_GOLD, 3)
	v.add_child(_best_label)
	v.add_child(UiText.label(L.t("title.controls"), 14, UiText.COL_DIM, 0))
	# Meta-progression shop overlay (hidden until opened).
	_shop = ShopScreen.new()
	add_child(_shop)
	_bestiary = BestiaryScreenScript.new()
	add_child(_bestiary)
	_settings = SettingsScreenScript.new()
	add_child(_settings)
	# Hover tooltip for the starter-weapon icons on the hero cards.
	_tooltip = UiTooltipScript.new()
	add_child(_tooltip)
	_select(0)
	# The menu is silent: music only starts once the player has picked a map.
	Sfx.stop_music()


func _open_shop() -> void:
	_shop.open()


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _build_background() -> void:
	# Dark vignette + faint tiled ground, so the menu feels in-world.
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


func _make_hero_card(hero_id: String, index: int) -> PanelContainer:
	var hero: Dictionary = DB.HEROES[hero_id]
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(218, 264)
	var btn := UiKit.overlay_button()
	btn.pressed.connect(func() -> void: _select(index))
	btn.mouse_entered.connect(func() -> void: panel.tint = Color(1.07, 1.07, 1.12))
	btn.mouse_exited.connect(func() -> void: _refresh_cards())
	panel.add_child(btn)
	panel.set_meta("btn", btn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	# Selection gem (visible on the active hero).
	var gem := TextureRect.new()
	gem.texture = UiKit.tex("ui_015")
	gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.custom_minimum_size = Vector2(0, 17)
	gem.modulate.a = 0.0
	v.add_child(gem)
	panel.set_meta("gem", gem)
	var icon_wrap := CenterContainer.new()
	v.add_child(icon_wrap)
	var icon := TextureRect.new()
	icon.texture = SpriteLib.strip_first_frame(hero["file"], DB.HERO_CELL, DB.HERO_CELL)
	icon.custom_minimum_size = Vector2(48, 48)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_wrap.add_child(icon)
	v.add_child(UiText.label(hero_id, 22, hero["color"], 4))
	var w_id: String = hero["weapon"]
	var w_row := HBoxContainer.new()
	w_row.alignment = BoxContainer.ALIGNMENT_CENTER
	w_row.add_theme_constant_override("separation", 5)
	v.add_child(w_row)
	var w_icon := TextureRect.new()
	w_icon.texture = SpriteLib.weapon_icon(w_id)
	w_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w_icon.custom_minimum_size = Vector2(20, 20)
	w_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	w_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Hover -> tooltip with the starter weapon's description and base stats.
	w_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	w_icon.mouse_entered.connect(func() -> void: _tooltip.show_weapon(w_id, 1, false))
	w_icon.mouse_exited.connect(func() -> void: _tooltip.hide_tip())
	w_row.add_child(w_icon)
	w_row.add_child(UiText.label(str(DB.WEAPONS[w_id]["name"]), 16, UiText.COL_TEXT, 2))
	var bonus := _hero_bonus_text(hero_id)
	v.add_child(UiText.label(bonus, 16, UiText.COL_DIM, 2))
	var desc := UiText.label(str(hero["desc"]), 16, UiText.COL_DIM, 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(170, 0)
	v.add_child(desc)
	return panel


func _hero_bonus_text(hero_id: String) -> String:
	return L.t("hero.bonus." + hero_id)


func _select(index: int) -> void:
	_selected = clampi(index, 0, HERO_ORDER.size() - 1)
	_refresh_cards()
	# Animated preview.
	var hero_id: String = HERO_ORDER[_selected]
	_preview.sprite_frames = SpriteLib.hero_frames(hero_id)
	_preview.play("Idle")
	_preview.scale = Vector2(4, 4)
	Sfx.play("click", -10.0)


## Selected card: full brightness + gem marker; the rest dim down.
func _refresh_cards() -> void:
	var hero_id: String = HERO_ORDER[_selected]
	for id in _hero_cards:
		var card: UiKit.PatchPanel = _hero_cards[id]
		var gem: TextureRect = card.get_meta("gem")
		var sel: bool = id == hero_id
		gem.modulate.a = 1.0 if sel else 0.0
		card.tint = Color.WHITE if sel else Color(0.78, 0.78, 0.84)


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


func _process(_delta: float) -> void:
	_best_label.text = L.f("title.best_fmt", [
		DB.format_time(G.best_time) if G.best_time > 0.0 else L.t("title.time_none"),
		G.total_gold,
		G.runs_played,
	])
	if _preview != null and _preview_wrap != null:
		_preview.position.x = floorf(_preview_wrap.size.x * 0.5)
		_preview.modulate = Color(1, 1, 1, 0.85 + 0.15 * sin(Time.get_ticks_msec() / 400.0))
