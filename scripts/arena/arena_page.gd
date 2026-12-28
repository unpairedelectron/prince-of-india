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
	v.add_theme_constant_override("separation", 7)
	mid.add_child(v)
	v.add_child(UiKit.label("The Arena", 40, Color("fff0cc")))
	v.add_child(UiKit.label("A duel against the computer. Everybody is equally strong here: no gear, no skills, no gold.", 18))
	_mine = _row(v, "You fight as", func(i): Arena.mine = DuelMen.ORDER[i])
	_his = _row(v, "Against", func(i): Arena.his = DuelMen.ORDER[i])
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
	var go := UiKit.button("Fight", func(): Arena.open(Arena.mine, Arena.his, Arena.level), 260)
	go.name = "Fight"
	foot.add_child(go)
	v.add_child(UiKit.label("GAMEPLAY - FICTIONAL: these men never met like this.", 14, Color(Game.C_GOLD, 0.8)))
	_mark()
	go.grab_focus.call_deferred()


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


func _close() -> void:
	closed.emit()
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_close.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
