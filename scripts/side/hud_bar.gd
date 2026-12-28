class_name HudBar
extends Control
## A bar shaped like a blade: dark steel with a gold edge, its colour lit from
## above. What was just lost stays pale for a moment and then runs out.

var max_value := 100.0
var value := 100.0:
	set(v):
		if v < value - 0.01:
			_wait = 0.35
		value = v
		_lost = maxf(_lost, v)
		queue_redraw()
var color := Color.RED
var mirrored := false            ## point to the left: the enemy's side
var mark := 0.0:                 ## a notch at this part of it: from here on the final blow is open
	set(v):
		mark = v
		queue_redraw()
var _lost := 100.0
var _wait := 0.0


func _init(c := Color.RED, w := 300.0, h := 18.0, left := false) -> void:
	color = c
	mirrored = left
	custom_minimum_size = Vector2(w, h)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if _lost <= value:
		return
	_wait -= delta
	if _wait <= 0.0:
		_lost = maxf(value, _lost - max_value * 0.55 * delta)
		queue_redraw()


## The bar from its root to the part `k`, `inset` px inside its edge.
func _shape(k: float, inset: float) -> PackedVector2Array:
	var h := size.y
	var slope := h * 0.75
	var a := inset
	var end := maxf(a + 0.5, lerpf(a, size.x - inset * 1.4, k))
	var low := maxf(a + 0.4, end - slope * (1.0 - 2.0 * inset / h))
	var p := PackedVector2Array([Vector2(a, inset), Vector2(end, inset), Vector2(low, h - inset), Vector2(a, h - inset)])
	if mirrored:
		for i in 4:
			p[i].x = size.x - p[i].x
	return p


func _fill(k: float, top: Color, foot: Color) -> void:
	if k > 0.004:
		draw_polygon(_shape(k, 2.5), PackedColorArray([top, top, foot, foot]))


func _draw() -> void:
	draw_colored_polygon(_shape(1.0, 0.0), Color(0.05, 0.04, 0.09, 0.72))
	_fill(clampf(_lost / max_value, 0.0, 1.0), Color(1.0, 0.92, 0.78, 0.85), Color(0.95, 0.8, 0.6, 0.85))
	_fill(clampf(value / max_value, 0.0, 1.0), color.lightened(0.28), color.darkened(0.22))
	var rim := _shape(1.0, 0.0)
	rim.append(rim[0])
	draw_polyline(rim, Color(Game.C_GOLD, 0.8), 1.5, true)
	if mark > 0.0:
		var edge := _shape(mark, 0.0)
		draw_line(edge[1] + Vector2(0, -4), edge[2] + Vector2(0, 3), Color(1.0, 0.86, 0.45), 3.0, true)


## The sun of Mewar: long and short rays round a disc with a ring in it.
static func sun(on: CanvasItem, at: Vector2, r: float, c: Color, ring := Color(0, 0, 0, 0)) -> void:
	for i in 16:
		var a := i * TAU / 16.0
		var d := Vector2(cos(a), sin(a))
		var n := d.orthogonal() * r * 0.12
		var far := r * (1.0 if i % 2 == 0 else 0.76)
		on.draw_colored_polygon(PackedVector2Array([at + d * r * 0.55 + n, at + d * far, at + d * r * 0.55 - n]), c)
	on.draw_circle(at, r * 0.47, c, true, -1.0, true)
	if ring.a > 0.0:
		on.draw_arc(at, r * 0.31, 0, TAU, 28, ring, r * 0.055, true)
		on.draw_circle(at, r * 0.10, ring, true, -1.0, true)


## His lives: a heart for each, dark once it is spent.
class Lives extends Control:
	var left := 0:
		set(v):
			if v < left:
				_gone = 1.0
			left = v
			queue_redraw()
	var most := 3
	var _gone := 0.0
	static var _shape := PackedVector2Array()

	func _init() -> void:
		custom_minimum_size = Vector2(90, 21)
		mouse_filter = MOUSE_FILTER_IGNORE
		if _shape.is_empty():
			for i in 28:
				var a := TAU * i / 28.0
				_shape.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) / 16.0)

	func _process(delta: float) -> void:
		if _gone > 0.0:
			_gone = maxf(0.0, _gone - delta * 0.6)
			queue_redraw()

	func _heart(c: Vector2, r: float, inside: Color, rim: Color, wide := 1.8) -> void:
		var p := Transform2D(0.0, Vector2.ONE * r, 0.0, c) * _shape
		if inside.a > 0.0:
			draw_colored_polygon(p, inside)
		p.append(p[0])
		draw_polyline(p, rim, wide, true)

	func _draw() -> void:
		for i in most:
			var c := Vector2(13.0 + i * 28.0, 10.0)
			_heart(c, 10.0, Color("c8322b") if i < left else Color(0.05, 0.04, 0.09, 0.72), Color(Game.C_GOLD, 0.95 if i < left else 0.5))
			if i < left:
				draw_circle(c + Vector2(-4.2, -3.4), 1.9, Color(1, 0.86, 0.8, 0.85), true, -1.0, true)
			elif i == left and _gone > 0.0:                 # the one just lost
				_heart(c, 10.0 + 16.0 * (1.0 - _gone), Color(0, 0, 0, 0), Color(1.0, 0.45, 0.25, _gone), 3.0)


## Courage: a ring that fills round the sun. Full, the sun shines.
class Courage extends Control:
	var max_value := 100.0
	var value := 0.0:
		set(v):
			value = v
			queue_redraw()
	var _t := 0.0

	func _init(d := 62.0) -> void:
		custom_minimum_size = Vector2(d, d)
		mouse_filter = MOUSE_FILTER_IGNORE

	func full() -> bool:
		return value >= max_value - 0.5

	func _process(delta: float) -> void:
		if full():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var glow := 0.5 + 0.5 * sin(_t * 5.0) if full() else 0.0
		if full():
			draw_circle(c, r * (1.14 + 0.08 * glow), Color(1.0, 0.66, 0.2, 0.20 + 0.14 * glow), true, -1.0, true)
		draw_circle(c, r, Color(0.05, 0.04, 0.09, 0.78), true, -1.0, true)
		draw_arc(c, r - 4.0, 0, TAU, 40, Color(0.35, 0.25, 0.2, 0.7), 5.0, true)
		if value > 0.5:
			draw_arc(c, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(value / max_value, 0.0, 1.0), 40, Color("f09a35").lightened(0.25 * glow), 5.0, true)
		draw_arc(c, r, 0, TAU, 44, Color(Game.C_GOLD, 0.85), 1.5, true)
		HudBar.sun(self, c, r * 0.70, Color("ffcf5e") if full() else Color(0.78, 0.60, 0.33), Color(0.36, 0.13, 0.05))
