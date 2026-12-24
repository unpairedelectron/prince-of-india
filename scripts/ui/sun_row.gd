class_name SunRow
extends HBoxContainer
## The three suns of a chapter with what each is for. What was earned shines;
## with `parade` the new ones light up one after the other.

var _medals: Array = []


## `list`: [[words, earned, new], ...]
func _init(list: Array, r := 26.0, width := 196.0, parade := false) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 14)
	mouse_filter = MOUSE_FILTER_IGNORE
	for one in list:
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = width
		v.add_theme_constant_override("separation", 2)
		var m := Medal.new(r, one[1] and not (parade and one[2]))
		m.set_meta("new", parade and one[2])
		_medals.append(m)
		v.add_child(m)
		var l := UiKit.label(one[0], 17, Color("f3e3c0") if one[1] else Color(0.86, 0.79, 0.68, 0.75))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
		v.add_child(l)
		add_child(v)


func _ready() -> void:
	var at := 1.1
	for m: Medal in _medals:
		if m.get_meta("new"):
			get_tree().create_timer(at).timeout.connect(m.light)
			at += 0.55


class Medal extends Control:
	var on := false
	var _r := 26.0
	var _k := 0.0                 ## a ring of light runs out as it is earned

	func _init(r: float, lit: bool) -> void:
		_r = r
		on = lit
		custom_minimum_size = Vector2(r * 2.4, r * 2.3)
		mouse_filter = MOUSE_FILTER_IGNORE

	func light() -> void:
		on = true
		Audio.sfx("checkpoint", 0.04, -7.0)
		var tw := create_tween()
		tw.tween_method(func(k: float): _k = k; queue_redraw(), 0.001, 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_callback(func(): _k = 0.0; queue_redraw())

	func _draw() -> void:
		var c := size * 0.5
		if on:
			draw_circle(c, _r * 1.06, Color(1.0, 0.66, 0.2, 0.16), true, -1.0, true)
			HudBar.sun(self, c, _r * (1.0 + 0.25 * sin(_k * PI)), Color("ffcf5e"), Color(0.42, 0.16, 0.05))
		else:
			HudBar.sun(self, c, _r * 0.92, Color(0.55, 0.46, 0.40, 0.45), Color(0.1, 0.06, 0.1, 0.6))
		if _k > 0.0:
			draw_arc(c, _r * (1.0 + 0.7 * _k), 0, TAU, 44, Color(1.0, 0.86, 0.5, 0.9 * (1.0 - _k)), 3.0, true)
