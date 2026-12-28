class_name Saddling
extends Node
## Into the saddle and out of it. The hero is where he will be from the first
## moment; only his body takes its time: a leg goes over the horse's back, and he
## drops to the ground or comes up from it.

const DOWN := 0.80
const UP := 0.62
const NEAR := 3.4                  ## farther off than this he is simply set there by the chapter

var hero: Hero3D
var getting_up := false
var _from := Vector3.ZERO
var _yaw := 0.0
var _t := 0.0
var _landed := false


## `from`: where his feet were a moment ago; `yaw`: how he faced.
static func begin(h: Hero3D, from: Vector3, yaw: float, up: bool) -> void:
	stop(h)
	if h._ride == null or not h.is_inside_tree() or from.distance_to(h.global_position) > NEAR or h.state == Hero3D.S.DEAD:
		return
	var s := Saddling.new()
	s.name = "Saddling"
	s.hero = h
	s.getting_up = up
	s._from = from - h.global_position
	s._yaw = wrapf(yaw - h.rotation.y, -PI, PI)
	s.process_physics_priority = 20
	h.add_child(s)
	h.saddling = s
	h._ride.active = true
	h._dress(true)
	if not up:
		h._iframes = maxf(h._iframes, DOWN + 0.15)
	Audio.sfx("mount", 0.05, -6.0)
	s._put()


static func stop(h: Hero3D) -> void:
	if is_instance_valid(h.saddling):
		h.saddling._end()


func _physics_process(delta: float) -> void:
	_t += delta
	if hero.state == Hero3D.S.DEAD or (hero.mount != null) != getting_up or _t >= (UP if getting_up else DOWN):
		_end()
		return
	_put()


func _put() -> void:
	var u := clampf(_t / (UP if getting_up else DOWN), 0.0, 1.0)
	var off := Vector3.ZERO
	var r: RidePose = hero._ride
	if getting_up:
		var k := smoothstep(0.12, 0.92, u)
		off = Vector3(_from.x * (1.0 - k), _from.y * (1.0 - smoothstep(0.18, 0.80, u)), _from.z * (1.0 - k))
		off.y += 0.16 * sin(PI * smoothstep(0.55, 1.0, u)) - 0.03 * sin(PI * clampf(u / 0.24, 0.0, 1.0))
		off.z += 0.35 * sin(PI * smoothstep(0.0, 0.85, u))
		r.loose = 1.0 - smoothstep(0.55, 1.0, u)
		r.leg = 1.0 - smoothstep(0.30, 0.95, u)
	else:
		var k := smoothstep(0.22, 0.82, u)
		var fall := clampf((u - 0.36) / 0.46, 0.0, 1.0)
		off = Vector3(_from.x * (1.0 - k), _from.y * (1.0 - fall * fall), _from.z * (1.0 - k))
		off.y += 0.14 * sin(PI * smoothstep(0.0, 0.5, u)) - 0.04 * sin(PI * clampf((u - 0.82) / 0.18, 0.0, 1.0))
		off.z += 0.42 * sin(PI * smoothstep(0.08, 0.95, u))
		r.loose = smoothstep(0.34, 0.80, u)
		r.leg = smoothstep(0.0, 0.58, u)
		if fall >= 1.0 and not _landed:
			_landed = true
			Audio.sfx("land", 0.08, -6.0)
			Combat3D.dust(hero.global_position + Vector3(0, 0.05, 0), 0.8)
			hero._dress(false)
	var turn := _yaw * (1.0 - smoothstep(0.35, 0.95, u))
	hero._model.rotation.y = PI + turn
	hero._model.position = Basis(Vector3.UP, -hero.rotation.y) * off


func _end() -> void:
	if hero.saddling != self:
		return
	hero.saddling = null
	hero._model.position = Vector3.ZERO
	hero._model.rotation.y = PI
	if hero._ride:
		hero._ride.loose = 0.0
		hero._ride.leg = 0.0
		hero._ride.active = hero.mount != null
	hero._dress(hero.mount != null)
	queue_free()
