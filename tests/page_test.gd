extends Node
## Every page of the game, on three shapes of screen: no word and no button
## stands outside, except in a list that is meant to be drawn along.

const SHAPES := {"16:9": Vector2i(1280, 720), "a long phone": Vector2i(1600, 720), "a tablet": Vector2i(1024, 768)}
var _ok := 0
var _bad := 0
var shape := ""


## hindi_test looks at the same pages in the other language.
func lang() -> String:
	return "en"


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok else "   " + more))


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func whole(what: String, page: Node) -> void:
	await frames(5)
	var view := get_viewport().get_visible_rect().grow(1.0)
	var out := []
	for c: Control in page.find_children("*", "Control", true, false):
		if not (c is Label or c is BaseButton or c is Range) or not c.is_visible_in_tree() or (c is Label and c.text == ""):
			continue
		var p := c.get_parent()
		while p and not p is ScrollContainer:
			p = p.get_parent()
		if p or (c is ScrollBar):
			continue
		var r := c.get_global_rect()
		if c is Label:             # its words, not its box
			var w: float = minf(r.size.x, c.get_theme_font("font").get_multiline_string_size(c.atr(c.text), HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x)
			var x := r.position.x + (0.0 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else (r.size.x - w) * (0.5 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
			r = Rect2(x, r.position.y, w, r.size.y)
		if not view.encloses(r):
			out.append("%s %s" % [(c.get("text") if c.get("text") else c.name), r])
	check("%s: %s" % [shape, what], out.is_empty(), "; ".join(out.slice(0, 4)))


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var keep: Dictionary = Game.settings.duplicate(true)
	Game.settings.touch_controls = "on"
	Game.with_pad = true
	Game.settings.language = lang()
	Hindi.apply(lang())
	for s: String in SHAPES:
		shape = s
		get_window().size = SHAPES[s]
		await frames(3)
		var v := get_viewport().get_visible_rect().size
		check("%s: the screen has that shape" % s, absf(v.x / v.y - float(SHAPES[s].x) / SHAPES[s].y) < 0.02, str(v))
		await _menu()
		await _map()
		await _fight()
	Game.settings = keep
	_more()
	print("%s pages: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)


func _more() -> void:
	pass


func _menu() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	var m: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(m)
	await frames(5)
	for page: String in ["_on_chapters", "_on_gallery", "_on_settings", "_on_credits", "_on_licences", "_on_privacy"]:
		m.call(page)
		await whole(page.trim_prefix("_on_"), m._overlay)
	m.queue_free()
	await frames(2)


func _map() -> void:
	for won in [false, true]:
		Game.progress = Game.FRESH.duplicate(true)
		if won:
			for stop in MewarCampaign.STOPS:
				Game.progress.side_done[stop.id] = true
			for id in Gear.ALL:
				if "gear_owned" in Game.progress and not id in Game.progress.gear_owned:
					Game.progress.gear_owned.append(id)
		var m: Control = load("res://scenes/menus/campaign_map.tscn").instantiate()
		add_child(m)
		await frames(3)
		for c in m.get_children():
			if c is RewardCard:
				await whole("the rewards", c)
				c.queue_free()
		await frames(2)
		for i in MewarCampaign.STOPS.size():
			m.choose(i)
			await whole("the map, %s%s" % [MewarCampaign.STOPS[i].id, ", all won" if won else ""], m)
		var under := []
		for b: Control in m._pins:
			for other: Control in [m._shop, m._ring, m._back]:
				if other.get_global_rect().grow(6.0).intersects(Rect2(b.get_global_rect().get_center() + Vector2(-20, -6), Vector2(130, 44))):
					under.append("%s under %s" % [m._pins.find(b), other.name])
		check("%s: no button of the map lies on a place" % shape, under.is_empty(), str(under))
		for page: String in ["_armoury", "_arena", "_arms"]:
			var had := m.get_children()
			m.call(page)
			await frames(2)
			for c in m.get_children():
				if not c in had:
					await whole("%s%s" % [page.trim_prefix("_"), ", all won" if won else ""], c)
					c.queue_free()
			await frames(2)
		m._robes()
		await whole("robes%s" % (", all won" if won else ""), m)
		m.queue_free()
		await frames(2)


func _fight() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Haldighati.start_at = "duel"
	var lv: SideLevel = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	Haldighati.start_at = ""
	for i in 60:
		await get_tree().physics_frame
	await whole("the fight", lv.hud._root)
	lv.hud._pause()
	await whole("the pause", lv.hud)
	get_tree().paused = false
	HelpCard.ask(lv, lv.boss)
	await whole("the help", lv.get_node("HelpCard"))
	lv.get_node("HelpCard").queue_free()
	get_tree().paused = false
	var pad := PadPage.open(lv.hud._root, func(): pass)
	await whole("the controller", pad)
	pad.queue_free()
	lv.queue_free()
	await frames(3)
