extends Node
## Lightweight audio manager. Autoloaded as "Audio".
## Missing files are skipped with a single warning so placeholder gaps never crash.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_SIZE := 10
## Sounds not recorded yet: played with the nearest one we have.
const STAND_IN := {}
## The pieces (tools/audio_pipeline/build_music.py). Those listed with true have
## a second layer, <name>_fight.ogg, that joins when blades are out.
const PIECES := {"mewar": false, "ghati": true, "dawn": true, "varsha": true, "raat": true, "sanjh": true, "duel": true, "farewell": false, "virasat": true}
const UNDER := {"virasat": "farewell"}        ## the son's battle: his father's tune, with a battle layer of its own
## What the older 2D missions ask for, and what they get now.
const OLD_NAMES := {"gogunda_theme": "mewar", "ride_theme": "ghati", "battle_theme": "ghati", "boss_theme": "duel",
	"night_theme": "farewell", "jhansi_theme": "dawn", "assam_theme": "dawn", "sahyadri_theme": "ghati"}
const MUSIC_DB := -4.0
const SFX_DB := -3.0                ## room for a dozen blades at once; at full level the mix clipped
const FADE_IN := 2.2
const FADE_OUT := 1.8
const FIGHT_RISE := 1.4             ## seconds for the battle layer to come in,
const FIGHT_FALL := 5.0             ## and to die away

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _warned := {}
var _takes := {}                     ## sound name -> its takes (name_1.ogg, name_2.ogg ...)
var _last := {}
var piece := ""                      ## what is playing
var _decks: Array = []               ## [{base, fight, gain, up}] two, so that one piece can fade into the next
var _deck := 0
var _want := 0.0                     ## how much of the battle layer is called for
var _heat := 0.0                     ## and how much is heard
var _ambience: AudioStreamPlayer
var _river: AudioStreamPlayer


func _ready() -> void:
	var lim := AudioEffectHardLimiter.new()       # nothing leaves the game distorted
	lim.ceiling_db = -1.5
	lim.release = 0.15
	AudioServer.add_bus_effect(0, lim)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var d := {"base": AudioStreamPlayer.new(), "fight": AudioStreamPlayer.new(), "name": "", "gain": 0.0, "up": false}
		add_child(d.base)
		add_child(d.fight)
		_decks.append(d)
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
	p.volume_db = SFX_DB + volume_db + linear_to_db(maxf(Game.settings.sfx_volume, 0.001))
	p.play()


## Changes the music: the piece that is playing dies away under the new one.
func play_music(track: String) -> void:
	track = OLD_NAMES.get(track, track)
	if track == piece:
		return
	if _decks[_deck].name == track and _decks[_deck].base.playing:
		_decks[_deck].up = true       # still dying away, as from the menu to the map: it comes back
		piece = track
		return
	var s := _load(MUSIC_DIR + str(UNDER.get(track, track)) + ".ogg")
	if s == null:
		return
	piece = track
	_want = 0.0
	_heat = 0.0
	_decks[_deck].up = false
	_deck = 1 - _deck
	var d: Dictionary = _decks[_deck]
	d.name = track
	d.gain = 0.0
	d.up = true
	d.base.stream = s
	d.fight.stop()
	d.fight.stream = _load(MUSIC_DIR + track + "_fight.ogg") if PIECES.get(track, false) else null
	for p: AudioStreamPlayer in [d.base, d.fight]:
		if p.stream is AudioStreamOggVorbis:
			(p.stream as AudioStreamOggVorbis).loop = true
	_mix(0.0)
	d.base.play()                     # both in the same frame, so the layers keep step
	if d.fight.stream:
		d.fight.play()


## How hard the fighting is, 0 to 1: the battle layer follows it, slowly.
func tension(k: float) -> void:
	_want = clampf(k, 0.0, 1.0)


func _process(delta: float) -> void:
	# Godot 4.5.2 throws a player's old volume away two frames after it was changed,
	# even if the sound thread is still reading it: the game closes, rarely, with
	# signal 11 (godotengine/godot#124217). Whoever gets this lock has waited for
	# the sound thread to finish the piece it is on, so nothing old is in use.
	AudioServer.lock()
	AudioServer.unlock()
	_mix(delta)


## Every change of volume is a chance for the fault above: none without need.
func _loud(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) > 0.05:
		p.volume_db = db


## A man speaks: the music steps back for so long.
func hush(sec: float) -> void:
	_hushed = maxf(_hushed, sec)


var _hushed := 0.0
var _under := 1.0


func _mix(delta: float) -> void:
	_hushed -= delta
	_under = move_toward(_under, 0.5 if _hushed > 0.0 else 1.0, delta * 2.5)
	_heat = move_toward(_heat, _want, delta / (FIGHT_RISE if _want > _heat else FIGHT_FALL))
	for d in _decks:
		if not d.base.playing and not d.up:
			continue
		d.gain = move_toward(d.gain, 1.0 if d.up else 0.0, delta / (FADE_IN if d.up else FADE_OUT))
		if d.gain <= 0.0 and not d.up:
			d.base.stop()
			d.fight.stop()
			continue
		var k: float = sqrt(d.gain) * _under * Game.settings.music_volume
		_loud(d.base, MUSIC_DB + linear_to_db(maxf(k * (1.0 - 0.2 * _heat), 0.0001)))
		if d.up or not d.fight.playing:
			_loud(d.fight, MUSIC_DB + linear_to_db(maxf(k * _heat, 0.0001)))
		else:
			_loud(d.fight, minf(d.fight.volume_db, MUSIC_DB + linear_to_db(maxf(k, 0.0001))))


func play_ambience(track: String) -> void:
	_play_loop(_ambience, MUSIC_DIR + track + ".ogg", Game.settings.sfx_volume, -10.0)


func stop_all_loops() -> void:
	piece = ""
	_want = 0.0
	for d in _decks:
		d.up = false                 # the music dies away by itself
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
	_loud(_river, linear_to_db(k * k * 0.35 * maxf(Game.settings.sfx_volume, 0.001)))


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
	_mix(0.0)
	if _ambience:
		_ambience.volume_db = -10.0 + linear_to_db(maxf(Game.settings.sfx_volume, 0.001))
