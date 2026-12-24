extends Node
## Autoload "Sfx" — sound effects + looping music, generated WAVs in res://audio.
## process_mode ALWAYS so UI sounds work while the tree is paused.

const SFX := {
	"shoot": "res://audio/sfx/shoot.wav",
	"shoot_fire": "res://audio/sfx/shoot_fire.wav",
	"axe": "res://audio/sfx/axe.wav",
	"whip": "res://audio/sfx/whip.wav",
	"holy": "res://audio/sfx/holy.wav",
	"bolt": "res://audio/sfx/bolt.wav",
	"lightning": "res://audio/sfx/lightning.wav",
	"hit": "res://audio/sfx/hit.wav",
	"die": "res://audio/sfx/die.wav",
	"hurt": "res://audio/sfx/hurt.wav",
	"xp": "res://audio/sfx/xp.wav",
	"coin": "res://audio/sfx/coin.wav",
	"heart": "res://audio/sfx/heart.wav",
	"magnet": "res://audio/sfx/magnet.wav",
	"bomb": "res://audio/sfx/bomb.wav",
	"clock": "res://audio/sfx/clock.wav",
	"chest": "res://audio/sfx/chest.wav",
	"levelup": "res://audio/sfx/levelup.wav",
	"boss_roar": "res://audio/sfx/boss_roar.wav",
	"crash_land": "res://audio/sfx/crash_land.wav",
	"freeze": "res://audio/sfx/freeze.wav",
	"win": "res://audio/sfx/win.wav",
	"lose": "res://audio/sfx/lose.wav",
	"click": "res://audio/sfx/click.wav",
	"elite_lunge": "res://audio/sfx/elite_lunge.wav",
	"elite_stomp": "res://audio/sfx/elite_stomp.wav",
	"elite_blood_pulse": "res://audio/sfx/elite_blood_pulse.wav",
	"elite_slash": "res://audio/sfx/elite_slash.wav",
	"elite_ice_volley": "res://audio/sfx/elite_ice_volley.wav",
	"elite_ice_quake": "res://audio/sfx/elite_ice_quake.wav",
	"elite_bolt": "res://audio/sfx/elite_bolt.wav",
	"elite_venom": "res://audio/sfx/elite_venom.wav",
	"elite_prism_beam": "res://audio/sfx/elite_prism_beam.wav",
	"elite_chain_flail": "res://audio/sfx/elite_chain_flail.wav",
}
const MUSIC := {
	"main": "res://audio/music/main.wav",
	"boss": "res://audio/music/boss.ogg",
	"grasslands": "res://audio/music/grasslands.ogg",
	"dungeon": "res://audio/music/dungeon.ogg",
	"frozen_wastes": "res://audio/music/frozen_wastes.ogg",
	"scorched_sands": "res://audio/music/scorched_sands.ogg",
	"crystal_caves": "res://audio/music/crystal_caves.ogg",
	"the_pyre": "res://audio/music/the_pyre.ogg",
}
## Map id -> music entry. Every arena has its own track; the title and
## map-select screens stay silent, so music only starts once a map is chosen.
const MAP_MUSIC := {
	"Grass": "grasslands",
	"Dungeon": "dungeon",
	"Snow": "frozen_wastes",
	"Sand": "scorched_sands",
	"CrystalCaves": "crystal_caves",
	"Hell": "the_pyre",
}
const FALLBACK_MAP_MUSIC := "grasslands"
const POOL_SIZE := 14
const SAME_SFX_MIN_INTERVAL := 0.035

var _streams := {}
var _music_streams := {}
var _players: Array = []
var _next := 0
var _last_played := {}    # name -> msec
var _music_player: AudioStreamPlayer
var _music_fade: AudioStreamPlayer
var current_music := ""
var music_on := true
var sfx_on := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_on = G.music_on
	sfx_on = G.sfx_on
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Master"
	_music_player.volume_db = -9.0
	add_child(_music_player)
	_music_fade = AudioStreamPlayer.new()
	_music_fade.bus = &"Master"
	_music_fade.volume_db = -9.0
	add_child(_music_fade)
	for key in SFX:
		var path: String = SFX[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)


func _music_db() -> float:
	if G.music_vol <= 0.001:
		return -80.0
	return -9.0 + linear_to_db(G.music_vol)


func play(sfx_name: String, volume_db := 0.0, pitch_jitter := 0.06) -> void:
	if not sfx_on or G.sfx_vol <= 0.001 or not _streams.has(sfx_name):
		return
	var now := Time.get_ticks_msec()
	if _last_played.has(sfx_name) and now - int(_last_played[sfx_name]) < int(SAME_SFX_MIN_INTERVAL * 1000.0):
		return
	_last_played[sfx_name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _streams[sfx_name]
	p.volume_db = -8.0 + volume_db + linear_to_db(G.sfx_vol)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func music(music_name: String) -> void:
	if current_music == music_name:
		return
	if not music_on or not MUSIC.has(music_name):
		current_music = music_name if MUSIC.has(music_name) else ""
		if not MUSIC.has(music_name):
			_music_player.stop()
			_music_fade.stop()
		return
	current_music = music_name
	var stream: AudioStream = _get_music_stream(music_name)
	if stream == null:
		current_music = ""
		return
	# Quick crossfade between the two players.
	var incoming := _music_fade if _music_player.playing else _music_player
	var outgoing := _music_player if incoming == _music_fade else _music_fade
	outgoing.stop()
	incoming.stream = stream
	incoming.volume_db = -30.0
	incoming.play()
	var tw := create_tween()
	tw.tween_property(incoming, "volume_db", _music_db(), 0.8)


## Music entry for a map id (falls back to the grasslands track for unknown
## ids, e.g. a direct launch without a map pick).
func map_music(map_id: String) -> String:
	return str(MAP_MUSIC.get(map_id, FALLBACK_MAP_MUSIC))


## Starts the track that belongs to `map_id`.
func music_for_map(map_id: String) -> void:
	music(map_music(map_id))


## Loads and caches the music stream for `map_id` without playing it yet.
func prewarm_music(map_id: String) -> void:
	prewarm_music_name(map_music(map_id))


func prewarm_music_name(music_name: String) -> void:
	if not music_on or not MUSIC.has(music_name):
		return
	_get_music_stream(music_name)


func is_music_cached(map_id: String) -> bool:
	return _music_streams.has(map_music(map_id))


func is_music_name_cached(music_name: String) -> bool:
	return _music_streams.has(music_name)


func _get_music_stream(music_name: String) -> AudioStream:
	if not MUSIC.has(music_name):
		return null
	if _music_streams.has(music_name):
		return _music_streams[music_name]
	var path: String = MUSIC[music_name]
	var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if stream != null:
		_enable_loop(stream)
		_music_streams[music_name] = stream
	return stream


## Music resources are cached, so looping has to be configured on the stream
## itself. WAV loops need an explicit end frame, OGG loops a single flag.
func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.data.size() / 2  # 16-bit mono: 2 bytes per frame
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


func stop_music() -> void:
	current_music = ""
	_music_player.stop()
	_music_fade.stop()


func set_music_enabled(on: bool) -> void:
	music_on = on
	G.music_on = on
	G._save()
	if not on:
		_music_player.stop()
		_music_fade.stop()
	elif current_music != "":
		var m := current_music
		current_music = ""
		music(m)


func set_sfx_enabled(on: bool) -> void:
	sfx_on = on
	G.sfx_on = on
	G._save()


func set_music_volume(v: float) -> void:
	G.music_vol = clampf(v, 0.0, 1.0)
	G._save()
	var db := _music_db()
	if _music_player.playing:
		_music_player.volume_db = db
	if _music_fade.playing:
		_music_fade.volume_db = db


func set_sfx_volume(v: float) -> void:
	G.sfx_vol = clampf(v, 0.0, 1.0)
	G._save()
