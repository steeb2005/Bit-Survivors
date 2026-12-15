class_name PauseMenu
extends Control
## Pause overlay: run stats, loadout summary, audio toggles, restart/quit.
## Panel, toggles and buttons are skinned with the fantasy UI kit.

const SettingsScreenScript = preload("res://scripts/ui/settings_menu.gd")

var main: Node = null
var _loadout_label: Label
var _settings: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.65))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label(L.t("pause.title"), 38, UiText.COL_TEXT, 5))
	_loadout_label = UiText.label("", 18, UiText.COL_DIM, 0)
	_loadout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loadout_label.custom_minimum_size = Vector2(440, 0)
	v.add_child(_loadout_label)
	v.add_child(UiKit.divider())
	var resume := UiKit.button(L.t("pause.resume"), 22, "blue")
	resume.pressed.connect(close_menu)
	v.add_child(resume)
	var settings_btn := UiKit.button(L.t("settings.button"), 21, "dark")
	settings_btn.pressed.connect(func() -> void: _settings.open())
	v.add_child(settings_btn)
	var restart := UiKit.button(L.t("pause.restart"), 21, "dark")
	restart.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.restart_run()
	)
	v.add_child(restart)
	var quit := UiKit.button(L.t("pause.quit"), 21, "dark")
	quit.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.quit_to_title()
	)
	v.add_child(quit)
	var hint := UiText.label(L.t("pause.hint"), 16, UiText.COL_DIM, 2)
	v.add_child(hint)
	_settings = SettingsScreenScript.new()
	add_child(_settings)


func open_menu() -> void:
	_loadout_label.text = _loadout_text()
	_settings.visible = false
	visible = true
	get_tree().paused = true
	Sfx.play("click", -6.0)


func close_menu() -> void:
	visible = false
	if not main.levelup_menu.visible and (main.forge_menu == null or not main.forge_menu.visible) and (main.shrine_menu == null or not main.shrine_menu.visible) and (main.cheat_menu == null or not main.cheat_menu.visible):
		get_tree().paused = false
	Sfx.play("click", -6.0)


func _loadout_text() -> String:
	var parts: Array = []
	var w_names: Array = []
	for id in G.weapons:
		var nm: String = DB.WEAPONS[id]["name"]
		if G.evolved.has(id):
			w_names.append(nm + " ★" + str(DB.WEAPONS[id]["evo"]["name"]))
		else:
			w_names.append(nm + " " + str(G.weapons[id]))
	if not w_names.is_empty():
		parts.append(L.f("pause.weapons_fmt", [", ".join(w_names)]))
	var p_names: Array = []
	for id in G.passives:
		p_names.append(DB.PASSIVES[id]["name"] + " " + str(G.passives[id]))
	if not p_names.is_empty():
		parts.append(L.f("pause.passives_fmt", [", ".join(p_names)]))
	if parts.is_empty():
		return L.t("pause.no_upgrades")
	return "\n".join(parts)
