class_name ArenaSeek
extends Control
## Looking for another player, anywhere: how long already, how many are there,
## and who it is when he is found. From here it goes into the ring by itself.

const SHOWN := 1.6               ## seconds that the two names stand there

var net: ArenaNet
var _title: Label
var _words: Label
var _foot: HBoxContainer
var _until := -1.0
var _alone := false


func _ready() -> void:
	theme = UiKit.theme()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.96)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	mid.add_child(v)
	_title = UiKit.label("", 38, Color("fff0cc"))
	v.add_child(_title)
	_words = UiKit.label("", 21)
	_words.custom_minimum_size = Vector2(900, 100)
	v.add_child(_words)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 20)
	v.add_child(_foot)
	if net == null:
		_look()


func _look() -> void:
	_alone = false
	net = ArenaNet.new(ServerWire.new(ArenaNet.address()), ArenaNet.secret(), DuelMen.ORDER.find(Arena.mine))
	_title.text = "LOOKING FOR AN OPPONENT"
	_buttons([["Stop looking", stop, "Stop"]])


func _buttons(list: Array) -> void:
	for c in _foot.get_children():
		c.queue_free()
		_foot.remove_child(c)
	for b in list:
		var q := UiKit.button(b[0], b[1], 300)
		q.name = b[2]
		_foot.add_child(q)
	if _foot.get_child_count():
		(_foot.get_child(0) as Button).grab_focus.call_deferred()


func _process(delta: float) -> void:
	if net == null:
		return
	if _until >= 0.0:                                    # found: the names stand a moment, the line stays awake
		net.poll(Time.get_ticks_msec())
		_until -= delta
		if _until < 0.0:
			var n := net
			net = null
			Arena.meet(n)
		return
	net.poll(Time.get_ticks_msec())
	match net.st:
		ArenaNet.St.OPENING:
			_words.text = "Going to the arena..."
		ArenaNet.St.SEEKING:
			var others := net.here - 1
			_words.text = "You fight as %s.   %d s\n%s" % [DuelMen.at(net.man).name, net.waited / 1000,
					"Nobody else is in the arena just now." if others < 1 else "One other player is in the arena." if others == 1 else "%d other players are in the arena." % others]
			if net.waited > 30000 and not _alone:
				_alone = true
				_buttons([["Keep looking", _look_on, "On"], ["Fight the computer", _computer, "Computer"], ["Stop looking", stop, "Stop"]])
		ArenaNet.St.FOUND:
			Audio.sfx("nagara", 0.0, -2.0)
			_title.text = "%s   against   %s" % [DuelMen.at(net.man).name, DuelMen.at(net.his_man).name]
			_words.text = "%s\n%s" % ["He is new here." if net.his_rank < 0 else "His rank: %s" % ArenaRank.words(net.his_rank),
					"" if net.ranked else "This duel does not count for rank: you live far apart, or have met often this hour."]
			_buttons([])
			_until = SHOWN
		ArenaNet.St.FAILED:
			_title.text = "NO OPPONENT"
			_words.text = net.problem
			net.close()
			net = null
			_buttons([["Try again", _look, "Retry"], ["Fight the computer", _computer, "Computer"], ["Back", stop, "Stop"]])


func _look_on() -> void:
	_buttons([["Stop looking", stop, "Stop"]])


func _computer() -> void:
	_hang_up()
	Arena.open(Arena.mine, Arena.his, Arena.level)


func _hang_up() -> void:
	if net:
		net.leave()
		net.close()
		net = null


func stop() -> void:
	if _until >= 0.0:
		return
	_hang_up()
	if get_tree().current_scene is Arena or get_parent().get_parent() is ArenaBoard:
		Game.goto(Game.SCENE_MAP)
	else:
		queue_free()


func _exit_tree() -> void:
	_hang_up()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		stop.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()
