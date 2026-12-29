class_name TouchButton
extends TouchScreenButton
## Round on-screen button. Uses Godot's TouchScreenButton, which tracks its own
## finger index, so several buttons can be held at once (true multi-touch).

var radius := 56.0
var glyph := "attack"
var caption := ""
var charge := -1.0               ## 0..1: a ring that fills, for what must first be earned; below 0 there is none
var lit := true                  ## the final blow: he is near enough for it
var stock := Vector2i.ZERO      ## so many left of so many: a ring of marks; none when zero
var _was_pressed := false
var slide := Vector2.ZERO        ## how far the thumb has gone from where it came down, in radii
var _thumb := -1
var _from := Vector2.ZERO
## Asset-pack icon per glyph: [icon name, rotation]. "block" and "dodge" keep
## procedural glyphs: the pack's shield icon carries a cross emblem that does not
## fit a Mewar dhal, and there is no dodge icon.
const ICONS := {"left": ["left", 0.0], "right": ["right", 0.0], "up": ["left", PI * 0.5],
	"down": ["left", -PI * 0.5], "jump": ["jump", 0.0], "attack": ["sword", 0.0],
	"gallop": ["horse", 0.0], "pause": ["pause", 0.0], "context": ["interact", 0.0]}


func configure(r: float, g: String, act: String, passby := false) -> void:
	radius = r
	glyph = g
	action = act
	passby_press = passby
	var sh := CircleShape2D.new()
	sh.radius = r
	shape = sh
	shape_centered = true
	shape_visible = false
	visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	queue_redraw()


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _thumb < 0 and is_visible_in_tree() and e.position.distance_to(global_position) < radius * 1.05:
			_thumb = e.index
			_from = e.position
			slide = Vector2.ZERO
		elif not e.pressed and e.index == _thumb:
			_thumb = -1
			slide = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == _thumb:
		slide = (e.position - _from) / maxf(1.0, radius)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_thumb = -1
		slide = Vector2.ZERO


func _process(_d: float) -> void:
	if is_pressed() != _was_pressed:
		_was_pressed = is_pressed()
		queue_redraw()


func _draw() -> void:
	var on := is_pressed()
	var a: float = Game.settings.button_opacity
	draw_circle(Vector2.ZERO, radius, Color(0.1, 0.08, 0.18, 0.55 * a + (0.2 if on else 0.0)))
	draw_arc(Vector2.ZERO, radius - 2, 0, TAU, 40, Color(Game.C_GOLD, 0.9 * a + (0.1 if on else 0.0)), 3.0)
	var c := Color(1, 0.93, 0.8, minf(1.0, a + 0.25 + (0.2 if on else 0.0)))
	var s := radius * 0.42
	for i in stock.y:                # arrows: one mark for each, the gone ones dim
		var from := PI * 0.5 + TAU * (i + 0.12) / stock.y
		draw_arc(Vector2.ZERO, radius - 9, from, from + TAU * 0.76 / stock.y, 6, Color(0.80, 0.88, 1.0, c.a) if i < stock.x else Color(0.80, 0.88, 1.0, 0.16), 5.0, true)
	if ICONS.has(glyph):
		var ic := MewarAssets.icon(ICONS[glyph][0])
		if ic:
			var sz := radius * (1.05 if glyph != "context" else 0.8)
			draw_set_transform(Vector2(0, -radius * 0.12 if glyph == "context" else 0.0), ICONS[glyph][1], Vector2.ONE)
			draw_texture_rect(ic, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(1, 1, 1, c.a))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			if caption != "":
				var f0 := ThemeDB.fallback_font
				var fs0 := int(radius * 0.26)
				var w0 := f0.get_string_size(tr(caption), HORIZONTAL_ALIGNMENT_CENTER, -1, fs0).x
				draw_string(f0, Vector2(-w0 * 0.5, radius * 0.62), tr(caption), HORIZONTAL_ALIGNMENT_CENTER, -1, fs0, c)
			return
	match glyph:
		"left":
			draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(s * 0.6, -s), Vector2(s * 0.6, s)]), c)
		"right":
			draw_colored_polygon(PackedVector2Array([Vector2(s, 0), Vector2(-s * 0.6, -s), Vector2(-s * 0.6, s)]), c)
		"up":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(-s, s * 0.6), Vector2(s, s * 0.6)]), c)
		"down":
			draw_colored_polygon(PackedVector2Array([Vector2(0, s), Vector2(-s, -s * 0.6), Vector2(s, -s * 0.6)]), c)
		"jump":
			draw_polyline(PackedVector2Array([Vector2(-s, s * 0.2), Vector2(0, -s * 0.6), Vector2(s, s * 0.2)]), c, 6.0)
			draw_polyline(PackedVector2Array([Vector2(-s, s * 0.9), Vector2(0, s * 0.1), Vector2(s, s * 0.9)]), c, 6.0)
		"attack":
			var pts := PackedVector2Array()
			for i in 9:
				var f := i / 8.0
				pts.append(Vector2(-s * 0.7 + f * s * 1.6, s * 0.7 - f * s * 1.6) + Vector2(-1, -1) * f * f * 6.0)
			draw_polyline(pts, c, 5.0)
			draw_line(Vector2(-s * 0.95, s * 0.35), Vector2(-s * 0.35, s * 0.95), c, 5.0)
		"bhala", "bow":
			draw_arm(self, glyph, s, c)
		"talwar":
			var arc := PackedVector2Array()
			for i in 9:
				var f := i / 8.0
				arc.append(Vector2(-s * 0.55 + f * s * 1.6, s * 0.55 - f * s * 1.6) + Vector2(-1, -1) * sin(f * PI) * s * 0.18)
			draw_polyline(arc, c, 5.0, true)
			draw_line(Vector2(-s * 0.85, s * 0.25), Vector2(-s * 0.25, s * 0.85), c, 5.0, true)
			draw_line(Vector2(-s * 0.55, s * 0.55), Vector2(-s, s), c, 5.0, true)
		"block":
			# a dhal: hide shield with a gold rim and four bosses
			draw_circle(Vector2.ZERO, s * 1.16, Color(0.42, 0.13, 0.08, c.a), true, -1.0, true)
			draw_circle(Vector2(-s * 0.2, -s * 0.24), s * 0.62, Color(0.62, 0.24, 0.13, c.a * 0.55), true, -1.0, true)
			draw_arc(Vector2.ZERO, s * 1.10, 0, TAU, 36, Color(0.95, 0.76, 0.36, c.a), s * 0.17, true)
			HudBar.sun(self, Vector2.ZERO, s * 0.46, Color(1.0, 0.84, 0.46, c.a))
			for k in 4:
				draw_circle(Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * s * 0.74, s * 0.10, Color(1.0, 0.86, 0.52, c.a), true, -1.0, true)
		"dodge":
			for k in 2:
				var o := -s * 0.45 + k * s * 0.8
				draw_polyline(PackedVector2Array([Vector2(o - s * 0.35, -s * 0.7), Vector2(o + s * 0.3, 0), Vector2(o - s * 0.35, s * 0.7)]), c, 5.0)
		"gallop":
			for k in 3:
				var o := -s * 0.75 + k * s * 0.65
				draw_polyline(PackedVector2Array([Vector2(o - s * 0.3, -s * 0.6), Vector2(o + s * 0.25, 0), Vector2(o - s * 0.3, s * 0.6)]), c, 4.5)
		"special":
			# the sun of Mewar: the war cry
			if charge >= 1.0:
				draw_circle(Vector2.ZERO, radius * 1.16, Color(1.0, 0.66, 0.2, 0.28), true, -1.0, true)
			if charge > 0.0:
				draw_arc(Vector2.ZERO, radius - 4, -PI * 0.5, -PI * 0.5 + TAU * minf(1.0, charge), 40, Color(1.0, 0.62, 0.2, c.a), 6.0, true)
			HudBar.sun(self, Vector2.ZERO, radius * 0.66, Color(1.0, 0.82, 0.36, c.a) if charge >= 1.0 else c, Color(0.36, 0.13, 0.05, c.a))
		"final":
			# one blade, straight down through a red sun
			draw_circle(Vector2.ZERO, radius * 1.18, Color(1.0, 0.45, 0.15, 0.25 if lit else 0.0), true, -1.0, true)
			draw_circle(Vector2.ZERO, radius - 3.0, Color(0.62, 0.09, 0.06, 0.92 if lit else 0.45), true, -1.0, true)
			var gold := Color(1.0, 0.84, 0.42, 1.0 if lit else 0.5)
			draw_arc(Vector2.ZERO, radius - 3.0, 0, TAU, 44, gold, 5.0, true)
			for i in 12:
				var d := Vector2.from_angle(TAU * i / 12.0)
				draw_line(d * radius * 0.62, d * radius * 0.80, gold, 3.0, true)
			var steel := Color(1, 0.97, 0.9, 1.0 if lit else 0.5)
			draw_colored_polygon(PackedVector2Array([Vector2(0, s * 1.45), Vector2(-s * 0.20, s * 1.0), Vector2(-s * 0.20, -s * 0.55), Vector2(s * 0.20, -s * 0.55), Vector2(s * 0.20, s * 1.0)]), steel)
			draw_line(Vector2(-s * 0.62, -s * 0.58), Vector2(s * 0.62, -s * 0.58), gold, 6.0, true)
			draw_line(Vector2(0, -s * 0.6), Vector2(0, -s * 1.15), gold, 6.0, true)
			draw_circle(Vector2(0, -s * 1.2), s * 0.17, gold, true, -1.0, true)
			var fw := int(maxf(19.0, radius * 0.30))
			var say := tr(caption if caption != "" else "FINAL BLOW")
			var wide := UiKit.BODY.get_string_size(say, HORIZONTAL_ALIGNMENT_CENTER, -1, fw).x
			var foot := Vector2(-wide * 0.5, radius + fw)
			draw_string_outline(UiKit.BODY, foot, say, HORIZONTAL_ALIGNMENT_CENTER, -1, fw, 8, Color(0, 0, 0, 0.85))
			draw_string(UiKit.BODY, foot, say, HORIZONTAL_ALIGNMENT_CENTER, -1, fw, Color(1.0, 0.90, 0.62))
			return
		"throw":
			draw_arc(Vector2.ZERO, s * 0.75, 0, TAU, 24, c, 4.0)
			draw_arc(Vector2.ZERO, s * 0.4, 0, TAU, 16, c, 2.5)
		"pause":
			draw_rect(Rect2(-s * 0.55, -s * 0.7, s * 0.4, s * 1.4), c)
			draw_rect(Rect2(s * 0.15, -s * 0.7, s * 0.4, s * 1.4), c)
	if caption != "":
		var f := ThemeDB.fallback_font
		var fs := int(radius * (0.26 if glyph in ["dodge", "talwar"] else 0.32))
		var w := f.get_string_size(tr(caption), HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(f, Vector2(-w * 0.5, radius * 0.72 if glyph in ["dodge", "talwar"] else fs * 0.35), tr(caption), HORIZONTAL_ALIGNMENT_CENTER, -1, fs, c)


## The spear or the bow about the middle; the arms page draws them too.
static func draw_arm(on: CanvasItem, what: String, s: float, c: Color) -> void:
	match what:
		"bhala":
			on.draw_line(Vector2(-s, s), Vector2(s * 0.45, -s * 0.45), c, 4.5, true)
			on.draw_colored_polygon(PackedVector2Array([Vector2(s * 1.15, -s * 1.15), Vector2(s * 0.76, -s * 0.30), Vector2(s * 0.40, -s * 0.40), Vector2(s * 0.30, -s * 0.76)]), c)
			on.draw_circle(Vector2(s * 0.30, -s * 0.30), s * 0.17, Color(0.78, 0.22, 0.14, c.a), true, -1.0, true)
		"bow":
			var bend := PackedVector2Array()
			for i in 13:                       # two limbs that turn back at the tips
				var f := i / 6.0 - 1.0
				bend.append(Vector2(s * 0.62 - f * f * s * 1.05 + pow(absf(f), 6.0) * s * 0.42, f * s * 1.12).rotated(-PI * 0.25))
			on.draw_polyline(bend, c, 5.0, true)
			var nock := Vector2(-s * 0.55, 0).rotated(-PI * 0.25)
			on.draw_line(bend[0], nock, Color(c, c.a * 0.8), 1.5, true)
			on.draw_line(bend[12], nock, Color(c, c.a * 0.8), 1.5, true)
			on.draw_line(nock, Vector2(s * 1.15, 0).rotated(-PI * 0.25), c, 3.0, true)
			on.draw_colored_polygon(PackedVector2Array([Vector2(s * 1.5, 0).rotated(-PI * 0.25), Vector2(s * 1.05, s * 0.22).rotated(-PI * 0.25), Vector2(s * 1.05, -s * 0.22).rotated(-PI * 0.25)]), c)
