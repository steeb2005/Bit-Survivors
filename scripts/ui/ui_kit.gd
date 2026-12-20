class_name UiKit
extends RefCounted
## Fantasy UI kit: nine-patch skins for panels, buttons, bars and decor.
##
## Textures come from res://assets/sprites/ui/ (pixel-art fantasy kit). Every
## skin is drawn in code with integer-snapped nine-patches so pixel-perfect
## rendering (nearest filter) is preserved. Margins below are measured in
## source pixels; `scl` scales the skin on screen (2.0 = chunky 2x pixels).

const DIR := "res://assets/sprites/ui/"

## Nine-patch margins per texture, measured from the sheets: (left, top,
## right, bottom) in source pixels. Corner art must fit inside the margins.
const MARGINS := {
	"frame_large": Vector4i(12, 12, 12, 12),
	"parchment_large": Vector4i(12, 12, 12, 12),
	"ornament_frame_light": Vector4i(15, 15, 15, 15),
	"ornament_frame_dark": Vector4i(15, 15, 15, 15),
	"ui_000": Vector4i(9, 9, 9, 9),
	"button_blue": Vector4i(6, 2, 5, 4),
	"button_dark": Vector4i(3, 3, 3, 3),
	"button_gray": Vector4i(3, 3, 3, 3),
	"ui_005": Vector4i(8, 1, 8, 1),
	"ui_008": Vector4i(8, 1, 8, 1),
	"ui_011": Vector4i(8, 1, 8, 1),
	"bar_small_dark": Vector4i(3, 3, 3, 3),
	"bar_small_gray": Vector4i(3, 3, 3, 3),
	"divider_a": Vector4i(40, 5, 40, 5),
	"divider_b": Vector4i(40, 5, 40, 5),
}

## Source crops: button_blue is a crowned crest -- rows 0..10 hold the crown
## and its "legs", which smear into the body when the top band is stretched.
## The button uses only the plain body below them (rows 11..31), where the
## stretchable centre is a clean run of blue. The crest rows are stamped
## separately and unstretched by PatchButton.crest, so the ornament stays
## pixel-perfect while the body nine-patches normally.
## The left margin is 6 (not 5) so the dark inner-shadow column at x=5 stays
## inside the non-stretching left band: otherwise it is smeared across the
## whole width and the button starts with a dark stripe instead of blue.
const REGIONS := {
	"button_blue": Rect2(0, 12, 32, 20),
}

# --- Ink colors for light panels (parchment) --------------------------------
const COL_INK := Color(0.27, 0.18, 0.08)
const COL_INK_DIM := Color(0.52, 0.38, 0.17)
const COL_INK_GOLD := Color(0.58, 0.4, 0.06)

static var _cache: Dictionary = {}


## Cached texture lookup from the UI kit folder.
static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".png")
	return _cache[name]


# ---------------------------------------------------------------------------
# Nine-patch drawing
# ---------------------------------------------------------------------------
## Draws `t` nine-patched into `dst` on `item`'s canvas. Margins are source
## pixels (Vector4i l/t/r/b), scaled by `scl` on screen. `region` optionally
## crops the source texture. All destination coordinates are integer-snapped.
static func draw_patch(item: CanvasItem, t: Texture2D, dst: Rect2, m: Vector4i, scl := 2.0, tint := Color.WHITE, region := Rect2()) -> void:
	if t == null:
		return
	var full := region
	if full.size == Vector2.ZERO:
		full = Rect2(Vector2.ZERO, t.get_size())
	var w := floorf(dst.size.x)
	var h := floorf(dst.size.y)
	if w < 1.0 or h < 1.0:
		return
	var dl := minf(floorf(m.x * scl), w * 0.5)
	var dt := minf(floorf(m.y * scl), h * 0.5)
	var dr := minf(floorf(m.z * scl), w * 0.5)
	var db := minf(floorf(m.w * scl), h * 0.5)
	var x0 := floorf(dst.position.x)
	var y0 := floorf(dst.position.y)
	var xs: Array[float] = [x0, x0 + dl, x0 + w - dr, x0 + w]
	var ys: Array[float] = [y0, y0 + dt, y0 + h - db, y0 + h]
	var sx: Array[float] = [full.position.x, full.position.x + m.x, full.end.x - m.z, full.end.x]
	var sy: Array[float] = [full.position.y, full.position.y + m.y, full.end.y - m.w, full.end.y]
	for iy in 3:
		for ix in 3:
			if xs[ix + 1] <= xs[ix] or ys[iy + 1] <= ys[iy]:
				continue
			if sx[ix + 1] <= sx[ix] or sy[iy + 1] <= sy[iy]:
				continue
			item.draw_texture_rect_region(t,
					Rect2(xs[ix], ys[iy], xs[ix + 1] - xs[ix], ys[iy + 1] - ys[iy]),
					Rect2(sx[ix], sy[iy], sx[ix + 1] - sx[ix], sy[iy + 1] - sy[iy]), tint)


# ---------------------------------------------------------------------------
# Panels
# ---------------------------------------------------------------------------
## Themed panel: PanelContainer that paints a nine-patch skin. Content
## margins keep children clear of the frame border.
class PatchPanel extends PanelContainer:
	var tex_name := "frame_large"
	var margins := Vector4i(12, 12, 12, 12)
	var scl := 2.0
	var pad := 8
	var region := Rect2()
	var tint := Color.WHITE:
		set(v):
			tint = v
			queue_redraw()
	var accent_color := Color.TRANSPARENT:
		set(v):
			accent_color = v
			queue_redraw()
	var ornament_tint := Color.TRANSPARENT:
		set(v):
			ornament_tint = v
			queue_redraw()

	func _init() -> void:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	func _ready() -> void:
		_update_margins()

	func _update_margins() -> void:
		var sb: StyleBox = get_theme_stylebox("panel")
		var l := floorf(margins.x * scl) + pad
		var t := floorf(margins.y * scl) + pad
		var r := floorf(margins.z * scl) + pad
		var b := floorf(margins.w * scl) + pad
		sb.content_margin_left = l
		sb.content_margin_top = t
		sb.content_margin_right = r
		sb.content_margin_bottom = b

	func _draw() -> void:
		var t := UiKit.tex(tex_name)
		if t == null:
			return
		var rect := Rect2(Vector2.ZERO, size)
		if region.size == Vector2.ZERO:
			UiKit.draw_patch(self, t, rect, margins, scl, tint)
		else:
			UiKit.draw_patch(self, t, rect, margins, scl, tint, region)
		if accent_color.a > 0.0:
			var r_in := Rect2(Vector2(4.0, 4.0), (size - Vector2(8.0, 8.0)).floor())
			if r_in.size.x > 4.0 and r_in.size.y > 4.0:
				draw_rect(r_in, accent_color, false, 2.0)
		if ornament_tint.a > 0.0:
			var orn := UiKit.tex("ornament_frame_light")
			if orn != null:
				UiKit.draw_patch(self, orn, rect, UiKit.MARGINS["ornament_frame_light"], 1.5, ornament_tint)


## Panel factory: name is a texture from the kit; margins default to the
## measured MARGINS table.
static func panel(name := "frame_large", scl := 2.0, pad := 8, tint := Color.WHITE) -> PatchPanel:
	var p := PatchPanel.new()
	p.tex_name = name
	p.margins = MARGINS.get(name, Vector4i(12, 12, 12, 12))
	p.region = REGIONS.get(name, Rect2())
	p.scl = scl
	p.pad = pad
	p.tint = tint
	p._update_margins()
	return p


# ---------------------------------------------------------------------------
# Buttons
# ---------------------------------------------------------------------------
## Themed button: paints a nine-patch skin with hover/pressed/disabled tints.
## Single-state kit textures, so states are brightness/color shifts.
class PatchButton extends Button:
	var tex_name := "button_dark"
	var margins := Vector4i(3, 3, 3, 3)
	var scl := 2.0
	var region := Rect2()
	## Stamp the texture's crest art (source rows 0..11) unstretched, centered
	## above the nine-patch. Only meaningful for skins whose top rows carry
	## ornament (button_blue). The stamp rides above the button rect with its
	## base hidden behind the patch, so the button keeps its natural height
	## and screens need ~20 px of clearance above blue buttons.
	var crest := false
	## Stretch the crest's golden shoulders all the way to both ends of the
	## button while keeping the center crown and corner ears pixel-perfect.
	var crest_stretch := false
	var pad_h := 14
	var pad_v := 8
	var base_tint := Color.WHITE
	var press_drop := 2.0

	func _init() -> void:
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		add_theme_color_override("font_color", Color(0.94, 0.93, 0.9))
		add_theme_color_override("font_hover_color", Color(1, 1, 1))
		add_theme_color_override("font_focus_color", Color(1, 1, 1))
		add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.4))
		add_theme_color_override("font_disabled_color", Color(0.62, 0.62, 0.68, 0.85))
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _ready() -> void:
		_update_margins()

	func _update_margins() -> void:
		var l := floorf(margins.x * scl) + pad_h
		var t := floorf(margins.y * scl) + pad_v
		var r := floorf(margins.z * scl) + pad_h
		var b := floorf(margins.w * scl) + pad_v
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb: StyleBox = get_theme_stylebox(st)
			sb.content_margin_left = l
			sb.content_margin_top = t
			sb.content_margin_right = r
			sb.content_margin_bottom = b

	func _draw() -> void:
		var t := UiKit.tex(tex_name)
		if t == null:
			return
		var tint := base_tint
		var drop := 0.0
		if disabled:
			tint = Color(0.6, 0.6, 0.66, 0.72)
		elif is_pressed():
			tint = Color(0.8, 0.8, 0.84)
			drop = press_drop
		elif is_hovered() or has_focus():
			tint = Color(1.18, 1.16, 1.06)
		var body_top := 3.0 * scl if (crest and crest_stretch) else 0.0
		var r := Rect2(Vector2(0, drop + body_top), Vector2(size.x, size.y - body_top))
		if crest:
			# Crest stamp (rows 0..10, skipping row 11's horizontal divider),
			# drawn BEHIND the patch so the ornament reads as part of the button.
			var cy := drop + body_top + 2.0 - 11.0 * scl
			var ch := 11.0 * scl
			var w := floorf(size.x)
			if crest_stretch and w > t.get_width() * scl:
				# 5-slice horizontal draw: left ear (0..4), stretched left bar (4..6),
				# centered crown (6..26), stretched right bar (26..28), right ear (28..32).
				var dl := 4.0 * scl
				var dm := 20.0 * scl
				var dr := 4.0 * scl
				var mx := floorf((w - dm) * 0.5)
				draw_texture_rect_region(t, Rect2(0.0, cy, dl, ch), Rect2(0, 0, 4, 11), tint)
				if mx > dl:
					draw_texture_rect_region(t, Rect2(dl, cy, mx - dl, ch), Rect2(4, 0, 2, 11), tint)
				draw_texture_rect_region(t, Rect2(mx, cy, dm, ch), Rect2(6, 0, 20, 11), tint)
				var rx := w - dr
				if rx > mx + dm:
					draw_texture_rect_region(t, Rect2(mx + dm, cy, rx - (mx + dm), ch), Rect2(26, 0, 2, 11), tint)
				draw_texture_rect_region(t, Rect2(rx, cy, dr, ch), Rect2(28, 0, 4, 11), tint)
			else:
				var cw := t.get_width() * scl
				var cpos := Vector2(floorf((size.x - cw) * 0.5), cy)
				draw_texture_rect_region(t, Rect2(cpos, Vector2(cw, ch)),
						Rect2(0, 0, t.get_width(), 11), tint)
		if region.size == Vector2.ZERO:
			UiKit.draw_patch(self, t, r, margins, scl, tint)
		else:
			UiKit.draw_patch(self, t, r, margins, scl, tint, region)
		_draw_text(drop + body_top)

	## The engine draws Button text before script _draw, so the patch covers
	## it — draw the label ourselves, replicating the per-state font colors.
	func _draw_text(drop: float) -> void:
		var col_name := "font_color"
		if disabled:
			col_name = "font_disabled_color"
		elif is_pressed():
			col_name = "font_pressed_color"
		elif is_hovered() or has_focus():
			col_name = "font_hover_color"
		var col := get_theme_color(col_name)
		var f := get_theme_font("font")
		var fs := get_theme_font_size("font_size")
		if f == null or text.is_empty():
			return
		var l := floorf(margins.x * scl) + pad_h
		var tp := floorf(margins.y * scl) + pad_v + drop
		var rt := floorf(margins.z * scl) + pad_h
		var bt := floorf(margins.w * scl) + pad_v
		var rect := Rect2(l, tp, size.x - l - rt, size.y - tp - bt)
		var ascent := f.get_ascent(fs)
		var descent := f.get_descent(fs)
		var baseline := rect.position.y + (rect.size.y - (ascent + descent)) * 0.5 + ascent
		draw_string(f, Vector2(rect.position.x, baseline), text,
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, col)


## Button factory. kind: "dark" (default), "blue" (primary), "gray".
static func button(text: String, font_size := 19, kind := "dark", scl := 2.0) -> PatchButton:
	var b := PatchButton.new()
	b.tex_name = "button_" + kind
	b.margins = MARGINS.get(b.tex_name, Vector4i(3, 3, 3, 3))
	b.region = REGIONS.get(b.tex_name, Rect2())
	b.crest = kind == "blue"
	b.crest_stretch = kind == "blue"
	b.scl = scl
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b._update_margins()
	return b


## Invisible full-rect button used as a click/focus overlay on cards.
static func overlay_button() -> Button:
	var b := Button.new()
	b.flat = true
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Toggle row button (audio switches): kit diamond gem as the check icon —
## lit gold when on, dim when off. State boxes use the dark ui_000 nine-patch
## drawn 1:1 (same look as the banner note panels), tinted per state.
static func toggle_button(text: String, font_size := 18) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.text = text
	b.icon = tex("ui_019")
	b.add_theme_font_size_override("font_size", font_size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var tints := {
		"normal": Color.WHITE,
		"hover": Color(1.18, 1.18, 1.25),
		"focus": Color(1.18, 1.18, 1.25),
		"pressed": Color(1.3, 1.16, 0.82),
		"hover_pressed": Color(1.3, 1.16, 0.82),
	}
	for st in tints:
		var sb := StyleBoxTexture.new()
		sb.texture = tex("ui_000")
		sb.texture_margin_left = 9
		sb.texture_margin_top = 9
		sb.texture_margin_right = 9
		sb.texture_margin_bottom = 9
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 9
		sb.content_margin_bottom = 9
		sb.modulate_color = tints[st]
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", UiText.COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", UiText.COL_GOLD)
	b.add_theme_color_override("font_hover_pressed_color", UiText.COL_GOLD)
	b.add_theme_color_override("icon_normal_color", Color(0.4, 0.38, 0.5))
	b.add_theme_color_override("icon_hover_color", Color(0.75, 0.72, 0.85))
	b.add_theme_color_override("icon_focus_color", Color(0.85, 0.82, 0.95))
	b.add_theme_color_override("icon_pressed_color", UiText.COL_GOLD)
	return b


# ---------------------------------------------------------------------------
# Bars
# ---------------------------------------------------------------------------
## Framed progress bar: nine-patch frame + fill strip stretched from the left.
## Kit fill strips carry their own color (ui_007 blue, ui_009 red, ui_010 green);
## leave fill_tex empty for a flat color fill.
class FillBar extends Control:
	var under := "ui_011"
	var under_margins := Vector4i(8, 1, 8, 1)
	var fill_tex := "ui_007"
	var fill_color := Color.WHITE
	var fill_inset := 2.0
	var scl := 2.0
	var ratio := 1.0:
		set(v):
			ratio = clampf(v, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		var t := UiKit.tex(under)
		if t == null:
			return
		var r := Rect2(Vector2.ZERO, size.floor())
		UiKit.draw_patch(self, t, r, under_margins, scl)
		if ratio <= 0.0 or size.x < 8.0 or size.y < 6.0:
			return
		var inner := Rect2(
				r.position + Vector2(under_margins.x, under_margins.y) * scl + Vector2(fill_inset, fill_inset),
				r.size - Vector2((under_margins.x + under_margins.z) * scl, (under_margins.y + under_margins.w) * scl)
						- Vector2(fill_inset, fill_inset) * 2.0)
		var fw := maxf(inner.size.x * ratio, 2.0)
		var frect := Rect2(inner.position, Vector2(fw, inner.size.y))
		var ft: Texture2D = UiKit.tex(fill_tex) if fill_tex != "" else null
		if ft != null:
			var src := Rect2(Vector2.ZERO, Vector2(ft.get_width() * ratio, ft.get_height()))
			draw_texture_rect_region(ft, frect, src)
		else:
			draw_rect(frect, fill_color)


## Bar factory. width 0 = stretch horizontally (anchor it before adding).
static func bar(width := 0.0, height := 14.0, under_name := "ui_011", fill_name := "ui_007") -> FillBar:
	var b := FillBar.new()
	b.under = under_name
	b.under_margins = MARGINS.get(under_name, Vector4i(8, 1, 8, 1))
	b.fill_tex = fill_name
	b.custom_minimum_size = Vector2(width, height)
	return b


## Small stat chip: dark pill panel with a text label named "Text".
static func chip(text: String, font_size := 14, color := Color.WHITE) -> PatchPanel:
	var p := panel("bar_small_dark", 2.0, 3)
	var l := UiText.label(text, font_size, color, 2)
	l.name = "Text"
	p.add_child(l)
	return p


# ---------------------------------------------------------------------------
# Decor
# ---------------------------------------------------------------------------
## Generic skinned control: nine-patch or full-stretch decoration.
class Deco extends Control:
	var tex_name := ""
	var margins := Vector4i.ZERO
	var scl := 1.0
	var stretch := false
	var tint := Color.WHITE:
		set(v):
			tint = v
			queue_redraw()

	func _draw() -> void:
		var t := UiKit.tex(tex_name)
		if t == null:
			return
		if stretch:
			draw_texture_rect(t, Rect2(Vector2.ZERO, size.floor()), false, tint)
		else:
			UiKit.draw_patch(self, t, Rect2(Vector2.ZERO, size), margins, scl, tint)


## Horizontal flourish divider, stretches wider than its 85px native width.
static func divider(width := 0.0, name := "divider_a") -> Deco:
	var d := Deco.new()
	d.tex_name = name
	d.margins = MARGINS[name]
	d.custom_minimum_size = Vector2(maxf(width, 85.0), 10.0)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return d


## Ornamental crest placed above titles, at native size.
static func flourish(name := "flourish_light") -> Deco:
	var d := Deco.new()
	d.tex_name = name
	d.stretch = true
	d.custom_minimum_size = Vector2(56, 21)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return d


# ---------------------------------------------------------------------------
# Card Animations (Level-Up, Forge Anvil, Greed Obelisk, Blood Altar)
# ---------------------------------------------------------------------------
## Wraps a card panel inside a fixed-size slot Control so HBoxContainer layout
## never overwrites animated position/scale/rotation offsets.
## Measures true content height of `card` (including wrapped multi-line Labels
## before they enter the scene tree) and shrinks label font sizes step-by-step
## until the card fits cleanly inside `card_size` without ever growing taller.
static func fit_card_text(card: Control, card_size: Vector2, min_font := 11) -> void:
	if card == null or not is_instance_valid(card):
		return
	var vbox: VBoxContainer = null
	for ch in card.get_children():
		if ch is VBoxContainer:
			vbox = ch as VBoxContainer
			break
	if vbox == null:
		return

	var wrapped: Array[Label] = []
	var all_lbls: Array[Label] = []
	for ch in vbox.get_children():
		if ch is Label:
			var l := ch as Label
			if l.label_settings != null:
				all_lbls.append(l)
				if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
					wrapped.append(l)
	if all_lbls.is_empty():
		return

	var sb: StyleBox = card.get_theme_stylebox("panel")
	var pad_v := (sb.content_margin_top + sb.content_margin_bottom) if sb != null else 64.0
	var pad_h := (sb.content_margin_left + sb.content_margin_right) if sb != null else 64.0
	var max_inner_h := card_size.y - pad_v
	var sep := float(vbox.get_theme_constant("separation"))

	var measure_h := func() -> float:
		var total := 0.0
		var vis_count := 0
		for ch in vbox.get_children():
			var ctrl := ch as Control
			if ctrl == null or not ctrl.visible:
				continue
			vis_count += 1
			if ctrl is Label:
				var l := ctrl as Label
				var ls := l.label_settings
				var f: Font = ls.font if (ls != null and ls.font != null) else ThemeDB.fallback_font
				var fs := ls.font_size if ls != null else 16
				if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
					var wrap_w := l.custom_minimum_size.x if l.custom_minimum_size.x > 0.0 else (card_size.x - pad_h)
					var sz := f.get_multiline_string_size(l.text, l.horizontal_alignment, wrap_w, fs)
					total += ceilf(sz.y) + 4.0
				else:
					var sz := f.get_string_size(l.text, l.horizontal_alignment, -1, fs)
					total += ceilf(sz.y) + 2.0
			else:
				total += ctrl.get_combined_minimum_size().y
		if vis_count > 1:
			total += sep * float(vis_count - 1)
		return total

	for _step in 14:
		if measure_h.call() <= max_inner_h:
			break
		var changed := false
		var targets: Array[Label] = wrapped if not wrapped.is_empty() else all_lbls
		for l in targets:
			if l.label_settings.font_size > min_font:
				l.label_settings.font_size -= 1
				changed = true
		if not changed:
			for l in all_lbls:
				if l.label_settings.font_size > min_font:
					l.label_settings.font_size -= 1
					changed = true
		if not changed:
			break


static func wrap_card_slot(card: Control, card_size: Vector2) -> Control:
	fit_card_text(card, card_size, 11)
	var slot := Control.new()
	slot.custom_minimum_size = card_size
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	slot.add_child(card)
	# Keep TOP_LEFT anchors (0,0,0,0) and lock exact card_size so all cards in a row
	# always share identical dimensions and gaps regardless of border skin or text length.
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	card.custom_minimum_size = card_size
	card.size = card_size
	card.pivot_offset = card_size * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Re-lock exact card_size after first layout pass in case a PanelContainer tried to expand.
	card.call_deferred("set_size", card_size)
	slot.set_meta("card", card)
	# Move the overlay button onto `slot` so it covers 100% of the card (not shrunk inside
	# PanelContainer's 32px border margins) and stays stationary while the card lifts on hover.
	if card.has_meta("btn"):
		var btn: Button = card.get_meta("btn")
		if btn != null and is_instance_valid(btn):
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			slot.add_child(btn)
			btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			btn.z_index = 2
		slot.set_meta("btn", btn)
	return slot


## Connects smooth pause-safe hover/focus lift, scale, and tint glow to a card.
static func bind_card_hover(panel: PatchPanel, btn: Button) -> void:
	panel.set_meta("_hovered", false)
	panel.set_meta("_focused", false)
	var update_fn := func() -> void:
		if not is_instance_valid(panel):
			return
		var hot: bool = (panel.has_meta("_hovered") and bool(panel.get_meta("_hovered"))) or (panel.has_meta("_focused") and bool(panel.get_meta("_focused")))
		panel.tint = panel.get_meta("hot_tint") if hot else panel.get_meta("base_tint")
		if panel.has_meta("_anim_locked") and bool(panel.get_meta("_anim_locked")):
			return
		if panel.has_meta("_hover_tw"):
			var prev: Tween = panel.get_meta("_hover_tw")
			if prev != null and prev.is_valid():
				prev.kill()
		var tw := panel.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		var target_y := -10.0 if hot else 0.0
		var target_scl := Vector2(1.04, 1.04) if hot else Vector2.ONE
		tw.tween_property(panel, "position:y", target_y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "scale", target_scl, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		panel.set_meta("_hover_tw", tw)

	btn.focus_entered.connect(func() -> void:
		panel.set_meta("_focused", true)
		update_fn.call()
	)
	btn.focus_exited.connect(func() -> void:
		panel.set_meta("_focused", false)
		update_fn.call()
	)
	btn.mouse_entered.connect(func() -> void:
		panel.set_meta("_hovered", true)
		update_fn.call()
	)
	btn.mouse_exited.connect(func() -> void:
		panel.set_meta("_hovered", false)
		update_fn.call()
	)
	panel.set_meta("_update_hover", update_fn)


## Stops any active idle/hover/spawn tweens attached to a list of card panels.
static func kill_card_tweens(cards: Array) -> void:
	for c in cards:
		if not is_instance_valid(c):
			continue
		for k in ["_spawn_tw", "_hover_tw", "_idle_tw"]:
			if c.has_meta(k):
				var tw: Tween = c.get_meta(k)
				if tw != null and tw.is_valid():
					tw.kill()


## Animates a card overlay opening: dim fade-in + header fade + signature upward card spawn.
## `style` is one of: "levelup", "forge", "greed", "blood".
static func animate_menu_open(owner: Node, dim: ColorRect, header_nodes: Array, cards: Array, style: String, dim_alpha := 0.6) -> void:
	if dim != null and is_instance_valid(dim):
		dim.color.a = 0.0
		var dtw := owner.create_tween()
		dtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		dtw.tween_property(dim, "color:a", dim_alpha, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	for h in header_nodes:
		var h_ctrl := h as Control
		if h_ctrl == null or not is_instance_valid(h_ctrl):
			continue
		h_ctrl.modulate.a = 0.0
		var htw: Tween = h_ctrl.create_tween()
		htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		htw.tween_property(h_ctrl, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var count := cards.size()
	for i in count:
		var card: PatchPanel = cards[i]
		if not is_instance_valid(card):
			continue
		card.set_meta("_anim_locked", true)
		var base_tint: Color = card.get_meta("base_tint", Color.WHITE)
		var start_y := 90.0
		var dur := 0.28
		var stagger := 0.07
		var trans := Tween.TRANS_BACK
		var start_rot := 0.0
		var flash_col := Color.TRANSPARENT

		match style:
			"levelup":
				start_y = 85.0
				dur = 0.28
				stagger = 0.07
				trans = Tween.TRANS_BACK
				var mid := float(count - 1) * 0.5
				start_rot = deg_to_rad((float(i) - mid) * 4.0)
			"forge":
				start_y = 110.0
				dur = 0.26
				stagger = 0.07
				trans = Tween.TRANS_QUINT
				flash_col = card.get_meta("flash_tint") if card.has_meta("flash_tint") else Color(1.35, 1.15, 0.78)
			"greed":
				start_y = 100.0
				dur = 0.34
				stagger = 0.08
				trans = Tween.TRANS_CUBIC
				flash_col = Color(1.38, 1.26, 0.80)
			"blood":
				start_y = 115.0
				dur = 0.38
				stagger = 0.09
				trans = Tween.TRANS_EXPO
				flash_col = Color(1.48, 0.52, 0.52)

		card.position = Vector2(0.0, start_y)
		card.scale = Vector2(0.88, 0.88)
		card.rotation = start_rot
		card.modulate.a = 0.0

		var tw := card.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		var delay := float(i) * stagger
		if delay > 0.0:
			tw.tween_interval(delay)

		tw.set_parallel(true)
		tw.tween_property(card, "position:y", 0.0, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, dur * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if start_rot != 0.0:
			tw.tween_property(card, "rotation", 0.0, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		# Lock-in impact effects per style
		tw.set_parallel(false)
		if style == "blood":
			# Brief crimson ritual flash + subtle 2px slam tremor
			tw.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.tint = flash_col
			)
			tw.tween_property(card, "position:x", -2.0, 0.03)
			tw.tween_property(card, "position:x", 2.0, 0.03)
			tw.tween_property(card, "position:x", 0.0, 0.03)
			tw.tween_property(card, "tint", base_tint, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		elif flash_col.a > 0.0:
			tw.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.tint = flash_col
			)
			tw.tween_property(card, "tint", base_tint, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		var idx_copy := i
		tw.tween_callback(func() -> void:
			if not is_instance_valid(card):
				return
			card.set_meta("_anim_locked", false)
			if card.has_meta("_update_hover"):
				(card.get_meta("_update_hover") as Callable).call()
			_start_card_idle(card, style, idx_copy)
		)
		card.set_meta("_spawn_tw", tw)


static func _start_card_idle(card: PatchPanel, style: String, _index: int) -> void:
	if not is_instance_valid(card):
		return
	var is_special: bool = card.has_meta("is_special") and bool(card.get_meta("is_special"))
	if is_special and (style == "levelup" or style == "forge"):
		# Subtle golden breathing glow on Evolution / Elemental Synergy cards
		var base_tint: Color = card.get_meta("base_tint") if card.has_meta("base_tint") else Color.WHITE
		var pulse_tint := Color(base_tint.r * 1.14, base_tint.g * 1.12, base_tint.b * 1.05)
		var ptw := card.create_tween()
		ptw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ptw.set_loops()
		ptw.tween_callback(func() -> void:
			if not is_instance_valid(card):
				return
			var hot: bool = (card.has_meta("_hovered") and bool(card.get_meta("_hovered"))) or (card.has_meta("_focused") and bool(card.get_meta("_focused")))
			if not hot and not (card.has_meta("_anim_locked") and bool(card.get_meta("_anim_locked"))):
				var gtw := card.create_tween()
				gtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				gtw.tween_property(card, "tint", pulse_tint, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				gtw.tween_property(card, "tint", base_tint, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		)
		ptw.tween_interval(1.15)
		card.set_meta("_idle_tw", ptw)


## Quick upward punch + flash on the picked card while unpicked cards fade/sink away.
static func animate_card_pick(owner: Node, cards: Array, picked_idx: int, on_done: Callable) -> void:
	kill_card_tweens(cards)
	var tw := owner.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	for i in cards.size():
		var card: PatchPanel = cards[i]
		if not is_instance_valid(card):
			continue
		card.set_meta("_anim_locked", true)
		if i == picked_idx:
			card.tint = Color(1.45, 1.40, 1.15)
			tw.tween_property(card, "position:y", -18.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "scale", Vector2(1.08, 1.08), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(card, "position:y", 22.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(card, "modulate:a", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(on_done)
