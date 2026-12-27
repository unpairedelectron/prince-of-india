class_name GoldCount
extends HBoxContainer
## A coin and a number.

var _n: Label


func _init(px := 22) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 7)
	var c := _Coin.new()
	c.custom_minimum_size = Vector2(px, px) * 1.05
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	_n = UiKit.label("0", px, Color("ffe2a6"), HORIZONTAL_ALIGNMENT_LEFT)
	_n.add_theme_font_override("font", UiKit.BODY)
	_n.add_theme_constant_override("outline_size", 6)
	_n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	add_child(_n)


func set_to(n: int) -> void:
	_n.text = str(n)


class _Coin extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c, r, Color("8a5a1c"), true, -1.0, true)
		draw_circle(c, r * 0.86, Color("f0b54a"), true, -1.0, true)
		HudBar.sun(self, c, r * 0.62, Color("8a5a1c"))
