extends Node
## The music: every piece is there, its two layers are the same length and keep
## step, the battle layer comes and goes with the fighting, and one piece fades
## into the next. It says nothing about how it sounds: that needs ears.
## Run: godot --headless --path . --fixed-fps 60 res://tests/music_test.tscn

var _ok := 0
var _bad := 0


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func fight_db() -> float:
	return Audio._decks[Audio._deck].fight.volume_db


func _ready() -> void:
	for n in Audio.PIECES:
		var s: AudioStream = load(Audio.MUSIC_DIR + str(Audio.UNDER.get(n, n)) + ".ogg")
		check(n + " is long enough not to wear", s != null and s.get_length() > 75.0, "%.0f s" % s.get_length())
		if Audio.PIECES[n]:
			var f: AudioStream = load(Audio.MUSIC_DIR + n + "_fight.ogg")
			check(n + " has two layers of one length", f != null and absf(f.get_length() - s.get_length()) < 0.001)
	for n in Audio.OLD_NAMES:
		check("the old " + n + " is gone, and replaced", not ResourceLoader.exists(Audio.MUSIC_DIR + n + ".ogg") and Audio.PIECES.has(Audio.OLD_NAMES[n]))

	Audio.play_music("ghati")
	await frames(200)
	var d: Dictionary = Audio._decks[Audio._deck]
	check("it plays, with the drums silent", Audio.piece == "ghati" and d.base.playing and d.fight.playing and fight_db() < -60.0, "%.0f dB" % fight_db())
	check("the layers keep step", absf(d.base.get_playback_position() - d.fight.get_playback_position()) < 0.05)
	Audio.tension(1.0)
	await frames(100)
	check("the drums come in with the fighting", fight_db() > d.base.volume_db)
	Audio.tension(0.0)
	await frames(60)
	check("they do not stop dead", fight_db() > -30.0)
	await frames(260)
	check("but they do die away", fight_db() < -60.0)

	Audio.play_music("duel")
	await frames(20)
	var old: Dictionary = Audio._decks[1 - Audio._deck]
	check("one piece fades into the next", old.base.playing and Audio._decks[Audio._deck].base.playing)
	await frames(160)
	check("and is then stopped", not old.base.playing)
	Audio.play_music("mewar")
	await frames(150)
	var at: float = Audio._decks[Audio._deck].base.get_playback_position()
	Audio.stop_all_loops()
	await frames(10)
	Audio.play_music("mewar")
	await frames(10)
	check("from the menu to the map it goes on, not back to the start", Audio._decks[Audio._deck].base.playing and Audio._decks[Audio._deck].base.get_playback_position() >= at and Audio.piece == "mewar")
	Game.settings.music_volume = 0.0
	await frames(3)
	check("the slider turns it off", Audio._decks[Audio._deck].base.volume_db < -70.0)
	Game.settings.music_volume = 0.7

	check("a limiter keeps the whole mix from clipping", AudioServer.get_bus_effect_count(0) == 1 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter)

	# --- in the game itself
	Haldighati.start_at = "duel"
	var lv: Haldighati = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await frames(200)
	Champion.dismiss(lv)
	lv.hero.global_position.x = Haldighati.ARENA.x + 6.0
	for i in 600:
		await frames(1)
		if lv._phase == "boss":
			break
	await frames(40)
	var calm := Audio._want
	lv.boss.hp = lv.boss.max_hp * 0.3
	await frames(40)
	check("the duel has its own music, and it grows as he weakens", Audio.piece == "duel" and calm < 0.3 and Audio._want > 0.7, "%.2f, then %.2f" % [calm, Audio._want])
	lv.boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	await frames(30)
	check("after it, quiet", Audio.piece == "farewell")
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
