class_name TouchJoystick
extends Control
## Floating virtual thumbstick for mobile / touchscreen browsers.
## Appears wherever the player touches and drags during unpaused gameplay,
## writing an analog movement vector to `main.player.touch_move`.

const MAX_RADIUS := 64.0
const KNOB_RADIUS := 24.0
const DEADZONE := 6.0

var main: Node = null
var output := Vector2.ZERO
var blocked_controls: Array = []

var _touch_id := -1
var _active := false
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	# Release cleanly whenever a menu pauses the tree or the run ends.
	if _active and (get_tree().paused or main == null or main.game_over or main.won):
		_reset()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			if _touch_id != -1 or get_tree().paused or main == null or main.game_over or main.won:
				return
			if _is_over_blocked_control(ev.position):
				return
			_touch_id = ev.index
			_active = true
			_origin = ev.position
			_knob = ev.position
			output = Vector2.ZERO
			_sync_player()
			queue_redraw()
		elif ev.index == _touch_id:
			_reset()
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index != _touch_id or not _active:
			return
		var delta := ev.position - _origin
		var dist := delta.length()
		# Gently slide the anchor if the thumb drifts far past the outer ring.
		if dist > MAX_RADIUS * 1.25:
			_origin = ev.position - delta.normalized() * (MAX_RADIUS * 1.25)
			delta = ev.position - _origin
			dist = delta.length()
		var clamped := delta.limit_length(MAX_RADIUS)
		_knob = _origin + clamped
		if dist <= DEADZONE:
			output = Vector2.ZERO
		else:
			output = clamped / MAX_RADIUS
		_sync_player()
		queue_redraw()


func _is_over_blocked_control(pos: Vector2) -> bool:
	for c in blocked_controls:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var local_pos: Vector2 = c.get_global_transform_with_canvas().affine_inverse() * pos
		if Rect2(Vector2.ZERO, c.size).has_point(local_pos):
			return true
	return false


func _reset() -> void:
	_touch_id = -1
	_active = false
	output = Vector2.ZERO
	_sync_player()
	queue_redraw()


func _sync_player() -> void:
	if main != null and main.player != null and is_instance_valid(main.player):
		main.player.touch_move = output


func _draw() -> void:
	if not _active:
		return
	# Outer translucent ring + crisp gold-tinted rim matching the fantasy UI kit.
	draw_circle(_origin, MAX_RADIUS, Color(0.06, 0.05, 0.10, 0.32))
	draw_arc(_origin, MAX_RADIUS, 0.0, TAU, 36, Color(0.92, 0.80, 0.45, 0.55), 2.5)
	draw_arc(_origin, MAX_RADIUS - 3.0, 0.0, TAU, 32, Color(0.10, 0.08, 0.14, 0.45), 1.5)
	# Inner thumb knob.
	draw_circle(_knob, KNOB_RADIUS, Color(0.95, 0.88, 0.65, 0.45))
	draw_arc(_knob, KNOB_RADIUS, 0.0, TAU, 24, Color(1.0, 0.94, 0.78, 0.75), 2.0)
