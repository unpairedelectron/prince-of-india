class_name MissionEndless
extends MissionCampaign
## Endless Valour / Daily Raid run (data/endless.gd generates the rooms).
## Rooms get harder as you go: field soldiers are scaled by the room they stand
## in, and arenas and commanders use the tier of the room you have reached.
## One defeat ends the run; falls only cost health. Score = rooms x 100 +
## defeats x 10 + best combo x 5. Mohur reward = score / 10.

var room := 1
var defeats := 0
var best_combo := 0
var _room_x: Array = []     ## x where each room starts
var _over := false


func _init() -> void:
	super._init()
	title = "Daily Raid - " + Endless.raid_title() if Endless.mode == "raid" else "Endless Valour"
	next_mission = ""
	next_scene = Game.SCENE_MENU


func _build_mission() -> void:
	super._build_mission()
	# room boundaries from the "Room N" objective triggers
	for t in built.C.TRIGGERS:
		if built.objectives.has(t[0]) and String(built.objectives[t[0]]).begins_with("Room "):
			_room_x.append(float(t[1]))
	_room_x.sort()
	for s in field_enemies:
		if is_instance_valid(s):
			s.apply_tier(Endless.room_tier(_room_at(s.global_position.x)), true, false)
	if Endless.twist == "glass_talwar":
		player.light_damage = player.light_damage.map(func(d): return d * 1.5)
		player.heavy_damage *= 1.5


func _ready() -> void:
	super._ready()
	ui.set_objective("Room 1   Score 0")
	player.combo_changed.connect(func(n): best_combo = maxi(best_combo, n))
	if Endless.twist == "glass_talwar":
		player.damage_taken_mult = 1.5


func _room_at(x: float) -> int:
	var r := 1
	for i in _room_x.size():
		if x >= _room_x[i]:
			r = i + 1
	return r


func score() -> int:
	return (room - 1) * 100 + defeats * 10 + best_combo * 5


func _on_trigger(id: String, body: Node) -> void:
	if built.objectives.has(id) and String(built.objectives[id]).begins_with("Room "):
		room = int(String(built.objectives[id]).substr(5))
		tier = Endless.room_tier(room)      # arenas and commanders spawned from now on
		Meta._set_stat_max("endless_room", room)
		ui.toast("ROOM %d" % room)
		ui.set_objective("Room %d   Score %d" % [room, score()])
		return
	super._on_trigger(id, body)


func _process(delta: float) -> void:
	super._process(delta)
	var n := Meta.stat("defeat")
	if not has_meta("d0"):
		set_meta("d0", n)
	var d: int = n - int(get_meta("d0"))
	if d != defeats:
		defeats = d
		ui.set_objective("Room %d   Score %d" % [room, score()])


func _on_player_defeated() -> void:
	_run_over(false)


func _finish() -> void:
	_run_over(true)


func _run_over(cleared: bool) -> void:
	if _over:
		return
	_over = true
	_complete = true
	var m: Dictionary = Meta._ensure()
	var sc := score() + (2000 if cleared else 0)
	var best_txt := ""
	if Endless.mode == "raid":
		Meta.add_stat("daily_raid")
		if m.raid_date != Meta.today():
			m.raid_date = Meta.today()
			m.best_raid = 0
		if sc > m.best_raid:
			m.best_raid = sc
			best_txt = "NEW BEST TODAY!"
		if has_node("/root/PlayGames"):
			get_node("/root/PlayGames").submit_score("daily_raid", sc)
	else:
		if room > m.best_endless:
			m.best_endless = room
			best_txt = "NEW RECORD!"
		if has_node("/root/PlayGames"):
			get_node("/root/PlayGames").submit_score("endless", sc)
	var reward := sc / 10
	Game.progress.coins = int(Game.progress.coins) + reward
	Meta.gain_xp(sc / 4)
	Game.save_game()
	ui.show_complete({"title": ("Daily Raid  -  " + Endless.raid_title()) if Endless.mode == "raid" else "Endless Valour",
		"time": _elapsed, "leaves": 0, "leaves_total": 0, "retries": retries,
		"coins": reward, "run": {"room": room, "defeats": defeats, "combo": best_combo, "score": sc, "best": best_txt, "cleared": cleared}})
