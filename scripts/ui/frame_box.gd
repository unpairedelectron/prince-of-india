class_name FrameBox
extends StyleBox
## The frame of every page and button: night-blue cloth lit from above, a gold line
## and a finer one within it, and a small lozenge at each corner, as on the border of
## a painted page. Drawn, so it is sharp at any size and needs no picture.

var top := Color("241a42")
var low := Color("0d0919")
var line := Color(Game.C_GOLD, 0.75)
var inset := 6.0                 ## from the outer line to the inner one; 0: one line only
var gem := 5.0                   ## half the corner lozenge; 0: none
var glow := 0.0                  ## a soft light round it: chosen


static func made(a: Color, b: Color, edge: Color, margin: float, side: float, in_ := 6.0, lozenge := 5.0, light := 0.0) -> FrameBox:
	var f := FrameBox.new()
	f.top = a
	f.low = b
	f.line = edge
	f.inset = in_
	f.gem = lozenge
	f.glow = light
	f.content_margin_top = margin
	f.content_margin_bottom = margin
	f.content_margin_left = side
	f.content_margin_right = side
	return f


func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	if glow > 0.0:
		for k in 4:
			var g := r.grow(2.0 + k * 2.5)
			RenderingServer.canvas_item_add_rect(ci, g, Color(line, glow * 0.10))
	var tl := r.position
	var br := r.end
	var tr := Vector2(br.x, tl.y)
	var bl := Vector2(tl.x, br.y)
	var mid := tl.y + r.size.y * 0.42
	var m := top.lerp(low, 0.72)
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([tl, tr, Vector2(br.x, mid), Vector2(tl.x, mid)]), PackedColorArray([top, top, m, m]))
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(tl.x, mid), Vector2(br.x, mid), br, bl]), PackedColorArray([m, m, low, low]))
	_ring(ci, r.grow(-0.75), line, 1.5)
	var i := minf(inset, r.size.y * 0.12)
	if i > 1.0:
		_ring(ci, r.grow(-i), Color(line, line.a * 0.34), 1.0)
	if gem > 0.0:
		for p: Vector2 in [tl + Vector2(i, i), tr + Vector2(-i, i), br - Vector2(i, i), bl + Vector2(i, -i)]:
			var d := PackedVector2Array([p + Vector2(0, -gem), p + Vector2(gem, 0), p + Vector2(0, gem), p + Vector2(-gem, 0)])
			RenderingServer.canvas_item_add_polygon(ci, d, PackedColorArray([Color(line, 1.0), Color(line, 1.0), Color(line.darkened(0.35), 1.0), Color(line, 1.0)]))


func _ring(ci: RID, r: Rect2, c: Color, w: float) -> void:
	var a := r.position
	var b := r.end
	RenderingServer.canvas_item_add_polyline(ci, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]), PackedColorArray([c]), w)
