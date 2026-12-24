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
	check("then to Chavand, which is not built yet", MewarCampaign.STOPS[MewarCampaign.next_index()].id == "chavand" and MewarCampaign.STOPS[MewarCampaign.next_index()].scene == "" and MewarCampaign.last_won() == 4)
	check("and Chittor is never won", not MewarCampaign.STOPS.any(func(s): return s.id == "chittor"))
	Game.progress.side_done = {}
	Game.save_game()
	print("RESULT %d/%d passed" % [ok, n])
	get_tree().quit()
