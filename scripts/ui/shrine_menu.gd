class_name ShrineMenu
extends Control
## 3-card Risk / Reward overlay for Greed Obelisk and Blood Altar shrines.
## Reuses LevelUpMenu / ForgeMenu fantasy card style; pauses the tree while open.

const CARD_SIZE := Vector2(288, 356)

const GREED_CURSE_POOL := [
	{"id": "slow_curse", "w": 20, "vague": [
		"The ground grows heavy beneath your feet...",
		"Leaden chains tug at your heels...",
	]},
	{"id": "weak_curse", "w": 20, "vague": [
		"Your strikes feel strangely hollow...",
		"A cold numbness steals your strength...",
	]},
	{"id": "frenzy_curse", "w": 20, "vague": [
		"A restless frenzy grips the shadows...",
		"The dark pulses with sudden hunger...",
	]},
	{"id": "elite_pack", "w": 18, "vague": [
		"Powerful hunters catch your scent...",
		"Gilded predators close in from afar...",
	]},
	{"id": "horde", "w": 14, "vague": [
		"Countless footsteps echo in the dark...",
		"The swarm smells fresh greed...",
	]},
	{"id": "boss", "w": 8, "vague": [
		"Something ancient awakens nearby...",
		"The earth trembles with a forgotten dread...",
	]},
]

var main: Node = null
var _mode := "greed_obelisk"
var _cards: Array = []
var _dim: ColorRect
var _header_nodes: Array = []
var _title_lbl: Label
var _sub_lbl: Label
var _cards_box: HBoxContainer
var _card_panels: Array = []
var _picking := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_dim = UiText.dim_overlay(0.62)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var fl := UiKit.flourish("flourish_light")
	box.add_child(fl)
	_title_lbl = UiText.label("SHRINE", 38, UiText.COL_GOLD, 6)
	box.add_child(_title_lbl)
	_sub_lbl = UiText.label("", 16, UiText.COL_DIM, 2)
	box.add_child(_sub_lbl)
	_header_nodes = [fl, _title_lbl, _sub_lbl]

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 28)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_cards_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(btn_row)
	var skip_btn := UiKit.button("Walk Away", 17, "dark")
	skip_btn.pressed.connect(_on_skip)
	btn_row.add_child(skip_btn)


func open(mode: String) -> void:
	_mode = mode
	if mode == "blood_altar":
		_title_lbl.text = "BLOOD ALTAR"
		_title_lbl.label_settings.font_color = UiText.COL_RED
		_sub_lbl.text = "Accept a permanent Blood Scar or sacrifice gear for greater power."
		_cards = _build_blood_cards()
	else:
		_title_lbl.text = "GREED OBELISK"
		_title_lbl.label_settings.font_color = UiText.COL_GOLD
		_sub_lbl.text = "Claim a tempting boon... and endure an unknown toll."
		_cards = _build_greed_cards()

	_picking = false
	visible = true
	UiKit.kill_card_tweens(_card_panels)
	_card_panels.clear()
	for c in _cards_box.get_children():
		c.queue_free()
	for i in _cards.size():
		var card := _make_card(_cards[i], i)
		_card_panels.append(card)
		_cards_box.add_child(UiKit.wrap_card_slot(card, CARD_SIZE))
	var style := "blood" if mode == "blood_altar" else "greed"
	UiKit.animate_menu_open(self, _dim, _header_nodes, _card_panels, style, 0.62)


# ---------------------------------------------------------------------------
# Greed Obelisk card builder: Reward (Gold / Weapon / Passive) + Vague Curse
# ---------------------------------------------------------------------------
func _build_greed_cards() -> Array:
	var out: Array = []
	var minute := int(G.run_time / 60.0)

	# Card A: Gold jackpot
	var gold_amt := 180 + minute * 25 + (randi() % 60)
	out.append({
		"mode": "greed",
		"reward_kind": "gold",
		"reward_id": "gold",
		"amount": gold_amt,
		"title": "+%d GOLD" % gold_amt,
		"gain_tag": "TREASURE BOON",
		"gain_desc": "Claim a gilded hoard of %d Gold immediately." % gold_amt,
		"curse": _roll_greed_curse(),
	})

	# Card B: Weapon (+2 levels on owned weapon, or new Lv 2 weapon)
	var w_card := _make_greed_weapon_reward()
	w_card["curse"] = _roll_greed_curse()
	out.append(w_card)

	# Card C: Passive (+2 ranks on owned passive, or new Rank 2 passive)
	var p_card := _make_greed_passive_reward()
	p_card["curse"] = _roll_greed_curse()
	out.append(p_card)

	out.shuffle()
	return out


func _make_greed_weapon_reward() -> Dictionary:
	var owned: Array = []
	for wid in G.weapons:
		if int(G.weapons[wid]) < DB.WEAPON_MAX:
			owned.append(wid)
	var unowned: Array = []
	if G.weapons.size() < DB.MAX_WEAPONS:
		for wid in DB.WEAPONS:
			if not G.weapons.has(wid):
				unowned.append(wid)
	if not unowned.is_empty() and (owned.is_empty() or randf() < 0.45):
		var wid: String = str(unowned[randi() % unowned.size()])
		var wname := str(DB.WEAPONS[wid]["name"])
		return {
			"mode": "greed",
			"reward_kind": "weapon",
			"reward_id": wid,
			"amount": 2,
			"title": wname,
			"gain_tag": "NEW WEAPON (LV 2)",
			"gain_desc": "Gain %s at Level 2." % wname,
		}
	var wid2: String = str(owned[randi() % owned.size()]) if not owned.is_empty() else str(DB.WEAPONS.keys()[0])
	var wname2 := str(DB.WEAPONS[wid2]["name"])
	return {
		"mode": "greed",
		"reward_kind": "weapon",
		"reward_id": wid2,
		"amount": 2,
		"title": wname2,
		"gain_tag": "WEAPON +2 LV",
		"gain_desc": "Empower %s by +2 Levels." % wname2,
	}


func _make_greed_passive_reward() -> Dictionary:
	var owned: Array = []
	for pid in G.passives:
		if int(G.passives[pid]) < DB.PASSIVE_MAX:
			owned.append(pid)
	var unowned: Array = []
	if G.passives.size() < DB.MAX_PASSIVES:
		for pid in DB.PASSIVES:
			if not G.passives.has(pid):
				unowned.append(pid)
	if not unowned.is_empty() and (owned.is_empty() or randf() < 0.5):
		var pid: String = str(unowned[randi() % unowned.size()])
		var pname := str(DB.PASSIVES[pid]["name"])
		return {
			"mode": "greed",
			"reward_kind": "passive",
			"reward_id": pid,
			"amount": 2,
			"title": pname,
			"gain_tag": "NEW ITEM (RANK 2)",
			"gain_desc": "Gain %s at Rank 2." % pname,
		}
	var pid2: String = str(owned[randi() % owned.size()]) if not owned.is_empty() else str(DB.PASSIVES.keys()[0])
	var pname2 := str(DB.PASSIVES[pid2]["name"])
	return {
		"mode": "greed",
		"reward_kind": "passive",
		"reward_id": pid2,
		"amount": 2,
		"title": pname2,
		"gain_tag": "ITEM +2 RANKS",
		"gain_desc": "Empower %s by +2 Ranks." % pname2,
	}


func _roll_greed_curse() -> Dictionary:
	var total_w := 0
	for c in GREED_CURSE_POOL:
		total_w += int(c["w"])
	var r := randi() % maxi(1, total_w)
	var acc := 0
	var picked: Dictionary = GREED_CURSE_POOL[0]
	for c in GREED_CURSE_POOL:
		acc += int(c["w"])
		if r < acc:
			picked = c
			break
	var cid: String = str(picked["id"])
	if cid == "boss" and main != null and main.active_boss != null:
		cid = "elite_pack"
	var omens: Array = picked["vague"]
	return {
		"id": cid,
		"vague": str(omens[randi() % omens.size()]),
	}


# ---------------------------------------------------------------------------
# Blood Altar card builder: Greater Weapon/Item for Permanent Scars or Gear Trade
# ---------------------------------------------------------------------------
func _build_blood_cards() -> Array:
	var out: Array = []
	var owned_weapons: Array = G.weapons.keys()

	# Card 1 (Minor Permanent Scar or Weapon Trade): +3 Lv Weapon or +3 Ranks Item
	if owned_weapons.size() >= 2 and randf() < 0.45:
		var sac_w: String = str(owned_weapons[randi() % owned_weapons.size()])
		var sac_lv := int(G.weapons[sac_w])
		var target_w := _pick_other_weapon(sac_w)
		var is_new := not G.weapons.has(target_w)
		var gain_amt := maxi(4, sac_lv + 2) if is_new else 4
		var tname := str(DB.WEAPONS[target_w]["name"])
		var sname := str(DB.WEAPONS[sac_w]["name"])
		out.append({
			"mode": "blood",
			"reward_kind": "weapon",
			"reward_id": target_w,
			"amount": gain_amt,
			"title": tname,
			"gain_tag": ("GREATER WEAPON (LV %d)" % gain_amt) if is_new else ("GREATER WEAPON (+%d LV)" % gain_amt),
			"gain_desc": ("Forge a Lv %d %s." % [gain_amt, tname]) if is_new else ("Surge %s by +%d Levels." % [tname, gain_amt]),
			"cost_kind": "weapon",
			"cost_id": sac_w,
			"cost_text": "SACRIFICE: Lose %s (Lv %d)" % [sname, sac_lv],
		})
	else:
		# Minor permanent scar: -20% Magnet or -8% Move Speed (respects 85% speed floor)
		var use_spd := G.blood_speed_mult > 0.86 and randf() < 0.5
		if use_spd:
			out.append(_make_blood_scar_card("scar_speed", 0.08, "PERMANENT: -8% Move Speed", "weapon", 3))
		else:
			out.append(_make_blood_scar_card("scar_magnet", 0.20, "PERMANENT: -20% Pickup Magnet", "passive", 3))

	# Card 2 (Major Permanent Scar): -18% Max HP or +12% Enemy Speed -> +4 Lv Weapon or +25% Might
	if randf() < 0.55:
		out.append(_make_blood_scar_card("scar_max_hp", 0.18, "PERMANENT: -18% Max HP", "weapon", 4))
	else:
		out.append(_make_blood_scar_card("scar_enemy_spd", 0.12, "PERMANENT: Enemies +12% Speed", "might", 25))

	# Card 3 (Glass-Cannon Pact): +15% Damage Taken -> +28% Might & +12% Crit
	if G.blood_dmg_taken_mult < 1.50:
		out.append(_make_blood_scar_card("scar_dmg_taken", 0.15, "PERMANENT: +15% Damage Taken", "might_crit", 28))
	else:
		out.append(_make_blood_scar_card("scar_max_hp", 0.22, "PERMANENT: -22% Max HP", "might_crit", 28))

	return out


func _make_blood_scar_card(cost_kind: String, cost_val: float, cost_text: String, reward_kind: String, amt: int) -> Dictionary:
	if reward_kind == "might_crit":
		return {
			"mode": "blood",
			"reward_kind": "might_crit",
			"reward_id": "might",
			"amount": amt,
			"title": "Glass Cannon",
			"gain_tag": "+%d%% MIGHT & +12%% CRIT" % amt,
			"gain_desc": "Permanently gain +%d%% Might and +12%% Crit chance." % amt,
			"cost_kind": cost_kind,
			"cost_val": cost_val,
			"cost_text": cost_text,
		}
	if reward_kind == "might":
		return {
			"mode": "blood",
			"reward_kind": "might",
			"reward_id": "might",
			"amount": amt,
			"title": "Blood Might",
			"gain_tag": "+%d%% PERMANENT MIGHT" % amt,
			"gain_desc": "Permanently empower all damage by +%d%%." % amt,
			"cost_kind": cost_kind,
			"cost_val": cost_val,
			"cost_text": cost_text,
		}
	if reward_kind == "passive":
		var pid := _pick_other_passive("")
		var pname := str(DB.PASSIVES[pid]["name"])
		var is_new := not G.passives.has(pid)
		return {
			"mode": "blood",
			"reward_kind": "passive",
			"reward_id": pid,
			"amount": amt,
			"title": pname,
			"gain_tag": ("GREATER ITEM (RANK %d)" % amt) if is_new else ("GREATER ITEM (+%d RANKS)" % amt),
			"gain_desc": ("Claim a Rank %d %s." % [amt, pname]) if is_new else ("Surge %s by +%d Ranks." % [pname, amt]),
			"cost_kind": cost_kind,
			"cost_val": cost_val,
			"cost_text": cost_text,
		}
	var wid := _pick_other_weapon("")
	var wname := str(DB.WEAPONS[wid]["name"])
	var is_new_w := not G.weapons.has(wid)
	return {
		"mode": "blood",
		"reward_kind": "weapon",
		"reward_id": wid,
		"amount": amt,
		"title": wname,
		"gain_tag": ("GREATER WEAPON (LV %d)" % amt) if is_new_w else ("GREATER WEAPON (+%d LV)" % amt),
		"gain_desc": ("Forge a Lv %d %s." % [amt, wname]) if is_new_w else ("Surge %s by +%d Levels." % [wname, amt]),
		"cost_kind": cost_kind,
		"cost_val": cost_val,
		"cost_text": cost_text,
	}


func _pick_other_weapon(exclude_id: String) -> String:
	var cands: Array = []
	for wid in G.weapons:
		if wid != exclude_id and int(G.weapons[wid]) < DB.WEAPON_MAX:
			cands.append(wid)
	if cands.is_empty() or (G.weapons.size() < DB.MAX_WEAPONS and randf() < 0.45):
		for wid in DB.WEAPONS:
			if wid != exclude_id and not G.weapons.has(wid):
				cands.append(wid)
	if cands.is_empty():
		for wid in DB.WEAPONS:
			if wid != exclude_id:
				cands.append(wid)
	return str(cands[randi() % cands.size()])


func _pick_other_passive(exclude_id: String) -> String:
	var cands: Array = []
	for pid in G.passives:
		if pid != exclude_id and int(G.passives[pid]) < DB.PASSIVE_MAX:
			cands.append(pid)
	if cands.is_empty() or (G.passives.size() < DB.MAX_PASSIVES and randf() < 0.45):
		for pid in DB.PASSIVES:
			if pid != exclude_id and not G.passives.has(pid):
				cands.append(pid)
	if cands.is_empty():
		for pid in DB.PASSIVES:
			if pid != exclude_id:
				cands.append(pid)
	return str(cands[randi() % cands.size()])


# ---------------------------------------------------------------------------
# Card Rendering
# ---------------------------------------------------------------------------
func _make_card(c: Dictionary, index: int) -> PanelContainer:
	var is_blood := str(c.get("mode", "")) == "blood"
	# pad=2 on ornament_frame_dark matches frame_large's 32px content margin (15*2+2 == 12*2+8)
	var panel := UiKit.panel("ornament_frame_dark" if is_blood else "frame_large", 2.0, 2 if is_blood else 8)
	panel.custom_minimum_size = CARD_SIZE
	var base_tint := Color(1.12, 0.82, 0.84) if is_blood else Color(1.14, 1.05, 0.80)
	var hot_tint := Color(1.34, 0.98, 0.98) if is_blood else Color(1.34, 1.24, 0.94)
	panel.tint = base_tint
	if is_blood:
		panel.accent_color = Color(0.92, 0.16, 0.22, 0.92)
		panel.ornament_tint = Color(0.88, 0.16, 0.22, 0.72)
	else:
		panel.accent_color = Color(1.0, 0.82, 0.30, 0.90)
		panel.ornament_tint = Color(1.0, 0.84, 0.34, 0.78)
	panel.set_meta("base_tint", base_tint)
	panel.set_meta("hot_tint", hot_tint)

	var btn := UiKit.overlay_button()
	btn.pressed.connect(_on_pick.bind(index))
	UiKit.bind_card_hover(panel, btn)
	panel.add_child(btn)
	panel.set_meta("btn", btn)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 7)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)

	# Reward Icon
	var icon_wrap := CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon_wrap)
	var icon := TextureRect.new()
	var rkind := str(c.get("reward_kind", ""))
	var rid := str(c.get("reward_id", ""))
	if rkind == "weapon":
		icon.texture = SpriteLib.weapon_icon(rid)
	elif rkind == "passive" or rkind == "might" or rkind == "might_crit":
		icon.texture = SpriteLib.passive_icon(rid)
	else:
		icon.texture = SpriteLib.shrine_texture("greed_obelisk")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(56, 56)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_wrap.add_child(icon)

	v.add_child(UiText.label(str(c.get("gain_tag", "")), 14, UiText.COL_GOLD if not is_blood else Color(0.55, 1.0, 0.65), 2))
	v.add_child(UiText.label(str(c.get("title", "")), 21, Color(1, 1, 1), 3))

	var gdesc := UiText.label(str(c.get("gain_desc", "")), 17, UiText.COL_DIM, 0)
	gdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gdesc.custom_minimum_size = Vector2(CARD_SIZE.x - 72, 0)
	v.add_child(gdesc)

	v.add_child(UiKit.divider())

	# Negative / Price line
	var neg_text := ""
	var neg_col := Color(1.0, 0.42, 0.42)
	if is_blood:
		neg_text = str(c.get("cost_text", ""))
	else:
		var curse: Dictionary = c.get("curse", {})
		neg_text = "OMEN: " + str(curse.get("vague", "An unseen toll awaits..."))
		neg_col = Color(1.0, 0.60, 0.95)
	var nlbl := UiText.label(neg_text, 19, neg_col, 3)
	nlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nlbl.custom_minimum_size = Vector2(CARD_SIZE.x - 72, 0)
	v.add_child(nlbl)

	v.add_child(UiText.label("[%d]" % (index + 1), 13, UiText.COL_DIM, 2))
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_3:
			var idx := k - KEY_1
			if idx < _cards.size():
				_on_pick(idx)
			get_viewport().set_input_as_handled()


func _on_pick(index: int) -> void:
	if _picking or index < 0 or index >= _cards.size():
		return
	_picking = true
	UiKit.animate_card_pick(self, _card_panels, index, _commit_pick.bind(index))


func _commit_pick(index: int) -> void:
	if index < 0 or index >= _cards.size():
		return
	var c: Dictionary = _cards[index]
	if main != null and main.has_method("apply_shrine_card"):
		main.apply_shrine_card(c)
	Sfx.play("levelup", -4.0)
	if main != null:
		main._on_shrine_menu_closed(_mode)


func _on_skip() -> void:
	if _picking:
		return
	Sfx.play("click", -6.0)
	if main != null:
		main._on_shrine_menu_closed("")


func close() -> void:
	UiKit.kill_card_tweens(_card_panels)
	_picking = false
	visible = false


func card_count() -> int:
	return _cards.size()


func card_data(index: int) -> Dictionary:
	if index < 0 or index >= _cards.size():
		return {}
	return _cards[index]


func debug_pick(index: int) -> void:
	if visible:
		_commit_pick(index)
