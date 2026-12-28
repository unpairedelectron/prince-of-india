extends Node
## Gold: what pays, that nothing is lost or had twice, the armoury, the flask and
## the help after three falls.
## Run: godot --headless --path . --fixed-fps 60 res://tests/gold_test.tscn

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
		await get_tree().process_frame
	return false


func fresh(chapters: Array = []) -> void:
	Game.progress = Game.FRESH.duplicate(true)
	for c in chapters:
		Game.progress.side_done[c] = true


func restart() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()


func shut() -> void:
	if lv:
		lv.queue_free()
		lv = null
		await frames(3)


func open(id: String, at := "") -> void:
	await shut()
	lv = load("res://scenes/side/%s.tscn" % id).instantiate()
	if at != "":
		lv.set_start(at)
	add_child(lv)
	await until(func(): return lv.hero != null and lv.hud.may_pause(), 900)


func fell(arch: String) -> void:
	var f := lv.foe(arch, lv.hero.global_position.x + 3.0, lv.hero.global_position.y)
	await frames(1)
	f.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})


func ready_boss() -> Foe3D:
	Input.action_press("move_right")                # to where he waits
	await until(func(): return is_instance_valid(lv.get("boss")) and lv.hud._boss == lv.boss, 2500)
	Input.action_release("move_right")
	await until(func(): return lv.get("boss") is Foe3D and lv._rival == lv.boss and lv.hud._boss == lv.boss and lv.hero.input_enabled, 1500)
	return lv.boss


## Struck down once, and back again.
func lose() -> void:
	for i in 60:
		lv.hero._iframes = 0.0
		lv.hero.take_hit({"damage": 500.0, "dir": Vector3(1, 0, 0), "unblockable": true})
		if lv.hero.state == Hero3D.S.DEAD:
			break
		await frames(2)
	await until(func(): return lv.hero.state != Hero3D.S.DEAD or get_tree().paused, 900)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Game.settings.difficulty = "normal"

	# --- chapters and suns pay once
	fresh()
	check("he begins with nothing", Gear.gold() == 0)
	Game.progress.side_done["haldighati"] = true
	Game.progress.suns["haldighati"] = [true, true, false]
	Gear.settle()
	check("a chapter 60, a sun 20", Gear.gold() == 100, str(Gear.gold()))
	Gear.settle()
	Gear.settle()
	check("and never twice", Gear.gold() == 100)
	Game.save_game()
	restart()
	check("not even after the app was closed", Gear.gold() == 100)
	Game.progress.suns["haldighati"] = [true, true, true]
	Gear.settle()
	check("the sun won later brings its own", Gear.gold() == 120)

	# --- an old save
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "settings": {}, "progress": {"side_done": {"haldighati": true, "hills": true, "dewair": true}, "coins": 4321}}))
	f.close()
	restart()
	check("an old save is paid for its chapters, once", Gear.gold() == 240, str(Gear.gold()))
	Game.save_game()
	restart()
	check("and stays so", Gear.gold() == 240)
	check("the old coins are another thing", Game.progress.coins == 4321)
	Game.progress["gold"] = -50.0
	Game.save_game()
	restart()
	check("a damaged number is no debt", Gear.gold() == 0)

	# --- the armoury
	fresh()
	Game.progress["gold"] = 400
	check("he cannot buy what he cannot pay", not Gear.buy("riveted") and Gear.gold() == 400)
	check("he buys", Gear.buy("quilted") and Gear.gold() == 250 and Gear.wears("quilted"))
	restart()
	check("on disk at once, the piece and the price", Gear.gold() == 250 and Gear.owned("quilted") and Gear.wears("quilted"))
	check("not the same thing twice", not Gear.buy("quilted") and Gear.gold() == 250 and Game.progress.bought == ["quilted"])
	Game.progress.side_done["hills"] = true
	Gear.wear("nightrain")
	check("the reward takes the coat's place", is_equal_approx(Gear.sum("taken"), 0.85))
	fresh(["hills", "haldighati"])
	Game.progress["gold"] = 1300
	check("nothing weaker than what he has is sold", not Gear.buy("quilted") and Gear.gold() == 1300)
	check("what is better is, and he puts it on", Gear.buy("folded") and Gear.wears("folded") and is_equal_approx(Gear.sum("cut"), 1.22))
	check("the game suggests what helps and what he can pay", Gear.advice() == "riveted")
	Game.progress["gold"] = 260
	check("with less, something for less", Gear.advice() == "longbreath", Gear.advice())
	Game.progress["gold"] = 20
	check("and nothing if there is nothing", Gear.advice() == "")
	# --- the reckoning of documentation/GOLD.md
	var all_costs: int = (Gear.ALL.values() + ArmSkills.ALL.values()).reduce(func(n, g): return n + int(g.get("price", 0)), 0)
	var held: int = Gear.HELD.values().reduce(func(n, g): return n + g, 0)
	var officers := 7 * int(Gear.PAY.boss)
	for c in Champions.ALL.values():
		officers += c.size() * int(Gear.PAY.second)
	var first := held + officers + 7 * (Gear.PAY_CHAPTER + 3 * Gear.PAY_SUN)
	print("GOLD all costs %d, a perfect first march brings %d, each later one %d" % [all_costs, first, officers])
	check("every chapter holds its gold", Gear.HELD.keys() == MewarCampaign.STOPS.map(func(s): return s.id).filter(func(i): return Gear.HELD.has(i)) and Gear.HELD.size() == 7)
	check("a first march with every sun buys a quarter to a third", first >= all_costs / 4 and first <= all_costs / 3, "%d of %d" % [first, all_costs])
	check("a later one brings less than the cheapest pair", officers > 0 and officers < 350, str(officers))
	check("the first chapter, won with one sun, buys something", 64 + 35 + Gear.PAY_CHAPTER + Gear.PAY_SUN >= 150)

	# --- the page on the map
	fresh(["haldighati"])
	Game.progress["gold"] = 350
	Game.progress["gear_seen"] = ["sandstorm"]
	var m := CampaignMap.new()
	add_child(m)
	await frames(3)
	check("the map shows the gold", "350" in m._shop.text, m._shop.text)
	m._shop.pressed.emit()
	await frames(2)
	var page: ArmouryPage = m.find_child("ArmouryPage", true, false)
	check("the armoury opens with everything in it", page != null and page.find_children("Gear_*", "Button", true, false).size() == Gear.ALL.size())
	var row := func(id: String) -> Button: return page.find_child("Gear_" + id, true, false)
	check("what he cannot pay cannot be pressed", row.call("riveted").disabled and row.call("mistlight").disabled and not row.call("flask").disabled)
	row.call("flask").pressed.emit()
	await frames(2)
	check("one tap only asks", not Gear.owned("flask") and Gear.gold() == 350)
	row.call("flask").pressed.emit()
	await frames(2)
	check("the second buys", Gear.wears("flask") and Gear.gold() == 0)
	m._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check("back closes the armoury, not the map", m.is_inside_tree())
	page._close()
	await frames(2)
	check("and the map knows what is left", m._shop.text.ends_with("0"), m._shop.text)
	m.queue_free()
	await frames(2)

	# --- in a chapter: men, checkpoints, a fall
	fresh()
	await open("haldighati")
	check("gold counts on the way", lv._pays)
	var had := lv._purse
	await fell("minion")
	await fell("soldier")
	await fell("brute")
	check("1, 2 and 5 for small, trained and great", lv._purse - had == 8, str(lv._purse - had))
	check("the gold is seen for a moment", lv.hud._gold.modulate.a > 0.5 and lv.hud._gold._n.text == str(lv._purse))
	check("not his before he is on record", Gear.gold() == 0)
	lv.cp_pos.x += 1.0
	await frames(3)
	var mine := Gear.gold()
	check("at the checkpoint it is", mine == had + 8 and lv._purse == 0, str(mine))
	restart()
	check("on disk", Gear.gold() == mine)
	await fell("soldier")
	lv.hero.mount = null if lv.hero.mount == null else lv.hero.mount
	await lose()
	await frames(60)
	Gear.note_found("haldighati", Gear.left_in("haldighati") - 3)
	lv._found = 0
	lv._purse = 0
	await fell("soldier")
	await fell("soldier")
	check("a chapter holds only so much", lv._purse == 3 and lv._found == 3, "%d" % lv._purse)
	await fell("brute")
	check("then its men carry nothing", lv._purse == 3)
	lv._purse = 0
	lv._found = 0
	Gear.note_found("nowhere", 5)
	check("a place without gold has none", Gear.left_in("nowhere") == 0)
	Game.progress["gold_found"] = "x"
	check("a damaged note is no error", Gear.left_in("haldighati") == Gear.HELD.haldighati)
	check("men who come back take their gold with them", lv._purse == 0 and Gear.gold() == mine, "%d %d" % [lv._purse, Gear.gold()])

	# --- the commander, the help, the flask
	fresh(["haldighati"])
	Gear.settle()
	Game.progress["gold"] = 610
	Game.progress["paid"] = {"haldighati": [true, true, true, true]}
	await open("hills", "duel")
	var b: Foe3D = await ready_boss()
	b.set_physics_process(true)
	lv.lives = 9                                     # more falls than three, as on Easy
	for i in 2:
		await lose()
		await frames(40)
	check("two falls: no offer", lv.find_child("HelpCard", false, false) == null and not get_tree().paused)
	await lose()
	await until(func(): return get_tree().paused, 300)
	var card: HelpCard = lv.get_children().filter(func(c): return c is HelpCard).front()
	check("after the third help is offered, and the fight waits", card != null and get_tree().paused)
	check("with one thing he can pay", card != null and card._buy != null and "Seven Folds" in card._buy.text)
	if card:
		card._buy.pressed.emit()
		check("bought there, it is on him at once", Gear.wears("folded") and is_equal_approx(lv.hero._cut_k, 1.22) and Gear.gold() == 10)
		(card.find_child("No", true, false) as Button).pressed.emit()
	await frames(3)
	check("he may say no", not lv._help and not get_tree().paused)
	lv.hero.hp = 25.0
	await frames(3)
	check("then nothing is given", lv.hero.hp <= 25.0)
	for i in 3:
		await lose()
		await frames(40)
	await until(func(): return get_tree().paused, 300)
	card = lv.get_children().filter(func(c): return c is HelpCard and not c.is_queued_for_deletion()).front()
	check("three falls later it is asked again", card != null)
	if card:
		(card.find_child("Yes", true, false) as Button).pressed.emit()
	await frames(3)
	lv.hero.hp = 25.0
	await until(func(): return lv.hero.hp > 30.0, 200)
	check("accepted, it binds his wound: 40", absf(lv.hero.hp - 65.0) < 0.6, str(lv.hero.hp))
	lv.hero.hp = 25.0
	await frames(5)
	check("once in a try", lv.hero.hp <= 25.0)
	Game.progress.bought.append("flask")
	Gear.wear("flask")
	await until(func(): return lv.hero.hp > 30.0, 200)
	check("the flask gives its 25 besides", absf(lv.hero.hp - 50.0) < 0.6, str(lv.hero.hp))
	await lose()
	await frames(60)
	lv.hero.hp = 25.0
	await until(func(): return lv.hero.hp > 30.0, 200)
	check("the next try has the help again", absf(lv.hero.hp - 65.0) < 0.6, str(lv.hero.hp))
	Game.progress["gold"] = 0
	lv._purse = 0
	b.turning = 0.0
	b.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	check("the commander is worth 25", lv._spoils == Gear.PAY.boss)
	lv.complete("WON", "x")
	check("won: his 25 and the chapter's 60, no sun for falls", Gear.gold() == 85 + 20 * MewarCampaign.suns("hills").count(true), "%d %s" % [Gear.gold(), MewarCampaign.suns("hills")])
	check("the last page says what it brought", "+%d" % Gear.gold() in lv._brought(), lv._brought())
	restart()
	check("on disk", Gear.gold() == 85 + 20 * MewarCampaign.suns("hills").count(true))

	# --- what can be had over and over pays nothing
	fresh(["haldighati"])
	await open("haldighati", "stand")
	await fell("brute")
	check("the ring pays nothing", not lv._pays and lv._purse == 0)
	Haldighati.start_at = ""
	await shut()
	DuelAgain.next = "dewair"
	await open("dewair")
	check("nor does a duel fought again", not lv._pays)
	await shut()
	fresh()
	Game.save_game()
	print("RESULT %d/%d passed" % [_ok, _ok + _bad])
	get_tree().quit(int(_bad > 0))
