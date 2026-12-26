class_name UiTooltip
extends Control
## Hover tooltip for weapons and passives.
##
## Shows the item name, its CURRENT level / rank, the flavour description and
## the live stat block, so hovering a loadout icon tells the player exactly
## what that upgrade is doing right now. The panel follows the mouse and is
## clamped so it never leaves the viewport.
##
## The tooltip is purely decorative: every part of it ignores mouse events so
## it can never swallow the click that was meant for the icon underneath.

const WIDTH := 300.0
const OFFSET := Vector2(20, 20)
const MARGIN := 6.0

var _panel: UiKit.PatchPanel
var _title: Label
var _level: Label
var _desc: Label
var _stats: Label
var _milestones: Label
var _shown := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel = UiKit.panel("ui_000", 1.0, 9)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	_panel.add_child(v)
	_title = _make_label(20, UiText.COL_GOLD, 2)
	v.add_child(_title)
	_level = _make_label(16, UiText.COL_XP, 2)
	v.add_child(_level)
	_desc = _make_label(16, UiText.COL_DIM, 2)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(WIDTH, 0)
	v.add_child(_desc)
	_stats = _make_label(16, UiText.COL_TEXT, 2)
	v.add_child(_stats)
	_milestones = _make_label(16, UiText.COL_GREEN, 2)
	_milestones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_milestones.custom_minimum_size = Vector2(WIDTH, 0)
	v.add_child(_milestones)


func _make_label(size: int, col: Color, outline: int) -> Label:
	var l := UiText.label("", size, col, outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _set_evo_border(is_evo: bool) -> void:
	if _panel == null:
		return
	_panel.accent_color = Color(0.98, 0.80, 0.24, 0.98) if is_evo else Color.TRANSPARENT
	_panel.ornament_tint = Color.TRANSPARENT
	_panel.tint = Color.WHITE


## Tooltip for a weapon: current level (or its evolution) plus the live stats.
func show_weapon(id: String, lvl: int, evolved: bool) -> void:
	if not DB.WEAPONS.has(id):
		return
	_set_evo_border(evolved)
	var w: Dictionary = DB.WEAPONS[id]
	var evo: Dictionary = w["evo"]
	if evolved:
		_title.text = str(evo["name"])
		_level.text = "EVOLVED · Lv %d  -  %s" % [lvl, str(w["name"])]
		_desc.text = str(evo["desc"])
	else:
		_title.text = str(w["name"])
		_level.text = "Lv %d  -  %s" % [lvl, str(DB.BEHAVIOR_DESC.get(str(w["behavior"]), w["behavior"]))]
		_desc.text = str(w["desc"])
	var lines := DB.weapon_stat_lines(id, lvl, evolved)
	_stats.text = "\n".join(lines)
	var miles := DB.weapon_milestone_lines(id, lvl)
	_milestones.text = "" if miles.is_empty() else "\n".join(miles)
	_show()


## Tooltip for a passive: current rank plus what that rank is worth.
func show_passive(id: String, rank: int) -> void:
	if not DB.PASSIVES.has(id):
		return
	_set_evo_border(false)
	var p: Dictionary = DB.PASSIVES[id]
	_title.text = str(p["name"])
	_level.text = "Rank %d" % rank
	_desc.text = str(p["desc"])
	_stats.text = DB.passive_value_text(id, rank)
	_milestones.text = ""
	_show()


## Tooltip for a Global Elemental Core (applies to all weapons).
func show_element(elem_id: String) -> void:
	if not DB.ELEMENTS.has(elem_id):
		return
	_set_evo_border(false)
	var e: Dictionary = DB.ELEMENTS[elem_id]
	_title.text = str(e["name"])
	_level.text = "Global Core  -  All Weapons"
	_desc.text = str(e["desc"])
	var rx := G.active_reaction()
	if not rx.is_empty():
		_stats.text = "Active Synergy: %s\n%s" % [str(rx["name"]), str(rx["desc"])]
	else:
		_stats.text = "Pair with a 2nd Elemental Core to unlock a Synergy."
	_milestones.text = ""
	_show()


## Hide the tooltip (the pointer left the icon).
func hide_tip() -> void:
	_shown = false
	visible = false


func _show() -> void:
	_shown = true
	visible = true
	modulate.a = 0.0
	# Fade in, but never leave the tooltip stuck invisible if the tween is
	# interrupted (the level-up menu can close while it is fading).
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.12)


func _process(_delta: float) -> void:
	if not _shown or not visible:
		return
	_place()


## Keep the panel next to the pointer and inside the viewport.
func _place() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	var sz := _panel.size
	var p := get_viewport().get_mouse_position() + OFFSET
	p.x = clampf(p.x, MARGIN, maxf(MARGIN, vp.x - sz.x - MARGIN))
	p.y = clampf(p.y, MARGIN, maxf(MARGIN, vp.y - sz.y - MARGIN))
	global_position = p
