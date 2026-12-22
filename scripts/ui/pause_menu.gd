class_name PauseMenu
extends Control
## Pause overlay: resume, settings, restart, and quit.
## Panel and buttons are skinned with the fantasy UI kit.

const SettingsScreenScript = preload("res://scripts/ui/settings_menu.gd")

var main: Node = null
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
	_settings = SettingsScreenScript.new()
	add_child(_settings)


func open_menu() -> void:
	_settings.visible = false
	visible = true
	get_tree().paused = true
	Sfx.play("click", -6.0)


func close_menu() -> void:
	visible = false
	if not main.levelup_menu.visible and (main.forge_menu == null or not main.forge_menu.visible) and (main.shrine_menu == null or not main.shrine_menu.visible) and (main.cheat_menu == null or not main.cheat_menu.visible):
		get_tree().paused = false
	Sfx.play("click", -6.0)
