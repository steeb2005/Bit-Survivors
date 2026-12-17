class_name SpawnBeam
extends Node2D
## Pixel-art stepped light-lance teleport animation (~1.0s arrive / ~1.4s ascend):
##   - "arrive": Stepped pixel-art energy lance with spiraling ribbon & sparks
##               streaks straight downward into the ground, crashes with crunch
##               SFX, materializes the player, and burns an Elder-Futhark rune
##               circle deeply into the ground.
##   - "ascend": Player condenses in place (camera stays completely still!),
##               then the inverted stepped light-lance rockets straight upward
##               out of view before transitioning to the next map.

signal revealed
signal finished

var mode := "arrive"       # "arrive" | "ascend"
var color := Color(0.35, 0.78, 1.0)
var duration := 1.02
var _t := 0.0
var _did_reveal := false
var _sparks: Array[Dictionary] = []


## Persistent scorched Elder-Futhark circular rune burned into the ground at the
## player's spawn point; cools from glowing hot embers into deeply charred soot
## grooves and stays on the ground until the map is cleared.
class BurnedGroundRune extends Node2D:
	var color := Color(0.03, 0.02, 0.015)
	var radius := 38.0

	# 16 angular Elder-Futhark-inspired rune glyph stroke lists in local [-1..1] box.
	const RUNES := [
		[[Vector2(-0.5, 1.0), Vector2(-0.5, -1.0)], [Vector2(-0.5, -0.7), Vector2(0.6, -0.2)], [Vector2(-0.5, -0.1), Vector2(0.5, 0.35)]], # Fehu
		[[Vector2(-0.5, 1.0), Vector2(-0.5, -0.8), Vector2(0.45, -0.2), Vector2(0.45, 1.0)]], # Uruz
		[[Vector2(-0.4, 1.0), Vector2(-0.4, -1.0)], [Vector2(-0.4, -0.45), Vector2(0.55, 0.0), Vector2(-0.4, 0.45)]], # Thurisaz
		[[Vector2(-0.45, 1.0), Vector2(-0.45, -1.0)], [Vector2(-0.45, -0.7), Vector2(0.5, -0.2)], [Vector2(-0.45, -0.15), Vector2(0.5, 0.35)]], # Ansuz
		[[Vector2(-0.45, 1.0), Vector2(-0.45, -1.0), Vector2(0.5, -0.4), Vector2(-0.45, 0.05), Vector2(0.55, 1.0)]], # Raido
		[[Vector2(0.45, -0.85), Vector2(-0.45, 0.0), Vector2(0.45, 0.85)]], # Kenaz
		[[Vector2(-0.55, -0.85), Vector2(0.55, 0.85)], [Vector2(0.55, -0.85), Vector2(-0.55, 0.85)]], # Gebo
		[[Vector2(-0.45, 1.0), Vector2(-0.45, -1.0), Vector2(0.5, -0.45), Vector2(-0.45, 0.1)]], # Wunjo
		[[Vector2(-0.5, -1.0), Vector2(-0.5, 1.0)], [Vector2(0.5, -1.0), Vector2(0.5, 1.0)], [Vector2(-0.5, -0.25), Vector2(0.5, 0.25)]], # Hagalaz
		[[Vector2(0.0, -1.0), Vector2(0.0, 1.0)], [Vector2(-0.55, -0.35), Vector2(0.55, 0.35)]], # Naudhiz
		[[Vector2(0.0, -1.0), Vector2(0.0, 1.0)]], # Isa
		[[Vector2(0.0, 1.0), Vector2(0.0, -1.0)], [Vector2(-0.55, -0.45), Vector2(0.0, -1.0), Vector2(0.55, -0.45)]], # Tiwaz
		[[Vector2(-0.45, 1.0), Vector2(-0.45, -1.0), Vector2(0.45, -0.5), Vector2(-0.45, 0.0), Vector2(0.45, 0.5), Vector2(-0.45, 1.0)]], # Berkano
		[[Vector2(-0.5, 1.0), Vector2(-0.5, -1.0), Vector2(0.0, -0.2), Vector2(0.5, -1.0), Vector2(0.5, 1.0)]], # Mannaz
		[[Vector2(-0.45, 1.0), Vector2(-0.45, -1.0), Vector2(0.5, -0.35)]], # Laguz
		[[Vector2(-0.55, 0.85), Vector2(0.55, -0.35), Vector2(0.0, -1.0), Vector2(-0.55, -0.35), Vector2(0.55, 0.85)]], # Othala
	]

	func setup(pos: Vector2, _p_color: Color = Color.BLACK) -> void:
		global_position = pos
		z_index = -1
		z_as_relative = false
		queue_redraw()

	func _draw() -> void:
		var r_ring := radius * 0.88
		var char_col := Color(0.03, 0.018, 0.015, 0.90)
		var glyph_h := 5.4
		var glyph_w := 3.6
		var n := RUNES.size()
		for i in n:
			var ang := -PI * 0.5 + TAU * float(i) / float(n)
			var radial := Vector2.from_angle(ang)
			var tangent := Vector2(-radial.y, radial.x)
			var center := radial * r_ring
			var strokes: Array = RUNES[i]
			for s in strokes:
				var pts := PackedVector2Array()
				for p in s:
					var vp: Vector2 = p
					pts.append(center + tangent * (vp.x * glyph_w) - radial * (vp.y * glyph_h))
				draw_polyline(pts, char_col, 1.6, false)

			var dot_ang := -PI * 0.5 + TAU * (float(i) + 0.5) / float(n)
			var dot_pos := Vector2.from_angle(dot_ang) * r_ring
			draw_circle(dot_pos, 1.25, char_col)


func setup(pos: Vector2, p_mode := "arrive", p_color := Color(0.35, 0.78, 1.0)) -> void:
	global_position = pos
	mode = p_mode
	color = p_color
	duration = 1.02 if mode == "arrive" else 0.62
	_t = 0.0
	_did_reveal = false
	z_index = 20
	_sparks.clear()
	for i in 18:
		_sparks.append({
			"ang": randf() * TAU,
			"rad": randf_range(4.0, 18.0),
			"spd": randf_range(35.0, 95.0),
			"side": randf_range(-9.0, 9.0),
			"y_off": randf_range(0.0, 1.0),
			"sz": randf_range(1.4, 2.4),
		})
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var p := clampf(_t / duration, 0.0, 1.0)

	if mode == "arrive" and not _did_reveal and p >= 0.44:
		_did_reveal = true
		revealed.emit()
	elif mode == "ascend" and not _did_reveal and p >= 0.36:
		_did_reveal = true
		revealed.emit()

	queue_redraw()
	if p >= 1.0:
		finished.emit()
		queue_free()


func _draw() -> void:
	var p := clampf(_t / duration, 0.0, 1.0)
	var col_core := Color(0.98, 0.99, 1.0)
	var col_tip := color.lerp(Color(0.25, 0.92, 1.0), 0.45)
	var col_mid := color.lerp(Color(0.58, 0.45, 1.0), 0.35)

	if mode == "arrive":
		if p < 0.44:
			# Stepped pixel-art light lance streaking downward head-first
			var k := p / 0.44
			var head_y := lerpf(-260.0, 2.0, k * k)
			var lance_len := lerpf(72.0, 148.0, k)
			_draw_stepped_lance(head_y, -1.0, lance_len, 1.0, col_tip, col_mid, col_core)
		else:
			# Impact crunch burst + expanding ring + flying pixel sparks
			var k := (p - 0.44) / 0.56
			var fade := 1.0 - k
			# Residual vanishing lance flash right at impact
			if k < 0.35:
				var rf := 1.0 - (k / 0.35)
				_draw_stepped_lance(2.0, -1.0, lerpf(110.0, 20.0, k / 0.35), rf * 0.85, col_tip, col_mid, col_core)
			draw_circle(Vector2(0, 0), lerpf(20.0, 3.0, k), Color(col_core.r, col_core.g, col_core.b, fade * 0.80))
			draw_arc(Vector2(0, 2), lerpf(10.0, 56.0, k), 0.0, TAU, 32, Color(col_mid.r, col_mid.g, col_mid.b, fade * 0.88), 2.2, false)
			for s in _sparks:
				var dist := float(s["rad"]) + float(s["spd"]) * k * 0.55
				var mp := Vector2.from_angle(float(s["ang"])) * dist
				var sz := float(s["sz"]) * fade
				draw_rect(Rect2(floorf(mp.x), floorf(mp.y), sz, sz), Color(col_core.r, col_core.g, col_core.b, fade * 0.92))
	else:
		# Fast, smooth upward launch straight out of the player's feet (y <= 0),
		# clamping tail length so the beam never extends below the ground!
		var ease_up := p * p
		var head_y := lerpf(-12.0, -360.0, ease_up)
		var lance_len := minf(lerpf(56.0, 155.0, minf(1.0, p * 2.2)), maxf(4.0, -head_y))
		var alpha := clampf(1.0 - maxf(0.0, (p - 0.72) / 0.28), 0.0, 1.0)
		if p < 0.45:
			var rf := 1.0 - (p / 0.45)
			draw_arc(Vector2(0, 2), lerpf(8.0, 44.0, p / 0.45), 0.0, TAU, 28, Color(col_mid.r, col_mid.g, col_mid.b, rf * 0.78), 2.0, false)
			draw_circle(Vector2(0, -2), lerpf(16.0, 2.0, p / 0.45), Color(col_core.r, col_core.g, col_core.b, rf * 0.72))
		_draw_stepped_lance(head_y, 1.0, lance_len, alpha, col_tip, col_mid, col_core)


## Draws the discrete stepped pixel-art light lance (matches the reference):
##   head_y:    Y coordinate of the rounded blazing head
##   tail_dir:  -1.0 = tail extends UPWARD (descending), +1.0 = tail extends DOWNWARD (ascending)
func _draw_stepped_lance(head_y: float, tail_dir: float, length: float, alpha: float, col_tip: Color, col_mid: Color, col_core: Color) -> void:
	# 5 stepped width tiers from blazing head -> 1px needle tip
	var tiers := [
		{"f0": 0.00, "f1": 0.22, "w": 8.0, "c": col_mid, "core": 4.0},
		{"f0": 0.22, "f1": 0.46, "w": 6.0, "c": col_mid.lerp(col_tip, 0.35), "core": 3.0},
		{"f0": 0.46, "f1": 0.70, "w": 4.0, "c": col_tip.lerp(col_mid, 0.30), "core": 2.0},
		{"f0": 0.70, "f1": 0.88, "w": 2.5, "c": col_tip, "core": 1.0},
		{"f0": 0.88, "f1": 1.00, "w": 1.2, "c": col_tip, "core": 0.0},
	]
	for t in tiers:
		var y0 := head_y + tail_dir * length * float(t["f0"])
		var y1 := head_y + tail_dir * length * float(t["f1"])
		var top_y := minf(y0, y1)
		var seg_h := absf(y1 - y0) + 1.0
		var w := float(t["w"])
		var c: Color = t["c"]
		# Soft outer glow band
		draw_rect(Rect2(-w * 0.90, top_y, w * 1.80, seg_h), Color(c.r, c.g, c.b, alpha * 0.28))
		# Crisp pixel lance tier
		draw_rect(Rect2(-w * 0.50, top_y, w, seg_h), Color(c.r, c.g, c.b, alpha * 0.90))
		# Blazing white-hot pixel core
		var cw := float(t["core"])
		if cw > 0.0:
			draw_rect(Rect2(-cw * 0.50, top_y, cw, seg_h), Color(col_core.r, col_core.g, col_core.b, alpha * 0.96))

	# Rounded blazing head cap
	draw_rect(Rect2(-3.0, head_y - 2.0, 6.0, 4.0), Color(col_core.r, col_core.g, col_core.b, alpha * 0.98))

	# Pixelated spiraling energy ribbon coiling around the lower lance body
	var coil_pts := PackedVector2Array()
	var coil_steps := 12
	for i in coil_steps:
		var f := float(i) / float(coil_steps - 1)
		var cy := head_y + tail_dir * (length * (0.04 + 0.34 * f))
		var cx := sin(f * TAU * 1.25 + _t * 16.0) * (7.5 * (1.0 - f * 0.35))
		coil_pts.append(Vector2(floorf(cx), floorf(cy)))
	draw_polyline(coil_pts, Color(col_tip.r, col_tip.g, col_tip.b, alpha * 0.85), 2.0, false)
	draw_polyline(coil_pts, Color(col_core.r, col_core.g, col_core.b, alpha * 0.70), 1.0, false)

	# Crisp pixel sparks shedding along the lance sides
	for s in _sparks:
		var yf := fmod(float(s["y_off"]) + _t * 1.6, 1.0)
		var sy := head_y + tail_dir * (length * yf * 0.78)
		var sx := float(s["side"]) * (0.4 + 0.6 * (1.0 - yf))
		var sz := float(s["sz"])
		var sa := alpha * (1.0 - yf) * 0.88
		draw_rect(Rect2(floorf(sx), floorf(sy), sz, sz), Color(col_core.r, col_core.g, col_core.b, sa))
