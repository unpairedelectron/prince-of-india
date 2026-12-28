class_name Bhala
extends Node3D
## The spear Pratap carries on horseback. While he holds it, his sword is out
## of sight and RidePose bends his arm to it; `aim` lifts it to his ear, `fling`
## sends it. It points along its own -Z.

const LEN := 2.5
static var _mesh: ArrayMesh

var by: Hero3D
var aim := 0.0                  ## 0 carried upright at the stirrup, 1 lifted to throw
var mark := Vector3.ZERO        ## what he aims at
var flying := false
var _want := 0.0


static func give(h: Hero3D) -> Bhala:
	var b := Bhala.new()
	b.by = h
	h.get_parent().add_child(b)
	var mi := MeshInstance3D.new()
	mi.mesh = model()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	for id in WarPrizes.ARMS:
		if WarPrizes.ARMS[id].slot == "sword":
			for m in h._model.find_children("*" + WarPrizes.ARMS[id].mesh + "*", "MeshInstance3D", true, false):
				(m as Node3D).visible = false
	h._ride.spear = 1.0
	return b


## A lacquered shaft with brass rings and a cord grip, a long leaf-shaped head
## with a ridge, and under it a red tassel of loose hair.
static func model() -> ArrayMesh:
	if _mesh:
		return _mesh
	_mesh = ArrayMesh.new()
	var h := LEN * 0.5
	_turned([[h, 0.020], [h * 0.4, 0.0205], [-h * 0.3, 0.021], [-h, 0.017]], Color("6e4527"), 0.0, 0.42, 6)
	_turned([[0.10, 0.0235], [0.09, 0.0245], [-0.80, 0.0245], [-0.81, 0.0235]], Color("3a1c14"), 0.0, 0.85, 3)      # the cord his hands hold
	_turned([[h + 0.07, 0.013], [h + 0.05, 0.024], [h - 0.02, 0.030], [h - 0.06, 0.024], [h - 0.09, 0.021]], Color("d3a550"), 0.8, 0.3, 1)
	_turned([[h * 0.52, 0.0245], [h * 0.52 - 0.05, 0.0245]], Color("d3a550"), 0.8, 0.3, 1)
	_turned([[-h + 0.12, 0.022], [-h, 0.024], [-h - 0.09, 0.006]], Color("a9acb2"), 0.8, 0.35, 1)
	var hair := SurfaceTool.new()
	hair.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 22:
		var a := TAU * i / 22.0
		var o := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-sin(a), cos(a), 0) * 0.0075
		var long := 0.17 + 0.05 * absf(sin(i * 2.3))
		var root := Vector3(0, 0, -h + 0.07) + o * 0.024
		var pts := []
		for k in 4:
			var u := k / 3.0
			pts.append([root + o * (0.020 * sin(u * PI * 0.8)) + Vector3(0, 0, long * u), side * (1.0 - 0.75 * u), u * u * long / 0.2])
		var tone := Color(0.8 + 0.35 * absf(sin(i * 1.7)), 0.9, 0.9)
		for k in 3:
			for v in [[k, -1], [k + 1, -1], [k + 1, 1], [k, -1], [k + 1, 1], [k, 1]]:
				hair.set_color(tone)
				hair.set_normal(o)
				hair.set_uv2(Vector2(absf(sin(i * 3.1)), pts[v[0]][2]))
				hair.add_vertex(pts[v[0]][0] + pts[v[0]][1] * v[1])
	hair.set_material(_mat(Color("a81f14"), 0.0, 0.75))
	hair.commit(_mesh)
	var head := SurfaceTool.new()                          # a leaf, thick along its ridge
	head.begin(Mesh.PRIMITIVE_TRIANGLES)
	head.set_smooth_group(-1)
	var z0 := h + 0.05
	var edge := [[0.0, 0.010, 0.012], [0.05, 0.026, 0.013], [0.11, 0.043, 0.012], [0.17, 0.040, 0.010], [0.24, 0.025, 0.007], [0.31, 0.0, 0.0]]
	for i in edge.size() - 1:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var a := Vector3(0, sy * edge[i][2], -z0 - edge[i][0])
				var b := Vector3(0, sy * edge[i + 1][2], -z0 - edge[i + 1][0])
				var c := Vector3(sx * edge[i + 1][1], 0, -z0 - edge[i + 1][0])
				var d := Vector3(sx * edge[i][1], 0, -z0 - edge[i][0])
				for t in ([[a, b, c], [a, c, d]] if sx * sy < 0.0 else [[a, c, b], [a, d, c]]):
					var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
					if n.y * sy < 0.0:
						n = -n
					for v in t:
						head.set_color(Color.WHITE)
						head.set_normal(n)
						head.set_uv2(Vector2.ZERO)
						head.add_vertex(v)
	head.set_material(_mat(Color("d6dae0"), 0.8, 0.24))
	head.commit(_mesh)
	return _mesh


static func _mat(c: Color, metal: float, rough: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flex.gdshader")
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("rough", rough)
	return m


## A piece turned on a lathe: [how far along, how thick], from the point back,
## cut into `rings` between each two so that it can bend.
static func _turned(line: Array, c: Color, metal: float, rough: float, rings: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 9
	for i in line.size() - 1:
		for r in rings:
			var a: Array = [lerpf(line[i][0], line[i + 1][0], float(r) / rings), lerpf(line[i][1], line[i + 1][1], float(r) / rings)]
			var b: Array = [lerpf(line[i][0], line[i + 1][0], float(r + 1) / rings), lerpf(line[i][1], line[i + 1][1], float(r + 1) / rings)]
			for k in N:
				var p := Vector3(cos(TAU * k / N), sin(TAU * k / N), 0)
				var q := Vector3(cos(TAU * (k + 1) / N), sin(TAU * (k + 1) / N), 0)
				for v in [[p, a], [p, b], [q, b], [p, a], [q, b], [q, a]]:
					st.set_color(Color.WHITE)
					st.set_normal(v[0])
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(v[0] * v[1][1] + Vector3(0, 0, -v[1][0]))
	st.set_material(_mat(c, metal, rough))
	st.commit(_mesh)


func lift(at: Vector3) -> void:
	mark = at
	_want = 1.0


func lower() -> void:
	_want = 0.0


func _process(delta: float) -> void:
	if flying or not is_instance_valid(by) or by._ride == null:
		return
	aim = move_toward(aim, _want, delta * 5.0)
	by._ride.raised = aim
	var sk: Skeleton3D = by._ride.get_skeleton()
	var hand: Vector3 = sk.global_transform * by._ride.hand
	var f := by.forward()
	var up := (Vector3.UP + f * 0.32).normalized()
	var at := (mark - hand).normalized() if aim > 0.0 else f
	var d := up.slerp(at, smoothstep(0.0, 1.0, aim))
	global_position = hand + d * lerpf(0.25, 0.12, aim)
	_point(d)


func _point(d: Vector3) -> void:
	look_at(global_position + d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)


## Out of his hand and to `at` in `secs`; `then` is called when it arrives.
func fling(at: Vector3, secs: float, then: Callable) -> void:
	flying = true
	by._ride.cast = 1.0
	Audio.sfx("swing_heavy", 0.05, -1.0, 0.85)
	var from := global_position
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var was := global_position
		global_position = from.lerp(at, k) + Vector3(0, sin(k * PI) * 0.35, 0)
		if global_position.distance_to(was) > 0.01:
			_point((global_position - was).normalized()), 0.0, 1.0, secs)
	tw.tween_callback(then)


## His hand is empty again, and his sword comes back to it.
func put_away() -> void:
	if is_instance_valid(by):
		if by._ride:
			by._ride.spear = 0.0
			by._ride.raised = 0.0
			by._ride.cast = 0.0
		by.arm()
	queue_free()
