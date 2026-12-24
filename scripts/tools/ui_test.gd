class_name UiTest
extends RefCounted
## UI regression test:  godot --headless --path . -- --uitest
##
## Covers the menu flow and the hover tooltip:
##   - the map-select screen must survive a round trip to the title screen
##     (the ESC key used to crash: the scene change detached the screen
##     before `get_viewport().set_input_as_handled()` ran),
##   - every map card must keep the exact same size whatever its description
##     says (a wrapped label used to grow the frame when a map was clicked),
##   - the hover tooltip must show the current level, the description and the
##     live stats of a weapon / passive.
##
## The screens are driven through `call()` / `get()` on purpose: this file is
## preloaded by the G autoload, where the global class cache may not be built
## yet on a fresh checkout.

var _fails := 0
var _checks := 0


func _ok(cond: bool, msg: String) -> bool:
	_checks += 1
	if not cond:
		_fails += 1
		printerr("[uitest] FAIL: %s" % msg)
	return cond


func run(tree: SceneTree) -> bool:
	var title := tree.current_scene as Control
	if not _ok(title != null and title.has_method("start_run"), "title scene missing start_run"):
		return false

	# --- Title -> map select ---
	title.call("start_run", "Knight")
	var map_screen := await _await_scene(tree, "MapSelect")
	if not _ok(map_screen != null, "map select screen did not open"):
		return false
	await _wait(tree, 8)

	# --- Card geometry: identical, and stable across selections ---
	var base := _card_sizes(map_screen)
	_ok(base.size() == DB.MAP_ORDER.size(), "expected %d map cards, found %d" % [DB.MAP_ORDER.size(), base.size()])
	for id in base:
		_ok(base[id] == Vector2(238, 292), "card %s has size %s, expected (238, 292)" % [id, str(base[id])])
	for i in DB.MAP_ORDER.size():
		map_screen.call("_select", i)
		await _wait(tree, 4)
		var now := _card_sizes(map_screen)
		for id in base:
			_ok(now[id] == base[id], "card %s resized to %s after selecting a map" % [id, str(now[id])])

	# --- ESC back to the title (used to crash) ---
	_send_esc(tree)
	var back := await _await_scene(tree, "Title")
	if not _ok(back != null, "ESC did not return to the title screen"):
		return false
	await _wait(tree, 8)

	# --- Tooltip content ---
	var tooltip := back.get("_tooltip") as Control
	if not _ok(tooltip != null, "title screen has no tooltip"):
		return false
	tooltip.call("show_weapon", "knife", 5, false)
	_ok(_label_text(tooltip, "_title") == "Knife", "tooltip title is '%s'" % _label_text(tooltip, "_title"))
	_ok(_label_text(tooltip, "_level").contains("Lv 5"), "tooltip level is '%s'" % _label_text(tooltip, "_level"))
	_ok(_label_text(tooltip, "_desc") == str(DB.WEAPONS["knife"]["desc"]), "tooltip description wrong")
	var stats := _label_text(tooltip, "_stats")
	_ok(stats.contains("Damage:"), "tooltip has no damage stat")
	_ok(stats.contains("Cooldown:"), "tooltip has no cooldown stat")
	_ok(_label_text(tooltip, "_milestones").contains("Lv5"), "tooltip has no level-5 milestone")
	tooltip.call("show_weapon", "knife", 8, true)
	_ok(_label_text(tooltip, "_title") == str(DB.WEAPONS["knife"]["evo"]["name"]), "evolved tooltip title wrong")
	_ok(SpriteLib.weapon_icon("javelin") != null, "javelin icon texture missing")
	tooltip.call("show_weapon", "javelin", 6, false)
	_ok(_label_text(tooltip, "_title") == "Javelin", "javelin tooltip title wrong")
	_ok(_label_text(tooltip, "_stats").contains("Dashes:"), "javelin tooltip missing Dashes stat")
	_ok(_label_text(tooltip, "_milestones").contains("Lv6"), "javelin tooltip missing Lv6 milestone")
	tooltip.call("show_passive", "might", 3)
	_ok(_label_text(tooltip, "_title") == "Might", "passive tooltip title wrong")
	_ok(_label_text(tooltip, "_level").contains("Rank 3"), "passive tooltip rank wrong")
	_ok(_label_text(tooltip, "_stats") == DB.passive_value_text("might", 3), "passive tooltip value wrong")
	tooltip.call("hide_tip")
	_ok(not tooltip.visible, "tooltip did not hide")

	# --- Codex (Bestiary + Arsenal: Weapons / Items / Cores) ---
	var codex: Control = back.get("_bestiary")
	if _ok(codex != null, "title screen missing Codex overlay"):
		codex.call("open")
		await _wait(tree, 2)
		_ok(codex.visible, "codex did not open")
		codex.call("_set_section", "arsenal")
		await _wait(tree, 2)
		var lb: VBoxContainer = codex.get("_list_box")
		_ok(lb != null and lb.get_child_count() == DB.WEAPONS.size(), "codex weapons count mismatch")
		codex.call("_set_arsenal_tab", "items")
		await _wait(tree, 2)
		_ok(lb != null and lb.get_child_count() == DB.PASSIVES.size(), "codex items count mismatch")
		codex.call("_set_arsenal_tab", "cores")
		await _wait(tree, 2)
		_ok(lb != null and lb.get_child_count() > DB.ELEMENTS.size(), "codex cores + synergies missing")
		codex.call("close")
		await _wait(tree, 2)
		_ok(not codex.visible, "codex did not close")

	# --- In-run Shrine UI: off-screen gold pointer + 3-card Forge Overlay ---
	back.call("debug_start_run", "Knight")
	var main := await _await_main(tree)
	if _ok(main != null, "main scene did not open for shrine UI test"):
		await _wait(tree, 6)
		var far_pos: Vector2 = main.get("player").global_position + Vector2(900.0, 0.0)
		main.call("spawn_shrine", "forge_anvil", far_pos, true)
		await _wait(tree, 2)
		var hud: Node = main.get("hud")
		hud.call("_update_indicators")
		var ind = hud.get("_indicators")
		var found_ptr := false
		if ind != null:
			for t in ind.get("targets"):
				if str(t.get("label", "")) == L.t("hud.shrine_forge") and t.get("color", Color.BLACK) == UiText.COL_GOLD:
					found_ptr = true
		_ok(found_ptr, "off-screen gold shrine pointer missing in HUD")

		# Verify all 3 World Shrine sprites load cleanly.
		for sid in DB.SHRINE_ORDER:
			_ok(SpriteLib.shrine_texture(sid) != null, "missing shrine sprite texture for %s" % sid)

		# Open Weapon Upgrade Shrine overlay and verify 3 cards + pick closes cleanly.
		main.call("open_forge_menu")
		await _wait(tree, 2)
		var fmenu: Control = main.get("forge_menu")
		_ok(fmenu != null and fmenu.visible, "forge menu did not open")
		_ok(fmenu != null and int(fmenu.call("card_count")) == 3, "forge menu expected 3 cards")
		if fmenu != null and fmenu.visible:
			fmenu.call("debug_pick", 0)
		await _wait(tree, 2)
		_ok(fmenu != null and not fmenu.visible, "forge menu did not close after pick")

		# Open Greed Obelisk & Blood Altar 3-card ShrineMenu overlays.
		var smenu: Control = main.get("shrine_menu")
		main.call("open_shrine_menu", "greed_obelisk")
		await _wait(tree, 2)
		_ok(smenu != null and smenu.visible and int(smenu.call("card_count")) == 3, "greed shrine menu expected 3 cards")
		if smenu != null and smenu.visible:
			smenu.call("_on_skip")
		await _wait(tree, 2)
		_ok(smenu != null and not smenu.visible, "greed shrine menu did not close")

		# Verify Chest Reward Reveal Card opens, pauses, and closes cleanly.
		var cmenu: Control = main.get("chest_reward_menu")
		main.call("open_chest", Vector2.ZERO)
		await _wait(tree, 2)
		_ok(cmenu != null and cmenu.visible, "chest reward card did not open")
		_ok(tree.paused, "chest reward card did not pause tree")
		if cmenu != null and cmenu.visible:
			cmenu.call("debug_close")
		await _wait(tree, 2)
		_ok(cmenu != null and not cmenu.visible, "chest reward card did not close")
		_ok(not tree.paused, "tree stayed paused after chest reward closed")
		main.call("open_shrine_menu", "blood_altar")
		await _wait(tree, 2)
		_ok(smenu != null and smenu.visible and int(smenu.call("card_count")) == 3, "blood shrine menu expected 3 cards")
		if smenu != null and smenu.visible:
			smenu.call("_on_skip")
		await _wait(tree, 2)
		_ok(smenu != null and not smenu.visible, "blood shrine menu did not close")

	print("[uitest] %d checks, %d failures" % [_checks, _fails])
	return _fails == 0


func _await_main(tree: SceneTree) -> Node:
	for i in 120:
		await tree.process_frame
		var s := tree.current_scene
		if s != null and s.has_method("spawn_shrine"):
			return s
	return null


## Wait until the current scene has the given name (max ~2 s).
func _await_scene(tree: SceneTree, scene_name: String) -> Control:
	for i in 120:
		await tree.process_frame
		var s := tree.current_scene as Control
		if s != null and s.name == scene_name:
			return s
	return null


func _wait(tree: SceneTree, frames: int) -> void:
	for i in frames:
		await tree.process_frame


func _label_text(node: Object, prop: String) -> String:
	var l: Object = node.get(prop)
	if l == null:
		return ""
	return str((l as Label).text)


func _card_sizes(map_screen: Control) -> Dictionary:
	var out := {}
	var cards: Dictionary = map_screen.get("_cards")
	for id in cards:
		out[id] = (cards[id] as Control).size
	return out


func _send_esc(tree: SceneTree) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	tree.root.push_input(ev)
