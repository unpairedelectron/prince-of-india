class_name PadMap
extends RefCounted
## Which button of a controller does what. The player may change every one of them;
## what is kept is a word per action: "b2" a button, "a5" a trigger.

const ACTIONS := [["attack", "Attack"], ["jump", "Jump"], ["dodge", "Dodge and roll"], ["block", "Raise the dhal"],
	["special", "The sun: his powers"], ["final", "The final blow"], ["swap", "Change the weapon"], ["interact", "On and off the horse"]]
const USUAL := {"attack": "b2", "jump": "b0", "dodge": "b1", "block": "b10", "special": "b8", "final": "a5", "swap": "b11", "interact": "b3"}
## START pauses, and the cross and the stick move him: these stay as they are.
const FREE := ["b0", "b1", "b2", "b3", "b7", "b8", "b9", "b10", "b11", "a4", "a5"]
const NAMES := {"b0": "A", "b1": "B", "b2": "X", "b3": "Y", "b7": "LEFT STICK", "b8": "RIGHT STICK", "b9": "LB", "b10": "RB", "b11": "D-PAD UP", "a4": "LEFT TRIGGER", "a5": "RIGHT TRIGGER"}
const SONY := {"b0": "CROSS", "b1": "CIRCLE", "b2": "SQUARE", "b3": "TRIANGLE", "b7": "L3", "b8": "R3", "b9": "L1", "b10": "R1", "a4": "L2", "a5": "R2"}


static func code(action: String) -> String:
	var mine: Variant = Game.settings.get("pad", {})
	var c: String = str(mine.get(action, "")) if mine is Dictionary else ""
	return c if c in FREE else USUAL.get(action, "")


static func name_of(action: String) -> String:
	return called(code(action))


static func called(c: String) -> String:
	for i in Input.get_connected_joypads():
		var n := Input.get_joy_name(i).to_lower()
		if ["playstation", "dualsense", "dualshock", "sony", "ps4", "ps5", "ps3"].any(func(w): return n.contains(w)):
			return SONY.get(c, NAMES.get(c, ""))
	return NAMES.get(c, "")


## What was pressed, as it is written down; "" for nothing that can be chosen.
static func read(e: InputEvent) -> String:
	var c := ""
	if e is InputEventJoypadButton and e.pressed:
		c = "b%d" % e.button_index
	elif e is InputEventJoypadMotion and e.axis_value > 0.6:
		c = "a%d" % e.axis
	return c if c in FREE else ""


## The button is his now; whoever had it gets the one he gives up.
static func put(action: String, c: String) -> void:
	if not c in FREE or not USUAL.has(action):
		return
	var mine := {}
	for a in ACTIONS:
		mine[a[0]] = code(a[0])
	for a in mine:
		if mine[a] == c:
			mine[a] = mine[action]
	mine[action] = c
	Game.settings["pad"] = mine
	apply()
	Game.save_game()


static func usual() -> void:
	Game.settings["pad"] = {}
	apply()
	Game.save_game()


## Two actions on one button, from a save written by hand or by an older version:
## then the usual ones, all of them.
static func apply() -> void:
	var seen := {}
	for a in ACTIONS:
		seen[code(a[0])] = true
	if seen.size() < ACTIONS.size():
		Game.settings["pad"] = {}
	for a in ACTIONS:
		var action: String = a[0]
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
		var c := code(action)
		if c.begins_with("b"):
			var b := InputEventJoypadButton.new()
			b.button_index = int(c.substr(1)) as JoyButton
			InputMap.action_add_event(action, b)
		else:
			var m := InputEventJoypadMotion.new()
			m.axis = int(c.substr(1)) as JoyAxis
			m.axis_value = 1.0
			InputMap.action_add_event(action, m)


## One line for whoever has just taken a controller in his hands.
static func legend() -> String:
	return "%s attack    %s jump    %s dodge    %s dhal" % [name_of("attack"), name_of("jump"), name_of("dodge"), name_of("block")]
