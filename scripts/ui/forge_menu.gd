class_name ForgeMenu
extends Control
## Forge Anvil -> Weapon Upgrade Shrine (Option A).
## Pauses the tree while open and offers 3 instant upgrade choices:
##   1. Temper Weapon (+2 levels to an owned weapon, or +12% Might fallback)
##   2. Sharpen Arsenal (+1 rank to an owned passive, or +8% Might / -5% CD)
##   3. Catalyst (instant evolution if ready, otherwise Gold + XP + Reroll)

const CARD_SIZE := Vector2(252, 300)

var main: Node = null
var _choices: Array[Dictionary] = []
var _dim: ColorRect
var _header_nodes: Array = []
var _cards_box: HBoxContainer
var _card_panels: Array = []
var _picking := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_dim = UiText.dim_overlay(0.6)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var fl := UiKit.flourish("flourish_light")
	var title := UiText.label("WEAPON SHRINE", 38, UiText.COL_GOLD, 6)
	var sub := UiText.label("Choose one instant blessing for your arsenal", 16, UiText.COL_DIM, 2)
	box.add_child(fl)
	box.add_child(title)
	box.add_child(sub)
	_header_nodes = [fl, title, sub]

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 28)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_cards_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(btn_row)
	var skip_btn := UiKit.button(L.t("forge.skip"), 17, "dark")
	skip_btn.pressed.connect(_on_skip)
	btn_row.add_child(skip_btn)


func open() -> void:
	_choices = _build_shrine_choices()
	_picking = false
	visible = true
	UiKit.kill_card_tweens(_card_panels)
	_card_panels.clear()
	for c in _cards_box.get_children():
		c.queue_free()
	for i in _choices.size():
		var card := _make_card(_choices[i], i)
		_card_panels.append(card)
		_cards_box.add_child(UiKit.wrap_card_slot(card, CARD_SIZE))
	UiKit.animate_menu_open(self, _dim, _header_nodes, _card_panels, "forge", 0.6)


func _build_shrine_choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []

	# 1) Temper Weapon: +2 levels to an owned weapon under WEAPON_MAX (fallback: +12% Might)
	var w_pool: Array[String] = []
	for wid in G.weapons:
		if int(G.weapons[wid]) < DB.WEAPON_MAX and not G.evolved.has(wid):
			w_pool.append(str(wid))
	w_pool.shuffle()
	if not w_pool.is_empty():
		var wid := w_pool[0]
		var cur := int(G.weapons[wid])
		var gain := mini(2, DB.WEAPON_MAX - cur)
		var wname := str(DB.WEAPONS[wid]["name"])
		out.append({
			"kind": "temper",
			"id": wid,
			"gain": gain,
			"badge": "TEMPER",
			"name": wname,
			"desc": "+%d level%s (%d -> %d)" % [gain, "s" if gain > 1 else "", cur, cur + gain],
			"color": Color(1.0, 0.72, 0.28),
			"icon": SpriteLib.weapon_icon(wid, false),
			"special": false,
		})
	else:
		out.append({
			"kind": "might_boost",
			"id": "might",
			"badge": "TEMPER",
			"name": "Forged Edge",
			"desc": "All weapons maxed! Gain +12% Might permanently.",
			"color": Color(1.0, 0.62, 0.28),
			"icon": SpriteLib.passive_icon("might"),
			"special": false,
		})

	# 2) Sharpen Arsenal: +1 rank to an owned passive under PASSIVE_MAX (fallback: +8% Might & -5% CD)
	var p_pool: Array[String] = []
	for pid in G.passives:
		if int(G.passives[pid]) < DB.PASSIVE_MAX:
			p_pool.append(str(pid))
	p_pool.shuffle()
	if not p_pool.is_empty():
		var pid := p_pool[0]
		var cur_p := int(G.passives[pid])
		var pname := str(DB.PASSIVES[pid]["name"])
		out.append({
			"kind": "sharpen",
			"id": pid,
			"badge": "SHARPEN",
			"name": pname,
			"desc": "+1 rank (%d -> %d)" % [cur_p, cur_p + 1],
			"color": Color(0.45, 0.85, 1.0),
			"icon": SpriteLib.passive_icon(pid),
			"special": false,
		})
	else:
		out.append({
			"kind": "arsenal_boost",
			"id": "cooldown",
			"badge": "SHARPEN",
			"name": "Honed Arsenal",
			"desc": "Gain +8% Might and -5% Cooldown permanently.",
			"color": Color(0.45, 0.85, 1.0),
			"icon": SpriteLib.passive_icon("cooldown"),
			"special": false,
		})

	# 3) Catalyst: instant evolution if any weapon is ready; otherwise Gold + XP + Reroll
	var evo_id := ""
	for wid in G.weapons:
		if DB.evolution_ready(str(wid), G.weapons, G.evolved, G.passives):
			evo_id = str(wid)
			break
	if not evo_id.is_empty():
		var ename := str(DB.WEAPONS[evo_id]["evo"]["name"])
		out.append({
			"kind": "catalyst_evo",
			"id": evo_id,
			"badge": "MASTERWORK",
			"name": ename,
			"desc": "Instantly evolve %s!" % str(DB.WEAPONS[evo_id]["name"]),
			"color": UiText.COL_GOLD,
			"icon": SpriteLib.weapon_icon(evo_id, true),
			"special": true,
		})
	else:
		out.append({
			"kind": "catalyst_cache",
			"id": "cache",
			"badge": "CATALYST",
			"name": "Artisan's Cache",
			"desc": "+75 Gold, +60 XP, and +1 free Reroll.",
			"color": UiText.COL_XP,
			"icon": SpriteLib.passive_icon("luck"),
			"special": false,
		})

	return out


func _make_card(choice: Dictionary, index: int) -> PanelContainer:
	var ecol: Color = choice.get("color", UiText.COL_GOLD)
	var is_special := bool(choice.get("special", false))

	var panel := UiKit.panel("ornament_frame_dark", 2.0, 2)
	panel.custom_minimum_size = CARD_SIZE
	var base_tint := Color(1.18, 1.05, 0.68) if is_special else Color(0.92 + ecol.r * 0.14, 0.92 + ecol.g * 0.14, 0.92 + ecol.b * 0.14)
	var hot_tint := Color(1.36, 1.24, 0.85) if is_special else Color(1.08 + ecol.r * 0.20, 1.08 + ecol.g * 0.20, 1.08 + ecol.b * 0.20)
	panel.tint = base_tint
	panel.accent_color = Color(ecol.r, ecol.g, ecol.b, 0.92)
	if is_special:
		panel.ornament_tint = Color(1.0, 0.86, 0.36, 0.85)
	panel.set_meta("base_tint", base_tint)
	panel.set_meta("hot_tint", hot_tint)
	panel.set_meta("is_special", is_special)
	panel.set_meta("flash_tint", Color(minf(1.5, ecol.r + 0.45), minf(1.5, ecol.g + 0.45), minf(1.5, ecol.b + 0.45)))

	var btn := UiKit.overlay_button()
	btn.pressed.connect(_on_pick.bind(index))
	UiKit.bind_card_hover(panel, btn)
	panel.add_child(btn)
	panel.set_meta("btn", btn)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)

	var badge_wrap := CenterContainer.new()
	badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(badge_wrap)
	var icon := TextureRect.new()
	var tex: Texture2D = choice.get("icon", null)
	if tex != null:
		icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(68, 68)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_wrap.add_child(icon)

	v.add_child(UiText.label(str(choice.get("badge", "")), 14, UiText.COL_GOLD if is_special else UiText.COL_XP, 2))
	v.add_child(UiText.label(str(choice.get("name", "")), 22, ecol, 4))

	var desc := UiText.label(str(choice.get("desc", "")), 16, UiText.COL_DIM, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(CARD_SIZE.x - 72, 0)
	v.add_child(desc)

	v.add_child(UiText.label("[%d]" % (index + 1), 13, UiText.COL_DIM, 2))
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_3:
			var idx := k - KEY_1
			if idx < _choices.size():
				_on_pick(idx)
			get_viewport().set_input_as_handled()


func _on_pick(index: int) -> void:
	if _picking or index < 0 or index >= _choices.size():
		return
	_picking = true
	UiKit.animate_card_pick(self, _card_panels, index, _commit_pick.bind(index))


func _commit_pick(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	var choice: Dictionary = _choices[index]
	var kind := str(choice.get("kind", ""))
	var toast_txt := ""
	match kind:
		"temper":
			var wid := str(choice["id"])
			var gain := int(choice.get("gain", 2))
			G.weapons[wid] = mini(DB.WEAPON_MAX, int(G.weapons.get(wid, 1)) + gain)
			if main != null and main.weapon_nodes.has(wid):
				main.weapon_nodes[wid].lvl = int(G.weapons[wid])
				main.weapon_nodes[wid].refresh()
			toast_txt = "%s tempered to Lv %d!" % [str(DB.WEAPONS[wid]["name"]), int(G.weapons[wid])]
		"might_boost":
			G.stats["might"] = float(G.stats.get("might", 1.0)) + 0.12
			toast_txt = "Forged Edge: +12% Might!"
		"sharpen":
			var pid := str(choice["id"])
			G.passives[pid] = mini(DB.PASSIVE_MAX, int(G.passives.get(pid, 0)) + 1)
			G.recalc_stats()
			if pid == "area" and main != null and main.has_method("_refresh_persistent_weapons"):
				main._refresh_persistent_weapons()
			toast_txt = "%s sharpened to Rank %d!" % [str(DB.PASSIVES[pid]["name"]), int(G.passives[pid])]
		"arsenal_boost":
			G.stats["might"] = float(G.stats.get("might", 1.0)) + 0.08
			G.stats["cooldown"] = maxf(0.30, float(G.stats.get("cooldown", 1.0)) * 0.95)
			toast_txt = "Honed Arsenal: +8% Might, -5% Cooldown!"
		"catalyst_evo":
			var eid := str(choice["id"])
			G.evolved[eid] = true
			if main != null and main.weapon_nodes.has(eid):
				main.weapon_nodes[eid].is_evolved = true
				main.weapon_nodes[eid].refresh()
			toast_txt = "Masterwork: %s evolved!" % str(DB.WEAPONS[eid]["evo"]["name"])
		"catalyst_cache":
			G.add_gold(75)
			G.add_xp(60)
			G.rerolls += 1
			toast_txt = "Artisan's Cache: +75 Gold, +60 XP, +1 Reroll!"

	Sfx.play("levelup", -4.0)
	if main != null:
		if main.hud != null:
			main.hud.refresh_loadout()
			if not toast_txt.is_empty():
				main.hud.toast(toast_txt)
		main._on_forge_closed(kind)


func _on_skip() -> void:
	if _picking:
		return
	Sfx.play("click", -6.0)
	if main != null:
		main._on_forge_closed("")


func close() -> void:
	UiKit.kill_card_tweens(_card_panels)
	_picking = false
	visible = false


func card_count() -> int:
	return _choices.size()


## Smoke/UI test helper.
func debug_pick(index: int) -> void:
	if visible:
		_commit_pick(index)
