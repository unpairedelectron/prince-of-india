class_name WarPrize
extends Node3D
## A beaten commander's sword or shield: it leaves his hand and falls. A shield
## lies where it lands; a sword stands in the earth, where a low camera can see
## it. It catches the light until Pratap takes it up.

var id := ""
var _mi: MeshInstance3D
var _t := 0.0
var _down := false


## Out of `man`'s hand and onto the ground at `spot`.
static func drop(level: SideLevel, man: Foe3D, what: String, spot: Vector3) -> WarPrize:
	var p := WarPrize.new()
	p.id = what
	level.add_child(p)
	p.global_position = spot
	var held := Combat3D.arm_of(man._model, WarPrizes.ARMS[what].from)
	if held.is_empty():
		p._down = true
		return p
	var src: MeshInstance3D = held.mesh
	var sk: Skeleton3D = held.skeleton
	p._mi = MeshInstance3D.new()
	p._mi.mesh = src.mesh
	for i in src.mesh.get_surface_count():
		p._mi.set_surface_override_material(i, src.get_surface_override_material(i))
	p.add_child(p._mi)
	src.visible = false
	var from: Transform3D = sk.global_transform * sk.get_bone_global_pose(held.bone) * sk.get_bone_global_rest(held.bone).affine_inverse()
	p._mi.global_transform = from
	p._fall(from, WarPrizes.ARMS[what].slot == "shield")
	return p


func _fall(from: Transform3D, shield: bool) -> void:
	# its own long side and flat side, found from its shape
	var box := _mi.mesh.get_aabb()
	var mid := box.get_center()
	var long := Vector3.UP
	var face := Vector3.RIGHT
	var goal_long := Vector3(0, 0.66, -0.75)                # the shield leans back, its face to us
	var goal_face := Vector3(0.12, 0.72, 0.68).normalized()
	var k := from.basis.get_scale()
	var lift := box.size.y * k.y * 0.5 * 0.66
	if not shield:
		var line := _blade_line()
		mid = line[2]
		long = line[0]
		face = line[1]
		goal_long = Vector3(0.34, -1, -0.12).normalized()     # point down, its broad side to us
		goal_face = Vector3(0.1, 0, 1).normalized()
		lift = line[3] * k.y * 0.5 * 0.93 - (0.03 if WarPrizes.ARMS[id].has("head") else 0.17)      # a mace rests on its head
	var turned := _frame(goal_long, goal_face) * _frame(long, face).inverse()
	var a := from.basis.orthonormalized()
	var start := from * mid
	var end := global_position + Vector3(0, lift, 0)
	var put := func(t: float):
		var b := a.slerp(turned, minf(1.0, t * 1.15)).scaled_local(k)
		var at := start.lerp(end, t)
		at.y = lerpf(start.y, end.y, t * t) + 0.25 * sin(t * PI)
		_mi.global_transform = Transform3D(b, at - b * mid)
	var tw := create_tween()
	tw.tween_method(put, 0.0, 1.0, 0.55)
	tw.tween_callback(func():
		_down = true
		Combat3D.dust(global_position + Vector3(0, 0.05, 0), 0.6)
		Audio.sfx("block", 0.12, -5.0))


static func _frame(long: Vector3, face: Vector3) -> Basis:
	var y := face.normalized()
	var x := (long - y * long.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## [along the blade, across its flat, its middle, its length]
func _blade_line() -> Array:
	var v: PackedVector3Array = _mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var sum := Vector3.ZERO
	for p in v:
		sum += p
	var c := sum / v.size()
	var tip := c
	for p in v:
		if p.distance_squared_to(c) > tip.distance_squared_to(c):
			tip = p
	var butt := tip
	for p in v:
		if p.distance_squared_to(tip) > butt.distance_squared_to(tip):
			butt = p
	if WarPrizes.ARMS.has(id) and WarPrizes.ARMS[id].has("head"):      # the thick end is not the hilt
		var t := tip
		tip = butt
		butt = t
	var long := (tip - butt).normalized()
	var bow := Vector3.ZERO                      # the way the blade curves
	for p in v:
		var d := p - butt
		var off := d - long * d.dot(long)
		if off.length_squared() > bow.length_squared():
			bow = off
	return [long, long.cross(bow).normalized(), (tip + butt) * 0.5, tip.distance_to(butt)]


func _process(delta: float) -> void:
	if not _down:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 1.5
		Combat3D.flash(global_position + Vector3(randf_range(-0.12, 0.12), 0.24 if WarPrizes.ARMS[id].slot == "shield" else 0.62, 0.15), Color(1.0, 0.88, 0.55), 1.0, 0.0, 0.4)


## In his hand now.
func take() -> void:
	Combat3D.flash(global_position + Vector3(0, 0.4, 0.1), Color(1.0, 0.88, 0.55), 1.3, 0.0, 0.3)
	Audio.sfx("parry", 0.0, -8.0)
	queue_free()
