extends Node
## Out of a chapter at any moment. On the phone, code that asks for its tree after
## the scene has been taken down closes the game (in a debug build it is only an
## error in the log), so here no such error may come: from the last page, from the
## pause page, and from the middle of everything.
## 1.8.4 closed on the phone when a chapter was left with the spear in his hand: every
## weapon has its turn.
## Run: godot --headless --path . --fixed-fps 60 res://tests/leave_test.tscn
## By itself: the start and the duel of each chapter. ONLY=udaipur: every act of one.

const CHAPTERS := {"haldighati": ["", "foot", "duel"], "hills": ["", "bridge", "duel"], "dewair": ["", "gate", "yard", "duel", "road"], "kumbhalgarh": ["", "wall", "gate", "duel"],
	"udaipur": ["", "roofs", "chase", "duel"], "chavand": ["", "duel"], "heir": ["", "spear", "duel"]}
var _ok := 0
var _bad := 0
var log_ := _Errors.new()


class _Errors extends Logger:
	var seen: Array = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _e: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			seen.append("%s %s (%s:%d %s) %s" % [code, rationale, file.get_file(), line, function, traces[0].format() if not traces.is_empty() else ""])

	func _log_message(_m: String, _e: bool) -> void:
		pass


func check(what: String, good: bool, note := "") -> void:
	_ok += int(good)
	_bad += int(not good)
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func here(path: String) -> bool:
	for i in 240:
		var s := get_tree().current_scene
		if s != null and s != self and s.scene_file_path == path:
			return true
		await get_tree().physics_frame
	return false


func _ready() -> void:
	OS.add_logger(log_)
	Engine.physics_ticks_per_second = 240       # several steps to a frame, as when a phone is late: the scene is out, and not yet gone
	Engine.max_physics_steps_per_frame = 8
	await get_tree().process_frame
	get_tree().current_scene = null          # this node stays while the scenes change
	var only := OS.get_environment("ONLY")
	for id: String in CHAPTERS:
		if only != "" and id != only:
			continue
		await _chapter(id)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)


func _chapter(id: String) -> void:
	var path := "res://scenes/side/%s.tscn" % id
	var how := 0
	var all := OS.get_environment("ONLY") != ""
	for act: String in (CHAPTERS[id] if all else ["", "duel"]):
		for after in ([2, 40, 170, 420] if all else [40, 420]):
			Game.progress = Game.FRESH.duplicate(true)
			var sc: GDScript = load("res://scripts/side/%s.gd" % id)
			sc.start_at = act
			Game.goto(path)
			if not await here(path):
				check("%s opens" % id, false)
				return
			sc.start_at = ""
			await frames(after)
			var lv: SideLevel = get_tree().current_scene
			lv.hero.hp = 100.0
			if after >= 170:                    # nobody left to fight, as when a chapter is over
				for f in get_tree().get_nodes_in_group("foe3d"):
					f.queue_free()
				await frames(2)
			if after == 420:                    # with the last page before him, and a new robe put on
				lv.new_robes = ["kesariya"]
				lv.complete("THE END", "Of this test.")
				await frames(80)
			lv.hero.take(["bhala", "bow", "talwar"][(how + how / 3) % 3] if all else ("bow" if how % 4 == 0 else "bhala"))
			await frames(4)
			await _leave(how, path, "%s%s, %d frames in, %s" % [id, " at " + act if act != "" else "", after, lv.hero.held])
			how += 1


## By turns: in the middle of a physics step, of a drawn frame, and as a touch
## arrives; to the map, the menu, or into the chapter again.
func _leave(how: int, path: String, what: String) -> void:
	log_.seen.clear()
	var old := get_tree().current_scene.get_instance_id()
	var to: String = [Game.SCENE_MAP, Game.SCENE_MENU, path][how % 3]
	if how % 2 == 0:
		await get_tree().physics_frame
	else:
		await get_tree().process_frame
	if to == path:
		Game.again()
	else:
		Game.goto(to)
	for i in 30:
		await get_tree().physics_frame
		if not is_instance_id_valid(old):
			break
	var there := await here(to)
	await frames(3)
	check("%s: %s" % [what, "again" if to == path else to.get_file().get_basename()], there and log_.seen.is_empty(), "" if log_.seen.is_empty() else "%d: %s" % [log_.seen.size(), log_.seen[0].left(420)])
