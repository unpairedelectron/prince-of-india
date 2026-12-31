extends Node
## The campaign map: progress survives a restart, only finished chapters can be
## started, every place can be tapped, and a win raises the banner.

var n := 0
var ok := 0


func check(what: String, good: bool) -> void:
	n += 1
	ok += int(good)
	print("ok   " if good else "FAIL ", what)


func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame


func open_map() -> CampaignMap:
	var m: CampaignMap = load(Game.SCENE_MAP).instantiate()
	add_child(m)
	await frames(4)
	return m


func buttons(m: CampaignMap) -> Array:
	return m._box.get_children().filter(func(c): return c is Button)


func _ready() -> void:
	Game.progress.side_done = {}
	var m := await open_map()
	check("starts at Haldighati", MewarCampaign.next_index() == 0 and m.chosen == 0)
	var view := get_viewport().get_visible_rect()
	for shape in [Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_window().size = shape
		await frames(4)
		view = get_viewport().get_visible_rect()
		var bad := []
		for i in m.places.size():
			m.choose(i)
			await frames(2)
			var p := m.spot(m.places[i].at)
			if not view.has_point(p) or m._panel.get_global_rect().has_point(p) or not view.encloses(m._panel.get_global_rect()):
				bad.append(m.places[i].id)
		check("every place in view beside its card at %s %s" % [shape, bad], bad.is_empty())
		check("land covers the screen at %s" % shape, m._land.get_global_rect().encloses(view))
	var honest := true
	for i in m.places.size():
		m.choose(i)
		var has_scene: bool = m.places[i].scene != ""
		honest = honest and buttons(m).size() == int(has_scene) and (not has_scene or ResourceLoader.exists(m.places[i].scene))
	check("only finished chapters offer a button", honest)
	# after a win: the way on to the next chapter, on the card itself
	var ways := []
	for st in MewarCampaign.STOPS:
		Game.progress.side_done[st.id] = true
		var on := NextCard.after(st.id)
		ways.append(on.stop.id if on else "")
		if on:
			on.free()
	check("each win shows the next chapter, the last one none %s" % [ways], ways == MewarCampaign.STOPS.slice(1).map(func(q): return q.id) + [""])
	Game.progress.side_done = {}
	m.choose(0)
	check("a new chapter opens with its story page", m._box.get_node_or_null("Next") == null and m._box.get_node_or_null("Ride") != null)
	m._pins[2].pressed.emit()
	check("tapping a place opens its card", m.chosen == 2)
	m.queue_free()
	await frames(2)
	# win it, through the same call a chapter makes
	var lv := SideLevel.new()
	Game.progress.side_done = {"haldighati": true}
	CampaignMap.just_won = "haldighati"
	Game.save_game()
	lv.free()
	Game.progress.side_done = {}
	Game.load_game()
	check("a won chapter is remembered after a restart", MewarCampaign.won("haldighati"))
	m = await open_map()
	check("the banner starts to rise", m._fresh == 0 and m.raise < 0.2 and m.road == 0.0)
	Engine.time_scale = 6.0
	await get_tree().create_timer(6.0).timeout
	Engine.time_scale = 1.0
	check("banner up, road drawn, next chapter is the hills", m.raise == 1.0 and m.road == 1.0 and MewarCampaign.STOPS[MewarCampaign.next_index()].id == "hills")
	check("only celebrated once", CampaignMap.just_won == "")
	var on := m._box.get_node_or_null("Next") as Button
	check("the won place sends him on to the next chapter: %s" % (on.text if on else "-"), on != null and on.text.contains("2.  The Aravalli Hills"))
	m.queue_free()
	await frames(2)
	Game.progress.side_done = {"haldighati": true, "hills": true}
	check("after the hills comes Dewair", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "dewair" and MewarCampaign.last_won() == 1)
	Game.progress.side_done = {"haldighati": true, "dewair": true}
	check("who won Dewair before there were hills is shown the hills", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "hills" and MewarCampaign.last_won() == 2)
	Game.progress.side_done = {"haldighati": true, "hills": true, "dewair": true}
	check("after Dewair the road goes on to Kumbhalgarh", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "kumbhalgarh" and MewarCampaign.last_won() == 2)
	Game.progress.side_done = {"haldighati": true, "hills": true, "dewair": true, "kumbhalgarh": true}
	check("and from there to Udaipur", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "udaipur" and MewarCampaign.last_won() == 3)
	Game.progress.side_done["udaipur"] = true
	check("then to Chavand, the last chapter", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "chavand" and MewarCampaign.last_won() == 4 and not MewarCampaign.finished())
	Game.progress.side_done["chavand"] = true
	check("after his last page the story goes on with his son", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "heir" and not MewarCampaign.finished())
	m = await open_map()
	m.choose(5)
	on = m._box.get_node_or_null("Next") as Button
	check("and the map offers that last page first: %s" % (on.text if on else "-"), on != null and on.text == "Read the last page")
	m.queue_free()
	await frames(2)
	Game.progress.side_done["heir"] = true
	check("after that nothing is left to win", MewarCampaign.ahead() == -1 and MewarCampaign.finished())
	m = await open_map()
	m.choose(6)
	on = m._box.get_node_or_null("Next") as Button
	check("and the map offers the last page: %s" % (on.text if on else "-"), on != null and on.text == "Read the last page")
	m.queue_free()
	await frames(2)
	check("and Chittor is never won", not MewarCampaign.STOPS.any(func(s): return s.id == "chittor"))
	await stories()
	Game.progress.side_done = {}
	Game.save_game()
	print("RESULT %d/%d passed" % [ok, n])
	get_tree().quit()


## The story pages and the menu: every chapter has its passages, each with a
## label, and the campaign leads from one to the next.
func stories() -> void:
	const LABELS := ["INSPIRED BY HISTORY", "TRADITIONAL ACCOUNT", "GAMEPLAY - FICTIONAL"]
	var good := true
	for s in MewarCampaign.STOPS:
		if s.scene == "":
			continue
		good = good and s.has("tale") and s.tale.size() >= 2 and s.tale.all(func(p): return p[0] in LABELS and str(p[1]).length() > 20)
		for f in Poster.files(s.get("poster", s.id)):
			good = good and ResourceLoader.exists(f)
	check("every chapter has a story with labels, and a picture", good)
	var front: GDScript = load("res://scripts/ui/main_menu.gd")
	var all: String = str(MewarCampaign.STOPS) + str(MewarCampaign.EPILOGUE) + str(MewarCampaign.NEXT) + str(front.get_script_constant_map().GALLERY)
	check("nothing is called a historical record while no source has been opened", not "HISTORICAL RECORD" in all and "INSPIRED BY HISTORY" in all)
	Game.progress.erase("films")
	Chronicle.stop = "udaipur"
	var page: Control = load(Game.SCENE_CHRONICLE).instantiate()
	add_child(page)
	for i in 30:
		await get_tree().process_frame
	check("the fort taken is shown before Udaipur's page", page._film != null and page._shown == 0 and not Film.waits("kumbhalgarh"))
	for i in 60:
		await get_tree().process_frame
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	Input.parse_input_event(tap)
	for i in 200:
		await get_tree().process_frame
	check("a tap ends it and the page goes on", page._film == null and page._shown > 0 and page.get_node_or_null("kumbhalgarh") == null)
	page.queue_free()
	page = load(Game.SCENE_CHRONICLE).instantiate()
	add_child(page)
	check("it is shown once", page._film == null)
	page.queue_free()
	var last: Dictionary = MewarCampaign.EPILOGUE
	check("so has the last page", last.tale.size() >= 3 and last.tale.all(func(p): return p[0] in LABELS and str(p[1]).length() > 20) and Poster.files(last.poster).size() == 1 and ResourceLoader.exists(Poster.files(last.poster)[0]))
	last = MewarCampaign.NEXT
	check("after Pratap's last page comes his son's chapter, and after that word of others", MewarCampaign.EPILOGUE.then == "heir" and last.when == "Coming soon" and last.tale.any(func(p): return "kings and queens" in p[1]) and ResourceLoader.exists(Poster.files(last.poster)[0]))
	Chronicle.stop = "next"
	page = load(Game.SCENE_CHRONICLE).instantiate()
	add_child(page)
	check("and it leads home, to nothing that is not there", page._pic.id == "home" and page._scene == "" and page._then == "" and page._go.text == "Main menu")
	page.queue_free()
	Game.progress.side_done = {}
	var order := []
	while MewarCampaign.ahead() >= 0 and order.size() < 20:
		var i := MewarCampaign.ahead()
		order.append(i)
		Game.progress.side_done[MewarCampaign.STOPS[i].id] = true
	var built := MewarCampaign.STOPS.filter(func(s): return s.scene != "").size()
	check("won one after another, the chapters come in their order %s" % [order], order == range(built))
	Game.progress.side_done = {}
	for shape in [Vector2i(1560, 720), Vector2i(1280, 720)]:
		get_window().size = shape
		await frames(3)
		var view := get_viewport().get_visible_rect()
		var bad := []
		for s in MewarCampaign.STOPS + [MewarCampaign.EPILOGUE, MewarCampaign.NEXT]:
			if s.get("scene", "x") == "":
				continue
			Chronicle.stop = s.id
			var c: Chronicle = load(Game.SCENE_CHRONICLE).instantiate()
			add_child(c)
			await frames(4)
			if not view.encloses(c._words.get_global_rect()):
				bad.append([s.id, c._words.get_global_rect()])
			for k in s.tale.size():
				c._next()
			if c._shown != s.tale.size() or c._scene != s.get("scene", ""):
				bad.append(s.id)
			c.queue_free()
			await frames(2)
		check("the story pages fit at %s %s" % [shape, bad], bad.is_empty())
	var menu: Control = load(Game.SCENE_MENU).instantiate()
	add_child(menu)
	await frames(4)
	check("the menu offers the first chapter to a new player", menu._where().contains("1.  Haldighati"))
	var show: MenuShow = menu._show
	var seen := []
	for k in range(1, MenuShow.SLIDES.size()):
		show.turn(k)
		await frames(2)
		seen.append(show._now != null and show._now.id == MenuShow.SLIDES[k][0] and show._now._set != null)
	show.turn(0)
	check("every picture of the menu can be shown", seen.all(func(v): return v) and show._now == null)
	menu._on_chapters()
	await frames(3)
	var view := get_viewport().get_visible_rect()
	var panel: Control = menu._overlay.get_child(0).get_child(0)
	check("the chapter list fits the screen", view.encloses(panel.get_global_rect()))
	menu.queue_free()
	await frames(2)
	Game.progress.side_done = {"haldighati": true, "hills": true}
	check("and later the next one", MewarCampaign.STOPS[MewarCampaign.ahead()].id == "dewair")
