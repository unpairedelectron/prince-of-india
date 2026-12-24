class_name RopeBridge
extends Node3D
## A footbridge of lashed poles slung between two posts. cut() lets go of the
## near end: it falls, swings, and hangs from the far side.

const STEP := 0.44
const SAG := 1.05
const RAIL := 1.18               ## the hand rope stands this high above the poles

var a := Vector3.ZERO            ## its two ends
var b := Vector3.ZERO
var gone := false
var _n := 0
var _planks: MultiMesh
var _ropes: MultiMesh
var _body: StaticBody3D
var _fall := -1.0
var _pts := PackedVector3Array()
var _press := 0.0                ## how much it gives under the men on it


static func sling(level: Node3D, from: Vector3, to: Vector3) -> RopeBridge:
	var r := RopeBridge.new()
	r.a = from
	r.b = to
	level.add_child(r)
	return r


## How high the poles are at x.
func deck(x: float) -> float:
	var t := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)
	return lerpf(a.y, b.y, t) - SAG * 4.0 * t * (1.0 - t)


func _ready() -> void:
	_n = int((b.x - a.x) / STEP)
	var mm := MultiMeshInstance3D.new()
	_planks = MultiMesh.new()
	_planks.transform_format = MultiMesh.TRANSFORM_3D
	_planks.mesh = FortKit.part("plank")
	_planks.instance_count = _n
	mm.multimesh = _planks
	mm.material_override = FortKit.material()
	add_child(mm)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.022
	rod.bottom_radius = 0.022
	rod.height = 1.0
	rod.radial_segments = 5
	rod.rings = 1
	_ropes = MultiMesh.new()
	_ropes.transform_format = MultiMesh.TRANSFORM_3D
	_ropes.mesh = rod
	_ropes.instance_count = (_n + 1) * 4 + int(_n / 3.0) * 2
	var rm := MultiMeshInstance3D.new()
	rm.multimesh = _ropes
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.29, 0.19)
	m.roughness = 1.0
	rm.material_override = m
	add_child(rm)
	for e in [a, b]:
		var p := FortKit.single("bridge_post")
		p.position = e
		p.rotation.y = 0.0 if e == a else PI
		add_child(p)
	_pts.resize(_n + 1)
	for i in _n + 1:
		var x := lerpf(a.x, b.x, i / float(_n))
		_pts[i] = Vector3(x, deck(x), 0)
	_draw_it()
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	var faces := PackedVector3Array()
	for i in _n:
		var p := _pts[i]
		var q := _pts[i + 1]
		var c := [p + Vector3(0, 0, 2.5), q + Vector3(0, 0, 2.5), q - Vector3(0, 0, 2.5), p - Vector3(0, 0, 2.5)]
		for k in [0, 2, 1, 0, 3, 2]:
			faces.append(c[k])
	sh.set_faces(faces)
	cs.shape = sh
	_body.add_child(cs)
	add_child(_body)


func _rope(i: int, p: Vector3, q: Vector3) -> void:
	var d := q - p
	var l := maxf(0.001, d.length())
	var up := d / l
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	_ropes.set_instance_transform(i, Transform3D(Basis(side, d, side.cross(up)), (p + q) * 0.5))


func _draw_it() -> void:
	var k := 0
	for i in _n + 1:
		var p := _pts[i]
		var d := (_pts[mini(i + 1, _n)] - _pts[maxi(i - 1, 0)]).normalized()
		var up := Vector3(-d.y, d.x, 0)
		if i < _n:
			var at := (_pts[i] + _pts[i + 1]) * 0.5 - up * 0.05
			_planks.set_instance_transform(i, Transform3D(Basis(d, up, Vector3.BACK), at))
		var q := _pts[mini(i + 1, _n)]
		# the hand ropes rise to the posts at both ends
		var lift := RAIL * (1.0 if not gone else 0.55)
		for s in [-1.0, 1.0]:
			_rope(k, p + up * lift + Vector3(0, 0, s * 0.86), q + up * lift + Vector3(0, 0, s * 0.86))
			_rope(k + 1, p + Vector3(0, -0.06, s * 0.70), q + Vector3(0, -0.06, s * 0.70))
			k += 2
	for i in int(_n / 3.0):
		var p := _pts[i * 3 + 1]
		var d := (_pts[i * 3 + 2] - _pts[i * 3]).normalized()
		var up := Vector3(-d.y, d.x, 0) * RAIL * (1.0 if not gone else 0.55)
		for s in [-1.0, 1.0]:
			_rope(k, p + Vector3(0, -0.04, s * 0.74), p + up + Vector3(0, 0, s * 0.86))
			k += 1


## The near end is cut through.
func cut() -> void:
	if gone:
		return
	gone = true
	_fall = 0.0
	_body.queue_free()
	Audio.sfx("branch", 0.05, 1.0)
	Audio.sfx("crumble", 0.05, -4.0)
	Combat3D.splinters(a + Vector3(0, 1.0, 0.4), Vector3(0.6, 0.8, 0.4))


func _physics_process(delta: float) -> void:
	if _fall < 0.0 or _fall > 4.5:
		return
	_fall += delta
	# it swings down about the far post, the loose end last, and comes to rest against the rock
	for i in _n + 1:
		var s := b.x - lerpf(a.x, b.x, i / float(_n))        # rope between here and the far post
		var lag := s * 0.018
		var t := maxf(0.0, _fall - lag)
		var swing := 1.0 - cos(minf(t * 1.55, PI * 0.5)) if t * 1.55 < PI * 0.5 else 1.0
		var rest := deg_to_rad(86.0) - 0.10 * exp(-1.4 * maxf(0.0, t - 1.0)) * sin(t * 5.0)
		var from := atan2(b.y - _pts_rest(i).y, maxf(0.01, s))
		var ang := lerpf(from, rest, swing)
		_pts[i] = b + Vector3(-cos(ang) * s, -sin(ang) * s, 0.12 * sin(s * 0.6 + _fall * 3.0) * exp(-_fall * 0.8))
	_draw_it()


func _pts_rest(i: int) -> Vector3:
	var x := lerpf(a.x, b.x, i / float(_n))
	return Vector3(x, deck(x), 0)
