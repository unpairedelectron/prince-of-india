extends Node
## Against another player as he meets it: the page, the search, the ring, the
## result. Runs in real time (no --fixed-fps). The server is a program of its own; the other player is the computer.

const C := preload("res://scripts/arena/duel_core.gd")
var ok := 0
var fails := 0
var pid := -1
var other: ArenaNet
var mind: DuelMind
var _left := 0.0
var _slack := 0.0


func check(what: String, yes: bool, note := "") -> void:
	if yes:
		ok += 1
	else:
		fails += 1
		print("FAIL ", what, "  ", note)


func _process(delta: float) -> void:
	if other == null:
		return
	other.poll(Time.get_ticks_msec())
	if other.st == ArenaNet.St.FOUND:
		other.loaded()
	elif other.st == ArenaNet.St.FIGHTING:
		if mind == null:
			mind = DuelMind.new(other.fight.core, other.seat, 3, 4)
		_slack += delta * 60.0
		while _slack >= 1.0:
			_slack -= 1.0
			other.fight.advance(mind.press())


func until(what: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		if what.call():
			return true
	return false


func call_other(port: int) -> void:
	mind = null
	var k := PackedByteArray()
	k.resize(32)
	k.fill(9)
	other = ArenaNet.new(ServerWire.new("127.0.0.1:%d" % port), k, 3)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Engine.max_fps = 60
	Game.progress = Game.FRESH.duplicate(true)
	OS.unset_environment("ARENA_SERVER")
	var page := ArenaPage.new()
	add_child(page)
	await get_tree().process_frame
	check("without a server there is no button for it", ProjectSettings.get_setting(ArenaNet.SETTING, "") != "" or page.find_child("Find", true, false) == null)
	check("instead it says that they are coming, and that cannot be pressed", ArenaNet.address() != "" or (page.find_child("Soon", true, false) as Button).disabled)
	page.free()
	var port := 47800 + randi() % 90
	OS.set_environment("ARENA_SERVER", "127.0.0.1:%d" % port)

	# nobody at home
	page = ArenaPage.new()
	add_child(page)
	await get_tree().process_frame
	Arena.mine = "pratap"
	(page.find_child("Find", true, false) as Button).pressed.emit()
	var seek: ArenaSeek = page.get_node("Seek")
	seek.net._begun = -1
	check("no server: he hears it, and may fight the computer", await until(func(): return seek.net == null, 14) and seek.find_child("Computer", true, false) != null and "reached" in seek._words.text, seek._words.text)

	OS.set_environment("ARENA_PORT", str(port))
	OS.set_environment("ARENA_BOOK", ProjectSettings.globalize_path("user://line_book_%d.json" % port))
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "res://server/main.tscn"])
	(seek.find_child("Retry", true, false) as Button).pressed.emit()
	check("the server is up: he is looking, alone", await until(func(): return seek.net and seek.net.st == ArenaNet.St.SEEKING, 9) and seek.net.here == 1)
	await until(func(): return "Nobody" in seek._words.text, 1)
	check("and it says so", "Nobody else" in seek._words.text)
	page._close()
	check("the page beneath stays while he looks", is_instance_valid(page) and not page.is_queued_for_deletion())
	call_other(port)
	check("another player comes: found, with his name", await until(func(): return "against" in seek._title.text, 6) and DuelMen.at(3).name in seek._title.text, seek._title.text)
	var n := seek.net
	seek.net = null                                      # the scene is put up here by the test's own hand
	seek.free()
	page.free()
	Arena.net = n
	var a: Arena = load(Arena.SCENE).instantiate()
	add_child(a)
	check("they stand in the ring, and it begins for both", await until(func(): return n.st == ArenaNet.St.FIGHTING and other.st == ArenaNet.St.FIGHTING, 6) and a.fight == n.fight and a.me == n.seat)
	await until(func(): return false, 2)
	a.board.stop()
	check("no pause here: the duel goes on, and he is told", not get_tree().paused and "GOES ON" in a.board._page.find_children("*", "Label", true, false)[0].text)
	a.board.on()
	var mine := DuelMind.new(a.core, a.me, 0, 8)
	var end := Time.get_ticks_msec() + 45000
	Engine.max_fps = 240
	Engine.time_scale = 4.0                              # all three four times as fast
	while Time.get_ticks_msec() < end and not a.board.done:
		var p := mine.press()
		for k in ArenaBoard.SAYS:
			if p & ArenaBoard.SAYS[k]: Input.action_press(k)
			else: Input.action_release(k)
		for d in [["move_left", C.LEFT], ["move_right", C.RIGHT]]:
			if p & d[1]: Input.action_press(d[0])
			else: Input.action_release(d[0])
		await get_tree().process_frame
	for k in ["attack", "block", "dodge", "special", "jump", "move_left", "move_right"]:
		Input.action_release(k)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	check("the duel ends with the server's word", a.board.done and n.st == ArenaNet.St.ENDED and n.result.why == ArenaWords.Why.FOUGHT, "%s %s" % [n.st, n.result])
	check("his strength is kept on the phone", n.st == ArenaNet.St.ENDED and int(Game.progress.arena_rank) == n.result.now and int(Game.progress.arena_duels) == 1)
	check("the last page offers the next opponent", a.board.find_child("Next", true, false) != null)
	Game.progress["gold"] = 5
	Game.reset_progress()
	check("the story begins anew, his number in the arena stays", Game.progress.gold == 0 and int(Game.progress.arena_duels) == 1 and str(Game.progress.arena_key).length() == 64)
	Arena.net = null
	a.queue_free()
	other.close()
	other = null
	await get_tree().process_frame

	page = ArenaPage.new()
	add_child(page)
	await until(func(): return page._strike.visible, 1)
	check("the page tells how many duels are missing for a rank", "4 more duels" in page._rank.text, page._rank.text)
	page._strike.pressed.emit()
	check("deleting asks once more", page._out == null and "again" in page._strike.text)
	page._strike.pressed.emit()
	check("then he is gone, there and here", await until(func(): return "is deleted" in page._rank.text, 6) and str(Game.progress.arena_key) == "" and int(Game.progress.arena_duels) == 0, page._rank.text)
	page.free()
	if pid > 0:
		OS.kill(pid)
	print("RESULT %d/%d passed" % [ok, ok + fails])
	get_tree().quit(1 if fails else 0)
