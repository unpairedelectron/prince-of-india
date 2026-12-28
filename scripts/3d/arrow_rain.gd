class_name ArrowRain
extends Node3D
## A flight of arrows out of the sky on one place. The ground darkens under it
## first. Theirs: a raised shield stops it, or be elsewhere. His own bowmen's
## (`ours`) falls on his enemies and passes him by.

const HALF := 1.25
var n := 7
var warn := 0.85
var damage := 7.0
var ours := false
var power := false            ## his own heart power: no guard helps against it
var by: Node3D
var _t := 0.0
var _left := 0
var _next := 0.0
var _shade: MeshInstance3D

static var _dark: StandardMaterial3D


static func on(level: Node, where: Vector3, who: Node3D, dmg: float, own := false, after := 0.85) -> ArrowRain:
	var a := ArrowRain.new()
	a.by = who
	a.damage = dmg
	a.ours = own
	a.warn = after
	level.add_child(a)
	a.global_position = where
	return a


static func make_dark() -> void:
	if _dark == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_dark = StandardMaterial3D.new()
		_dark.albedo_texture = t
		_dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dark.cull_mode = BaseMaterial3D.CULL_DISABLED


func _ready() -> void:
	_left = n
	add_to_group("arrow_rain")
	make_dark()
	_flight()
	_shade = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(HALF * 2.5, 1.7)
	_shade.mesh = p
	_shade.material_override = _dark.duplicate()
	_shade.position = Vector3(0, 0.07, 0)
	_tone(0.0)
	add_child(_shade)
	Audio.sfx("bow", 0.1, -8.0)


const THEIRS := Color(1.0, 0.56, 0.06)      ## where their arrows will fall: amber, and never red, which on sand looks like blood

## The rest of the flight: it falls beside the lane, sticks there and is gone
## with it. One drawing for all of them, and it harms nobody.
const MORE := 34
var _many: MultiMeshInstance3D
var _feet: PackedVector3Array = []
var _late: PackedFloat32Array = []
var _run := Vector3.ZERO

func _flight() -> void:
	_run = Vector3(6.0 * (1.0 if ours else -1.0), -22.0, 0)
	var model := Projectile3D.arrow_model() as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = model.mesh
	mm.instance_count = MORE
	_many = MultiMeshInstance3D.new()
	_many.multimesh = mm
	if model.material_override:
		_many.material_override = model.material_override
	_many.custom_aabb = AABB(Vector3(-14, -1, -4), Vector3(28, 16, 7))
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_many)
	model.free()
	for k in MORE:
		var z := randf_range(-2.6, -0.45) if k % 4 else randf_range(0.45, 1.0)
		_feet.append(Vector3(randf_range(-2.1, 2.1), 0.12, z))
		_late.append(randf_range(-0.12, 0.34))
	_place()


func _place() -> void:
	var gone := smoothstep(warn + 1.2, warn + 1.9, _t)
	for k in MORE:
		var before := maxf(0.0, warn + _late[k] - _t)
		var b := Basis.looking_at(_run.normalized(), Vector3.RIGHT).scaled(Vector3.ONE * (1.25 if _t > warn - 0.6 and gone < 1.0 else 0.001))
		_many.multimesh.set_instance_transform(k, Transform3D(b, _feet[k] - _run * minf(before, 0.6) - Vector3(0, gone * 0.9, 0)))


## So close now that whoever stands under it lifts his shield.
func falling() -> bool:
	return _t > warn - 0.5 and _t < warn + 0.45


func _tone(k: float) -> void:
	(_shade.material_override as StandardMaterial3D).albedo_color = Color(0.10, 0.07, 0.03, 0.55 * k) if ours else Color(THEIRS, 0.80 * k)


func _physics_process(delta: float) -> void:
	_t += delta
	_place()
	_tone(clampf(_t / (warn * 0.6), 0.0, 1.0) if _left > 0 else clampf(1.0 - (_t - warn) * 1.2, 0.0, 1.0))
	if _t > warn - 0.42 and _left > 0:          # so long they are in the air
		if _left == n:
			Audio.sfx("arrow_volley", 0.05, -3.0)
		_next -= delta
		while _next <= 0.0 and _left > 0:
			_next += 0.045
			_loose()
	elif _left <= 0 and _t > warn + 2.0:
		queue_free()


func _loose() -> void:
	_left -= 1
	var to := global_position + Vector3(randf_range(-HALF, HALF), 0.2, randf_range(-0.10, 0.10))
	var v := Vector3(randf_range(5.0, 7.0) * (1.0 if ours else -1.0), -22.0, 0)
	var from := to - v * 0.42
	from.z = to.z
	var p := Projectile3D.fire(get_parent(), "arrow", from, v, damage, by if is_instance_valid(by) else null)
	p.gravity = 0.0
	p.overhead = true
	p.friendly = ours
	p.power = power
	if power:
		p.shine("star")
