class_name TouchStick
extends Node2D
## Round movement pad, as in mobile shooters: put a thumb down anywhere in the
## lower left, and the pad comes to it; slide to walk, further to run, let go to
## stop. It presses the same move_left / move_right actions as a keyboard.
## Only left and right count: the hero lives on a line, so a thumb that drifts up
## or down still moves him the way it leans.

const DEAD := 0.18

var radius := 105.0
var home := Vector2.ZERO           ## where the pad rests
var zone := Rect2()                ## where a thumb may pick it up
var back_only := false             ## in the saddle: only pulling back does anything
var ladder := false                ## on a ladder: up and down (a thumb pushed forward counts as up)

var _finger := -1
var _knob := Vector2.ZERO          ## -1..1


func value() -> float:
	return 0.0 if absf(_knob.x) < DEAD else signf(_knob.x) * minf(1.0, _knob.length())


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0 and zone.has_point(e.position):
			_finger = e.index
			# the pad moves under the thumb, but a thumb already on it keeps its lean
			if e.position.distance_to(home) > radius:
				position = Vector2(maxf(e.position.x, zone.position.x + radius), minf(e.position.y, zone.end.y - radius))
			_lean(e.position)
			get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == _finger:
			release()
	elif e is InputEventScreenDrag and e.index == _finger:
		_lean(e.position)
		get_viewport().set_input_as_handled()


func _lean(at: Vector2) -> void:
	_knob = ((at - position) / (radius * 0.72)).limit_length(1.0)
	_press()
	queue_redraw()


func _press() -> void:
	if ladder:
		var up := maxf(-_knob.y, _knob.x) if _knob.y < 0.35 else -_knob.y
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		if absf(up) > DEAD:
			Input.action_press("move_up" if up > 0.0 else "move_down", minf(1.0, absf(up) * 1.3))
		return
	var v := value()
	if back_only:
		v = minf(v, 0.0)
	if v < 0.0:
		Input.action_release("move_right")
		Input.action_press("move_left", -v)
	elif v > 0.0:
		Input.action_release("move_left")
		Input.action_press("move_right", v)
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")


func release() -> void:
	if _finger >= 0:
		_finger = -1
		_knob = Vector2.ZERO
		_press()
	position = home
	queue_redraw()


## Never leave him running when the pad goes away.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		release()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release()


func _draw() -> void:
	var a: float = Game.settings.button_opacity
	var on := _finger >= 0
	draw_circle(Vector2.ZERO, radius, Color(0.1, 0.08, 0.18, 0.42 * a + (0.12 if on else 0.0)))
	draw_arc(Vector2.ZERO, radius - 2, 0, TAU, 56, Color(Game.C_GOLD, 0.8 * a + (0.2 if on else 0.0)), 3.0, true)
	var c := Color(1, 0.93, 0.8, minf(1.0, a + 0.15))
	for sd in ([-1.0, 1.0] if ladder else []):
		var lit := 1.0 if -_knob.y * sd > DEAD else 0.6
		var h: float = -sd * radius * 0.80
		draw_polyline(PackedVector2Array([Vector2(-13, h + sd * 9), Vector2(0, h - sd * 4), Vector2(13, h + sd * 9)]), Color(c, c.a * lit), 5.0, true)
	for sd in ([] if ladder else ([-1.0] if back_only else [-1.0, 1.0])):
		var lit := 1.0 if _knob.x * sd > DEAD else 0.6
		var x: float = sd * radius * 0.80
		draw_polyline(PackedVector2Array([Vector2(x - sd * 9, -13), Vector2(x + sd * 4, 0), Vector2(x - sd * 9, 13)]), Color(c, c.a * lit), 5.0, true)
	var k := _knob * radius * 0.55
	draw_circle(k, radius * 0.42, Color(0.16, 0.12, 0.24, minf(1.0, 0.75 * a + 0.2)))
	draw_arc(k, radius * 0.42, 0, TAU, 40, Color(Game.C_GOLD, minf(1.0, a + 0.2)), 3.0, true)
	if back_only:
		var f := ThemeDB.fallback_font
		var fs := int(radius * 0.19)
		var w := f.get_string_size("REIN", HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(f, k + Vector2(-w * 0.5, fs * 0.36), "REIN", HORIZONTAL_ALIGNMENT_CENTER, -1, fs, c)
