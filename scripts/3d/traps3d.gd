class_name Trap3D
extends Node3D
## 3D traps: "spikes" (floor spears on a timer), "fire" (vent blasts a flame
## column), "blade" (great blade swinging across the path). They hurt the hero
## and enemies alike, and always warn first.

var kind := "spikes"
var period := 2.6
var phase := 0.0
var damage := 18.0
var size := Vector3(2.0, 0.1, 2.0)
var _t := 0.0
var _cool := {}
var _spikes: Node3D
var _flame: CPUParticles3D
var _pivot: Node3D
var _warn: MeshInstance3D


func _ready() -> void:
	_t = phase * period
	match kind:
		"spikes": _build_spikes()
		"fire": _build_fire()
		"blade": _build_blade()


func _mat(c: Color, metal := 0.0, rough := 0.6, emit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.0
	return m


func _build_spikes() -> void:
	var pit := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 0.04, size.z)
	pit.mesh = bm
	pit.material_override = _mat(Color(0.12, 0.09, 0.08))
	pit.position.y = 0.02
	add_child(pit)
	_spikes = Node3D.new()
	add_child(_spikes)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.05
	cm.height = 0.9
	var sm := _mat(Color(0.75, 0.77, 0.8), 0.9, 0.3)
	var x := -size.x * 0.5 + 0.2
	while x < size.x * 0.5:
		var z := -size.z * 0.5 + 0.2
		while z < size.z * 0.5:
			var s := MeshInstance3D.new()
			s.mesh = cm
			s.material_override = sm
			s.position = Vector3(x, 0.45, z)
			_spikes.add_child(s)
			z += 0.4
		x += 0.4
	_warn = pit


func _build_fire() -> void:
	var vent := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.5
	cm.height = 0.08
	vent.mesh = cm
	vent.material_override = _mat(Color(0.15, 0.1, 0.08))
	add_child(vent)
	_warn = vent
	_flame = CPUParticles3D.new()
	_flame.amount = 90
	_flame.lifetime = 0.7
	_flame.emitting = false
	_flame.direction = Vector3.UP
	_flame.spread = 8.0
	_flame.initial_velocity_min = 4.0
	_flame.initial_velocity_max = 6.0
	_flame.gravity = Vector3.ZERO
	_flame.scale_amount_min = 0.4
	_flame.scale_amount_max = 0.9
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.material = fm
	_flame.mesh = qm
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.3, 1))
	g.set_color(1, Color(1, 0.2, 0.05, 0))
	_flame.color_ramp = g
	add_child(_flame)


func _build_blade() -> void:
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.3, 3.0)
	beam.mesh = bm
	beam.material_override = _mat(Color(0.35, 0.22, 0.12))
	beam.position.y = 4.2
	add_child(beam)
	_pivot = Node3D.new()
	_pivot.position.y = 4.2
	add_child(_pivot)
	var rod := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.04
	rm.bottom_radius = 0.04
	rm.height = 3.3
	rod.mesh = rm
	rod.material_override = _mat(Color(0.4, 0.42, 0.45), 0.8, 0.4)
	rod.position.y = -1.65
	_pivot.add_child(rod)
	var blade := MeshInstance3D.new()
	var blm := PrismMesh.new()
	blm.size = Vector3(1.5, 0.6, 0.06)
	blade.mesh = blm
	blade.material_override = _mat(Color(0.8, 0.82, 0.86), 1.0, 0.2)
	blade.position.y = -3.45
	blade.rotation.z = PI
	_pivot.add_child(blade)


func cycle() -> float:
	return fposmod(_t, period) / period


func _physics_process(delta: float) -> void:
	_t += delta
	for k in _cool.keys():
		_cool[k] -= delta
	var c := cycle()
	match kind:
		"spikes":
			var up := c > 0.3 and c < 0.55
			var warn := c > 0.12 and c <= 0.3
			_spikes.position.y = 0.0 if up else (-0.75 + (0.08 * sin(_t * 40.0) if warn else 0.0))
			_warn.material_override.albedo_color = Color(0.5, 0.1, 0.05) if warn else Color(0.12, 0.09, 0.08)
			if up:
				_hurt_box(Vector3(size.x * 0.5, 1.0, size.z * 0.5), global_position)
		"fire":
			var burn := c > 0.35 and c < 0.7
			var warn2 := c > 0.15 and c <= 0.35
			_flame.emitting = burn
			_warn.material_override.albedo_color = Color(0.8, 0.3, 0.05) if warn2 or burn else Color(0.15, 0.1, 0.08)
			if burn:
				_hurt_box(Vector3(0.6, 2.4, 0.6), global_position)
		"blade":
			var a := 1.0 * sin(TAU * _t / period)
			_pivot.rotation.x = a
			var tip := _pivot.global_transform * Vector3(0, -3.45, 0)
			_hurt_box(Vector3(0.75, 0.5, 0.4), tip)


func _hurt_box(half: Vector3, center: Vector3) -> void:
	var bodies: Array = get_tree().get_nodes_in_group("hero3d") + get_tree().get_nodes_in_group("foe3d")
	for b in bodies:
		if not is_instance_valid(b) or (b is Foe3D and not b.alive()):
			continue
		var p: Vector3 = b.global_position + Vector3(0, 0.9, 0)
		var d := (p - center).abs()
		if d.x < half.x + 0.3 and d.y < half.y + 0.9 and d.z < half.z + 0.3 and _cool.get(b.get_instance_id(), 0.0) <= 0.0:
			_cool[b.get_instance_id()] = 0.8
			var dir: Vector3 = (b.global_position - center)
			dir.y = 0
			b.take_hit({"damage": damage * (1.0 if b is Hero3D else 2.0), "heavy": true, "unblockable": true,
				"dir": dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD, "source": self})
