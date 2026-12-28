class_name PadPage
extends CenterContainer
## Every action of the game, and the controller button that does it. Choose a line,
## then press the button it is to have.

signal closed

var waiting := ""                  ## the action that is to get the next button pressed
var _lines := {}                   ## action -> its Button
var _hint: Label


static func open(from: Node, then: Callable) -> PadPage:
	var l := CanvasLayer.new()
	l.layer = 90
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child(l)
	var p := PadPage.new()
	l.add_child(p)
	p.closed.connect(func():
		l.queue_free()
		then.call())
	return p


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	v.add_child(UiKit.label("Controller", 34, Game.C_GOLD))
	_hint = UiKit.label("", 20, Color("f3e3c0"))
	v.add_child(_hint)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for a in PadMap.ACTIONS:
		var l := UiKit.label(a[1], 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size.x = 230
		g.add_child(l)
		var b := UiKit.button("", _ask.bind(a[0]), 230)
		b.name = a[0]
		_lines[a[0]] = b
		g.add_child(b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	v.add_child(foot)
	for w in [["As it was", func():
			PadMap.usual()
			_show()], ["Done", _done]]:
		var b := UiKit.button(w[0], w[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)
	_show()
	(_lines["attack"] as Button).grab_focus.call_deferred()


func _show() -> void:
	for a in _lines:
		_lines[a].text = "..." if a == waiting else PadMap.name_of(a)
	_hint.text = "Press the button you want.  START leaves it as it is." if waiting != "" else "The left stick or the cross moves him, START is the pause. Choose a line to change it."


func _ask(action: String) -> void:
	waiting = action
	_show()


func _input(e: InputEvent) -> void:
	if waiting == "":
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_done()
		return
	if e is InputEventJoypadMotion and PadMap.read(e) == "":
		get_viewport().set_input_as_handled()      # the stick would walk to another line
		return
	if e.is_pressed() and (e.is_action("pause") or e.is_action("ui_cancel") and not e is InputEventJoypadButton):
		waiting = ""
		get_viewport().set_input_as_handled()
		_show()
		return
	var c := PadMap.read(e)
	if c != "":
		PadMap.put(waiting, c)
		waiting = ""
		_show()
	if e is InputEventJoypadButton or c != "":
		get_viewport().set_input_as_handled()


func _done() -> void:
	closed.emit()
