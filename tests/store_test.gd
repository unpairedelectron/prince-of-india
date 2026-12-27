extends Node
## What a player from the store must be able to rely on: the save survives a bad
## write, Back pauses and never throws him out of a fight, a slow phone gets a
## lighter picture, and the licences are there to read.
## Run: godot --headless --fixed-fps 60 res://tests/store_test.tscn

var ok := 0
var n := 0


func check(what: String, good: bool) -> void:
	n += 1
	ok += int(good)
	print(("ok   " if good else "FAIL ") + what)


func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame


func back() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# the save
	Game.progress.side_done = {"haldighati": true}
	Game.save_game()
	Game.progress.side_done = {"haldighati": true, "hills": true}
	Game.save_game()
	Game.progress.side_done = {}
	Game.load_game()
	check("what was saved comes back", Game.progress.side_done.size() == 2)
	check("nothing half written lies about", not FileAccess.file_exists(Game.SAVE_PATH + ".new"))
	_write(Game.SAVE_PATH, "{\"version\": 1, \"progr")
	Game.progress.side_done = {}
	Game.load_game()
	check("a broken save falls back to the one before", Game.progress.side_done.has("haldighati"))
	DirAccess.remove_absolute(Game.SAVE_PATH)
	Game.progress.side_done = {}
	Game.load_game()
	check("so does a missing one", Game.progress.side_done.has("haldighati"))
	_write(Game.SAVE_PATH, "[]")
	_write(Game.SAVE_PATH + ".old", "")
	Game.load_game()
	check("two broken ones do not stop the game", true)
	Game.save_game()

	# Back
	check("Android does not close the game on Back by itself", not get_tree().quit_on_go_back)
	Haldighati.start_at = "duel"
	var lv: Node = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	for i in 600:
		await frames(1)
		if lv.hud.may_pause():
			break
	check("the fight can be paused", lv.hud.may_pause())
	back()
	check("Back pauses the fight", get_tree().paused)
	await frames(3)
	back()
	check("Back again goes on", not get_tree().paused)
	await frames(3)
	lv.hud._pause()
	var settings: Button = null
	for b in lv.hud.find_children("*", "Button", true, false):
		if b.text == "Settings":
			settings = b
	settings.pressed.emit()
	await frames(2)
	back()
	check("with Settings open Back does not start the fight behind it", get_tree().paused)
	for p in lv.hud.find_children("*", "SettingsPanel", true, false):
		p._close()
	await frames(3)
	back()
	check("Settings closed, Back goes on", not get_tree().paused)
	await frames(2)
	lv.hud.cinematic(true)
	back()
	check("what is only shown is not paused", not get_tree().paused)
	lv.hud.cinematic(false)

	# the picture
	var pic: Picture = Game.picture
	pic.set_process(false)
	pic.choose("auto")
	var run := func(fps: float, sec: float) -> void:
		pic._t = 0.0                 # each stretch by itself
		pic._n = 0
		for i in int(fps * sec):
			pic.watch(1.0 / fps)
	run.call(60.0, 20.0)
	check("a phone that keeps up keeps the full picture", pic.step == 0)
	run.call(30.0, 3.2)
	check("a slow one gets a lighter picture", pic.step == 1 and is_equal_approx(get_viewport().scaling_3d_scale, 0.85))
	run.call(40.0, 3.2)
	check("which goes on while it helps", pic.step == 2)
	run.call(41.0, 3.2)
	check("a step that brings nothing is taken back", pic.step == 1 and pic.settled)
	run.call(20.0, 20.0)
	check("and then it stays as it is", pic.step == 1)
	pic.choose("auto")
	pic.watch(5.0)
	check("one long stop says nothing", pic._n == 0 and pic.step == 0)
	for k in {"sharp": 1.0, "medium": 0.85, "light": 0.58}:
		pic.choose(k)
		check("by hand: %s" % k, is_equal_approx(get_viewport().scaling_3d_scale, {"sharp": 1.0, "medium": 0.85, "light": 0.58}[k]))
	pic.choose("auto")
	check("back to automatic starts at full", is_equal_approx(get_viewport().scaling_3d_scale, 1.0))

	# words
	var all := Licences.texts()
	check("the engine's licence and both typefaces' (%d texts)" % all.size(), all.size() > 6 and all.slice(0, 3).all(func(t): return t[1].length() > 900))
	lv.queue_free()
	await frames(4)
	var menu: Node = load(Game.SCENE_MENU).instantiate()
	add_child(menu)
	await frames(5)
	for page in ["_on_chapters", "_on_gallery", "_on_settings", "_on_credits", "_on_licences"]:
		menu.call(page)
		await frames(2)
		var there := is_instance_valid(menu._overlay)
		menu.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await frames(2)
		check("%s opens, and Back closes it" % page, there and not is_instance_valid(menu._overlay))
	# the words on the download card
	menu.queue_free()
	var was := Extras.state
	Extras.state = Extras.WAITING
	var card: Node = load(Extras.SCENE).instantiate()
	add_child(card)
	await frames(2)
	var later: int = MewarCampaign.STOPS.filter(func(s): return Extras.lacks(s.scene)).size()
	var number: String = ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"][later]
	check("the download card counts the chapters right (%s)" % number, card.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(number + " more chapters")))
	Extras.state = was
	card.queue_free()
	# nothing that a rating board could take for blood
	for c: Color in [Combat3D.GRIT, ArrowRain.THEIRS]:
		check("not the colour of blood: %s" % c.to_html(false), c.v > 0.8 and c.h > 0.07 and c.h < 0.17)
	print("RESULT %d/%d passed" % [ok, n])
	get_tree().quit()
