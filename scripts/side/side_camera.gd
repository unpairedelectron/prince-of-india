class_name SideCamera
extends Camera3D
## 2.5D camera: looks at the action from the side (slightly above, a gentle
## downward tilt), leads the hero in the direction they face, pulls back when
## several foes are near, and shakes on heavy blows.

var target: Node3D
var distance := 8.0
var height := 2.4
var lead := 1.8
var look_up := 1.9                    ## height the lens aims at: a low camera, the horizon behind the fighters
var _shake := 0.0
var _x := 0.0
var focus: Node3D                    ## the opponent: the camera frames both men
var _kick := 0.0
var _extra := 0.0
var bounds := Vector2(-INF, INF)     ## camera x limits for the level
var _foot := NAN                     ## the ground the picture stands on
var _shake_t := 0.0
var _give := Vector2.ZERO             ## how far beyond them it is, for his sake
var _close := 0.0                    ## 0..1: how far it has gone in for a close look
var _hold := 0.0
var _close_x := 0.0
var _close_d := 5.0


func _ready() -> void:
	fov = 38.0
	far = 900.0
	current = true
	add_to_group("shake_camera")
	if target:
		_x = target.global_position.x


## Goes in close to `x` on the lane for some (real) seconds, then back out.
func close_in(x: float, seconds: float, d := 5.0) -> void:
	_close_x = x
	_close_d = d
	_hold = seconds


var _first: Node3D                   ## the first picture of a chapter: him, near
var _first_at := Vector3.ZERO        ## where the lens stands, from his feet
var _first_aim := Vector3.ZERO
var _first_t := 0.0
var _first_hold := 0.0
var _first_pull := 0.0


## A chapter opens on `who`, near, and draws back from him into the place he stands in:
## `hold` seconds with him (the lens creeps on), `pull` seconds back to the ordinary view.
func open_on(who: Node3D, at: Vector3, aim: Vector3, hold := 1.3, pull := 2.8) -> void:
	_first = who
	_first_at = at
	_first_aim = aim
	_first_hold = hold
	_first_pull = pull
	_first_t = 0.0


## On foot the men are what counts: nearer than the chapters ask for. The wide
## pictures (elephants, the gate, the ride, the raft) stay as wide as they are.
static func near_to(d: float) -> float:
	return d * lerpf(lerpf(0.96, 0.86, smoothstep(6.6, 8.4, d)), 1.0, smoothstep(9.0, 13.0, d))


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)
	if amount >= 5.0:
		_kick = 0.45                 # pushes in on the big blows


## A jump does not take the picture with it: it goes up by a third of it, softly,
## so the man he jumps at stays in view. Stairs, ladders and falls it follows.
func _ground_line(delta: float) -> float:
	var y := target.global_position.y
	if is_nan(_foot) or absf(y - _foot) > 6.0:
		_foot = y
	var body := target as CharacterBody3D
	var up := body != null and not body.is_on_floor() and y > _foot and y - _foot < 2.6 and focus != null
	_foot = lerpf(_foot, lerpf(_foot, y, 0.12) if up else y, 1.0 - exp(-14.0 * delta))
	return _foot


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var fwd := -target.global_transform.basis.z
	if target.has_method("facing_yaw"):
		fwd = target.global_transform.basis.z      # Chetak's model faces +Z
	var facing := signf(fwd.x) if absf(fwd.x) > 0.3 else 0.0
	var want_x := target.global_position.x + facing * lead
	if focus and is_instance_valid(focus):
		want_x = (target.global_position.x + focus.global_position.x) * 0.5
	if absf(want_x - _x) > 45.0:                 # he stands somewhere else altogether: a cut, not a flight over the land
		_x = want_x
	_x = lerpf(_x, want_x, minf(1.0, 3.0 * delta))
	# after a rush he may be at the edge of the picture: catch up with him quickly
	var half := (near_to(distance) + _extra) * tan(deg_to_rad(fov * 0.5)) * get_viewport().get_visible_rect().size.aspect() * 0.62
	var tx := target.global_position.x
	_x = lerpf(_x, clampf(_x, tx - half, tx + half), minf(1.0, 14.0 * delta))
	# the ends of a place give way before he is out of the picture
	var give := Vector2(maxf(0.0, bounds.x - tx - half), maxf(0.0, tx - half - bounds.y))
	if focus and is_instance_valid(focus):          # and before the two of them stand under the buttons
		var mid := (tx + focus.global_position.x) * 0.5
		give = Vector2(maxf(give.x, bounds.x - mid - half * 0.25), maxf(give.y, mid - half * 0.25 - bounds.y))
	_give = _give.lerp(give, minf(1.0, 10.0 * delta))
	_x = clampf(_x, bounds.x - _give.x, bounds.y + _give.y)
	# pull back a little when a crowd is near
	var near := 0
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - target.global_position.x) < 7.0:
			near += 1
	_extra = lerpf(_extra, clampf((near - 2) * 0.8, 0.0, 3.0), minf(1.0, 1.5 * delta))
	_kick = move_toward(_kick, 0.0, 1.6 * delta)
	var d := near_to(distance) + _extra - _kick
	var foot := _ground_line(delta)
	var y := foot + height + _extra * 0.25
	var pos := Vector3(_x, y, target.global_position.z + d)
	if _shake > 0.0:
		# a swing that dies away, not a rattle
		_shake_t += delta
		pos += Vector3(sin(_shake_t * 71.0), sin(_shake_t * 53.0 + 1.0) * 0.8, 0) * _shake * 0.016
		_shake = maxf(0.0, _shake - 40.0 * delta)
	var aim := Vector3(_x, foot + look_up, target.global_position.z)
	var real := minf(delta / maxf(Engine.time_scale, 0.05), 0.05)          # it does not slow down with the fight
	_hold -= real
	_close = move_toward(_close, 1.0 if _hold > 0.0 else 0.0, real / (0.26 if _hold > 0.0 else 1.1))
	if _close > 0.0:
		var k := smoothstep(0.0, 1.0, _close)
		pos = pos.lerp(Vector3(_close_x, foot + 1.45, target.global_position.z + _close_d), k)
		aim = aim.lerp(Vector3(_close_x, foot + 0.98, target.global_position.z), k)
	if _first:
		_first_t += delta
		if not is_instance_valid(_first) or _first_t >= _first_hold + _first_pull:
			_first = null
		else:
			var kk := smoothstep(0.0, 1.0, clampf((_first_t - _first_hold * 0.6) / (_first_pull + _first_hold * 0.4), 0.0, 1.0)) if _first_pull > 0.1 else 0.0       # no way back: a cut
			var o := _first.global_position
			var face := o + _first_at * lerpf(0.94, 1.06, minf(1.0, _first_t / maxf(0.1, _first_hold)))
			pos = face.lerp(pos, kk)
			aim = (o + _first_aim).lerp(aim, kk)
	global_position = pos
	look_at(aim, Vector3.UP)
