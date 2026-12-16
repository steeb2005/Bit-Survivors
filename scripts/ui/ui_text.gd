class_name UiText
## Small helpers for a consistent dark pixel-ish UI built in code.

const COL_TEXT := Color(0.91, 0.93, 0.96)
const COL_DIM := Color(0.64, 0.69, 0.78)
const COL_GOLD := Color(0.89, 0.74, 0.42)
const COL_XP := Color(0.42, 0.68, 0.96)
const COL_RED := Color(0.92, 0.28, 0.34)
const COL_GREEN := Color(0.45, 0.88, 0.56)
const COL_PANEL := Color(0.06, 0.07, 0.11, 0.96)
const COL_PANEL_LIGHT := Color(0.11, 0.13, 0.19, 0.96)


static func label(text: String, size: int, col := COL_TEXT, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	if outline > 0:
		ls.outline_size = outline
		ls.outline_color = Color(0.05, 0.04, 0.08, 0.95)
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func panel_style(bg := COL_PANEL, border := Color(0.35, 0.32, 0.5, 0.8), border_w := 2, corner := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner)
	sb.set_content_margin_all(12)
	return sb


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style())
	return p


static func button(text: String, size := 19) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	var normal := panel_style(COL_PANEL_LIGHT, Color(0.4, 0.38, 0.55), 2, 5)
	normal.set_content_margin_all(8)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := panel_style(Color(0.22, 0.2, 0.32, 0.96), Color(0.65, 0.6, 0.85), 2, 5)
	hover.set_content_margin_all(8)
	hover.content_margin_left = 16
	hover.content_margin_right = 16
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Full-rect dim overlay used by all menus.
static func dim_overlay(alpha := 0.55) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.02, 0.05, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c