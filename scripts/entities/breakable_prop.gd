class_name BreakableProp
extends Node2D
## Sparse destructible world prop (lantern, brazier, ice crystal, urn, crystal cache).
## Breaks in 1-2 weapon hits and drops coins, heals, or rare pickups.

var main: Node = null
var hp := 14.0
var radius := 12.0
var alive := true
var _sprite: Sprite2D


func setup(p_main: Node, tex_path: String, pos: Vector2) -> void:
	main = p_main
	position = pos
	z_index = 2
	var tex: Texture2D = SpriteLib.texture(tex_path)
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tex != null:
		_sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.42)
	add_child(_sprite)


func take_damage(amount: float) -> void:
	if not alive:
		return
	hp -= amount
	if _sprite != null:
		_sprite.modulate = Color(1.8, 1.8, 1.8)
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if hp <= 0.0:
		_break()


func _break() -> void:
	alive = false
	if main != null:
		main.breakables.erase(self)
		if main.fx_layer != null:
			Fx.poof(main.fx_layer, global_position, 0.9)
		main.spawn_breakable_drop(global_position)
	Sfx.play("hit", -6.0)
	queue_free()
