class_name ArenaPage
extends Control
## Before a duel: who you are, whom you meet, how good he is.

signal closed

const LEVELS := ["Easy", "Fair", "Hard", "Master"]
var _mine: Array[Button] = []
var _his: Array[Button] = []
var _how: Array[Button] = []
var _say: Label
var _done: Button
var _rank: Label
var _strike: Button
var _sure := false
var _out: ArenaNet               ## while he is being struck out


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.92)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	mid.add_child(v)
	v.add_child(UiKit.label("The Arena", 34, Color("fff0cc")))
	v.add_child(UiKit.label("Everybody is equally strong here: no gear, no skills, no gold.   GAMEPLAY - FICTIONAL: these men never met like this.", 16))
	_day(v)
	_mine = _row(v, "You fight as", func(i): Arena.mine = DuelMen.ORDER[i])
	_his = _row(v, "Against the computer", func(i): Arena.his = DuelMen.ORDER[i])
	_say = UiKit.label("", 18, Color(Game.C_GOLD))
	v.add_child(_say)
	v.add_child(UiKit.label("A shield raised at the last moment throws a cut back.  A great blow goes through a shield.  A quick cut stops a great blow.", 17))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for i in LEVELS.size():
		var b := UiKit.button(LEVELS[i], func():
			Arena.level = i
			_mark(), 150)
		b.name = "Level_%d" % i
		b.custom_minimum_size.y = 50
		h.add_child(b)
		_how.append(b)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 20)
	v.add_child(foot)
	_done = UiKit.button("Back", _close, 200)
	_done.name = "Done"
	foot.add_child(_done)
	var go := UiKit.button("Fight the computer", func(): Arena.open(Arena.mine, Arena.his, Arena.level), 280)
	go.name = "Fight"
	foot.add_child(go)
	if ArenaNet.address() == "":                         # no server yet: said plainly, and nothing to press
		var soon := UiKit.button("Online duels: coming soon", Callable(), 330)
		soon.name = "Soon"
		soon.disabled = true
		soon.focus_mode = FOCUS_NONE
		foot.add_child(soon)
	else:
		var find := UiKit.button("Find an opponent", func():
			var s := ArenaSeek.new()
			s.name = "Seek"
			add_child(s), 280)
		find.name = "Find"
		find.add_theme_color_override("font_color", Color("ffcf5e"))
		foot.add_child(find)
		_rank = UiKit.label("", 17, Color(Game.C_GOLD))
		var last := HBoxContainer.new()
		last.alignment = BoxContainer.ALIGNMENT_CENTER
		last.add_theme_constant_override("separation", 24)
		v.add_child(last)
		last.add_child(_rank)
		_strike = UiKit.button("Delete my arena record", _delete, 300)
		_strike.name = "Delete"
		_strike.custom_minimum_size.y = 36
		_strike.add_theme_font_size_override("font_size", 16)
		last.add_child(_strike)
	_mark()
	go.grab_focus.call_deferred()


## Today's duel, above everything else: one touch and he is in it.
func _day(v: VBoxContainer) -> void:
	var p := DayDuel.pair(DayDuel.today())
	var on := DayDuel.waits()
	var b := UiKit.button("", DayDuel.open)
	b.name = "Day"
	b.custom_minimum_size = Vector2(900, 54)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.disabled = not on
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(SunRow.Medal.new(15.0, not on))
	row.add_child(UiKit.label("Duel of the day", 24, Color("ffcf5e")))
	if on:
		row.add_child(UiKit.label("%s  against  %s" % [tr(DuelMen.MEN[p[0]].name), tr(DuelMen.MEN[p[1]].name)], 20, Color("fff0cc")))
	else:
		row.add_child(UiKit.label("Won. Tomorrow two others meet.", 20, Color("f3e3c0")))
	var n := DayDuel.wins()
	row.add_child(UiKit.label("%d of %d days" % [n, DayDuel.DAYS] if n < DayDuel.DAYS else "Days won: %d" % n, 18, Color(Game.C_GOLD)))
	b.add_child(row)
	v.add_child(b)


func _row(v: VBoxContainer, words: String, choose: Callable) -> Array[Button]:
	v.add_child(UiKit.label(words, 20, Game.C_SAFFRON))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(g)
	var out: Array[Button] = []
	for i in DuelMen.ORDER.size():
		var b := UiKit.button(DuelMen.at(i).name, func():
			choose.call(i)
			_mark(), 256)
		b.custom_minimum_size.y = 48
		b.add_theme_font_size_override("font_size", 20)
		g.add_child(b)
		out.append(b)
	return out


func _mark() -> void:
	for p in [[_mine, DuelMen.ORDER.find(Arena.mine)], [_his, DuelMen.ORDER.find(Arena.his)], [_how, Arena.level]]:
		for i in p[0].size():
			var on: bool = i == p[1]
			p[0][i].modulate = Color.WHITE if on else Color(0.72, 0.70, 0.74)
			p[0][i].add_theme_color_override("font_color", Color("ffcf5e") if on else Color("f3e3c0"))
	_say.text = "%s:  %s          %s:  %s" % [DuelMen.MEN[Arena.mine].name, DuelMen.MEN[Arena.mine].style, DuelMen.MEN[Arena.his].name, DuelMen.MEN[Arena.his].style]


## His number, strength and count: out of the server's book and out of the phone.
func _delete() -> void:
	if _out:
		return
	if not _sure:
		_sure = true
		_strike.text = "Really delete it? Press again"
		return
	_out = ArenaNet.new(ServerWire.new(ArenaNet.address()), ArenaNet.secret(false), 0, true)
	_strike.text = "Deleting..."


func _process(_delta: float) -> void:
	if _rank == null:
		return
	if _out:
		_out.poll(Time.get_ticks_msec())
		if _out.st in [ArenaNet.St.DELETED, ArenaNet.St.FAILED]:
			if _out.st == ArenaNet.St.DELETED:
				for k in ["arena_key", "arena_rank", "arena_duels"]:
					Game.progress[k] = Game.FRESH[k]
				Game.save_game()
			else:
				_rank.text = "Not deleted: " + _out.problem
			_out.close()
			_out = null
			_sure = false
			_strike.text = "Delete my arena record"
			if str(Game.progress.arena_key) == "":
				_rank.text = "Your arena record is deleted."
				_strike.visible = false
		return
	var has := str(Game.progress.get("arena_key", "")) != ""
	if _rank.text == "":
		_rank.text = ArenaNet.standing(int(Game.progress.arena_rank), int(Game.progress.arena_duels))
	_strike.visible = has


func _close() -> void:
	if has_node("Seek"):
		return
	if _out:
		_out.close()
	closed.emit()
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_close.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
