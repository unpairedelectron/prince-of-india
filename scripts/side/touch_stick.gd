class_name TouchStick
extends Node2D
## Round movement pad, as in mobile shooters: put a thumb down anywhere in the
## lower left, and the pad comes to it; slide to walk, further to run, let go to
## stop. It presses the same move_left / move_right actions as a keyboard.
## Only left and right count: the hero lives on a line, so a thumb that drifts up
## or down still moves him the way it leans. In the saddle it is the reins: back
## slows the horse, forward sends him on, and up brings the rider to his feet.

const DEAD := 0.14
const FULL := 0.86                 ## from here on it is all the way
const LEAST := 0.40                ## the first step: above what the actions themselves leave out

var radius := 105.0
var home := Vector2.ZERO           ## where the pad rests
var zone := Rect2()                ## where a thumb may pick it up
var reins := false                 ## in the saddle
var gait := ""                     ## how the horse goes just now, written on the knob
var ladder := false                ## on a ladder: up and down (a thumb pushed forward counts as up)

var keep_off := []                 ## buttons the player has moved into the pad's part of the screen
var _finger := -1
var _knob := Vector2.ZERO          ## -1..1
var _seen := Vector2.ZERO          ## where the knob is drawn
var _seen_v := Vector2.ZERO
var _resting := -1                 ## a finger that lies there, whether or not the pad is shown


## What the thumb asks for, -1..1. The middle is quiet; from its edge on every
## bit further is a bit faster, and it begins at once.
func value() -> float:
	var x := absf(_knob.x)
	if x < DEAD:
		return 0.0
	return signf(_knob.x) * lerpf(LEAST, 1.0, clampf((x - DEAD) / (FULL - DEAD), 0.0, 1.0))


func _input(e: InputEvent) -> void:
	_watch(e)
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed and zone.has_point(e.position) and (_finger < 0 or _finger == e.index):
			if keep_off.any(func(b): return is_instance_valid(b) and b.is_visible_in_tree() and e.position.distance_to(b.global_position) < b.radius):
				return
			_take(e.index, e.position)
			get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == _finger:
			_resting = -1
			release()
	elif e is InputEventScreenDrag:
		if _finger < 0 and _resting == e.index and zone.has_point(e.position):
			_take(e.index, e.position)       # it lay there all through a scene: it need not be lifted first
		if e.index == _finger:
			_follow(e.position)
			_lean(e.position)
			get_viewport().set_input_as_handled()


## Which finger lies in the pad's part of the screen while the pad is away.
func _watch(e: InputEvent) -> void:
	if e is InputEventScreenTouch and _finger < 0:
		if e.pressed and zone.has_point(e.position):
			_resting = e.index
		elif not e.pressed and e.index == _resting:
			_resting = -1


func _take(index: int, at: Vector2) -> void:
	_finger = index
	_resting = index
	# the pad moves under the thumb, but a thumb already on it keeps its lean
	if at.distance_to(home) > radius:
		position = Vector2(maxf(at.x, zone.position.x + radius), minf(at.y, zone.end.y - radius))
	else:
		position = home
	_lean(at)


## A thumb that slides on beyond the rim takes the pad with it, so that turning
## round never needs the whole way back.
func _follow(at: Vector2) -> void:
	var off := at - position
	var far := off.length() - radius * 0.86
	if far > 0.0:
		position += off.normalized() * far
		position.x = clampf(position.x, zone.position.x + radius * 0.6, zone.end.x + radius)
		position.y = clampf(position.y, zone.position.y, zone.end.y - radius * 0.6)


func _lean(at: Vector2) -> void:
	_knob = ((at - position) / (radius * 0.72)).limit_length(1.0)
	_seen = _knob
	_press()
	queue_redraw()


## Let go, the knob springs back into the middle.
func _process(delta: float) -> void:
	if _finger >= 0 or _seen == Vector2.ZERO:
		return
	_seen_v += (-_seen * 620.0 - _seen_v * 30.0) * minf(delta, 0.03)
	_seen += _seen_v * minf(delta, 0.03)
	if _seen.length() < 0.01 and _seen_v.length() < 0.3:
		_seen = Vector2.ZERO
		_seen_v = Vector2.ZERO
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
	if reins:
		var up := _knob.y < -0.45 and -_knob.y > absf(_knob.x) * 1.2
		if up:
			v = 0.0
			Input.action_press("move_up")
		else:
			Input.action_release("move_up")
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
	for sd in ([] if ladder else [-1.0, 1.0]):
		var lit := 1.0 if _knob.x * sd > DEAD else 0.6
		var x: float = sd * radius * 0.80
		draw_polyline(PackedVector2Array([Vector2(x - sd * 9, -13), Vector2(x + sd * 4, 0), Vector2(x - sd * 9, 13)]), Color(c, c.a * lit), 5.0, true)
	if reins:
		var lit := 1.0 if Input.is_action_pressed("move_up") and on else 0.6
		var h := -radius * 0.80
		draw_polyline(PackedVector2Array([Vector2(-13, h + 9), Vector2(0, h - 4), Vector2(13, h + 9)]), Color(c, c.a * lit), 5.0, true)
	var k := _seen * radius * 0.55
	if on and _knob.length() > DEAD:             # the rim lights up where he is sent
		var run := absf(value()) > 0.86
		draw_arc(Vector2.ZERO, radius - 2, _knob.angle() - 0.55, _knob.angle() + 0.55, 18, Color(1.0, 0.86, 0.5, minf(1.0, a + (0.45 if run else 0.2))), 7.0 if run else 4.5, true)
	draw_circle(k, radius * 0.42, Color(0.16, 0.12, 0.24, minf(1.0, 0.75 * a + 0.2)))
	draw_circle(k + Vector2(0, -radius * 0.10), radius * 0.24, Color(1, 0.93, 0.8, 0.10 * a + (0.06 if on else 0.0)))
	draw_arc(k, radius * 0.42, 0, TAU, 40, Color(Game.C_GOLD, minf(1.0, a + 0.2)), 3.0, true)
	if reins and gait != "":
		var f := ThemeDB.fallback_font
		var fs := int(radius * 0.17)
		var w := f.get_string_size(tr(gait), HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(f, k + Vector2(-w * 0.5, fs * 0.36), tr(gait), HORIZONTAL_ALIGNMENT_CENTER, -1, fs, c)
