class_name RewardCard
extends Control
## What a beaten commander leaves him: the piece, what changes with it, and
## whether he puts it on. Also shown once on the map to whoever won chapters
## before there were rewards, all of them on one page.

signal over

var _ids: Array = []
var _yes: Button


## Shown over `on` until he has answered. Null if there is nothing to show.
static func show_on(on: Node, ids: Array) -> RewardCard:
	if ids.is_empty():
		return null
	var c := RewardCard.new()
	c._ids = ids
	c.name = "RewardCard"
	on.add_child(c)
	return c


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.86)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)                      # it also catches taps meant for the page
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(mid)
	var p := PanelContainer.new()
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10 if _ids.size() < 4 else 5)      # six at once: a margin above and below all the same
	p.add_child(v)
	var one := _ids.size() == 1
	v.add_child(UiKit.label("A reward for the victory" if one else "Rewards for the chapters you have won", 22, Game.C_SAFFRON))
	if one:
		v.add_child(GearIcon.new(_ids[0], 96.0))
	for id in _ids:
		var g: Dictionary = Gear.ALL[id]
		if one:
			v.add_child(UiKit.label(g.name, 42, Color("fff0cc")))
			v.add_child(UiKit.label(g.line, 22, Color("f3e3c0")))
		else:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			row.add_child(GearIcon.new(id, 46.0 if _ids.size() < 4 else 38.0))
			var l := UiKit.label(g.name, 24, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT)
			l.custom_minimum_size.x = 250
			row.add_child(l)
			row.add_child(UiKit.label(g.line, 18, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
			v.add_child(row)
	var best := Gear.best_of(_ids)
	var grid := GridContainer.new()
	grid.name = "Stats"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	for e in Gear.EFFECTS:
		var was := Gear.sum(e[0])
		var will := was
		for id in best:
			will *= Gear.sum(e[0], id) / was
		if absf(will - was) < 0.001:
			continue
		var good: bool = (will > was) == e[2]
		grid.add_child(UiKit.label(e[1], 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(UiKit.label(Gear.percent(was), 20, Color(0.8, 0.74, 0.64), HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_Arrow.new())
		grid.add_child(UiKit.label(Gear.percent(will), 22, Color("9fe08a") if good else Color("ff9b7a"), HORIZONTAL_ALIGNMENT_RIGHT))
	if grid.get_child_count() > 0:
		v.add_child(grid)
	else:
		grid.free()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_yes = UiKit.button("Equip" if one else "Equip the best", func(): _answer(best), 260)
	_yes.name = "Equip"
	_yes.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
	row.add_child(_yes)
	var no := UiKit.button("Not now", func(): _answer([]), 180)
	no.name = "Later"
	row.add_child(no)
	v.add_child(row)
	v.add_child(UiKit.label("Always to be found in the armoury on the map.   GAMEPLAY - FICTIONAL", 15, Color(Game.C_GOLD, 0.85)))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	_yes.grab_focus.call_deferred()
	Audio.sfx("checkpoint", 0.0, -5.0)


func _answer(put_on: Array) -> void:
	Game.save_together(func():
		for id in put_on:
			Gear.wear(id)
		Gear.mark_seen(_ids))
	if not put_on.is_empty():
		Audio.sfx("mount", 0.05, -8.0)
	over.emit()
	queue_free()


## Back on the phone is "Not now".
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_answer([])


class _Arrow extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(34, 24)

	func _draw() -> void:
		var y := size.y * 0.5
		draw_line(Vector2(2, y), Vector2(28, y), Game.C_GOLD, 2.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(33, y), Vector2(23, y - 5), Vector2(23, y + 5)]), Game.C_GOLD)
