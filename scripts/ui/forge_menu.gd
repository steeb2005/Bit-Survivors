class_name ForgeMenu
extends Control
## Forge Anvil overlay: 3-card Elemental Core picker reusing LevelUpMenu style.
## Pauses the tree while open; lets the player pick/equip a Global Elemental
## Core from DB.ELEMENTS (max 2 slots; replaces oldest when full).

const CARD_SIZE := Vector2(252, 300)

var main: Node = null
var _choices: Array[String] = []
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
	var title := UiText.label(L.t("forge.title"), 38, UiText.COL_GOLD, 6)
	var sub := UiText.label(L.t("forge.subtitle"), 16, UiText.COL_DIM, 2)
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
	_choices = _build_element_choices()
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


func _build_element_choices() -> Array[String]:
	var pool: Array[String] = []
	for eid in DB.ELEMENT_ORDER:
		if not G.has_element(eid):
			pool.append(eid)
	# Fallback in case DB.ELEMENT_ORDER ever has fewer than 3 unequipped entries.
	if pool.size() < 3:
		for eid in DB.ELEMENT_ORDER:
			if not pool.has(eid):
				pool.append(eid)
	pool.shuffle()
	var out: Array[String] = []
	for i in mini(3, pool.size()):
		out.append(pool[i])
	return out


func _make_card(elem_id: String, index: int) -> PanelContainer:
	var edata: Dictionary = DB.ELEMENTS[elem_id]
	var ecol: Color = edata.get("color", UiText.COL_GOLD)

	# Check if equipping this core creates a reaction with a retained core.
	var syn_name := ""
	var cur := G.get_elements()
	if cur.size() == 1:
		var r := DB.reaction_for(cur[0], elem_id)
		if not r.is_empty():
			syn_name = str(r.get("name", ""))
	elif cur.size() >= DB.ELEMENT_CORE_MAX:
		# Oldest slot (cur[0]) would be replaced; cur[1] stays.
		var r := DB.reaction_for(cur[1], elem_id)
		if not r.is_empty():
			syn_name = str(r.get("name", ""))

	# pad=2 keeps content margin identical (32px) across all Forge cards
	var panel := UiKit.panel("ornament_frame_dark", 2.0, 2)
	panel.custom_minimum_size = CARD_SIZE
	var has_syn := not syn_name.is_empty()
	var base_tint := Color(1.15, 1.05, 0.72) if has_syn else Color(0.92 + ecol.r * 0.16, 0.92 + ecol.g * 0.16, 0.92 + ecol.b * 0.16)
	var hot_tint := Color(1.35, 1.24, 0.85) if has_syn else Color(1.08 + ecol.r * 0.22, 1.08 + ecol.g * 0.22, 1.08 + ecol.b * 0.22)
	panel.tint = base_tint
	panel.accent_color = Color(ecol.r, ecol.g, ecol.b, 0.92)
	if has_syn:
		panel.ornament_tint = Color(1.0, 0.86, 0.36, 0.82)
	panel.set_meta("base_tint", base_tint)
	panel.set_meta("hot_tint", hot_tint)
	panel.set_meta("is_special", has_syn)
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

	# Elemental core icon (matches LevelUpMenu card icon sizing)
	var badge_wrap := CenterContainer.new()
	badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(badge_wrap)
	var icon := TextureRect.new()
	icon.texture = SpriteLib.element_icon(elem_id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.custom_minimum_size = Vector2(68, 68)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_wrap.add_child(icon)

	# Equip vs Replace status
	var status_txt := L.t("forge.equip")
	if cur.size() >= DB.ELEMENT_CORE_MAX:
		var old_name := str(DB.ELEMENTS.get(cur[0], {}).get("short", cur[0].to_upper()))
		status_txt = L.f("forge.replace_fmt", [old_name])
	v.add_child(UiText.label(status_txt, 15, UiText.COL_XP, 2))

	# Element name
	v.add_child(UiText.label(str(edata.get("name", elem_id)), 22, ecol, 4))

	# Synergy preview if applicable
	if has_syn:
		v.add_child(UiText.label(L.f("forge.synergy_fmt", [syn_name]), 14, UiText.COL_GOLD, 2))

	# Description
	var desc := UiText.label(str(edata.get("desc", "")), 16, UiText.COL_DIM, 0)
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
	var elem_id := _choices[index]
	G.equip_element_core(elem_id)
	Sfx.play("levelup", -4.0)
	if main != null:
		if main.hud != null:
			main.hud.refresh_loadout()
			main.hud.toast(L.f("forge.equipped_fmt", [str(DB.ELEMENTS[elem_id]["name"])]))
		main._on_forge_closed(elem_id)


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
