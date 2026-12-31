extends Node
## Global game state: input map, settings, local save/load, scene flow.
## Autoloaded as "Game".

signal settings_changed
signal app_focus_lost

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

const SCENE_MENU := "res://scenes/menus/main_menu.tscn"
const SCENE_MAP := "res://scenes/menus/campaign_map.tscn"
const SCENE_CHRONICLE := "res://scenes/menus/chronicle.tscn"
const SCENE_STORY := "res://scenes/menus/story_card.tscn"
## level id -> scene path. Filled in _ready() from data/campaigns.gd: the
## hand-built missions have their own scenes, every other level shares one.
var MISSIONS := {
	"asset_test": "res://scenes/environments/test/asset_test_room.tscn",
}

## Palette shared by procedural placeholder art (see documentation/ASSET_MANIFEST.md).
const C_INDIGO := Color("2b2f6b")
const C_SAFFRON := Color("e8892b")
const C_GOLD := Color("c9a14a")
const C_SANDSTONE := Color("d6a86c")
const C_SANDSTONE_DARK := Color("a8784a")
const C_BROWN := Color("4a2e1d")
const C_SILVER := Color("a7adb4")
const C_SKIN := Color("b97a4f")

var settings := {
	"button_opacity": 0.55,
	"button_scale": 1.0,
	"music_volume": 0.7,
	"sfx_volume": 0.9,
	"touch_controls": "auto",   # auto / on / off
	"difficulty": "normal",     # easy / normal / hard
	"picture": "auto",          # how finely the 3D picture is drawn (Picture)
	"effects": "auto",          # auto / high / low: how much is drawn on the men and round them (Picture)
	"picture_step": 0,          # where "Automatic" had settled
	"look_v": 0,                # 2: this file knows the automatic look
	"vibration": true,
	"shake": 1.0,               # of the picture on heavy blows: 1, 0.4 or 0 (then no ink flashes either)
	"guard_help": false,        # the dhal comes up by itself
	"big_words": false,
	"language": "",             # en / hi; "" until one is chosen: that of the phone (Hindi)
	"clear_figures": false,     # a bright edge round Pratap and round his enemies (ClearFigures)
	"pad": {},                  # action -> button of the controller (PadMap)
	"places": {},               # button -> [x, y] from the lower right corner (the pad: lower left) (ButtonPlaces)
}

## Player-facing difficulty. Applied to enemies (Soldier.apply_tier), hazards and
## healing (MissionCampaign). "tokens" = extra enemies allowed to attack at once.
const DIFFICULTY := {
	"easy": {"label": "Easy", "damage": 0.3, "windup": 1.4, "foe_health": 0.55, "hazard": 0.6, "tokens": 0, "gap": 1.3, "heal": 1.5,
		"text": "For the story. Enemies hit softer, wind up slower, and commanders have less strength. Lives without limit."},
	"normal": {"label": "Normal", "damage": 1.0, "windup": 1.0, "foe_health": 1.0, "hazard": 1.0, "tokens": 0, "gap": 0.9, "heal": 1.0,
		"text": "The intended challenge. Three lives against each commander."},
	"hard": {"label": "Hard", "damage": 1.3, "windup": 0.9, "foe_health": 1.1, "hazard": 1.3, "tokens": 0, "gap": 0.75, "heal": 0.8,
		"text": "For masters. Enemies hit harder and attack with barely a pause. Three lives against each commander."},
}


func difficulty() -> Dictionary:
	return DIFFICULTY.get(settings.get("difficulty", "normal"), DIFFICULTY.normal)

## Everything that is kept between two starts of the app, as it is for a new
## player. A value that is not listed here is NOT read back from the save, so
## whatever writes a new one into `progress` has to add it (store_test looks).
const FRESH := {
	"missions_unlocked": ["gogunda"],
	"current_mission": "",
	"checkpoint": -1,
	"collectibles": [],
	"missions_completed": [],
	"stars": {},
	"hero": "pratap",
	"coins": 0,
	"weapon": "talwar",
	"owned_weapons": ["talwar"],
	"premium": [],
	"meta": {},
	"side_done": {},         # chapters won
	"open_told": 0,          # how often he was told that an open guard is the moment for an arrow
	"ride_told": 0,          # how much of the riding he has been told (SideHud.RIDE_TIPS)
	"halfway": {},           # chapter -> where he is in it (Halfway)
	"last_in": "",           # the chapter he was in last
	"suns": {},              # chapter -> [won, never fell, the deed]
	"duels": {},             # chapter -> his fastest duel, seconds
	"stand": {},             # the longest stand in the ring (LongStand)
	"robe": "blue",
	"films": {},             # seen once
	"powers": {},            # which of his great powers he has used (SideHud)
	"cried": false,
	"tricks_told": [],       # commanders' tricks explained once
	"arms_won": [],          # taken from commanders (WarPrizes)
	"sword": "talwar",
	"shield": "dhal",
	"hand": "talwar",        # what he fights with: "talwar", "bhala" or "bow"
	"forms_told": [],        # forms of the bhala and the bow he has been told of (StormForms)
	"gear": {},              # place -> the piece he wears there (Gear)
	"gear_seen": [],         # rewards he has been shown
	"gold": 0,
	"gold_found": {},        # chapter -> what its small men have brought so far (Gear.HELD)
	"arena_key": "",         # his number in the arena against other players (ArenaNet.secret); "" until he looks for one
	"arena_rank": 0,         # his strength there, as the server last said it
	"arena_duels": 0,
	"day_duel": 0,           # the last day whose duel he has won (DayDuel)
	"day_wins": 0,           # and how many days he has
	"paid": {},              # chapter -> [won, sun, sun, sun]: what has brought its gold (Gear.settle)
	"bought": [],            # gear from the armoury
	"skills": [],            # what masters have taught him about his arms (ArmSkills)
	"practice": {},          # where he put what he learnt from the arms he took (WarPrizes)
	"owned_iap": [],         # bought for money: nothing yet, there is no billing (Premium)
}

var progress: Dictionary = FRESH.duplicate(true)

var picture: Picture

signal coins_changed(total: int, gained: int)
var coins_this_level := 0

## Run-time (not saved) values passed between scenes.
var pending_story: Array = []
var pending_next_scene := ""
var mission_start_msec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in Campaigns.LEVELS:
		MISSIONS[id] = Campaigns.scene_of(id)
	_setup_input()
	settings.big_words = UiKit.small_screen()          # until somebody chooses
	load_game()
	if int(settings.look_v) < 2:          # before 1.11 every phone began on "low" and kept it: nobody chose that
		settings.effects = "auto"
		settings.look_v = 2
	Hindi.apply(Hindi.now())
	PadMap.apply()
	picture = Picture.new()
	add_child(picture)


# ---------------------------------------------------------------- input map

func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE],
		"attack": [KEY_J],
		"block": [KEY_K],
		"dodge": [KEY_L],
		"interact": [KEY_E],
		"mount": [KEY_F],
		"gallop": [KEY_SHIFT, KEY_J],
		"pause": [KEY_ESCAPE, KEY_P],
		"special": [KEY_I],
		"final": [KEY_H],
		"throw": [KEY_U],
		"swap": [KEY_Q],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	# Gamepad (useful on desktop and Android with controllers).
	_add_joy("pause", JOY_BUTTON_START)
	_add_joy("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy("move_down", JOY_BUTTON_DPAD_DOWN)
	# the rest is the player's own choice: PadMap.apply(), when the save has been read
	for pair in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
			["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = pair[1]
		jm.axis_value = pair[2]
		InputMap.action_add_event(pair[0], jm)
	# and the menus: the engine itself gives a controller no way to accept or go back
	_add_joy("ui_accept", JOY_BUTTON_A)
	_add_joy("ui_cancel", JOY_BUTTON_B)
	for pair in [["ui_up", JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
			["ui_left", JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0]]:
		if InputMap.action_get_events(pair[0]).any(func(e): return e is InputEventJoypadButton):
			continue
		_add_joy(pair[0], pair[1])
		var tilt := InputEventJoypadMotion.new()
		tilt.axis = pair[2]
		tilt.axis_value = pair[3]
		InputMap.action_add_event(pair[0], tilt)


func _add_joy(action: String, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


## A controller in his hands: the buttons on the glass go, and the words name its buttons.
signal hands_changed
var with_pad := false

func _input(e: InputEvent) -> void:
	var pad := with_pad
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		pad = true
	elif e is InputEventScreenTouch or e is InputEventKey:
		pad = false
	if pad != with_pad:
		with_pad = pad
		hands_changed.emit()


## "Touch the SPEAR" / "Press Q" / "Press D-PAD UP".
func how(action: String, on_glass: String) -> String:
	if with_pad:
		var b := PadMap.name_of(action)
		return "Press " + (b if b != "" else action.to_upper())
	return on_glass if touch_controls_enabled() else "Press " + {"swap": "Q", "special": "I", "final": "H"}.get(action, action.to_upper())


func touch_controls_enabled() -> bool:
	match settings.touch_controls:
		"on":
			return true
		"off":
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


## Outlines, points and richness of the picture, as chosen or as the phone can.
func apply_smoothing() -> void:
	if picture:
		picture.apply()


func set_setting(key: String, value) -> void:
	settings[key] = value
	if key == "clear_figures":
		ClearFigures.refresh(get_tree())
	apply_smoothing()
	Audio.apply_volumes()
	settings_changed.emit()
	save_game()


# ---------------------------------------------------------------- save / load

var _held := false

## What belongs together is written once: a phone that dies in between has all of
## it on disk, or none.
func save_together(what: Callable) -> void:
	_held = true
	what.call()
	_held = false
	save_game()


func save_game() -> void:
	if _held:
		return
	var data := {"version": SAVE_VERSION, "settings": settings, "progress": progress}
	# beside the old one first: a phone that dies while writing must not take the progress with it
	var f := FileAccess.open(SAVE_PATH + ".new", FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save: %s" % FileAccess.get_open_error())
		return
	var whole := f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not whole:
		push_warning("Save not written: is the device full?")
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".old")
	DirAccess.rename_absolute(SAVE_PATH + ".new", SAVE_PATH)


func load_game() -> void:
	var parsed: Variant = null
	for path in [SAVE_PATH, SAVE_PATH + ".old"]:
		if FileAccess.file_exists(path):
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(path)) == OK and typeof(j.data) == TYPE_DICTIONARY:
				parsed = j.data
				break
			push_warning("Save file unreadable: " + path)
	if parsed == null:
		return
	if parsed.has("settings") and typeof(parsed.settings) == TYPE_DICTIONARY:
		for k in parsed.settings:
			if settings.has(k):
				settings[k] = parsed.settings[k]
	if parsed.has("progress") and typeof(parsed.progress) == TYPE_DICTIONARY:
		for k in parsed.progress:
			if FRESH.has(k) and _same_kind(parsed.progress[k], FRESH[k]):
				progress[k] = parsed.progress[k]
	progress.checkpoint = int(progress.checkpoint)
	if not _valid_hero(progress.hero):
		progress.hero = "pratap"
	progress.coins = int(progress.coins)
	if not "talwar" in progress.owned_weapons:
		progress.owned_weapons.append("talwar")
	# up to 1.3.0 the suns were lost whenever the app started. The first one is
	# for winning the chapter, and that was kept: it is given back.
	for id in progress.side_done:
		if typeof(progress.suns.get(id)) != TYPE_ARRAY or progress.suns[id].size() != 3:
			progress.suns[id] = [true, false, false]
	progress.gold = maxi(int(progress.gold), 0)
	Gear.settle()


## A damaged or hand-made save must not put a word where a list belongs. JSON
## knows only one kind of number.
func _same_kind(a: Variant, b: Variant) -> bool:
	var number := [TYPE_INT, TYPE_FLOAT]
	return typeof(a) == typeof(b) or (typeof(a) in number and typeof(b) in number)


func has_continue() -> bool:
	return progress.current_mission != "" and MISSIONS.has(progress.current_mission)


## The story from its beginning. His number in the arena stays: it has its own way out (ArenaPage).
func reset_progress() -> void:
	var keep := {}
	for k in ["arena_key", "arena_rank", "arena_duels"]:
		keep[k] = progress.get(k, FRESH[k])
	progress = FRESH.duplicate(true)
	progress.merge(keep, true)
	save_game()


func record_checkpoint(mission: String, index: int) -> void:
	progress.current_mission = mission
	progress.checkpoint = index
	save_game()


func add_collectible(id: String) -> bool:
	if id in progress.collectibles:
		return false
	progress.collectibles.append(id)
	save_game()
	return true


func complete_mission(mission: String) -> void:
	if not mission in progress.missions_completed:
		progress.missions_completed.append(mission)
	progress.current_mission = ""
	progress.checkpoint = -1
	save_game()


# ---------------------------------------------------------------- scene flow

func _valid_hero(h) -> bool:
	return typeof(h) == TYPE_STRING and Campaigns.HEROES.has(h)


## A hero opens once the previous hero's first level is cleared (the first is always open).
func is_hero_unlocked(hero: String) -> bool:
	var i := Campaigns.HERO_ORDER.find(hero)
	if i <= 0:
		return i == 0
	return Campaigns.HEROES[Campaigns.HERO_ORDER[i - 1]].levels[0] in progress.missions_completed


## A level opens when the one before it is cleared; a hero's first level opens with the hero.
## The Gauntlet of Legends (the end goal) opens once every hero's last level is won.
func is_gauntlet_unlocked() -> bool:
	for h in Campaigns.HERO_ORDER:
		if not Campaigns.HEROES[h].levels[-1] in progress.missions_completed:
			return false
	return true


func is_level_unlocked(level: String) -> bool:
	if Campaigns.LEVELS.get(level, {}).get("any_hero", false):
		return is_gauntlet_unlocked()
	var hero := Campaigns.hero_of(level)
	if hero == "" or not is_hero_unlocked(hero):
		return false
	var i := Campaigns.level_index(level)
	return i == 0 or level in progress.missions_unlocked or Campaigns.HEROES[hero].levels[i - 1] in progress.missions_completed


## Mohur coins: earned from defeats (x combo multiplier) and stars, spent in the Armoury.
## Saved at checkpoints and level end, not on every coin.
func earn_coins(n: int) -> void:
	if n <= 0:
		return
	var mult := 1.0
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("coin_multiplier"):
		mult = p.coin_multiplier()
	var gained := int(round(n * mult))
	progress.coins = int(progress.coins) + gained
	coins_this_level += gained
	coins_changed.emit(progress.coins, gained)
	Meta.add_stat("mohur", gained)


func spend_coins(n: int) -> bool:
	if int(progress.coins) < n:
		return false
	progress.coins = int(progress.coins) - n
	coins_changed.emit(progress.coins, -n)
	save_game()
	return true


func stars_for(level: String) -> int:
	return int(progress.stars.get(level, 0))


func hero_stars(hero: String) -> int:
	var n := 0
	for l in Campaigns.HEROES[hero].levels:
		n += stars_for(l)
	return n


## Keeps the best star rating for a level; returns that best.
func record_stars(level: String, stars: int) -> int:
	var best := maxi(stars, stars_for(level))
	progress.stars[level] = best
	save_game()
	return best


## Start (or restart) the selected hero's story from their first level.
func new_game() -> void:
	play_chapter(Campaigns.HEROES[progress.hero].levels[0])


func intro_for(mission: String) -> Array:
	match mission:
		"gogunda": return StoryText.MISSION_1_INTRO
		"haldighati": return StoryText.MISSION_2_INTRO
		"aravalli": return StoryText.MISSION_3_INTRO
	return Campaigns.LEVELS.get(mission, {}).get("intro", [])


## Level select: play any unlocked level from its start.
func play_chapter(mission: String) -> void:
	if not is_level_unlocked(mission) or not MISSIONS.has(mission):
		return
	if Campaigns.hero_of(mission) != "":
		progress.hero = Campaigns.hero_of(mission)
	progress.current_mission = mission
	progress.checkpoint = -1
	save_game()
	show_story(intro_for(mission), MISSIONS[mission])


func continue_game() -> void:
	if has_continue():
		start_mission(progress.current_mission)
	else:
		new_game()


func start_mission(mission: String) -> void:
	progress.current_mission = mission
	mission_start_msec = Time.get_ticks_msec()
	goto(MISSIONS[mission])


func show_story(pages: Array, next_scene: String) -> void:
	pending_story = pages
	pending_next_scene = next_scene
	goto(SCENE_STORY)


func goto(path: String) -> void:
	get_tree().paused = false
	if Extras.lacks(path):
		Extras.then = path
		path = Extras.SCENE
	if not ResourceLoader.exists(path):
		push_error("Missing scene: " + path)
		path = SCENE_MENU
	CrashGuard.crumb("load " + path.get_file())
	_change.call_deferred(path)


## The same chapter from its start (or from the act that is set).
func again() -> void:
	goto(get_tree().current_scene.scene_file_path)


## The old scene is deleted the moment it is taken down. The engine's own way keeps
## it for the rest of the frame, out of the tree: whatever wakes up in there and asks
## for its tree closes the game on a phone.
func _change(path: String) -> void:
	var next := load(path) as PackedScene
	if next == null:
		push_error("Cannot open: " + path)
		return
	var tree := get_tree()
	var old := tree.current_scene
	tree.current_scene = null
	if old:
		old.free()
	var now := next.instantiate()
	tree.root.add_child(now)
	tree.current_scene = now
	_out_of_dark()


var _dark: CanvasLayer

## No page jumps out at him: each comes up out of the dark in a third of a second.
func _out_of_dark(card: Texture2D = null, slow := 0.32) -> void:
	if _dark:
		_dark.queue_free()
	_dark = CanvasLayer.new()
	_dark.layer = 110
	var c := ColorRect.new()
	c.color = Color(0.051, 0.0314, 0.0706)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.add_child(c)
	var t: TextureRect = null
	if card:                             # the opening card, as the engine showed it
		t = TextureRect.new()
		t.texture = card
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(t)
	add_child(_dark)
	var mine := _dark
	var tw := c.create_tween().set_ignore_time_scale(true)          # goes with it, should another page come first
	tw.tween_interval(0.55 if card else 0.1)
	if t:                                # first the card into the dark, or its edges would show
		tw.tween_property(t, "modulate:a", 0.0, 0.35)
	tw.tween_property(c, "modulate:a", 0.0, slow)
	tw.tween_callback(func():
		mine.queue_free()
		if _dark == mine:
			_dark = null)


var _greeted := false

## The menu as the first thing of all: the opening card gives way to it.
func greet() -> void:
	if not _greeted:
		_greeted = true
		_out_of_dark(load("res://assets/ui/store/splash.png"), 0.9)


func _exit_tree() -> void:
	Hindi.leave()


func _notification(what: int) -> void:
	# Pause when Android app is backgrounded / desktop window loses focus.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		app_focus_lost.emit()
		save_game()
