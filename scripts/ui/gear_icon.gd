class_name GearIcon
extends Control
## A piece of gear as a small drawing in gold: drawn, so it needs no picture.

var id := ""
var lit := true


func _init(which := "", px := 56.0, is_lit := true) -> void:
	id = which
	lit = is_lit
	custom_minimum_size = Vector2(px, px)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	var tint: Color = {"sandstorm": Color("e8b45a"), "mistlight": Color("bfe3ee"), "nightrain": Color("8fa9d8"), "thunderhide": Color("b9a0e0"),
		"embergate": Color("f0854a"), "mountain": Color("e06a55"), "regalia": Color("ffcf5e")}.get(id, Color("e3c98c"))
	var line := Color(Game.C_GOLD, 0.95)
	if not lit:
		tint = Color(0.45, 0.42, 0.42)
		line = Color(0.5, 0.46, 0.42)
	draw_circle(c, r, Color(0.05, 0.04, 0.09, 0.85), true, -1.0, true)
	draw_arc(c, r - 1.0, 0, TAU, 40, line, 1.5, true)
	var w := maxf(1.5, r * 0.06)
	match String(Gear.ALL.get(id, {}).get("place", "")):
		"blade":                                     # a curved sword, point up
			var edge := PackedVector2Array()
			var back := PackedVector2Array()
			for k in 9:
				var f := k / 8.0
				var p := c + Vector2(lerpf(-0.34, 0.42, f) + sin(f * PI) * 0.16, lerpf(0.36, -0.62, f)) * r
				edge.append(p + Vector2(0.10, 0.04) * r * (1.0 - f * f))
				back.append(p - Vector2(0.10, 0.04) * r * (1.0 - f * f))
			back.reverse()
			edge.append_array(back)
			draw_colored_polygon(edge, tint)
			draw_line(c + Vector2(-0.56, 0.28) * r, c + Vector2(-0.12, 0.48) * r, line, w * 2.0, true)
			draw_line(c + Vector2(-0.36, 0.40) * r, c + Vector2(-0.50, 0.68) * r, line, w * 2.0, true)
		"mail":                                      # a coat of mail
			var coat := PackedVector2Array()
			for p in [[-0.22, -0.52], [-0.62, -0.32], [-0.50, 0.02], [-0.34, -0.06], [-0.38, 0.56], [0.38, 0.56], [0.34, -0.06], [0.50, 0.02], [0.62, -0.32], [0.22, -0.52], [0.0, -0.36]]:
				coat.append(c + Vector2(p[0], p[1]) * r)
			draw_colored_polygon(coat, tint)
			for y in 4:
				for x in 4:
					draw_arc(c + Vector2(-0.24 + x * 0.16 + (y % 2) * 0.06, -0.10 + y * 0.17) * r, r * 0.09, 0.2, PI - 0.2, 8, Color(0.05, 0.04, 0.09, 0.7), w * 0.7, true)
		"shield":
			draw_circle(c, r * 0.62, tint, true, -1.0, true)
			draw_arc(c, r * 0.62, 0, TAU, 32, line, w * 1.4, true)
			for k in 4:
				draw_circle(c + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * r * 0.32, r * 0.09, Color(0.05, 0.04, 0.09, 0.8), true, -1.0, true)
			HudBar.sun(self, c, r * 0.26, line)
		"heart":                                     # a hill with the sun over it
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.68, 0.46) * r, c + Vector2(-0.16, -0.30) * r, c + Vector2(0.10, 0.04) * r, c + Vector2(0.28, -0.14) * r, c + Vector2(0.68, 0.46) * r]), tint)
			HudBar.sun(self, c + Vector2(0.26, -0.42) * r, r * 0.24, line)
		_:
			HudBar.sun(self, c, r * 0.72, tint, Color(0.42, 0.16, 0.05))
