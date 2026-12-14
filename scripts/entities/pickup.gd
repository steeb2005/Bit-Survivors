class_name PickupEnt
extends Node2D
## Dropped pickups: XP gems, coins, heals, magnet/bomb/clock/chest, plus
## stationary event pickups (fountain) and secret drops (idol, skull).
## Attracted to the player inside the magnet radius; pooled by Main.

var type := "gem_blue"
var value := 1
var main: Node = null
var sprite: AnimatedSprite2D
var attracted := false
var stationary := false        # sits in place (fountain); not magnet-attracted
var life_time := 0.0           # >0: despawns after this many seconds
var _pooled := false
var _vel := Vector2.ZERO
var _age := 0.0


func setup(p_main: Node, p_type: String, p_value: int, pos: Vector2, scatter := true) -> void:
	main = p_main
	type = p_type
	value = p_value
	position = pos
	attracted = false
	stationary = false
	life_time = 0.0
	_pooled = false
	_age = 0.0
	set_physics_process(true)
	show()
	if scatter:
		_vel = Vector2.from_angle(randf() * TAU) * randf_range(30.0, 90.0)
	else:
		_vel = Vector2.ZERO
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	var meta: Array = DB.PICKUP_SHEETS[type]
	sprite.sprite_frames = SpriteLib.strip_frames(type, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	sprite.play("fx")
	sprite.frame = randi() % 4
	sprite.modulate = Color(1, 1, 1)
	var s := 1.25 if type.begins_with("gem") or type == "coin" else 1.0
	if type == "gem_purple":
		s = 1.5
	elif type == "fountain":
		s = 1.9
	elif type == "idol":
		s = 1.4
		sprite.modulate = Color(1.25, 1.05, 0.45)
	elif type == "skull":
		s = 1.55
		sprite.modulate = Color(0.85, 0.80, 1.45)
	sprite.scale = Vector2.ONE * s
	z_index = 1


## Make this pickup a stationary world object (event fountain etc.).
## life > 0 makes it despawn after that many seconds.
func make_stationary(life := 0.0) -> void:
	stationary = true
	life_time = life
	attracted = false
	_vel = Vector2.ZERO


func _physics_process(delta: float) -> void:
	_age += delta
	if life_time > 0.0:
		life_time -= delta
		if life_time <= 0.0:
			_expire()
			return
	var pl: Player = G.player
	if pl == null or not pl.alive:
		return
	if pl.disable_pickups:
		attracted = false
		_vel = _vel.move_toward(Vector2.ZERO, 320.0 * delta)
		global_position += _vel * delta
		return
	var d := pl.global_position - global_position
	var dist := d.length()
	if stationary:
		if type == "fountain":
			sprite.modulate = Color(0.72, 1.0, 1.12, 0.85 + 0.15 * sin(_age * 5.0))
		if dist < 26.0:
			_collect(pl)
		return
	if not attracted and dist < pl.magnet_radius:
		attracted = true
	if attracted:
		_vel = _vel.move_toward(d.normalized() * 640.0, 2600.0 * delta)
	else:
		_vel = _vel.move_toward(Vector2.ZERO, 320.0 * delta)
	global_position += _vel * delta
	if dist < 12.0:
		_collect(pl)


## Fold additional XP into this gem and upgrade its tier visual if crossed.
func upgrade_gem(add_val: int) -> void:
	value += add_val
	var new_type := DB.gem_tier_for(value)
	if new_type != type:
		type = new_type
		if sprite != null:
			var meta: Array = DB.PICKUP_SHEETS[type]
			sprite.sprite_frames = SpriteLib.strip_frames(type, meta[0], meta[1], meta[2], meta[3], meta[4], true)
			sprite.play("fx")
			var s := 1.5 if type == "gem_purple" else 1.25
			sprite.scale = Vector2.ONE * s


func pull_all() -> void:
	if G.player != null and G.player.disable_pickups:
		return
	attracted = true


func _expire() -> void:
	if main == null:
		return
	if type == "fountain":
		main.hud.toast(L.t("toast.fountain_gone"))
	Fx.spawn(main.fx_layer, global_position, "poof", 1.0)
	main.release_pickup(self)


func _collect(pl: Player) -> void:
	if main == null:
		return
	match type:
		"gem_blue", "gem_green", "gem_red", "gem_purple":
			G.add_xp(value)
			Sfx.play("xp", -10.0, 0.12)
		"coin":
			G.add_gold(1 + randi() % 3)
			Sfx.play("coin", -8.0)
		"coin_bag":
			G.add_gold(25)
			Sfx.play("coin", -4.0)
			Fx.sparkle(main.fx_layer, global_position, 1.0)
		"heart":
			pl.heal(DB.HEART_HEAL)
		"meat":
			pl.heal(DB.MEAT_HEAL)
		"magnet":
			main.pull_all_gems()
			main.hud.toast(L.t("toast.magnet"))
			Sfx.play("magnet", -2.0)
		"bomb":
			main.bomb()
			main.hud.toast(L.t("toast.bomb"))
		"clock":
			main.freeze_all(5.0)
			main.hud.toast(L.f("toast.clock_fmt", [5]))
			Sfx.play("freeze", -2.0)
		"chest":
			main.open_chest(global_position)
		"fountain":
			pl.heal(pl.max_hp * 0.6)
			main.hud.toast(L.t("toast.fountain"))
			Sfx.play("heart", -2.0)
			Fx.sparkle(main.fx_layer, global_position, 1.4)
		"idol":
			G.add_gold(150)
			main.hud.toast(L.f("toast.idol_fmt", [150]))
			Sfx.play("coin", 0.0)
			Fx.sparkle(main.fx_layer, global_position, 1.5)
		"skull":
			# Arcane Relic: grants a big XP surge and pulls all gems on the map.
			var bonus_xp := maxi(10, int(round(float(DB.xp_for_level(G.level)) * 0.75)))
			G.add_xp(bonus_xp)
			main.pull_all_gems()
			main.hud.toast(L.f("toast.relic_xp_fmt", [bonus_xp]))
			Sfx.play("chest", -2.0)
			Fx.sparkle(main.fx_layer, global_position, 1.5)
	main.release_pickup(self)
