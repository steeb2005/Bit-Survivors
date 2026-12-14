class_name Combat
## Central damage-dealing helpers (crit rolls, might scaling, elemental mods, damage numbers).

const StatusSystemScript = preload("res://scripts/systems/status_system.gd")


## Roll damage against an enemy. Returns the damage actually rolled.
static func hit(main: Node, enemy: Node2D, base: float, from_pos: Vector2, kb := 60.0, crit_mult := 2.0, weapon_id := "", show_num := true, allow_mods := true) -> float:
	if enemy == null or not is_instance_valid(enemy):
		return 0.0
	var dmg := base * float(G.stats.get("might", 1.0))
	if enemy.has_method("get_void_mult"):
		dmg *= float(enemy.get_void_mult())
	var crit := randf() < float(G.stats.get("crit", 0.05))
	if crit:
		dmg *= crit_mult
	enemy.take_damage(dmg, crit, from_pos, kb)
	if weapon_id != "":
		G.record_damage(weapon_id, dmg)
	var elems: Array = G.get_elements() if (allow_mods and weapon_id != "") else []
	if show_num and main != null and main.has_method("get"):
		var num_col := DamageNumber.COLOR_CRIT if crit else DamageNumber.COLOR_NORMAL
		if not crit and not elems.is_empty():
			var mcol: Color = DB.ELEMENTS.get(str(elems[0]), {}).get("color", DamageNumber.COLOR_NORMAL)
			if elems.size() >= 2:
				var mcol2: Color = DB.ELEMENTS.get(str(elems[1]), {}).get("color", mcol)
				mcol = mcol.lerp(mcol2, 0.5)
			num_col = DamageNumber.COLOR_NORMAL.lerp(mcol, 0.78)
		DamageNumber.spawn(main.dmg_layer, enemy.global_position + Vector2(randf_range(-5.0, 5.0), -14.0), str(int(maxf(dmg, 1.0))), num_col)
	if allow_mods and not elems.is_empty() and main != null:
		StatusSystemScript.on_hit(main, enemy, dmg, weapon_id, elems)
	return dmg


## Direct fixed damage (bombs, do-not-crit sources).
static func hit_fixed(main: Node, enemy: Node2D, amount: float, from_pos: Vector2, kb := 0.0) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	enemy.take_damage(amount, false, from_pos, kb)
	DamageNumber.spawn(main.dmg_layer, enemy.global_position + Vector2(randf_range(-5.0, 5.0), -14.0), str(int(maxf(amount, 1.0))), DamageNumber.COLOR_NORMAL)
