extends Node
## Rewards from beaten commanders: whose they are, that nothing adds up, the page
## that shows them, and what they do in a fight.
## Run: godot --headless --path . --fixed-fps 60 res://tests/gear_test.tscn

var _ok := 0
var _bad := 0
var lv: SideLevel


func check(what: String, good: bool, note := "") -> void:
	_ok += int(good)
	_bad += int(not good)
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.006


func fresh(chapters: Array = []) -> void:
	Game.progress = Game.FRESH.duplicate(true)
	for c in chapters:
		Game.progress.side_done[c] = true


## As after closing the game and opening it again.
func restart() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()


func open(id: String, at: String) -> void:
	if lv:
		lv.queue_free()
		await frames(3)
	lv = load("res://scenes/side/%s.tscn" % id).instantiate()
	lv.set_start(at)
	add_child(lv)
	await until(func(): return lv.hero != null and lv.hud.may_pause(), 600)


## What a cut of 20, a blow of 10 and a caught blow come to.
func measure() -> Array:
	var h := lv.hero
	h.set_physics_process(false)
	var f := lv.foe("brute", h.global_position.x + 1.5, h.global_position.y)
	f.set_physics_process(false)
	var was := f.hp
	h._land(f, f.global_position + Vector3.UP, 20.0, true, Vector3.RIGHT)
	var cut := was - f.hp
	f.queue_free()
	h.kindled = 0.0
	h.hp = h.MAX_HP
	h._iframes = 0.0
	h.state = Hero3D.S.MOVE
	h.take_hit({"damage": 10.0, "dir": -h.forward()})
	var lost := h.MAX_HP - h.hp
	h.hp = h.MAX_HP
	h.stamina = 100.0
	h._iframes = 0.0
	h.state = Hero3D.S.BLOCK
	h._block_t = 1.0
	h.take_hit({"damage": 10.0, "dir": -h.forward()})
	var cost := 100.0 - h.stamina
	h._block_t = Hero3D.PARRY * 1.15
	h.stamina = 100.0
	h.state = Hero3D.S.BLOCK
	var late := h.take_hit({"damage": 10.0, "dir": -h.forward()}) == "parried"
	h.state = Hero3D.S.MOVE
	h.hp = h.MAX_HP
	Engine.time_scale = 1.0
	return [cut, lost, cost, late]


func _ready() -> void:
	Game.settings.difficulty = "normal"
	# --- whose it is
	fresh()
	check("nothing is his before a victory", Gear.ALL.keys().all(func(id): return not Gear.owned(id)))
	Gear.wear("sandstorm")
	check("and he cannot put on what he has not won", Gear.worn("blade") == "")
	check("every chapter leaves one piece", MewarCampaign.STOPS.all(func(s): return Gear.reward_of(s.id) != ""))
	var real := ["Bahlol", "Abdullah", "Sultan", "Pratap", "Khan", "Man Singh", "Chetak"]
	check("no piece bears a name out of history", Gear.ALL.values().all(func(g): return not real.any(func(r): return r in g.name)))
	fresh(["haldighati", "hills", "dewair", "kumbhalgarh", "udaipur", "chavand"])
	Gear.wear("sandstorm")
	check("the first blade: 15% more", near(Gear.sum("cut"), 1.15))
	Gear.wear("mistlight")
	check("the second takes its place, nothing adds up", near(Gear.sum("cut"), 1.30) and not Gear.wears("sandstorm"))
	Gear.wear("nightrain")
	check("the first mail: 15% less", near(Gear.sum("taken"), 0.85))
	Gear.wear("thunderhide")
	check("the second: 25% less in all", near(Gear.sum("taken"), 0.75))
	Gear.wear("embergate")
	Gear.wear("mountain")
	restart()
	check("all of it is on disk at once", Gear.wears("mistlight") and Gear.wears("thunderhide") and Gear.wears("embergate") and Gear.wears("mountain"))
	Game.progress["gear"] = {"blade": "nonsense", "mail": 7}
	check("a damaged entry is nothing worn", Gear.worn("blade") == "" and Gear.worn("mail") == "")

	# --- what it does
	fresh(["haldighati", "hills", "dewair", "kumbhalgarh", "udaipur", "chavand"])
	await open("dewair", "duel")
	var own := measure()
	check("bare, he is as he was", lv.hero.MAX_HP == 100.0 and near(own[1], 10.0) and near(own[2], 14.0) and not own[3], str(own))
	for id in ["mistlight", "thunderhide", "embergate", "mountain"]:
		Gear.wear(id)
	lv.hero.hp = 50.0
	lv.hero.outfit()
	check("more health, and as badly hurt as before", near(lv.hero.MAX_HP, 120.0) and near(lv.hero.hp, 60.0), "%.1f of %.1f" % [lv.hero.hp, lv.hero.MAX_HP])
	var with := measure()
	check("cuts 30% harder", near(with[0] / own[0], 1.30), str(with))
	check("blows 25% weaker", near(with[1] / own[1], 0.75))
	check("a block costs 30% less", near(with[2] / own[2], 0.70))
	check("and a blow is turned a little later than without", with[3])
	lv.hero._iframes = 0.0
	lv.hero.state = Hero3D.S.BLOCK
	lv.hero._block_t = 1.0
	check("a great blow still goes through any shield", lv.hero.take_hit({"damage": 10.0, "dir": -lv.hero.forward(), "unblockable": true}) == "hit")

	# --- the page after a victory
	fresh()
	await open("haldighati", "duel")
	lv.complete("WON", "")
	await frames(2)
	var card: RewardCard = lv.hud.find_child("RewardCard", true, false)
	check("the first victory shows its reward", card != null and card._ids == ["sandstorm"])
	restart()
	check("closed on that page, the reward is not lost", Gear.owned("sandstorm") and Gear.unseen() == ["sandstorm"])
	if card:
		var said := card.find_child("Stats", true, false).get_children().filter(func(c): return c is Label).map(func(c): return c.text)
		check("before and after stand side by side", said == ["Damage of his cuts", "100%", "115%"], str(said))
		(card.find_child("Equip", true, false) as Button).pressed.emit()
	await frames(2)
	restart()
	check("Equip puts it on, on disk", Gear.wears("sandstorm") and Gear.unseen().is_empty())
	check("the page goes away and the chapter's own is there", lv.hud.find_child("RewardCard", true, false) == null)
	await open("haldighati", "duel")
	lv.complete("WON", "")
	await frames(2)
	check("a second victory shows none", lv.hud.find_child("RewardCard", true, false) == null)
	lv.queue_free()
	lv = null
	await frames(3)

	# --- somebody who won before there were rewards
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "settings": {}, "progress": {"side_done": {"haldighati": true, "hills": true, "dewair": true, "kumbhalgarh": true, "udaipur": true}, "arms_won": ["khan_tegha", "kiladar_dhal"], "sword": "khan_tegha", "shield": "kiladar_dhal"}}))
	f.close()
	restart()
	check("an old save has the rewards of its chapters", Gear.unseen().size() == 5 and WarPrizes.carried("sword") == "khan_tegha")
	var m := CampaignMap.new()
	add_child(m)
	await frames(3)
	card = m.find_child("RewardCard", true, false)
	check("the map shows them all on one page", card != null and card._ids.size() == 5)
	if card:
		(card.find_child("Equip", true, false) as Button).pressed.emit()
	await frames(2)
	check("and the best of each are put on", Gear.wears("mistlight") and Gear.wears("nightrain") and Gear.wears("embergate") and Gear.wears("mountain"))
	m.queue_free()
	await frames(2)
	m = CampaignMap.new()
	add_child(m)
	await frames(3)
	check("once", m.find_child("RewardCard", true, false) == null)
	m.queue_free()

	# --- gold in the ring
	fresh(["haldighati", "heir"])
	Gear.wear("regalia")
	check("the regalia adds no strength", Gear.EFFECTS.all(func(e): return Gear.sum(e[0]) == 1.0))
	await open("haldighati", "stand")
	check("it is worn in the ring", lv.hero.robe == "regalia")
	await open("haldighati", "duel")
	check("and nowhere else", lv.hero.robe == "")
	fresh()
	Game.save_game()
	print("RESULT %d/%d passed" % [_ok, _ok + _bad])
	get_tree().quit(int(_bad > 0))
