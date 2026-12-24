extends Node
## Lightweight audio manager. Autoloaded as "Audio".
## Missing files are skipped with a single warning so placeholder gaps never crash.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_SIZE := 10
## Sounds not recorded yet: played with the nearest one we have.
const STAND_IN := {}

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _warned := {}
var _takes := {}                     ## sound name -> its takes (name_1.ogg, name_2.ogg ...)
var _last := {}
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _river: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	add_child(_ambience)
	_river = AudioStreamPlayer.new()
	add_child(_river)
	apply_volumes.call_deferred()


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	elif not _warned.has(path):
		_warned[path] = true
		push_warning("Audio missing: " + path)
	_cache[path] = s
	return s


## A take of the sound: recorded ones come in several versions.
func _pick(sound_name: String) -> AudioStream:
	if not _takes.has(sound_name):
		var list: Array[AudioStream] = []
		while ResourceLoader.exists("%s%s_%d.ogg" % [SFX_DIR, sound_name, list.size() + 1]):
			list.append(load("%s%s_%d.ogg" % [SFX_DIR, sound_name, list.size() + 1]))
		_takes[sound_name] = list
	var takes: Array[AudioStream] = _takes[sound_name]
	if takes.is_empty():
		return _load(SFX_DIR + String(STAND_IN.get(sound_name, sound_name)) + ".wav")
	var i := randi() % takes.size()
	if takes.size() > 1 and i == _last.get(sound_name, -1):
		i = (i + 1) % takes.size()
	_last[sound_name] = i
	return takes[i]


func sfx(sound_name: String, pitch_jitter := 0.08, volume_db := 0.0, pitch := 1.0) -> void:
	var s := _pick(sound_name)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db + linear_to_db(maxf(Game.settings.sfx_volume, 0.001))
	p.play()


func play_music(track: String) -> void:
	_play_loop(_music, MUSIC_DIR + track + ".ogg", Game.settings.music_volume, -6.0)


func play_ambience(track: String) -> void:
	_play_loop(_ambience, MUSIC_DIR + track + ".ogg", Game.settings.sfx_volume, -10.0)


func stop_all_loops() -> void:
	_music.stop()
	_ambience.stop()
	_river.stop()


## Running water, louder the closer the camera is to it (0 = out of earshot).
func near_river(k: float) -> void:
	if k <= 0.01:
		if _river.playing:
			_river.stop()
		return
	if not _river.playing:
		_play_loop(_river, MUSIC_DIR + "river.ogg", Game.settings.sfx_volume, -40.0)
	_river.volume_db = linear_to_db(k * k * 0.35 * maxf(Game.settings.sfx_volume, 0.001))


func _play_loop(player: AudioStreamPlayer, path: String, vol: float, base_db: float) -> void:
	var s := _load(path)
	if s == null:
		return
	if player.stream == s and player.playing:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	player.stream = s
	player.volume_db = base_db + linear_to_db(maxf(vol, 0.001))
	player.play()


func apply_volumes() -> void:
	if _music:
		_music.volume_db = -6.0 + linear_to_db(maxf(Game.settings.music_volume, 0.001))
	if _ambience:
		_ambience.volume_db = -10.0 + linear_to_db(maxf(Game.settings.sfx_volume, 0.001))
