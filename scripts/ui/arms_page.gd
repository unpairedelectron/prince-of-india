class_name ArmsPage
extends Control
## Pratap's arms, in four parts: blades, shields, the spear and the bow, and his
## practice. On the left what he has, a tap puts it into his hand; on the right
## what it is, what it gives, and how he fights with it. Every number is worked
## out from what the fight itself uses.

signal closed
signal robes

const WIDE := 440.0
const TALE := 640.0
var _list: VBoxContainer
var _card: VBoxContainer
var _shown := ""
var _part := "sword"
var _tabs := {}
var _gold: GoldCount
var _asked := ""                 ## a skill tapped once: the next tap buys it
const PARTS := {"sword": "Blades", "shield": "Shields", "long": "Spear and bow", "practice": "Practice"}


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
	_gold = GoldCount.new(26)
	_gold.set_to(Gear.gold())
	top.add_child(_gold)
	var robe := UiKit.button("Robes", _to_robes, 150)
	robe.name = "Robe"
	top.add_child(robe)
	var done := UiKit.button("Done", _close, 150)
	done.name = "Done"
	top.add_child(done)
	v.add_child(top)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for k in PARTS:
		var t := UiKit.button(PARTS[k], func(): _turn_to(k), 0)
		t.name = "Part_" + k
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(t)
		_tabs[k] = t
	v.add_child(tabs)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 26)
	v.add_child(two)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.custom_minimum_size = Vector2(WIDE, 392)
	two.add_child(_list)
	var p := PanelContainer.new()
	p.size_flags_vertical = SIZE_EXPAND_FILL
	two.add_child(p)
	_card = VBoxContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(TALE, 440)
	_card.add_theme_constant_override("separation", 2)
	p.add_child(_card)
	v.add_child(UiKit.label("The names of the arms, what they do, and where they were won: GAMEPLAY - FICTIONAL", 14, Color(Game.C_GOLD, 0.85)))
	_shown = WarPrizes.carried("sword")
	_fill()
	done.grab_focus.call_deferred()


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _turn_to(part: String) -> void:
	_part = part
	_shown = "" if part == "practice" else WarPrizes.carried(part) if part != "long" else "bow" if String(Game.progress.get("hand", "")) == "bow" else "bhala"
	_fill()


func _fill(focus := "") -> void:
	_empty(_list)
	var left := WarPrizes.steps_left()
	for k in _tabs:
		var look := "hover" if k == _part else "normal"
		(_tabs[k] as Button).add_theme_stylebox_override("normal", UiKit.theme().get_stylebox(look, "Button"))
	(_tabs.practice as Button).text = PARTS.practice + ("  (%d)" % left if left > 0 else "")
	if _part == "practice":
		_practice(focus)
		return
	for id in WarPrizes.LONG if _part == "long" else WarPrizes.in_slot(_part):
		var b := _row(id)
		_list.add_child(b)
		if id == focus:
			b.grab_focus()
	_tell(_shown)


## In his hand, at his side, or not yet his.
static func state_of(id: String) -> String:
	var hand := String(Game.progress.get("hand", "talwar"))
	if id == "bhala" or id == "bow":
		if not Premium.owns(id):
			return "Not his"
		if not (StormForms.bhala_open("") if id == "bhala" else StarForms.bow_open("")):
			return "From chapter %d" % (2 if id == "bhala" else 3)
		return "In hand" if hand == id else ""
	if WarPrizes.carried(WarPrizes.ARMS[id].slot) != id:
		return ""
	return "At his side" if WarPrizes.ARMS[id].slot == "sword" and hand != "talwar" and state_of(hand) == "In hand" else "In hand"


# ------------------------------------------------------------------ practice

## The steps he has learnt, put where the player likes; and what it all comes to.
func _practice(focus := "") -> void:
	for p in WarPrizes.POINTS:
		var n := WarPrizes.practised(p[0])
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(WIDE, 58)
		row.add_theme_constant_override("separation", 10)
		var words := VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", -5)
		words.add_child(UiKit.label(p[1], 21, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		words.add_child(UiKit.label("A step is +%d" % WarPrizes.STEP[p[0]], 15, Color(0.9, 0.85, 0.75, 0.75), HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(words)
		for by in [-1, 1]:
			if by == 1:
				var dots := UiKit.label("%d of %d" % [n, WarPrizes.STEPS_MOST], 19, Color("9fe08a") if n > 0 else Color(0.8, 0.74, 0.64))
				dots.name = "Steps_" + p[0]
				dots.custom_minimum_size.x = 72
				dots.size_flags_vertical = SIZE_SHRINK_CENTER
				row.add_child(dots)
			var b := UiKit.button("\u2212" if by < 0 else "+", func(): _step(p[0], by), 0)
			b.name = ("Less_" if by < 0 else "More_") + p[0]
			b.custom_minimum_size = Vector2(66, 56)
			b.disabled = n <= 0 if by < 0 else (n >= WarPrizes.STEPS_MOST or WarPrizes.steps_left() <= 0)
			row.add_child(b)
		_list.add_child(row)
	var again := _list.find_child(focus, true, false) as Button if focus != "" else null
	if again and not again.disabled:
		again.grab_focus()
	_empty(_card)
	var left := WarPrizes.steps_left()
	_card.add_child(UiKit.label("Practice", 30, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_card.add_child(_para("Every piece he takes from a commander teaches him %d steps. Put them where you like, and move them whenever you like. They count with every weapon." % WarPrizes.STEPS_EACH, 18, Color("f3e3c0"), TALE))
	_card.add_child(UiKit.label("Take a piece from a commander first" if WarPrizes.steps() == 0 else "All %d steps are placed" % WarPrizes.steps() if left == 0 else "%d of %d steps still to place" % [left, WarPrizes.steps()], 20, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	var hand := String(Game.progress.get("hand", "talwar"))
	var ids := [hand if hand != "talwar" and state_of(hand) == "In hand" else WarPrizes.carried("sword"), WarPrizes.carried("shield")]
	_card.add_child(UiKit.label("%s, %s and practice together" % [WarPrizes.about(ids[0]).name, WarPrizes.about(ids[1]).name], 18, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_points(func(p: String) -> int: return roundi(absf(WarPrizes.factor(p, ids) - 1.0) * 100.0))


func _step(point: String, by: int) -> void:
	if WarPrizes.practise(point, by):
		Audio.sfx("swing" if by > 0 else "block", 0.05, -14.0)
	_fill(("More_" if by > 0 else "Less_") + point)


## The five lines, and what each comes to in words.
func _points(of: Callable) -> void:
	var grid := GridContainer.new()
	grid.name = "Points"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 0)
	for p in WarPrizes.POINTS:
		var n: int = of.call(p[0])
		if n == 0 and _part != "practice":      # only what it gives; practice shows all five
			continue
		grid.add_child(UiKit.label(p[1], 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(UiKit.label("+%d" % n if n > 0 else "0", 22, Color("9fe08a") if n > 0 else Color(0.8, 0.74, 0.64), HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(UiKit.label(p[2] % n if n > 0 else "\u2013", 17, Color(0.9, 0.85, 0.75, 0.9 if n > 0 else 0.5), HORIZONTAL_ALIGNMENT_LEFT))
	_card.add_child(grid)
	if grid.get_child_count() == 0:
		_card.add_child(_para("Nothing added: every other piece is measured against it.", 17, Color(0.9, 0.85, 0.75, 0.9), TALE))


func _row(id: String) -> Button:
	var a := WarPrizes.about(id)
	var stands := state_of(id)
	var on := stands in ["In hand", "At his side"]
	var b := UiKit.button("", func(): _take(id), 0)
	b.name = "Arm_" + id
	b.custom_minimum_size = Vector2(WIDE, 66)
	if id == _shown:
		b.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_picture(id, 54))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -5)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	var called := HBoxContainer.new()
	called.add_theme_constant_override("separation", 9)
	called.mouse_filter = MOUSE_FILTER_IGNORE
	called.add_child(UiKit.label(a.name, 21, Color("fff0cc") if on else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	var kind := UiKit.label(a.kind, 15, Color("e3c98c"), HORIZONTAL_ALIGNMENT_LEFT)
	kind.size_flags_vertical = SIZE_SHRINK_CENTER
	called.add_child(kind)
	words.add_child(called)
	words.add_child(UiKit.label(WarPrizes.in_short(id), 15, Color(0.9, 0.85, 0.75, 0.9), HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	var state := UiKit.label(stands, 16, Color("9fe08a") if on else Color(0.8, 0.74, 0.64), HORIZONTAL_ALIGNMENT_RIGHT)
	state.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(state)
	b.add_child(row)
	return b


static func _picture(id: String, px: int) -> Control:
	if WarPrizes.LONG.has(id):
		return Drawn.new(id, px)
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


## The spear and the bow, drawn as on their button.
class Drawn extends Control:
	var _what := ""

	func _init(what: String, px: int) -> void:
		_what = what
		custom_minimum_size = Vector2(px, px)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(size * 0.5)
		TouchButton.draw_arm(self, _what, minf(size.x, size.y) * 0.30, Color("ffe2a6"))


## The page about one of them.
func _tell(id: String) -> void:
	_empty(_card)
	var a := WarPrizes.about(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.add_child(_picture(id, 104))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	words.add_child(UiKit.label(a.name, 32, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(UiKit.label("%s   \u00b7   \u201c%s\u201d" % [a.kind, a.means], 17, Color("e3c98c"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(_para(a.tale, 18, Color("f3e3c0"), TALE - 122))
	top.add_child(words)
	_card.add_child(top)
	_points(func(p: String) -> int: return WarPrizes.points(id, p))
	_card.add_child(UiKit.label("Defence pattern" if a.slot == "shield" else "Attack pattern", 19, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	for l in pattern(id):
		_card.add_child(_para(l, 17, Color("f3e3c0"), TALE))
	if ArmSkills.ALL.has(id):
		_skill(id)


## What a master can teach him about it, for gold.
func _skill(id: String) -> void:
	var s: Dictionary = ArmSkills.ALL[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_child(UiKit.label("Skill:  " + s.name, 19, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(_para(s.line + ".", 17, Color("f3e3c0"), TALE - 214))
	row.add_child(words)
	if ArmSkills.learnt(id):
		var had := UiKit.label("Learnt", 19, Color("9fe08a"), HORIZONTAL_ALIGNMENT_RIGHT)
		had.name = "Learnt"
		had.custom_minimum_size.x = 200
		had.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(had)
	else:
		var can := Gear.gold() >= int(s.price)
		var b := UiKit.button("Tap again: %d" % s.price if _asked == id else "Learn: %d gold" % s.price, func(): _learn(id), 200)
		b.name = "Learn"
		b.disabled = not can
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.tooltip_text = "" if can else "He has %d gold" % Gear.gold()
		row.add_child(b)
	_card.add_child(row)


func _learn(id: String) -> void:
	if _asked != id:
		_asked = id
	else:
		_asked = ""
		if ArmSkills.learn(id):
			Audio.sfx("checkpoint", 0.05, -6.0)
			_gold.set_to(Gear.gold())
	_tell(id)
	var again := _card.find_child("Learn", true, false) as Button
	if again and not again.disabled:
		again.grab_focus()


## How he fights with it, with the harm each cut does (WarPrizes and Hero3D).
static func pattern(id: String) -> Array:
	if id == "bow":
		var b := WarPrizes.factor("attack", [id])
		return ["Tap ATTACK:  quick arrow %s.   Hold it:  full bow %s." % [_num(HeroBow.QUICK * b), _num(HeroBow.GREAT * b)],
			"Into a man whose guard is down:  %s and %s." % [_num(HeroBow.QUICK * b * HeroBow.OPENED), _num(HeroBow.GREAT * b * HeroBow.OPENED)],
			"%d arrows. They are filled up at a checkpoint and before a duel." % HeroBow.QUIVER, END]
	if id == "bhala":
		var far := WarPrizes.factor("attack", [id]) * Hero3D.FAR_K
		var four := PackedStringArray()
		var sum := 0.0
		for i in 4:
			sum += Hero3D.THRUSTS[i].dmg * far
			four.append("%s %s" % [["Thrust", "High thrust", "Falling cut", "Long lunge"][i], _num(Hero3D.THRUSTS[i].dmg * far)])
		return ["Four in a row:  " + "  \u203a  ".join(four), "Together %d, at the full length of the spear.   Within %.2f m only %d%% of it." % [roundi(sum), Hero3D.NEAR, roundi(Hero3D.NEAR_K / Hero3D.FAR_K * 100.0)], END]
	if WarPrizes.ARMS[id].slot == "shield":
		return ["Hold BLOCK: the blow is caught, at the cost of stamina.",
			"Raise it at the last moment: the blow is turned aside and costs nothing.",
			"A blow that shines red goes through any shield. Dodge it or jump."]
	var k := WarPrizes.factor("attack", [id])
	var of := func(c: Dictionary) -> String: return _num(c.dmg * k)
	var all := 0.0
	var each := PackedStringArray()
	for i in 4:
		all += Hero3D.CUTS[i].dmg * k
		each.append("%s %s" % [["Quick cut", "Back cut", "Falling cut", "Full turn"][i], of.call(Hero3D.CUTS[i])])
	return ["Four in a row:  " + "  \u203a  ".join(each),
		"Together %d.   Out of a jump:  turning cut %s.   Out of a dodge:  passing cut %s." % [roundi(all), of.call(Hero3D.WHEEL), of.call(Hero3D.PASS)],
		END]


const END := "The harm done to an open opponent, with his practice, before what the armoury adds."

static func _num(x: float) -> String:
	return String.num(x, 1).trim_suffix(".0")


## Into his hand, and told about.
func _take(id: String) -> void:
	_shown = id
	_asked = ""
	var slot: String = WarPrizes.about(id).slot
	if slot != "shield" and (slot == "sword" or state_of(id) in ["", "In hand"]):
		Game.progress["hand"] = id if slot == "long" else "talwar"      # what he begins with
		Game.save_game()
	if slot != "long":
		WarPrizes.carry(id)
	Audio.sfx("block" if slot == "shield" else "swing", 0.05, -10.0)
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
