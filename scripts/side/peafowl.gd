class_name Peafowl
extends Node3D
## A peacock or a hen beside the road. It walks a little and pecks; the cock may
## spread his wheel and turn with it. When he comes near it looks up, runs a few
## steps and goes up into the trees.

enum { FEED, DANCE, LOOK, RUN, FLY }

static var _mat: StandardMaterial3D

var shy := 7.5                  ## how near he may come; 0 = it never minds
var state := FEED
var _part := {}
var _t := 0.0
var _seed := 0.0
var _home := Vector3.ZERO
var _yaw := 0.0
var _go := Vector3.ZERO
var _cock := true
var _open := 0.0                ## how far the wheel is spread


## `at` is a place on the ground; `dance` for a cock with his wheel open.
static func by(level: Node3D, at: Vector3, cock := true, dance := false) -> Peafowl:
	var p := Peafowl.new()
	p._home = at
	p.state = DANCE if dance else FEED
	p._open = 1.0 if dance else 0.0
	p._seed = randf() * 20.0
	p._yaw = PI + randf_range(-0.35, 0.35) if dance else randf() * TAU      # a dancer turns his face to us
	level.add_child(p)
	p._build(cock)
	p.position = at
	return p


func _build(cock: bool) -> void:
	_cock = cock
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.8
		_mat.metallic_specular = 0.25
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m: Node3D = (preload("res://assets/3d/birds/peacock.glb") if cock else preload("res://assets/3d/birds/peahen.glb")).instantiate()
	m.rotation.y = PI                 # the model looks along +Z; here a bird goes along -Z
	add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _mat
		_part[String(mi.name)] = mi
	_pose(0.0)


func _pose(beat: float) -> void:
	var fly := state == FLY
	for s in [1.0, -1.0]:
		var w: Node3D = _part["wing_l" if s > 0.0 else "wing_r"]
		w.rotation = Vector3(0, 0, s * beat) if fly else Vector3(0.12, s * 1.28, s * -0.10)
		w.scale = Vector3.ONE if fly else Vector3(0.62, 1, 0.62)
	(_part.legs as Node3D).visible = not fly
	if _part.has("fan"):
		(_part.fan as Node3D).visible = _open > 0.05
		(_part.fan as Node3D).scale = Vector3(maxf(0.05, _open), 0.35 + 0.65 * _open, 1.0)
		(_part.train as Node3D).visible = _open <= 0.5


func _process(delta: float) -> void:
	_t += delta
	var h := get_tree().get_first_node_in_group("hero3d") as Node3D
	if h == null:
		return
	var dx := absf(h.global_position.x - global_position.x)
	if dx > 24.0 and state != FLY:
		return
	var neck: Node3D = _part.neck
	var t := _t + _seed
	match state:
		FEED:
			var step := sin(t * 0.8) > 0.35
			if step:
				position += Vector3(-sin(_yaw), 0, -cos(_yaw)) * 0.32 * delta
				if Vector2(position.x - _home.x, position.z - _home.z).length() > 1.6:
					_yaw = atan2(position.x - _home.x, position.z - _home.z) + randf_range(-0.6, 0.6)
			neck.rotation.x = 0.10 * sin(t * 6.0) if step else 1.45 * smoothstep(-0.2, 0.5, sin(t * 1.9)) + 0.12 * maxf(0.0, sin(t * 11.0))
		DANCE:
			neck.rotation.x = 0.10 * sin(t * 1.3)
			(_part.fan as Node3D).rotation = Vector3(0.05 * sin(t * 0.9), 0, 0.02 * sin(t * 31.0))      # the feathers rattle
			rotation.y = _yaw + 0.55 * sin(t * 0.5)
		LOOK:
			neck.rotation.x = lerpf(neck.rotation.x, -0.12, minf(1.0, 12.0 * delta))
			_open = maxf(0.0, _open - 2.6 * delta)
			_pose(0.0)
			if _t > 0.42:
				_t = 0.0
				state = RUN
				_yaw = atan2(-_go.x, -_go.z)
		RUN:
			position += _go * 3.4 * delta
			position.y = absf(sin(_t * 16.0)) * 0.05 + _home.y
			neck.rotation.x = 0.35
			if _t > 0.55:
				_t = 0.0
				state = FLY
				Audio.sfx("dodge", 0.25, -7.0)
		FLY:
			position += (_go * (3.6 + 2.6 * minf(_t, 1.6)) + Vector3(0, 2.6 + 0.6 * _t, 0)) * delta
			neck.rotation.x = 0.75
			(_part.train as Node3D).rotation.x = -0.22
			_pose(0.95 * sin(_t * 19.0))
			if _t > 4.5:
				queue_free()
				return
	if state != DANCE:
		rotation.y = lerp_angle(rotation.y, _yaw, minf(1.0, 7.0 * delta))
	if state <= DANCE and dx < shy and absf(h.global_position.y - global_position.y) < 4.0:
		var away := 1.0 if global_position.x >= h.global_position.x else -1.0
		_go = Vector3(away, 0, -0.75).normalized()
		_t = 0.0
		state = LOOK
		if _cock:
			Audio.sfx("peacock", 0.06, -9.0)
