class_name PlayerCamera
extends Camera2D
## Follows the player with smoothing.

var target: Node2D = null


func _ready() -> void:
	zoom = Vector2(2.0, 2.0)
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	make_current()


func _process(_delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
