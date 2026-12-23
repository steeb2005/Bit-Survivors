class_name SpriteLib
## Builds and caches SpriteFrames / AtlasTextures from the Survivors Starter Kit
## sheets at runtime (character sheets are row-per-animation; strips are horizontal).

static var _frames_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


## Character sheet: one animation per row (rows in the given order).
## Auto-detects cell width & height from the sheet dimensions so higher-res
## sheets (e.g. 24x24 enemies, 48x48 or 56x48 bosses) slice at native pixel detail.
static func character_frames(cache_key: String, path: String, cell: int, anims: Array) -> SpriteFrames:
	var key := "char:" + cache_key
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var max_cols := 1
	for a in anims:
		max_cols = maxi(max_cols, int(a["frames"]))
	var cw := cell
	var ch := cell
	if tex != null and anims.size() > 0:
		var det_w := int(tex.get_width() / max_cols)
		var det_h := int(tex.get_height() / anims.size())
		if det_w >= 8 and det_h >= 8:
			cw = det_w
			ch = det_h
	for row_i in anims.size():
		var a: Dictionary = anims[row_i]
		var anim_name: String = a["anim"]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(a["fps"]))
		sf.set_animation_loop(anim_name, bool(a.get("loop", true)))
		for f in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(f * cw, row_i * ch, cw, ch)
			at.filter_clip = true
			sf.add_frame(anim_name, at)
	_frames_cache[key] = sf
	return sf


## Horizontal strip sheet.
static func strip_frames(cache_key: String, path: String, cw: int, ch: int, frames: int, fps: float, loop := true) -> SpriteFrames:
	var key := "strip:" + cache_key
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("fx")
	sf.set_animation_speed("fx", fps)
	sf.set_animation_loop("fx", loop)
	var cols := maxi(1, int(tex.get_width() / cw))
	for f in frames:
		var at := AtlasTexture.new()
		at.atlas = tex
		var col := f % cols
		var row := int(f / cols)
		at.region = Rect2(col * cw, row * ch, cw, ch)
		at.filter_clip = true
		sf.add_frame("fx", at)
	_frames_cache[key] = sf
	return sf


## Frame 0 of a strip as a static texture (title screen previews etc.).
static func strip_first_frame(path: String, cw: int, ch: int) -> AtlasTexture:
	var tex: Texture2D = load(path)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, cw, ch)
	at.filter_clip = true
	return at


## Icon from Icons_All_16px.png by flat index (0..9 row 0, 10..19 row 1).
## Kept for callers that only have an index; the UI uses icon_texture(id) below.
static func icon(index: int) -> AtlasTexture:
	if _icon_cache.has(index):
		return _icon_cache[index]
	var tex: Texture2D = load(DB.ICON_SHEET)
	var at := AtlasTexture.new()
	at.atlas = tex
	var col := index % 10
	var row := index / 10
	at.region = Rect2(col * 16, row * 16, 16, 16)
	_icon_cache[index] = at
	return at


## Single texture PNG (nearest-filtered by the project's canvas default).
## Cached by path (including missing paths as null so Web exports never re-probe
## the virtual filesystem for absent emission/glow textures).
static func icon_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


## Semantic alias for general cached textures (tiles, props, cave decals/glows).
static func texture(path: String) -> Texture2D:
	return icon_texture(path)


static func is_texture_cached(path: String) -> bool:
	return _tex_cache.has(path)


## Dedicated icon for a weapon id (optional evolved icon when available).
static func weapon_icon(id: String, evolved := false) -> Texture2D:
	return icon_texture(DB.weapon_icon_path(id, evolved))


## Dedicated icon for a passive id.
static func passive_icon(id: String) -> Texture2D:
	return icon_texture(DB.passive_icon_path(id))


## Dedicated vortex icon for a Global Elemental Core id.
static func element_icon(id: String) -> Texture2D:
	return icon_texture(DB.element_icon_path(id))


## Dedicated sprite texture for a World Shrine id.
static func shrine_texture(id: String) -> Texture2D:
	return icon_texture(DB.shrine_sprite_path(id))


## Dedicated sprite texture for a biome-specific Gauntlet Monolith.
static func monolith_texture(map_id: String) -> Texture2D:
	return icon_texture(DB.monolith_sprite_path(map_id))


## Preload shrine, monolith & elemental core textures at run start so spawning
## never causes a synchronous disk-load hitch mid-gameplay.
static func prewarm_shrines() -> void:
	for sid in DB.SHRINE_ORDER:
		shrine_texture(sid)
	for mid in DB.MAP_ORDER:
		monolith_texture(mid)
	for eid in DB.ELEMENT_ORDER:
		element_icon(eid)


static func hero_frames(id: String) -> SpriteFrames:
	return character_frames("hero_" + id, DB.hero_sheet_path(id), DB.HERO_CELL, DB.HERO_ANIMS)


static func enemy_frames(id: String) -> SpriteFrames:
	var anims: Array = DB.ENEMY_ANIMS
	if id == "Alpha_Goblin":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 10, "loop": false}]
	elif id == "Elder_Stag":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Blood_Acolyte":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Dread_Knight":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 10, "loop": false}]
	elif id == "Frost_Warchief":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 10, "loop": false}]
	elif id == "Glacier_Brute":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Anubis_Guard":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 10, "loop": false}]
	elif id == "Scarab_Champion":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Geode_Shell":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Prism_Sentinel":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Brimstone_Behemoth":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 9, "loop": false}]
	elif id == "Hellfire_Executioner":
		anims = DB.ENEMY_ANIMS + [{"anim": "Attack", "frames": 6, "fps": 10, "loop": false}]
	return character_frames("enemy_" + id, DB.enemy_sheet_path(id), DB.ENEMY_CELL, anims)


static func boss_frames(id: String) -> SpriteFrames:
	var anims: Array = DB.BOSS_ANIMS
	if id == "Crystal_Crab" or id == "Sylvan_Hydra":
		anims = DB.BOSS_ANIMS + [{"anim": "Jump", "frames": 4, "fps": 8, "loop": false}]
	elif id == "Cerberus":
		anims = [
			{"anim": "Move", "frames": 4, "fps": 8, "loop": true},
			{"anim": "Charge", "frames": 4, "fps": 10, "loop": true},
			{"anim": "Attack", "frames": 4, "fps": 8, "loop": false},
			{"anim": "Hit", "frames": 2, "fps": 12, "loop": false},
			{"anim": "Death", "frames": 8, "fps": 10, "loop": false},
		]
	elif id == "Frost_Wyrm" or id == "Wendigo":
		anims = [
			{"anim": "Move", "frames": 4, "fps": 4, "loop": true},
			{"anim": "Attack", "frames": 4, "fps": 8, "loop": false},
			{"anim": "Hit", "frames": 2, "fps": 12, "loop": false},
			{"anim": "Death", "frames": 8, "fps": 12, "loop": false},
		]
	return character_frames("boss_" + id, DB.boss_sheet_path(id), DB.BOSS_CELL, anims)
