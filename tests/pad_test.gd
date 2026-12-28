extends Node
## A controller whose buttons the player has chosen himself.

var _ok := 0
var _bad := 0


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func press(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func tap(b: int) -> void:
	await press(b, true)
	await press(b, false)


func does(b: int) -> Array:
	var out := []
	await press(b, true)
	for a in PadMap.ACTIONS:
		if Input.is_action_pressed(a[0]):
			out.append(a[0])
	await press(b, false)
	return out


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	PadMap.usual()
	await get_tree().process_frame
	check("the usual ones: X cuts, A jumps, RB guards", await does(2) == ["attack"] and await does(0) == ["jump"] and await does(10) == ["block"])
	check("he can be moved with the cross", InputMap.action_get_events("move_left").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_DPAD_LEFT))
	check("every action has a button of its own", PadMap.ACTIONS.all(func(a): return InputMap.action_get_events(a[0]).filter(func(e): return e is InputEventJoypadButton or e is InputEventJoypadMotion).size() == 1))
	check("and its name", PadMap.ACTIONS.all(func(a): return PadMap.name_of(a[0]) != ""))
	check("the keys are still there", InputMap.action_get_events("attack").any(func(e): return e is InputEventKey))

	# on the page: a line, then the button it is to have
	var back := [false]
	var page := PadPage.open(self, func(): back[0] = true)
	await get_tree().process_frame
	await get_tree().process_frame
	check("the first line is chosen", get_viewport().gui_get_focus_owner() == page._lines["attack"])
	await tap(0)
	check("pressed, it waits for a button", page.waiting == "attack", page.waiting)
	await tap(1)
	check("the page stays, and says so", is_instance_valid(page) and not back[0] and page.waiting == "" and page._lines["attack"].text == "B")
	check("ATTACK is on B now", PadMap.code("attack") == "b1")
	check("and DODGE got the one it gave up", PadMap.code("dodge") == "b2" and await does(2) == ["dodge"])
	page._ask("block")
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = 0.9
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	check("a trigger will do as well", PadMap.code("block") == "a4")
	e = e.duplicate()
	e.axis_value = 0.95
	Input.parse_input_event(e)
	await get_tree().process_frame
	check("and it guards", Input.is_action_pressed("block"))
	e = e.duplicate()
	e.axis_value = 0.0
	Input.parse_input_event(e)
	await get_tree().process_frame
	page._ask("jump")
	await tap(6)
	check("START changes nothing", page.waiting == "" and PadMap.code("jump") == "b0")
	page._ask("jump")
	await tap(13)
	check("the cross cannot be given away", page.waiting == "jump" and PadMap.code("jump") == "b0")
	page.waiting = ""
	Game.with_pad = true
	check("the words name the new button", Game.how("dodge", "") == "Press X" and PadMap.legend().begins_with("B attack"), PadMap.legend())

	# kept
	Game.save_game()
	Game.settings["pad"] = {}
	PadMap.apply()
	Game.load_game()
	PadMap.apply()
	check("it is there after a new start", PadMap.code("attack") == "b1" and PadMap.code("block") == "a4")
	Game.settings["pad"] = {"attack": "b0", "jump": "b0"}
	PadMap.apply()
	check("two on one button: the usual ones again", PadMap.code("attack") == "b2" and PadMap.code("jump") == "b0")
	Game.settings["pad"] = {"attack": 7, "jump": "b99", "nonsense": []}
	PadMap.apply()
	check("nonsense in the save does no harm", PadMap.code("attack") == "b2" and await does(2) == ["attack"])
	await tap(1)
	check("B goes back", back[0])
	PadMap.usual()
	Game.with_pad = false
	print("%s pad: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)
