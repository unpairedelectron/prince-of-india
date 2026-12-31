class_name ArenaBoard
extends CanvasLayer
## What lies over the picture in the arena: both men's strength, the rounds, the
## clock, the thumbs' buttons and the page at the end.

const C := preload("res://scripts/arena/duel_core.gd")
## action -> what it says to the duel. "jump" is free here: nobody jumps in the arena.
const SAYS := {"attack": C.CUT, "block": C.BLOCK, "dodge": C.DODGE, "special": C.SUN, "jump": C.GREAT}

var arena: Arena
var _root: Control
var _hp: Array[HudBar] = []
var _wind: Array[HudBar] = []
var _heart: Array[HudBar] = []
var _pips: Array = []
var _clock: Label
var _word: Label
var _word_tw: Tween
var _pads: Node2D
var _stick: TouchStick
var _sun: TouchButton
var _page: Control
var _pause: Button
var _wait: Label
var done := false                ## the last page is open


func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for i in 2:
		var man := DuelMen.at(arena.core.of(i, C.F.WHO))
		var right := i == 1
		var n := UiKit.label(man.name + ("  (you)" if i == arena.me else ""), 22, Color("fff0cc") if i == arena.me else Color("f3e3c0"),
				HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
		n.add_theme_constant_override("outline_size", 6)
		n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		_root.add_child(n)
		var hp := HudBar.new(Color("c8452e"), 420, 20, not right)
		var w := HudBar.new(Color("5fa88f"), 300, 9, not right)
		var h := HudBar.new(Color("e8a02c"), 220, 9, not right)
		for b in [hp, w, h]:
			b.max_value = 1000.0
			b.value = 1000.0
			b._lost = 1000.0
			_root.add_child(b)
		var p := Pips.new()
		_root.add_child(p)
		_hp.append(hp)
		_wind.append(w)
		_heart.append(h)
		_pips.append(p)
		p.set_meta("name", n)
	_clock = UiKit.label("60", 40, Color("fff0cc"))
	_clock.add_theme_constant_override("outline_size", 8)
	_clock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_root.add_child(_clock)
	_word = UiKit.label("", 46, Color("ffe2a0"))
	_word.add_theme_constant_override("outline_size", 10)
	_word.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.02, 0.85))
	_word.modulate.a = 0.0
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_word)
	_wait = UiKit.label("", 24, Color("fff0cc"))
	_wait.add_theme_constant_override("outline_size", 8)
	_wait.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_wait)
	_pause = UiKit.button("II", stop, 56)
	_pause.focus_mode = Control.FOCUS_NONE
	_root.add_child(_pause)
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
		_touch()
	_root.resized.connect(_lay)
	_lay()


func _lay() -> void:
	var vs := _root.get_viewport_rect().size
	var e := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	var mid := vs.x * 0.5
	var long := minf(470.0, mid - 90.0 - maxf(e.left, e.right))
	for i in 2:
		var right := i == 1
		var put := func(c: Control, w: float, h: float, y: float) -> void:
			c.custom_minimum_size = Vector2(w, h)
			c.size = Vector2(w, h)
			c.position = Vector2(mid + 62.0 if right else mid - 62.0 - w, y)
		put.call(_hp[i], long, 20.0, 46.0)
		put.call(_wind[i], long * 0.72, 11.0, 71.0)
		put.call(_heart[i], long * 0.5, 11.0, 86.0)
		put.call(_pips[i].get_meta("name"), long, 30.0, 12.0)
		put.call(_pips[i], 64.0, 30.0, 99.0)
	_clock.size = Vector2(120, 50)
	_clock.position = Vector2(mid - 60, 34)
	_word.size = Vector2(vs.x, 60)
	_word.position = Vector2(0, vs.y * 0.24)
	_wait.size = Vector2(vs.x, 34)
	_wait.position = Vector2(0, vs.y * 0.40)
	_pause.position = Vector2(vs.x - 70 - e.right, 14)
	if _pads:
		_place()


func _touch() -> void:
	_pads = Node2D.new()
	_root.add_child(_pads)
	_root.move_child(_pads, 0)
	for s in [["attack", "attack", 86, "", Vector2(-125, -135)], ["jump", "talwar", 60, "GREAT", Vector2(-310, -95)], ["block", "block", 62, "", Vector2(-110, -335)],
			["dodge", "dodge", 54, "DODGE", Vector2(-290, -270)], ["special", "special", 50, "", Vector2(-450, -190)]]:
		var b := TouchButton.new()
		_pads.add_child(b)
		b.set_meta("spec", s)
		b.name = "Pad_" + s[0]
		b.caption = s[3]
		if s[0] == "special":
			_sun = b
	_stick = TouchStick.new()
	_pads.add_child(_stick)


func _place() -> void:
	var vs := _root.get_viewport_rect().size
	var e := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	var k: float = Game.settings.button_scale
	var br := Vector2(vs.x - 30 - e.right, vs.y - 30)
	var all := []
	for b in _pads.get_children():
		if b is TouchButton:
			var s: Array = b.get_meta("spec")
			b.configure(s[2] * k, s[1], s[0])
			b.position = br + (s[4] as Vector2) * k
			all.append(b)
	_stick.radius = 105.0 * k
	_stick.home = Vector2(30 + e.left, vs.y - 30) + Vector2(135, -135) * k
	_stick.zone = Rect2(0, vs.y * 0.3, vs.x * 0.45, vs.y * 0.7)
	_stick.keep_off = all
	_stick.release()


## What the thumbs say in this moment, as one byte.
func press() -> int:
	if _page:
		return 0
	var p := 0
	var go := Input.get_axis("move_left", "move_right")
	if go < -0.3:
		p |= C.LEFT
	elif go > 0.3:
		p |= C.RIGHT
	for a in SAYS:
		if Input.is_action_pressed(a):
			p |= SAYS[a]
	return p


func show_now() -> void:
	for i in 2:
		_hp[i].value = arena.core.of(i, C.F.HP)
		_wind[i].value = arena.core.of(i, C.F.WIND)
		_heart[i].value = arena.core.of(i, C.F.HEART)
		_heart[i].color = Color("ffd257") if arena.core.of(i, C.F.HEART) >= C.FULL else Color("d58a22")
		_pips[i].show_won(arena.core.s[C.G.WON_A + i])
	_clock.text = str(ceili(arena.core.s[C.G.CLOCK] / 60.0))
	if _sun:
		var k := arena.core.of(arena.me, C.F.HEART) / float(C.FULL)
		if not is_equal_approx(k, _sun.charge):
			_sun.charge = k
			_sun.queue_redraw()


func say(words: String, seconds: float) -> void:
	_word.text = words
	_word.modulate.a = 1.0
	if _word_tw:
		_word_tw.kill()
	_word_tw = _word.create_tween()
	_word_tw.tween_interval(seconds)
	_word_tw.tween_property(_word, "modulate:a", 0.0, 0.3)


func _open(title: String, words: String, buttons: Array) -> void:
	if _pads:
		_stick.release()
		_pads.visible = false
	_page = Control.new()
	_page.name = "Page"
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.55)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(mid)
	var box := PanelContainer.new()
	mid.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	v.add_child(UiKit.label(title, 40, Color("fff0cc")))
	v.add_child(UiKit.label(words, 20))
	for b in buttons:
		var q := UiKit.button(b[0], b[1], 340)
		q.name = b[2]
		q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(q)
	_root.add_child(_page)
	(v.get_child(2) as Button).grab_focus.call_deferred()


func _close() -> void:
	if _page:
		_page.queue_free()
		_page = null
	if _pads:
		_pads.visible = true


## Only against the computer does the duel wait for a pause.
func stop() -> void:
	if _page or arena.over:
		return
	if arena.fight is OnePhone:
		get_tree().paused = true
	if arena.net:
		_open("THE DUEL GOES ON", "He does not wait: another player stands before you.", [
			["Back to it", on, "On"], ["Give up the duel", leave, "Leave"]])
		return
	_open("PAUSE", "First to win two rounds.  A shield raised at the last moment throws a blow back.\nA great blow goes through a shield: cut first, or dodge.", [
		["Go on", on, "On"], ["Leave the arena", leave, "Leave"]])


func on() -> void:
	get_tree().paused = false
	_close()


func leave() -> void:
	get_tree().paused = false
	Arena.hang_up()
	Game.goto(Game.SCENE_MAP)


## Small words in the middle while something is waited for. "": nothing.
func wait(words: String) -> void:
	if _wait.text != words:
		_wait.text = words


const WHY := {ArenaWords.Why.HE_LEFT: "He has left the duel.", ArenaWords.Why.YOU_LEFT: "You were away too long: the duel is his.",
		ArenaWords.Why.NOT_LOADED: "The other phone did not come. Nothing counts.", ArenaWords.Why.DIFFERED: "The two phones did not agree. The server has decided.",
		ArenaWords.Why.TOO_LONG: "The line was lost. Nothing counts."}


## The end of a duel against another player, as the server says it.
func finish_line(n: ArenaNet) -> void:
	done = true
	_close()
	_pause.visible = false
	n.close()
	var title := "THE LINE IS LOST"
	var words := n.problem
	if n.st == ArenaNet.St.ENDED:
		var r := n.result
		title = ["NO DUEL", "VICTORY", "DEFEAT", "NOBODY HAS WON"][clampi(r.outcome, 0, 3)]
		words = WHY.get(r.why, "%d : %d in rounds." % [arena.core.s[C.G.WON_A + arena.me], arena.core.s[C.G.WON_B - arena.me]])
		if r.ranked:
			Game.progress["arena_rank"] = r.now
			Game.progress["arena_duels"] = r.duels
			Game.save_game()
			words += "\n" + ArenaNet.standing(r.now, r.duels) + ("  (%+d)" % (r.now - r.old) if r.duels > ArenaNet.PLACING else "")
		elif r.outcome > 0:
			words += "\nThis duel did not count for rank."
		if r.outcome == 1:
			Audio.sfx("victory", 0.0, -2.0)
	_open(title, words, [["Next opponent", seek, "Next"], ["Back to the map", leave, "Leave"]])


func seek() -> void:
	Arena.hang_up()
	var s := ArenaSeek.new()
	s.name = "Seek"
	_root.add_child(s)


func finish(who: int) -> void:
	done = true
	_close()
	_pause.visible = false
	var title := "NOBODY HAS WON" if who == 3 else "VICTORY" if who == arena.me + 1 else "DEFEAT"
	if who == arena.me + 1:
		Audio.sfx("victory", 0.0, -2.0)
	var again := func(): Game.goto(Arena.SCENE)
	var text := "%d : %d in rounds.  A duel in the arena brings no gold and costs none." % [arena.core.s[C.G.WON_A + arena.me], arena.core.s[C.G.WON_B - arena.me]]
	if Arena.day >= 0:
		if who != arena.me + 1:
			text = "The duel of the day is still open. Try again as often as you like."
		elif DayDuel.won(Arena.day):
			text = "THE DUEL OF THE DAY IS YOURS.  Days won: %d.  Tomorrow two others meet." % DayDuel.wins()
			if DayDuel.wins() == DayDuel.DAYS:
				text = "SEVEN DAYS WON.  A new robe is yours: Seven mornings.  It hangs with the others, on the map."
			Arena.day = -1               # what is won is won: from here on it is any duel
	_open(title, text, [
		["Fight again", again, "Again"], ["Back to the map", leave, "Leave"]])


func _notification(what: int) -> void:
	if not is_inside_tree():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _root.has_node("Seek"):
			return
		if get_tree().paused:
			on()
		elif arena.over:
			leave()
		elif _page:
			on()
		else:
			stop()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"):
		stop()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			on()
		else:
			stop()


## Rounds won: suns, lit one by one.
class Pips extends Control:
	var _n := 0

	func show_won(n: int) -> void:
		if n != _n:
			_n = n
			queue_redraw()

	func _draw() -> void:
		for i in 2:
			HudBar.sun(self, Vector2(17 + i * 32, 16), 13.0, Color("ffcf5e") if i < _n else Color(0.62, 0.55, 0.46, 0.75), Color(0.2, 0.08, 0.04))
