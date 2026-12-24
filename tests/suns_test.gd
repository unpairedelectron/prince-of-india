extends Node
## The three suns of a chapter: what earns them, that they stay earned, that a
## test shortcut earns only the first, and that every chapter has its deed.
## Run: godot --headless --fixed-fps 60 res://tests/suns_test.tscn

var passed := 0
var total := 0


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open(id: String, at := "") -> SideLevel:
	match id:
		"hills": Hills.start_at = at
		"udaipur": Udaipur.start_at = at
	var lv: SideLevel = load("res://scenes/side/%s.tscn" % id).instantiate()
	add_child(lv)
	await frames(12)
	return lv


func lit() -> int:
	return MewarCampaign.suns("hills").count(true)


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	Game.progress["side_done"] = {}
	Game.progress["suns"] = {}
	for s in MewarCampaign.STOPS:
		check("%s has a deed" % s.name, str(s.get("deed", "")).length() > 8 and MewarCampaign.suns(s.id).count(true) == 0)

	var a := await open("hills", "duel")
	a.complete("A", "B")
	check("from a test shortcut only the first sun is earned", lit() == 1 and not a.whole)
	a.queue_free()
	await frames(4)

	var b := await open("hills")
	check("from the beginning all three can be", b.whole and b.fell == 0)
	(b as Hills).seen = 2
	b.complete("A", "B")
	check("noticed, he does not get the third", MewarCampaign.suns("hills") == [true, true, false])
	b.queue_free()
	await frames(4)

	var c := await open("hills")
	c.hero.take_hit({"damage": 9999.0, "source": null, "dir": Vector3.LEFT})
	await frames(200)
	check("a fall is counted (%d)" % c.fell, c.fell == 1)
	c.complete("A", "B")
	check("the deed earns it, and what was earned before stays", MewarCampaign.suns("hills") == [true, true, true])
	var row: Array = c.hud.find_children("*", "SunRow", true, false)
	check("the end page shows them", row.size() == 1 and row[0]._medals.size() == 3)
	await frames(200)
	check("all lit when the parade is over", row.size() == 1 and row[0]._medals.all(func(m): return m.on))
	c.queue_free()
	await frames(4)
	check("three of eighteen", MewarCampaign.suns_in_all() == 3)

	var lv := await open("udaipur")
	(lv as Udaipur).overboard = 3
	check("three men in the lake are not enough", not lv.deed_done())
	(lv as Udaipur).overboard = 4
	check("four are", lv.deed_done())
	lv.queue_free()
	await frames(4)

	var m: Control = load(Game.SCENE_MAP).instantiate()
	add_child(m)
	await frames(6)
	m.choose(1)
	await frames(3)
	var line: Node = m.find_child("Suns", true, false)
	check("the map shows them too", line != null and (line.get_child(3) as Label).text.contains("All three"))
	m.choose(2)
	await frames(3)
	check("and names what is still open", m._box.find_children("*", "Label", true, false).any(func(l): return l.text.contains("He never fell")))
	var p: Control = m._panel
	check("the card fits the screen (%.0f of %.0f)" % [p.size.y, m.size.y], p.size.y < m.size.y)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
