class_name Hud
extends CanvasLayer
## In-run HUD: XP bar, level, timer, kills, gold, weapon/passive loadout,
## boss bar, center banners and bottom toasts. Skinned with the fantasy UI kit
## (nine-patch frames + fill strips drawn in code).

## Explicit preload instead of a global class_name: the tooltip has to work on
## a fresh checkout, where Godot's global class cache has not been rebuilt yet.
const UiTooltipScript = preload("res://scripts/ui/ui_tooltip.gd")
const TouchJoystickScript = preload("res://scripts/ui/touch_joystick.gd")

var main: Node = null
var _xp_bar: UiKit.FillBar
var _xp_label: Label
var _timer_label: Label
var _endless_chip: Control
var _endless_label: Label
var _gauntlet_chip: Control
var _gauntlet_label: Label
var _gold_label: Label
var _kills_label: Label
var _weapons_box: HBoxContainer
var _passives_box: HBoxContainer
var _elements_box: HBoxContainer
var _slot_frame_base: Texture2D
var _slot_frame_evo: Texture2D
var _boss_panel: VBoxContainer
var _boss_name: Label
var _boss_bar: UiKit.FillBar
var _boss_hp_label: Label
var _banner_root: Control
var _banner_label: Label
var _banner_tween: Tween
var _toast_root: Control
var _toast_label: Label
var _toast_t := 0.0
var _chest_root: Control
var _chest_icon: TextureRect
var _chest_label: Label
var _chest_t := 0.0
var _tooltip: Control
var _tapped_tip_key := ""
var _indicators: IndicatorOverlay
var _touch_joystick: Control


class IndicatorOverlay extends Control:
	var targets: Array = []

	func _draw() -> void:
		if targets.is_empty():
			return
		var center := size * 0.5
		var font := get_theme_default_font()
		for item in targets:
			var sp: Vector2 = item["pos"]
			var dir := (sp - center)
			if dir.length_squared() < 1.0:
				continue
			dir = dir.normalized()
			# Intersect ray from center with inset viewport bounds.
			var tx := ((size.x - 28.0) - center.x) / dir.x if dir.x > 0.001 else ((28.0 - center.x) / dir.x if dir.x < -0.001 else 1e9)
			var ty := ((size.y - 28.0) - center.y) / dir.y if dir.y > 0.001 else ((42.0 - center.y) / dir.y if dir.y < -0.001 else 1e9)
			var edge := center + dir * minf(tx, ty)
			var sc := float(item.get("scale", 1.0))
			var col: Color = item["color"]
			var perp := Vector2(-dir.y, dir.x)
			var tip := edge + dir * (8.0 * sc)
			var b1 := edge - dir * (6.0 * sc) + perp * (7.0 * sc)
			var b2 := edge - dir * (6.0 * sc) - perp * (7.0 * sc)
			draw_colored_polygon(PackedVector2Array([tip, b1, b2]), Color(0.06, 0.05, 0.09, 0.92))
			draw_colored_polygon(PackedVector2Array([edge + dir * (6.0 * sc), edge - dir * (5.0 * sc) + perp * (5.0 * sc), edge - dir * (5.0 * sc) - perp * (5.0 * sc)]), col)
			if font != null:
				var lbl: String = item["label"]
				var fsize := int(roundf(11.0 * clampf(sc, 1.0, 1.45)))
				var lw := 72.0 if sc > 1.2 else 48.0
				var lpos := edge - dir * (18.0 * sc) - Vector2(lw * 0.5, -4.0)
				draw_string_outline(font, lpos, lbl, HORIZONTAL_ALIGNMENT_CENTER, lw, fsize, 3, Color(0.06, 0.05, 0.09, 0.95))
				draw_string(font, lpos, lbl, HORIZONTAL_ALIGNMENT_CENTER, lw, fsize, col)


func _ready() -> void:
	layer = 1
	# --- XP bar (full width, top): navy gold frame + blue fill strip ---
	_xp_bar = UiKit.bar(0.0, 14.0, "ui_011", "ui_007")
	_xp_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_bar.offset_left = 0
	_xp_bar.offset_right = 0
	_xp_bar.offset_top = 0
	_xp_bar.offset_bottom = 14
	add_child(_xp_bar)
	_xp_label = UiText.label(L.t("hud.lv_fmt") % 1, 12, Color(1, 1, 1), 3)
	_xp_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_label.offset_top = 0
	_xp_label.offset_bottom = 14
	add_child(_xp_label)

	# --- Timer (top center) ---
	_timer_label = UiText.label("0:00", 28, Color(1, 1, 1), 4)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_top = 22
	_timer_label.offset_left = -60
	_timer_label.offset_right = 60
	add_child(_timer_label)

	_endless_chip = UiKit.chip("", 13, UiText.COL_GOLD)
	_endless_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_endless_chip.offset_top = 56
	_endless_chip.offset_left = -85
	_endless_chip.offset_right = 85
	_endless_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_endless_chip.visible = false
	add_child(_endless_chip)
	_endless_label = _endless_chip.get_node("Text") as Label

	_gauntlet_chip = UiKit.chip("", 13, Color(0.96, 0.55, 0.72))
	_gauntlet_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_gauntlet_chip.offset_top = 56
	_gauntlet_chip.offset_left = -180
	_gauntlet_chip.offset_right = 180
	_gauntlet_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauntlet_chip.visible = false
	add_child(_gauntlet_chip)
	_gauntlet_label = _gauntlet_chip.get_node("Text") as Label

	# --- Top-right stat chips (dark pill panels) ---
	var stats_box := VBoxContainer.new()
	stats_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stats_box.offset_left = -190
	stats_box.offset_top = 20
	stats_box.offset_right = -10
	stats_box.add_theme_constant_override("separation", 6)
	add_child(stats_box)
	var gold_chip := UiKit.chip("", 16, UiText.COL_GOLD)
	gold_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	gold_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(gold_chip)
	_gold_label = gold_chip.get_node("Text") as Label
	var kills_chip := UiKit.chip("", 16, UiText.COL_TEXT)
	kills_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	kills_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(kills_chip)
	_kills_label = kills_chip.get_node("Text") as Label
	var pause_btn := UiKit.button("||", 15, "dark")
	pause_btn.custom_minimum_size = Vector2(42, 32)
	pause_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	pause_btn.tooltip_text = "Pause"
	pause_btn.pressed.connect(func() -> void:
		if main == null or main.game_over or main.won or main.levelup_menu.visible:
			return
		if main.cheat_menu != null and main.cheat_menu.visible:
			main.cheat_menu.close_menu()
		elif main.pause_menu.visible:
			main.pause_menu.close_menu()
		else:
			main.pause_menu.open_menu()
	)
	stats_box.add_child(pause_btn)

	var cheat_btn := UiKit.button("CHEAT", 13, "dark")
	cheat_btn.custom_minimum_size = Vector2(68, 32)
	cheat_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	cheat_btn.tooltip_text = "Cheat Menu (F4)"
	cheat_btn.pressed.connect(func() -> void:
		if main == null or main.game_over or main.won or main.levelup_menu.visible or main.cheat_menu == null:
			return
		if main.cheat_menu.visible:
			main.cheat_menu.close_menu()
		else:
			if main.pause_menu != null and main.pause_menu.visible:
				main.pause_menu.close_menu()
			main.cheat_menu.open_menu()
	)
	cheat_btn.visible = G.allow_cheats
	stats_box.add_child(cheat_btn)
	G.cheats_changed.connect(func(enabled: bool) -> void:
		cheat_btn.visible = enabled
		if not enabled and main != null and main.cheat_menu != null and main.cheat_menu.visible:
			main.cheat_menu.close_menu()
	)

	# --- Loadout icons (top-left, under XP bar) ---
	var loadout := VBoxContainer.new()
	loadout.set_anchors_preset(Control.PRESET_TOP_LEFT)
	loadout.offset_left = 8
	loadout.offset_top = 22
	loadout.add_theme_constant_override("separation", 2)
	add_child(loadout)
	_weapons_box = HBoxContainer.new()
	_weapons_box.add_theme_constant_override("separation", 4)
	loadout.add_child(_weapons_box)
	_passives_box = HBoxContainer.new()
	_passives_box.add_theme_constant_override("separation", 4)
	_passives_box.modulate = Color(1, 1, 1, 0.92)
	loadout.add_child(_passives_box)
	_elements_box = HBoxContainer.new()
	_elements_box.add_theme_constant_override("separation", 5)
	loadout.add_child(_elements_box)

	# --- Hover tooltip: name, current level, description and live stats ---
	_tooltip = UiTooltipScript.new()
	add_child(_tooltip)

	# --- Boss bar (bottom center): dark gold frame + red fill strip ---
	_boss_panel = VBoxContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_panel.offset_left = -220
	_boss_panel.offset_right = 220
	_boss_panel.offset_top = -88
	_boss_panel.offset_bottom = -40
	_boss_panel.visible = false
	_boss_panel.add_theme_constant_override("separation", 5)
	add_child(_boss_panel)
	_boss_name = UiText.label(L.t("hud.boss"), 16, UiText.COL_RED, 3)
	_boss_panel.add_child(_boss_name)
	_boss_bar = UiKit.bar(0.0, 24.0, "ui_005", "ui_009")
	_boss_panel.add_child(_boss_bar)
	_boss_hp_label = UiText.label("", 14, Color.WHITE, 3)
	_boss_hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(_boss_hp_label)

	# --- Banner (center): dark ornament panel + big label ---
	_banner_root = _make_note(32)
	_banner_root.set_anchors_preset(Control.PRESET_CENTER)
	_banner_root.offset_left = -400
	_banner_root.offset_right = 400
	_banner_root.offset_top = -170
	_banner_root.offset_bottom = -90
	_banner_root.modulate.a = 0.0
	add_child(_banner_root)
	_banner_label = _banner_root.get_meta("label")

	# --- Toast (bottom center) ---
	_toast_root = _make_note(17)
	_toast_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_root.offset_left = -400
	_toast_root.offset_right = 400
	_toast_root.offset_top = -122
	_toast_root.offset_bottom = -60
	_toast_root.modulate.a = 0.0
	add_child(_toast_root)
	_toast_label = _toast_root.get_meta("label")

	# --- Chest reward banner (top center, with item/weapon icon) ---
	_chest_root = _make_chest_note()
	_chest_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_chest_root.offset_left = -360
	_chest_root.offset_right = 360
	_chest_root.offset_top = 86
	_chest_root.offset_bottom = 148
	_chest_root.modulate.a = 0.0
	add_child(_chest_root)
	_chest_icon = _chest_root.get_meta("icon")
	_chest_label = _chest_root.get_meta("label")

	_indicators = IndicatorOverlay.new()
	_indicators.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_indicators.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_indicators)

	_touch_joystick = TouchJoystickScript.new()
	_touch_joystick.main = main
	_touch_joystick.blocked_controls = [pause_btn, cheat_btn, loadout]
	add_child(_touch_joystick)

	G.xp_changed.connect(_on_xp_changed)
	G.gold_changed.connect(_on_gold_changed)
	G.kills_changed.connect(_on_kills_changed)
	G.elements_changed.connect(refresh_loadout)
	# Seed labels from current state — signals only fire on change, so chips
	# would render empty until the first gold pickup / kill otherwise.
	_on_xp_changed(G.xp, G.xp_needed)
	_on_gold_changed()
	_on_kills_changed()
	update_gauntlet_status()


## Centered announcement: dark ornament panel that hugs the label's size.
func _make_note(font_size: int) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := UiKit.panel("ui_000", 1.0, 10)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var label := UiText.label("", font_size, Color(1, 1, 1), 0)
	panel.add_child(label)
	root.set_meta("label", label)
	return root


func _make_chest_note() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := UiKit.panel("ui_000", 1.0, 10)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(30, 30)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := UiText.label("", 20, UiText.COL_GOLD, 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(label)
	root.set_meta("icon", icon)
	root.set_meta("label", label)
	return root


func show_chest_reward(text: String, icon_path := "", is_evo := false) -> void:
	_chest_label.text = text
	_chest_label.label_settings.font_color = UiText.COL_GOLD if is_evo else Color(1.0, 0.94, 0.72)
	if not icon_path.is_empty():
		_chest_icon.texture = load(icon_path)
		_chest_icon.visible = true
	else:
		_chest_icon.texture = null
		_chest_icon.visible = false
	_chest_t = 3.2
	_chest_root.modulate.a = 1.0


func _process(delta: float) -> void:
	_timer_label.text = DB.format_time(G.run_time)
	_update_indicators()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.35:
			_toast_root.modulate.a = maxf(0.0, _toast_t / 0.35)
		elif _toast_root.modulate.a < 1.0:
			_toast_root.modulate.a = minf(1.0, _toast_root.modulate.a + delta * 6.0)
	if _chest_t > 0.0:
		_chest_t -= delta
		if _chest_t <= 0.40:
			_chest_root.modulate.a = maxf(0.0, _chest_t / 0.40)
		elif _chest_root.modulate.a < 1.0:
			_chest_root.modulate.a = minf(1.0, _chest_root.modulate.a + delta * 6.0)


func _update_indicators() -> void:
	if _indicators == null:
		return
	var had := not _indicators.targets.is_empty()
	_indicators.targets.clear()
	if main != null and main.camera != null and is_instance_valid(main.camera):
		var cam_pos: Vector2 = main.camera.get_screen_center_position()
		var cam_zoom: Vector2 = main.camera.zoom
		var vp_size := get_viewport().get_visible_rect().size
		var half := vp_size * 0.5
		var bounds := Rect2(Vector2.ZERO, vp_size)
		if main.active_boss != null and is_instance_valid(main.active_boss) and main.active_boss.alive:
			var bsp: Vector2 = (main.active_boss.global_position - cam_pos) * cam_zoom + half
			if not bounds.has_point(bsp):
				_indicators.targets.append({"pos": bsp, "color": UiText.COL_RED, "label": L.t("hud.boss"), "scale": 1.85})
		if main.active_portal != null and is_instance_valid(main.active_portal) and main.active_portal.active:
			var rps: Vector2 = (main.active_portal.global_position - cam_pos) * cam_zoom + half
			if not bounds.has_point(rps):
				_indicators.targets.append({"pos": rps, "color": main.active_portal.indicator_color(), "label": main.active_portal.indicator_label(), "scale": 1.85})
		elif main.active_boss == null:
			for m in main.active_monoliths:
				if m != null and is_instance_valid(m) and m.active:
					var msp: Vector2 = (m.global_position - cam_pos) * cam_zoom + half
					if not bounds.has_point(msp):
						_indicators.targets.append({"pos": msp, "color": m.indicator_color(), "label": m.indicator_label(), "scale": 1.50})
		if main.active_shrine != null and is_instance_valid(main.active_shrine) and main.active_shrine.active:
			var ssp: Vector2 = (main.active_shrine.global_position - cam_pos) * cam_zoom + half
			if not bounds.has_point(ssp):
				_indicators.targets.append({"pos": ssp, "color": UiText.COL_GOLD, "label": main.active_shrine.indicator_label(), "scale": 1.55})
		for p in main.gems:
			if p != null and is_instance_valid(p) and p is PickupEnt and p.visible and p.type == "chest":
				var psp: Vector2 = (p.global_position - cam_pos) * cam_zoom + half
				if not bounds.has_point(psp):
					_indicators.targets.append({"pos": psp, "color": UiText.COL_GOLD, "label": L.t("hud.chest")})
	if had or not _indicators.targets.is_empty():
		_indicators.queue_redraw()


func _on_xp_changed(xp: int, needed: int) -> void:
	_xp_bar.ratio = clampf(float(xp) / float(maxi(needed, 1)), 0.0, 1.0)
	_xp_label.text = L.f("hud.lv_fmt", [G.level])


func _on_gold_changed() -> void:
	_gold_label.text = L.f("hud.gold_fmt", [G.gold])


func _on_kills_changed() -> void:
	_kills_label.text = L.f("hud.kills_fmt", [G.kills])


func update_gauntlet_status() -> void:
	if _gauntlet_chip != null:
		_gauntlet_chip.visible = false


func pulse_loadout_slot(kind: String, item_id: String, duration := 1.2) -> void:
	if item_id.is_empty():
		return
	var box: HBoxContainer = null
	var target_key := ""
	if kind == "weapon" or kind == "new_weapon" or kind == "evo":
		box = _weapons_box
		target_key = "w:" + item_id
	elif kind == "passive" or kind == "new_passive":
		box = _passives_box
		target_key = "p:" + item_id
	else:
		return
	if box == null:
		return
	for slot in box.get_children():
		if str(slot.get_meta("loadout_key", "")) == target_key:
			var target: Control = slot.get_meta("pulse_target", slot.get_meta("icon", null))
			if target == null or not is_instance_valid(target):
				return
			target.pivot_offset = target.custom_minimum_size * 0.5
			var base_mod: Color = target.get_meta("base_modulate", target.modulate)
			target.set_meta("base_modulate", base_mod)
			var flash_col := Color(1.9, 1.65, 0.85, 1.0) if kind == "evo" else Color(1.65, 1.55, 1.15, 1.0)
			var beats := 3
			var half_beat := duration / float(beats * 2)
			var tw := target.create_tween()
			for _i in beats:
				tw.tween_property(target, "scale", Vector2(1.24, 1.24), half_beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(target, "modulate", flash_col, half_beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(target, "scale", Vector2.ONE, half_beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(target, "modulate", base_mod, half_beat).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			return


const SLOT_BOX_SIZE := Vector2(32, 32)
const SLOT_ICON_PAD := 4


func _make_loadout_box(is_evo: bool, icon: TextureRect) -> Control:
	if _slot_frame_base == null:
		_slot_frame_base = load("res://assets/sprites/UI/slot_frame_base.png")
	if _slot_frame_evo == null:
		_slot_frame_evo = load("res://assets/sprites/UI/slot_frame_evo.png")
	var frame := Control.new()
	frame.custom_minimum_size = SLOT_BOX_SIZE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = SLOT_ICON_PAD
	icon.offset_top = SLOT_ICON_PAD
	icon.offset_right = -SLOT_ICON_PAD
	icon.offset_bottom = -SLOT_ICON_PAD
	icon.custom_minimum_size = Vector2.ZERO
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	var bg := TextureRect.new()
	bg.texture = _slot_frame_evo if is_evo else _slot_frame_base
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.modulate = Color(1.0, 1.0, 1.0, 0.94 if is_evo else 0.78)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(bg)
	return frame


func refresh_loadout() -> void:
	# The icons are rebuilt from scratch, so the pointer may be over a slot
	# that no longer exists -- drop the tooltip instead of leaving it stuck.
	if _tooltip != null:
		_tooltip.hide_tip()
	for c in _weapons_box.get_children():
		c.queue_free()
	for c in _passives_box.get_children():
		c.queue_free()
	if _elements_box != null:
		for c in _elements_box.get_children():
			c.queue_free()
	for id in G.weapons:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 1)
		var icon := TextureRect.new()
		var is_evo_w: bool = G.evolved.has(id)
		icon.texture = SpriteLib.weapon_icon(id, is_evo_w)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if is_evo_w and not DB.WEAPON_EVO_ICON_FILES.has(id):
			icon.modulate = Color(1.3, 1.15, 0.6)
		# Hover (desktop) or tap (mobile/touch) -> tooltip with current stats.
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.mouse_entered.connect(func() -> void:
			_tapped_tip_key = ""
			_tooltip.show_weapon(id, int(G.weapons.get(id, 1)), G.evolved.has(id)))
		icon.mouse_exited.connect(func() -> void:
			if _tapped_tip_key.is_empty():
				_tooltip.hide_tip())
		icon.gui_input.connect(func(ev: InputEvent) -> void:
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
				var k := "w:" + str(id)
				if _tapped_tip_key == k and _tooltip.visible:
					_tapped_tip_key = ""
					_tooltip.hide_tip()
				else:
					_tapped_tip_key = k
					_tooltip.show_weapon(id, int(G.weapons.get(id, 1)), G.evolved.has(id)))
		var frame := _make_loadout_box(is_evo_w, icon)
		slot.set_meta("loadout_key", "w:" + str(id))
		slot.set_meta("icon", icon)
		slot.set_meta("pulse_target", frame)
		slot.add_child(frame)
		var lvl_text := str(G.weapons[id])
		var l := UiText.label(lvl_text, 14, UiText.COL_GOLD if G.evolved.has(id) else UiText.COL_DIM, 2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(l)
		_weapons_box.add_child(slot)
	for id in G.passives:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 1)
		var icon := TextureRect.new()
		icon.texture = SpriteLib.passive_icon(id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# Hover (desktop) or tap (mobile/touch) -> tooltip with passive rank & effect.
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.mouse_entered.connect(func() -> void:
			_tapped_tip_key = ""
			_tooltip.show_passive(id, int(G.passives.get(id, 0))))
		icon.mouse_exited.connect(func() -> void:
			if _tapped_tip_key.is_empty():
				_tooltip.hide_tip())
		icon.gui_input.connect(func(ev: InputEvent) -> void:
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
				var k := "p:" + str(id)
				if _tapped_tip_key == k and _tooltip.visible:
					_tapped_tip_key = ""
					_tooltip.hide_tip()
				else:
					_tapped_tip_key = k
					_tooltip.show_passive(id, int(G.passives.get(id, 0))))
		var frame := _make_loadout_box(false, icon)
		slot.set_meta("loadout_key", "p:" + str(id))
		slot.set_meta("icon", icon)
		slot.set_meta("pulse_target", frame)
		slot.add_child(frame)
		var pl := UiText.label(str(G.passives[id]), 13, UiText.COL_DIM, 2)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(pl)
		_passives_box.add_child(slot)
	# Global Elemental Core slots (up to 2) + active Synergy pill.
	if _elements_box != null:
		for eid in G.get_elements():
			var edata: Dictionary = DB.ELEMENTS.get(eid, {})
			var ecol: Color = edata.get("color", Color.WHITE)
			var badge := PanelContainer.new()
			badge.custom_minimum_size = Vector2(30, 30)
			badge.mouse_filter = Control.MOUSE_FILTER_STOP
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.06, 0.05, 0.10, 0.92)
			sb.border_color = ecol
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(4)
			sb.set_content_margin_all(2)
			badge.add_theme_stylebox_override("panel", sb)
			var icon := TextureRect.new()
			icon.texture = SpriteLib.element_icon(eid)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			icon.custom_minimum_size = Vector2(24, 24)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(icon)
			var cap_id: String = eid
			badge.mouse_entered.connect(func() -> void:
				_tapped_tip_key = ""
				_tooltip.show_element(cap_id))
			badge.mouse_exited.connect(func() -> void:
				if _tapped_tip_key.is_empty():
					_tooltip.hide_tip())
			badge.gui_input.connect(func(ev: InputEvent) -> void:
				if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
					var k := "e:" + cap_id
					if _tapped_tip_key == k and _tooltip.visible:
						_tapped_tip_key = ""
						_tooltip.hide_tip()
					else:
						_tapped_tip_key = k
						_tooltip.show_element(cap_id))
			_elements_box.add_child(badge)
		var rx := G.active_reaction()
		if not rx.is_empty():
			var rx_col: Color = rx.get("color", UiText.COL_GOLD)
			var syn := UiText.label("* " + str(rx.get("name", "")), 12, rx_col, 2)
			syn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_elements_box.add_child(syn)


func show_boss(boss_title: String, hp: float, max_hp: float) -> void:
	_boss_panel.visible = true
	_boss_name.text = boss_title
	update_boss(hp, max_hp)


func update_boss(hp: float, max_hp: float) -> void:
	_boss_bar.ratio = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	if _boss_hp_label != null:
		_boss_hp_label.text = "%d/%d" % [maxi(0, int(ceil(hp))), int(round(maxf(max_hp, 1.0)))]


## Current boss bar fill (0 = empty, 1 = full). Exposed for smoke tests.
func boss_ratio() -> float:
	return _boss_bar.ratio


func hide_boss() -> void:
	_boss_panel.visible = false


func banner(text: String, col := Color(1, 1, 1)) -> void:
	_banner_label.text = text
	_banner_label.label_settings.font_color = col
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_root.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_root, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(_banner_root, "modulate:a", 0.0, 0.5)


func toast(text: String) -> void:
	_toast_label.text = text
	_toast_t = 2.6
	_toast_root.modulate.a = 1.0


func set_endless_loop(loop: int) -> void:
	if _endless_chip == null:
		return
	_endless_chip.visible = loop > 0
	if loop > 0 and _gauntlet_chip != null:
		_gauntlet_chip.visible = false
	if loop > 0 and _endless_label != null:
		_endless_label.text = L.f("hud.endless_fmt", [loop])
