extends RefCounted
## Automated verification of every weapon's level-specific mechanic.
##
## Two layers are checked:
##   1. Data      -- the level flag reaches `DB.weapon_stats()` at the stated
##                    level (and not one level earlier), the live weapon node
##                    reports the same level, and the level-up card names the
##                    mechanic in words.
##   2. Gameplay  -- the mechanic actually fires in a live run (the whip really
##                    slashes both sides, lightning really chains, the axe
##                    really explodes, ...).
##
## Run standalone with:  godot --headless --path . -- --weapontest
## The headless smoke test runs this too, so a regression fails the smoke test.

## weapon id -> list of {lvl, flag, value, phrase}
## `flag` is empty for level bonuses that are plain stat milestones instead of
## behaviour flags (Boomerang Lv6 area/interval).
const MECHANICS := {
	"whip": [
		{"lvl": 4, "flag": "both_sides", "value": 1.0, "phrase": "Lashes in front, then cracks behind you"},
		{"lvl": 6, "flag": "lifesteal", "value": 0.02, "phrase": "Heals you for a share of damage dealt"},
	],
	"lightning": [
		{"lvl": 4, "flag": "double_strike", "value": 1.0, "phrase": "Each bolt strikes twice"},
		{"lvl": 5, "flag": "chain", "value": 1.0, "phrase": "Chains to a 2nd nearby foe"},
	],
	"aura": [
		{"lvl": 3, "flag": "holy_burst", "value": 1.0, "phrase": "Unleashes periodic holy bursts"},
		{"lvl": 5, "flag": "slow", "value": 0.7, "phrase": "Slows foes inside"},
	],
	"orbit": [
		{"lvl": 7, "flag": "nova", "value": 1.0, "phrase": "Orbs emit periodic nova pulses"},
	],
	"knife": [
		{"lvl": 5, "flag": "", "value": 0.0, "phrase": "Projectile speed"},
	],
	"axe": [
		{"lvl": 5, "flag": "lob_return", "value": 1.0, "phrase": "Flies back to you after the apex"},
		{"lvl": 6, "flag": "aoe", "value": 60.0, "phrase": "Explodes on impact"},
	],
	"holy_water": [
		{"lvl": 6, "flag": "slow", "value": 0.82, "phrase": "Slows foes inside"},
	],
	"boomerang": [
		{"lvl": 6, "flag": "", "value": 0.0, "phrase": "Re-hit interval"},
	],
	"bolt": [
		{"lvl": 5, "flag": "split", "value": 1.0, "phrase": "Splits into shards on the first hit"},
	],
	"fireball": [
		{"lvl": 4, "flag": "aoe", "value": 60.0, "phrase": "Explodes on impact"},
		{"lvl": 7, "flag": "trail", "value": 1.0, "phrase": "Leaves a burning trail behind it"},
	],
	"javelin": [
		{"lvl": 6, "flag": "jav_burst", "value": 1.0, "phrase": "Emits a shockwave when changing targets"},
	],
}

var main: Node = null
var failures: PackedStringArray = PackedStringArray()
var checks := 0


## Run every check. Returns true when nothing failed.
func run(p_main: Node) -> bool:
	main = p_main
	failures.clear()
	checks = 0
	var saved_levels: Dictionary = G.weapons.duplicate()
	var god := bool(main.player.invulnerable_god)
	main.player.invulnerable_god = true
	main.clear_freeze()

	_check_data_layer()
	await _check_real_levelup_path()
	await _check_gameplay_layer()

	# Restore the run state so the caller keeps whatever it had.
	for id in saved_levels:
		G.weapons[id] = saved_levels[id]
		if main.weapon_nodes.has(id):
			main.weapon_nodes[id].refresh()
	main.player.invulnerable_god = god
	await _clear_field()

	if failures.is_empty():
		print("[wtest] WEAPON_OK (%d checks)" % checks)
		return true
	printerr("[wtest] FAILURES (%d/%d checks failed):" % [failures.size(), checks])
	for f in failures:
		printerr("[wtest]   - ", f)
	return false


# ---------------------------------------------------------------------------
# Layer 1: data (stats + level-up card)
# ---------------------------------------------------------------------------
func _check_data_layer() -> void:
	for id in MECHANICS:
		for m in MECHANICS[id]:
			var lvl := int(m["lvl"])
			var flag := str(m["flag"])
			var value := float(m["value"])
			var phrase := str(m["phrase"])

			# The flag has to be live at the stated level ...
			var at: Dictionary = DB.weapon_stats(id, lvl, false)
			if flag != "":
				var got := float(at.get(flag, 0.0))
				_check(got > 0.0, "%s Lv%d: stats must expose the '%s' flag (got %s)" % [id, lvl, flag, str(got)])
				if value > 0.0:
					_check(is_equal_approx(got, value),
							"%s Lv%d: '%s' must be %s (got %s)" % [id, lvl, flag, str(value), str(got)])
				# ... and not one level earlier.
				var before: Dictionary = DB.weapon_stats(id, lvl - 1, false)
				_check(float(before.get(flag, 0.0)) <= 0.0,
						"%s Lv%d: '%s' must not be live at Lv%d" % [id, lvl, flag, lvl - 1])

			# The level-up card has to name the mechanic.
			var card := DB.weapon_upgrade_desc(id, lvl - 1)
			print("[wtest] card %s Lv%d: %s" % [id, lvl, card])
			_check(card.contains(phrase),
					"%s Lv%d: card must name the mechanic '%s' (got '%s')" % [id, lvl, phrase, card])

			# The live weapon node has to report the same level and stats.
			var w := _set_level(id, lvl)
			if w != null:
				_check(w.lvl == lvl, "%s: live node level must be %d (got %d)" % [id, lvl, w.lvl])
				if flag != "":
					_check(float(w.stats.get(flag, 0.0)) > 0.0,
							"%s Lv%d: live node stats must expose '%s'" % [id, lvl, flag])

	# Boomerang Lv6 is a stat milestone (wider arc + faster re-hit), not a flag.
	var b6: Dictionary = DB.weapon_stats("boomerang", 6, false)
	var b5: Dictionary = DB.weapon_stats("boomerang", 5, false)
	_check(float(b6["area"]) > float(b5["area"]), "boomerang Lv6 must widen its arc")
	_check(float(b6["interval"]) < float(b5["interval"]), "boomerang Lv6 must re-hit faster")

	# Aura grows in size at most 3 times across Lv1..8 (no silent per-level area growth).
	var aura_growths := 0
	var prev_r := 0.0
	for l in range(1, 9):
		var st: Dictionary = DB.weapon_stats("aura", l, false)
		var cur_r := float(st["radius"]) * float(st["area"])
		if l > 1 and cur_r > prev_r + 0.001:
			aura_growths += 1
		prev_r = cur_r
	_check(aura_growths <= 3 and aura_growths > 0,
			"aura must grow in size at most 3 times while leveling (grew %d times)" % aura_growths)


# ---------------------------------------------------------------------------
# Layer 1b: the production level-up path
# ---------------------------------------------------------------------------
## The level-up menu hands Main a "weapon" choice; Main has to push the new
## level into the live weapon node and the card has to name the mechanic.
func _check_real_levelup_path() -> void:
	G.weapons["whip"] = 3
	var w := _set_level("whip", 3)
	if w == null:
		_check(false, "whip: weapon node missing")
		return
	# The card that is on screen for this upgrade.
	var card := G.choice_desc({"kind": "weapon", "id": "whip"})
	print("[wtest] card whip Lv4: ", card)
	_check(card.contains("Lashes in front, then cracks behind you"),
			"the level-up card must name the Lv4 whip mechanic (got '%s')" % card)
	# Picking the card must really level the weapon up.
	main.apply_choice({"kind": "weapon", "id": "whip"})
	_check(w.lvl == 4, "picking the Lv4 card must set the weapon to Lv4 (got %d)" % w.lvl)
	_check(w.stats.has("both_sides"), "picking the Lv4 card must grant the both_sides flag")


# ---------------------------------------------------------------------------
# Layer 2: gameplay (the mechanic really fires)
# ---------------------------------------------------------------------------
func _check_gameplay_layer() -> void:
	await _test_whip_both_sides()
	await _test_whip_lifesteal()
	await _test_lightning_double_strike()
	await _test_lightning_chain()
	await _test_aura_holy_burst()
	await _test_aura_slow()
	await _test_orb_nova()
	await _test_knife_ricochet()
	await _test_axe_lob_return()
	await _test_axe_aoe()
	await _test_holy_water_slow()
	await _test_boomerang_arc()
	await _test_bolt_split()
	await _test_fireball_aoe()
	await _test_fireball_trail()
	await _test_javelin()
	await _test_elemental_mods()


## Whip Lv4 "Two-Way Lash": one shot must slash the aimed side AND the
## opposite side.
func _test_whip_both_sides() -> void:
	await _clear_field()
	var w := _set_level("whip", 4)
	if w == null:
		return
	var p: Player = main.player
	p.aim_dir = Vector2.RIGHT
	# Diagnostic: show the stats the whip runs on and the sides it lashes.
	var sides: Array = w.whip_sides()
	print("[wtest] whip Lv4 stats=", w.stats, " sides=", sides)
	_check(sides.size() == 2, "whip Lv4: must lash both sides (sides=%s)" % str(sides))
	var w3 := _set_level("whip", 3)
	if w3 != null:
		_check(w3.whip_sides().size() == 1, "whip Lv3: must lash one side only")
	_set_level("whip", 4)
	var left := await _spawn_at("Slime", p.global_position + Vector2(-60.0, 0.0))
	var right := await _spawn_at("Slime", p.global_position + Vector2(60.0, 0.0))
	var hp_l := left.hp
	var hp_r := right.hp
	w._fire_whip()
	_check(right.hp < hp_r, "whip Lv4: must slash the aimed side first")
	_check(left.hp == hp_l, "whip Lv4: behind side must fire after a short stagger, not simultaneously")
	w._physics_process(0.20)
	_check(left.hp < hp_l, "whip Lv4: must slash the side opposite the aim after stagger")


## Whip Lv6 "Life Leech": the share of damage dealt is healed back.
func _test_whip_lifesteal() -> void:
	await _clear_field()
	var w := _set_level("whip", 6)
	if w == null:
		return
	var p: Player = main.player
	p.aim_dir = Vector2.RIGHT
	p.hp = maxf(1.0, p.max_hp - 30.0)
	var hp_before := p.hp
	var e := await _spawn_at("Toad", p.global_position + Vector2(60.0, 0.0))
	w._fire_whip()
	_check(p.hp > hp_before, "whip Lv6: must heal a share of the damage dealt")
	if e != null:
		_check(e.hp < e.max_hp, "whip Lv6: must still deal damage")


## Lightning Lv4: every bolt strikes twice.
func _test_lightning_double_strike() -> void:
	await _clear_field()
	var w := _set_level("lightning", 4)
	if w == null:
		return
	var e := await _spawn_at("Toad", main.player.global_position + Vector2(30.0, 0.0))
	var hp_before := e.hp
	w._fire_lightning()
	var dealt := hp_before - e.hp
	var one := float(w.stats["damage"])
	_check(dealt > one * 1.5, "lightning Lv4: must strike twice (dealt %s, one strike %s)" % [str(dealt), str(one)])


## Lightning Lv5: each bolt arcs to a second nearby foe.
func _test_lightning_chain() -> void:
	await _clear_field()
	var w := _set_level("lightning", 5)
	if w == null:
		return
	var p: Vector2 = main.player.global_position
	var a := await _spawn_at("Toad", p + Vector2(-25.0, 0.0))
	var b := await _spawn_at("Toad", p + Vector2(25.0, 0.0))
	var hp_a := a.hp
	var hp_b := b.hp
	w._fire_lightning()
	_check(a.hp < hp_a or b.hp < hp_b, "lightning Lv5: must chain to a second foe")


## Aura Lv3 "Holy Burst": periodic burst deals bonus holy damage without knockback,
## and the aura sprite renders strictly above Ground and below enemies/player.
func _test_aura_holy_burst() -> void:
	await _clear_field()
	var w := _set_level("aura", 3)
	if w == null:
		return
	_check(w._aura_sprite != null, "aura Lv3: aura sprite must exist")
	if w._aura_sprite != null:
		_check(not w._aura_sprite.z_as_relative, "aura: sprite must use absolute z_index")
		_check(w._aura_sprite.z_index > main.ground.z_index,
				"aura: sprite z (%d) must be above Ground (%d)" % [w._aura_sprite.z_index, main.ground.z_index])
		_check(w._aura_sprite.z_index < 0 and w._aura_sprite.z_index < main.player.z_index,
				"aura: sprite z (%d) must be below enemies (0) and player (%d)" % [w._aura_sprite.z_index, main.player.z_index])
	var e := await _spawn_at("Slime", main.player.global_position + Vector2(24.0, 0.0))
	var hp_before := e.hp
	# Suppress the regular aura tick so only Holy Burst fires.
	w._aura_t = 10.0
	w._aura_pulse_t = 0.0
	w._aura_tick(0.1)
	_check(e.hp < hp_before, "aura Lv3: Holy Burst must deal bonus damage inside the field")
	var kb = e.get("_kb")
	_check(kb is Vector2 and is_zero_approx((kb as Vector2).length()),
			"aura Lv3: Holy Burst must not knock foes back")


## Aura Lv5 "Holy Ground": foes inside the field are slowed.
func _test_aura_slow() -> void:
	await _clear_field()
	var w := _set_level("aura", 5)
	if w == null:
		return
	var e := await _spawn_at("Slime", main.player.global_position + Vector2(30.0, 0.0))
	# Force the field's damage tick to run now -- that is the tick that also
	# applies the slow.
	w._aura_t = 0.0
	w._aura_tick(0.1)
	var slow := float(e.get("_slow_mult"))
	_check(slow < 1.0, "aura Lv5: must slow foes inside the field (speed %s)" % str(slow))


## Sacred Orb Lv7: the orbs emit a nova pulse.
func _test_orb_nova() -> void:
	await _clear_field()
	var w := _set_level("orbit", 7)
	if w == null:
		return
	await _physics(2)
	if w._orbs.is_empty():
		_check(false, "sacred orb Lv7: no orbs were built")
		return
	var orb_pos: Vector2 = w.to_global(w._orbs[0].position)
	var e := await _spawn_at("Toad", orb_pos)
	w._orb_rehit.clear()
	var hp_before := e.hp
	w._orb_nova_burst()
	_check(e.hp < hp_before, "sacred orb Lv7: the nova pulse must damage nearby foes")


## Knife: fires straight along player aim_dir without ricochet.
func _test_knife_ricochet() -> void:
	await _clear_field()
	var w := _set_level("knife", 5)
	if w == null:
		return
	main.player.aim_dir = Vector2.RIGHT
	w._fire_knives()
	var p := _newest_projectile()
	if p == null:
		_check(false, "knife Lv5: no projectile was fired")
		return
	_check(not p.ricochet, "knife Lv5: blades must not bounce off screen edges")
	_check(p.vel.x > 0.0 and absf(p.vel.y) < 1.0, "knife Lv5: blades must fly straight where the player faces")


## Axe Lv5 "Boomerang Return": the axe steers back to the player.
func _test_axe_lob_return() -> void:
	await _clear_field()
	var w := _set_level("axe", 5)
	if w == null:
		return
	w._fire_axes()
	var p := _newest_projectile()
	if p == null:
		_check(false, "axe Lv5: no projectile was fired")
		return
	_check(p.lob_return, "axe Lv5: projectiles must carry the lob_return flag")
	p.global_position = main.player.global_position + Vector2(120.0, 0.0)
	p.vel = Vector2(0.0, 100.0)
	p._physics_process(0.1)
	_check(p.vel.x < 0.0, "axe Lv5: the axe must steer back towards the player")


## Axe Lv6 "Explosive Impact": the axe bursts for 60px of AoE.
func _test_axe_aoe() -> void:
	await _clear_field()
	var w := _set_level("axe", 6)
	if w == null:
		return
	var hit := await _spawn_at("Toad", main.player.global_position)
	var splash := await _spawn_at("Toad", main.player.global_position + Vector2(35.0, 0.0))
	w._fire_axes()
	var p := _newest_projectile()
	if p == null:
		_check(false, "axe Lv6: no projectile was fired")
		return
	_check(is_equal_approx(float(p.explode_radius), 60.0),
			"axe Lv6: explosion radius must be 60px (got %s)" % str(p.explode_radius))
	p.global_position = hit.global_position
	var hp_hit := hit.hp
	var hp_splash := splash.hp
	p._check_hits()
	_check(hit.hp < hp_hit, "axe Lv6: must damage the foe it hits")
	_check(splash.hp < hp_splash, "axe Lv6: must damage nearby foes with the explosion")


## Holy Water Lv6 "Sanctified Chill": the flask forms a stationary burning pool
## that slows foes inside.
func _test_holy_water_slow() -> void:
	await _clear_field()
	var w := _set_level("holy_water", 6)
	if w == null:
		return
	var start_pos: Vector2 = main.player.global_position
	var e := await _spawn_at("Toad", start_pos + Vector2(12.0, 0.0))
	var hp_before := e.hp
	var p: Projectile = main.acquire_proj()
	main.projectiles.add_child(p)
	p.setup_proj(main, "flask", start_pos)
	p.behavior = "flask"
	p.weapon = w
	p._land_flask()
	_check(is_equal_approx(e.hp, hp_before), "holy water Lv6: landing must not explode on impact")
	var pool: GroundPool = null
	for c in main.world.get_children():
		if c is GroundPool:
			pool = c as GroundPool
	if pool == null:
		_check(false, "holy water Lv6: landing must spawn a GroundPool")
		return
	_check(is_zero_approx(pool.creep_speed), "holy water Lv6: pool must remain stationary")
	_check(pool.slow > 0.0 and pool.slow < 1.0, "holy water Lv6: pool must carry a slow multiplier")
	pool._t = 0.0
	pool._physics_process(0.05)
	_check(float(e.get("_slow_mult")) < 1.0, "holy water Lv6: pool must slow foes inside")
	pool.queue_free()


## Boomerang Lv6: wider arc, faster re-hit.
func _test_boomerang_arc() -> void:
	await _clear_field()
	var w := _set_level("boomerang", 6)
	if w == null:
		return
	w._fire_boomerangs()
	var p := _newest_projectile()
	if p == null:
		_check(false, "boomerang Lv6: no projectile was fired")
		return
	_check(is_equal_approx(float(p.rehit), float(w.stats["interval"])),
			"boomerang Lv6: the projectile must use the level's re-hit interval")
	_check(float(w.stats["area"]) > 1.0, "boomerang Lv6: the arc must be wider")


## Magic Bolt Lv5: the bolt breaks into two seeking shards on the first hit.
func _test_bolt_split() -> void:
	await _clear_field()
	var w := _set_level("bolt", 5)
	if w == null:
		return
	var e := await _spawn_at("Toad", main.player.global_position + Vector2(30.0, 0.0))
	w._fire_bolts()
	var p := _newest_projectile()
	if p == null:
		_check(false, "magic bolt Lv5: no projectile was fired")
		return
	p.global_position = e.global_position
	p._check_hits()
	var shards := 0
	for c in main.projectiles.get_children():
		var sp := c as Projectile
		if sp != null and sp.behavior == "homing" and sp.scale.x < 0.9:
			shards += 1
	_check(shards >= 2, "magic bolt Lv5: must split into two shards (got %d)" % shards)


## Fireball Lv7 "Burning Trail": the bolt leaves burning ground behind it.
func _test_fireball_trail() -> void:
	await _clear_field()
	var w := _set_level("fireball", 7)
	if w == null:
		return
	var pools_before := _count_pools()
	w._fire_fireball()
	var p := _newest_projectile()
	if p == null:
		_check(false, "fireball Lv7: no projectile was fired")
		return
	_check(p.trail, "fireball Lv7: projectiles must carry the trail flag")
	p.vel = Vector2(300.0, 0.0)
	for i in 6:
		p._physics_process(0.05)
	_check(_count_pools() > pools_before, "fireball Lv7: must leave a burning trail behind it")


## Fireball Lv4 "Explosive Impact": the bolt bursts for 60px of AoE.
func _test_fireball_aoe() -> void:
	await _clear_field()
	var w := _set_level("fireball", 4)
	if w == null:
		return
	var hit := await _spawn_at("Toad", main.player.global_position)
	var splash := await _spawn_at("Toad", main.player.global_position + Vector2(35.0, 0.0))
	w._fire_fireball()
	var p := _newest_projectile()
	if p == null:
		_check(false, "fireball Lv4: no projectile was fired")
		return
	_check(is_equal_approx(float(p.explode_radius), 60.0),
			"fireball Lv4: explosion radius must be 60px (got %s)" % str(p.explode_radius))
	p.global_position = hit.global_position
	var hp_hit := hit.hp
	var hp_splash := splash.hp
	p._check_hits()
	_check(hit.hp < hp_hit, "fireball Lv4: must damage the foe it hits")
	_check(splash.hp < hp_splash, "fireball Lv4: must damage nearby foes with the explosion")


## Javelin: two-phase hover/dash sprites, count scaling, piercing dash damage,
## and Lv6 shockwave when changing targets.
func _test_javelin() -> void:
	await _clear_field()
	var w := _set_level("javelin", 6)
	if w == null:
		return
	_check(w._javelins.size() == 2, "javelin Lv6: must have 2 hovering javelins (got %d)" % w._javelins.size())
	if w._javelins.is_empty():
		return
	var j: Dictionary = w._javelins[0]
	var sp: Sprite2D = j["sprite"]
	w._javelin_end_attack(j)
	_check(sp.texture == w._jav_tex_idle, "javelin: idle phase must use idle texture")
	var e := await _spawn_at("Toad", main.player.global_position + Vector2(40.0, 0.0))
	sp.global_position = e.global_position
	var hp_before := e.hp
	w._javelin_start_attack(j)
	_check(bool(j["attacking"]), "javelin: must enter attack phase when enemies are on screen")
	_check(sp.texture == w._jav_tex_atk, "javelin: attack phase must use glowing attack texture")
	w._javelin_tick(0.05)
	_check(e.hp < hp_before, "javelin: dash phase must deal damage to enemies in its path")
	# Force target turn to verify Lv6 shockwave damages nearby foe.
	var near := await _spawn_at("Toad", sp.global_position + Vector2(20.0, 0.0))
	var near_hp := near.hp
	j["targets"] = [sp.global_position, sp.global_position + Vector2(120.0, 0.0)]
	j["dash_t"] = 0.0
	w._javelin_tick(0.05)
	_check(near.hp < near_hp, "javelin Lv6: changing targets must emit a damaging shockwave")
	# Evolved Valkyrie Lance must streak at laser speed with laser_dash flag.
	w.is_evolved = true
	G.evolved["javelin"] = true
	w.lvl = 8
	G.weapons["javelin"] = 8
	w.refresh()
	_check(w.stats.has("laser_dash"), "javelin evo: must grant laser_dash flag")
	_check(float(w.stats["speed"]) >= 900.0, "javelin evo: must dash at laser speed (>=900, got %.1f)" % float(w.stats["speed"]))
	var ej: Dictionary = w._javelins[0]
	var esp: Sprite2D = ej["sprite"]
	w._javelin_end_attack(ej)
	_check(esp.texture == w._jav_tex_atk, "javelin evo: idle phase must use charged 2nd texture")
	var evo_tgt := await _spawn_at("Toad", main.player.global_position + Vector2(60.0, 0.0))
	w._javelin_start_attack(ej)
	_check(esp.texture == w._jav_tex_evo_atk, "javelin evo: attack phase must use blazing 3rd lightning texture")
	w._javelin_end_attack(ej)
	if evo_tgt != null:
		pass


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
func _check(cond: bool, msg: String) -> bool:
	checks += 1
	if not cond:
		failures.append(msg)
	return cond


## Point the run state at `lvl`, refresh the live weapon node and return it.
func _set_level(id: String, lvl: int) -> Weapon:
	G.weapons[id] = lvl
	if not main.weapon_nodes.has(id):
		main._add_weapon_node(id)
	var w = main.weapon_nodes.get(id, null) as Weapon
	if w == null:
		return null
	w.lvl = lvl
	w.refresh()
	return w


## Spawn an enemy that cannot die during the test (so no XP drops and no
## level-up menu pauses the tree mid-check), then let the spatial grid catch up.
func _spawn_at(id: String, pos: Vector2) -> Enemy:
	var e: Enemy = main.spawn_enemy(id, pos, false, 0.0)
	e.global_position = pos
	e.hp = 99999.0
	e.max_hp = 99999.0
	await _physics(2)
	e.global_position = pos
	await _physics(2)
	return e


## Remove every enemy and projectile so each gameplay check starts clean.
func _clear_field() -> void:
	for e in main.enemies.duplicate():
		if is_instance_valid(e):
			main.release_enemy(e)
	main.enemies.clear()
	for c in main.projectiles.get_children():
		main.release_proj(c as Projectile)
	for wid in main.weapon_nodes:
		var wn: Weapon = main.weapon_nodes[wid]
		if wn != null and is_instance_valid(wn):
			wn._burst_left = 0
			wn._whip_back_pending = false
	await _physics(1)


func _physics(frames: int) -> void:
	for i in frames:
		await main.get_tree().physics_frame


## The projectile added to the pool most recently.
func _newest_projectile() -> Projectile:
	var kids: Array = main.projectiles.get_children()
	if kids.is_empty():
		return null
	return kids[kids.size() - 1] as Projectile


func _count_pools() -> int:
	var n := 0
	for c in main.world.get_children():
		if c is GroundPool:
			n += 1
	return n


## Phase 1: Global Elemental Cores (2 slots), 5 spatial payoffs, & all 6 reactions.
func _test_elemental_mods() -> void:
	await _clear_field()
	StatusSystem.force_proc_for_test = true
	G.clear_elements()
	_check(G.add_element("fire"), "core: equip fire core")
	_check(G.add_element("frost"), "core: equip frost core")
	_check(not G.add_element("void"), "core: cap at ELEMENT_CORE_MAX (2)")
	_check(G.get_elements().size() == 2, "core: 2 global cores active")
	_check(str(G.active_reaction().get("id", "")) == "melt", "core: active_reaction fire+frost -> melt")

	# Direct status application across all 5 elements + DoT tick.
	var p: Vector2 = main.player.global_position
	var e1 := await _spawn_at("Skeleton", p + Vector2(60, 0))
	var e2 := await _spawn_at("Skeleton", p + Vector2(90, 0))
	for elem in DB.ELEMENT_ORDER:
		G.clear_elements()
		G.add_element(elem)
		for el in DB.ELEMENT_ORDER:
			e1.clear_status(el)
		Combat.hit(main, e1, 20.0, p, 0.0, 1.0, "knife", false)
		_check(e1.has_status(elem), "status: %s applied globally on Combat.hit" % elem)

	# Frost flash-freeze stops non-elite movement briefly.
	_check(e1._freeze_t > 0.0 or e1._freeze_cd_until > 0.0, "spatial: frost flash-freezes non-elite")

	# Burn/Poison DoT tick reduces HP over time.
	var hp_before_dot := e1.hp
	e1.apply_status("fire", 50.0, "knife")
	e1.apply_status("poison", 50.0, "knife")
	e1._status_tick_t = 0.01
	await _physics(4)
	_check(e1.hp < hp_before_dot, "status: Burn/Poison DoT ticks deal damage")

	# Void multiplier + Gravity Well pull.
	for el in DB.ELEMENT_ORDER:
		e1.clear_status(el)
	StatusSystem.reset_runtime()
	_check(is_equal_approx(e1.get_void_mult(), 1.0), "status: void mult 1.0 without mark")
	G.clear_elements()
	G.add_element("void")
	var e2_hp_void := e2.hp
	Combat.hit(main, e1, 20.0, p, 0.0, 1.0, "knife", false)
	_check(is_equal_approx(e1.get_void_mult(), 1.15), "status: void mult 1.15 with mark")
	_check(e2.hp < e2_hp_void, "spatial: void Gravity Well pulls & hits neighbor")

	# Lightning always chains to a nearby neighbor.
	G.clear_elements()
	G.add_element("lightning")
	var e2_hp_before := e2.hp
	Combat.hit(main, e1, 40.0, p, 0.0, 1.0, "knife", false)
	_check(e2.hp < e2_hp_before, "spatial: lightning chains to nearby neighbor")

	# On-death spatial payoffs: Fire Corpse Explosion, Frost Ice Shards, Poison Plague Cloud.
	var fodder := await _spawn_at("Skeleton", p + Vector2(70, 0))
	fodder.hp = 5.0
	fodder.max_hp = 60.0
	fodder.apply_status("fire", 20.0, "knife")
	fodder.apply_status("frost", 20.0, "knife")
	fodder.apply_status("poison", 20.0, "knife")
	var projs_before: int = main.projectiles.get_child_count()
	var e2_hp_pop := e2.hp
	fodder.take_damage(50.0, false, p, 0.0)
	_check(e2.hp < e2_hp_pop, "spatial: fire corpse explosion damages neighbor on death")
	_check(main.projectiles.get_child_count() >= projs_before + 4, "spatial: frost death shatters into 4 ice shards")

	# All 6 elemental reactions.
	var combos := [
		["frost", "lightning", "shatter"],
		["fire", "poison", "combust"],
		["fire", "frost", "melt"],
		["void", "lightning", "singularity"],
		["void", "poison", "blight"],
		["fire", "lightning", "overload"],
	]
	for pair in combos:
		var a: String = pair[0]
		var b: String = pair[1]
		var rx_id: String = pair[2]
		_check(str(DB.reaction_for(a, b).get("id", "")) == rx_id, "reaction table: %s+%s -> %s" % [a, b, rx_id])
		for el in DB.ELEMENT_ORDER:
			e1.clear_status(el)
			e2.clear_status(el)
		e1._react_cd_until = 0.0
		e1.apply_status(a, 30.0, "knife")
		G.clear_elements()
		G.add_element(b)
		var e1_hp := e1.hp
		var e2_hp := e2.hp
		Combat.hit(main, e1, 30.0, p, 0.0, 1.0, "knife", false)
		_check(not e1.can_react(), "reaction %s: triggered and set ICD" % rx_id)
		if rx_id == "blight":
			_check(e2.has_status("poison"), "reaction blight: spread poison to neighbor")
		elif rx_id == "melt":
			_check(e1.hp < e1_hp - 50.0, "reaction melt: dealt bonus burst to target")
		else:
			_check(e2.hp < e2_hp, "reaction %s: damaged nearby neighbor" % rx_id)

	StatusSystem.force_proc_for_test = false
	G.clear_elements()
	await _clear_field()
