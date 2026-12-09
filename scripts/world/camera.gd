class_name PlayerCamera
extends Camera2D
## Follows the player with smoothing.

var target: Node2D = null


func _ready() -> void:
	zoom = Vector2(2.0, 2.0)
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	make_current()


func _physics_process(_delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
