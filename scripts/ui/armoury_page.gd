class_name ArmouryPage
extends Control
## The armoury on the campaign map: on the left what the commanders left him, on
## the right what there is for gold. Gold comes from playing only.

signal closed

var _rows: Array[VBoxContainer] = []
var _gold: GoldCount
var _asked := ""                 ## tapped once: the next tap buys it
var _done: Button


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.9)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	mid.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 26)
	top.add_child(UiKit.label("Armoury", 40, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_gold = GoldCount.new(28)
	_gold.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_gold)
	_done = UiKit.button("Done", _close, 160)
	_done.name = "Done"
	top.add_child(_done)
	v.add_child(top)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 26)
	v.add_child(two)
	for words in ["Won from the commanders", "For gold"]:
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 5)
		two.add_child(side)
		side.add_child(UiKit.label(words, 21, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 5)
		side.add_child(list)
		_rows.append(list)
	v.add_child(UiKit.label("Of two pieces for the same place he wears one: nothing adds up.  Gold comes from chapters, suns and beaten soldiers.   GAMEPLAY - FICTIONAL", 15, Color(Game.C_GOLD, 0.85)))
	_fill()
	_done.grab_focus.call_deferred()


func _fill(focus := "") -> void:
	_gold.set_to(Gear.gold())
	for list in _rows:
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
	for id in Gear.ALL:
		var b := _row(id)
		_rows[int(Gear.ALL[id].has("price"))].add_child(b)
		if id == focus:
			b.grab_focus()


func _row(id: String) -> Button:
	var g: Dictionary = Gear.ALL[id]
	var mine := Gear.owned(id)
	var on := Gear.wears(id)
	var beaten := not mine and g.has("price") and Gear.beaten(id)
	var can: bool = g.has("price") and not mine and not beaten and Gear.gold() >= g.price
	var b := UiKit.button("", func(): _tap(id), 0)
	b.name = "Gear_" + id
	b.custom_minimum_size = Vector2(566, 70)
	b.disabled = not mine and not can
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -14
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(GearIcon.new(id, 54.0, mine or can))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -4)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_child(UiKit.label(g.name, 21, Color("fff0cc") if mine or can else Color(0.75, 0.70, 0.64), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(UiKit.label(g.line, 15, Color(0.9, 0.85, 0.75, 0.9 if mine or can else 0.65), HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	var state := ""
	var c := Color("f3e3c0")
	if on:
		state = "Worn"
		c = Color("9fe08a")
	elif mine:
		state = "Put on"
	elif g.has("chapter"):
		state = "Chapter %d" % (MewarCampaign.index_of(g.chapter) + 1)
		c = Color(0.75, 0.70, 0.64)
	elif beaten:
		state = "Better one owned"
		c = Color(0.75, 0.70, 0.64)
	elif _asked == id:
		state = "Tap again: %d" % g.price
		c = Game.C_SAFFRON
	else:
		state = "%d gold" % g.price
		c = Color("ffcf5e") if can else Color(0.75, 0.70, 0.64)
	var l := UiKit.label(state, 18, c, HORIZONTAL_ALIGNMENT_RIGHT)
	l.name = "State"
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(l)
	b.add_child(row)
	return b


func _tap(id: String) -> void:
	if Gear.owned(id):
		_asked = ""
		Gear.wear(id, not Gear.wears(id))
		Audio.sfx("mount", 0.05, -12.0)
	elif _asked == id:
		_asked = ""
		if Gear.buy(id):
			Audio.sfx("checkpoint", 0.05, -6.0)
	else:
		_asked = id
	_fill(id)


func _close() -> void:
	closed.emit()
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_close()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
