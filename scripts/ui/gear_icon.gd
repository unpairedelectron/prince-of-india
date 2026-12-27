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
		"embergate": Color("f0854a"), "mountain": Color("e06a55"), "regalia": Color("ffcf5e"),
		"quilted": Color("d9c39a"), "riveted": Color("b9c0c8"), "folded": Color("d5d9de"), "weighted": Color("d8dde2"), "longbreath": Color("d9704a"), "flask": Color("6fb0c9"), "drum": Color("c98a52")}.get(id, Color("e3c98c"))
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
		"ring":                                      # a chakram
			draw_arc(c, r * 0.50, 0, TAU, 40, tint, r * 0.17, true)
			draw_arc(c, r * 0.60, 0, TAU, 40, line, w * 0.8, true)
			for k in 8:
				draw_circle(c + Vector2.from_angle(k * PI * 0.25) * r * 0.50, r * 0.045, Color(0.05, 0.04, 0.09, 0.8), true, -1.0, true)
		"sash":                                      # a tied cloth with two ends
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.68, -0.34) * r, c + Vector2(0.68, -0.34) * r, c + Vector2(0.60, -0.04) * r, c + Vector2(-0.60, -0.04) * r]), tint)
			for d in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.12) * r, c + Vector2(0.14 * d, -0.06) * r, c + Vector2(0.40 * d, 0.58) * r, c + Vector2(0.12 * d, 0.62) * r]), tint.darkened(0.12))
			draw_circle(c + Vector2(0, -0.17) * r, r * 0.16, line, true, -1.0, true)
		"flask":
			draw_circle(c + Vector2(0, 0.16) * r, r * 0.44, tint, true, -1.0, true)
			draw_rect(Rect2(c + Vector2(-0.13, -0.56) * r, Vector2(0.26, 0.34) * r), tint)
			draw_rect(Rect2(c + Vector2(-0.19, -0.66) * r, Vector2(0.38, 0.13) * r), line)
			draw_arc(c + Vector2(0, 0.16) * r, r * 0.30, 0.4, 2.2, 12, Color(1, 1, 1, 0.55), w, true)
		"drum":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.60, -0.26) * r, c + Vector2(0.60, -0.26) * r, c + Vector2(0.28, 0.54) * r, c + Vector2(-0.28, 0.54) * r]), tint)
			for k in 5:
				var x := -0.56 + k * 0.28
				draw_line(c + Vector2(x, -0.24) * r, c + Vector2(x * 0.5, 0.52) * r, Color(0.05, 0.04, 0.09, 0.6), w * 0.8, true)
			draw_colored_polygon(_oval(c + Vector2(0, -0.28) * r, Vector2(0.62, 0.20) * r), Color("f3e3c0") if lit else Color(0.6, 0.57, 0.54))
			draw_polyline(_oval(c + Vector2(0, -0.28) * r, Vector2(0.62, 0.20) * r), line, w, true)
		_:
			HudBar.sun(self, c, r * 0.72, tint, Color(0.42, 0.16, 0.05))


func _oval(at: Vector2, d: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in 28:
		o.append(at + Vector2(cos(k * TAU / 28.0) * d.x, sin(k * TAU / 28.0) * d.y))
	return o
