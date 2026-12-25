class_name DuelAgain
extends Node
## A won chapter's commander, met again: straight to the duel, against the
## clock. One fall ends it. The best time is kept (Game.progress["duels"]).
## Nothing else counts here: no prize, no suns, no story. GAMEPLAY - FICTIONAL.

signal never                     ## the story's own ending waits for this for good

static var next := ""            ## the chapter that is to open at its duel

var lv: SideLevel
var t := 0.0                     ## how long they have fought
var struck := 0
var done := false
var _foe: Foe3D
var _hp := 100.0
var _on := false


static func open(s: Dictionary) -> void:
	next = s.id
	Audio.stop_all_loops()
	Game.goto(s.scene)


static func best(id: String) -> float:
	return float((Game.progress.get("duels", {}) as Dictionary).get(id, 0.0))


static func words(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## Called when a level has been built and before it starts.
static func take(level: SideLevel) -> DuelAgain:
	var mine := next == level.level_id and next != ""
	next = ""
	if not mine:
		return null
	var d := DuelAgain.new()
	d.lv = level
	level.add_child(d)
	level.set_start("duel")
	return d


## The commander is there: the clock runs.
func begin(f: Foe3D) -> void:
	_foe = f
	_on = true
	_hp = lv.hero.hp
	lv.hero.health_changed.connect(func(hp: float, _m: float):
		struck += int(hp < _hp - 0.5 and _on)
		_hp = hp)
	f.defeated.connect(func(_f): _on = false)


func _physics_process(delta: float) -> void:
	if _on:
		t += delta


func over(won: bool) -> void:
	if done:
		return
	done = true
	_on = false
	lv.band_quiet()
	var id := lv.level_id
	var was := best(id)
	var body := ""
	if won:
		body = "It took him %s, and he was %s." % [words(t), "not struck once" if struck == 0 else ("struck once" if struck == 1 else "struck %d times" % struck)]
		if was <= 0.0 or t < was:
			var all: Dictionary = Game.progress.get("duels", {})
			all[id] = snappedf(t, 0.1)
			Game.progress["duels"] = all
			Game.save_game()
			body += "\n\nNo duel here was faster."
		else:
			body += "\n\nHis fastest:  %s." % words(was)
	else:
		await lv.wait(1.5)
		body = "The duel is lost after %s. His opponent had %d of 100 left." % [words(t), ceili(100.0 * _foe.hp / _foe.max_hp) if is_instance_valid(_foe) else 100]
		if was > 0.0:
			body += "\n\nHis fastest:  %s." % words(was)
	lv.hud.end_card("THE DUEL", body, [], "To the map", func():
		next = id
		get_tree().reload_current_scene(), "Fight again")
