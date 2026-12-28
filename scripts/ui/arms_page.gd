class_name ArmsPage
extends Control
## Pratap's arms: on the left what he has, a tap puts it into his hand; on the
## right what it is, what it gives and takes, and how he fights with it. Every
## number is worked out from what the fight itself uses.

signal closed
signal robes

const WIDE := 440.0
const TALE := 640.0
var _list: VBoxContainer
var _card: VBoxContainer
var _shown := ""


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
	v.name = "Page"
	v.add_theme_constant_override("separation", 6)
	mid.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var head := UiKit.label("The arms of Pratap", 36, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT)
	head.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(head)
	var robe := UiKit.button("Robes", _to_robes, 150)
	robe.name = "Robe"
	top.add_child(robe)
	var done := UiKit.button("Done", _close, 150)
	done.name = "Done"
	top.add_child(done)
	v.add_child(top)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 26)
	v.add_child(two)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	two.add_child(_list)
	var p := PanelContainer.new()
	p.size_flags_vertical = SIZE_EXPAND_FILL
	two.add_child(p)
	_card = VBoxContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(TALE, 0)
	_card.add_theme_constant_override("separation", 5)
	p.add_child(_card)
	v.add_child(UiKit.label("What the arms do, and where they were won: GAMEPLAY - FICTIONAL", 14, Color(Game.C_GOLD, 0.85)))
	_shown = WarPrizes.carried("sword")
	_fill()
	done.grab_focus.call_deferred()


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _fill(focus := "") -> void:
	_empty(_list)
	for part in [["Blades", "sword"], ["Shields", "shield"]]:
		_list.add_child(UiKit.label(part[0], 19, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
		for id in WarPrizes.in_slot(part[1]):
			var b := _row(id)
			_list.add_child(b)
			if id == focus:
				b.grab_focus()
	_tell(_shown)


func _row(id: String) -> Button:
	var a: Dictionary = WarPrizes.ARMS[id]
	var on := WarPrizes.carried(a.slot) == id
	var b := UiKit.button("", func(): _take(id), 0)
	b.name = "Arm_" + id
	b.custom_minimum_size = Vector2(WIDE, 56)
	if id == _shown:
		b.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_picture(id, 48))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -5)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_child(UiKit.label(a.name, 20, Color("fff0cc") if on else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(UiKit.label(WarPrizes.in_short(id), 15, Color(0.9, 0.85, 0.75, 0.9), HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	var state := UiKit.label("In hand" if on else "", 16, Color("9fe08a"), HORIZONTAL_ALIGNMENT_RIGHT)
	state.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(state)
	b.add_child(row)
	return b


static func _picture(id: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = WarPrizes.picture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r


static func _para(t: String, px: int, c: Color, wide: float) -> Label:
	var l := UiKit.label(t, px, c, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	l.add_theme_constant_override("line_spacing", -5)
	return l


## The page about one of them.
func _tell(id: String) -> void:
	_empty(_card)
	var a: Dictionary = WarPrizes.ARMS[id]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.add_child(_picture(id, 128))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	words.add_child(UiKit.label(a.name, 30, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(_para(a.tale, 18, Color("f3e3c0"), TALE - 146))
	top.add_child(words)
	_card.add_child(top)
	var grid := GridContainer.new()
	grid.name = "Points"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 0)
	for p in WarPrizes.POINTS:
		var n := int(a.get(p[0], 0))
		var c := Color("9fe08a") if n > 0 else Color("ff9b7a") if n < 0 else Color(0.8, 0.74, 0.64)
		grid.add_child(UiKit.label(p[1], 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(UiKit.label(WarPrizes.signed(n) if n != 0 else "0", 22, c, HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(UiKit.label("No change" if n == 0 else (p[2] if n > 0 else p[3]) % absi(n), 17, Color(0.9, 0.85, 0.75, 0.9 if n != 0 else 0.55), HORIZONTAL_ALIGNMENT_LEFT))
	_card.add_child(grid)
	_card.add_child(UiKit.label("Attack pattern" if a.slot == "sword" else "Defence pattern", 19, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	for l in pattern(id):
		_card.add_child(_para(l, 17, Color("f3e3c0"), TALE))


## How he fights with it, with the harm each cut does (WarPrizes and Hero3D).
static func pattern(id: String) -> Array:
	if WarPrizes.ARMS[id].slot == "shield":
		return ["Hold BLOCK: the blow is caught, at the cost of stamina.",
			"Raise it at the last moment: the blow is turned aside and costs nothing.",
			"A blow that shines red goes through any shield. Dodge it or jump."]
	var k := WarPrizes.factor("attack", [id])
	var of := func(c: Dictionary) -> String: return String.num(c.dmg * k, 1).trim_suffix(".0")
	var all := 0.0
	var each := PackedStringArray()
	for i in 4:
		all += Hero3D.CUTS[i].dmg * k
		each.append("%s %s" % [["Quick cut", "Back cut", "Falling cut", "Full turn"][i], of.call(Hero3D.CUTS[i])])
	return ["Four in a row:  " + "  \u203a  ".join(each),
		"Together %d." % roundi(all),
		"Out of a jump:  turning cut %s.   Out of a dodge:  passing cut %s." % [of.call(Hero3D.WHEEL), of.call(Hero3D.PASS)],
		"The harm done to an open opponent, before what the armoury adds."]


## Into his hand, and told about.
func _take(id: String) -> void:
	_shown = id
	WarPrizes.carry(id)
	Audio.sfx("block" if WarPrizes.ARMS[id].slot == "shield" else "swing", 0.05, -10.0)
	_fill(id)


func _to_robes() -> void:
	robes.emit()
	queue_free()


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
