class_name FireRain
extends Node3D
## A flight of fire arrows at the elephant. Each one is a real shot: it climbs,
## tips over and comes down where the animal will be. Under the dhal they are
## turned aside; without it they stick in its cloth and burn there, and every
## one of them costs it strength.

signal struck(at: Vector3)                 ## one got through

const G := 9.8
const STUCK := 9                           ## in the animal at any one time

var lv: SideLevel
var ele: Elephant
var guarded := Callable()                  ## () -> bool: is the shield over it just now
var hits := 0
var turned := 0
var _air := []                             ## {p, t, long, spot, what}
var _in := []
var _light: OmniLight3D
static var _tailmesh: ArrayMesh


static func over(level: SideLevel, animal: Elephant, held: Callable) -> FireRain:
	var r := FireRain.new()
	r.name = "FireRain"
	r.lv = level
	r.ele = animal
	r.guarded = held
	level.add_child(r)
	return r


func _ready() -> void:
	_light = OmniLight3D.new()             # one light for all of them, in their midst
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.omni_range = 15.0
	_light.light_energy = 0.0
	add_child(_light)


func flying() -> int:
	return _air.size()


static func _comet() -> ArrayMesh:
	if _tailmesh:
		return _tailmesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [[Color(0.85, 0.16, 0.03, 0.34), 1.0, 1.0], [Color(1.0, 0.46, 0.10, 0.62), 0.6, 0.74], [Color(1.0, 0.88, 0.55, 0.95), 0.26, 0.44]]:
		for i in 10:
			var a := i / 10.0
			var b := (i + 1) / 10.0
			for v in [[a, -1], [b, -1], [b, 1], [a, -1], [b, 1], [a, 1]]:
				var u: float = v[0]
				var col: Color = c[0]
				st.set_color(Color(col, col.a * (1.0 - u)))
				st.add_vertex(Vector3(0, v[1] * 0.075 * c[1] * sqrt(maxf(0.0, 1.0 - u)) * (0.55 + 0.45 * sin(u * 21.0 + v[1])), u * c[2]))
	_tailmesh = st.commit()
	return _tailmesh


static func _hot() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	return m


static var _paint: StandardMaterial3D


## `what`: "beast", "man" or "ground". `spot` is in the elephant's own space, or a place on the ground.
func shoot(from: Vector3, what: String, spot: Vector3, long: float, hurt := 0.0) -> Projectile3D:
	var to := _place(what, spot, long)
	var v := (to - from) / long + Vector3.UP * G * long * 0.5
	var p := Projectile3D.fire(lv, "arrow", from, v, hurt, null)
	p.drag = 0.0
	p.life = long + 3.0
	p.collides = what == "man"
	p.overhead = true
	p._mesh.scale = Vector3.ONE * 1.35
	var f := FortKit.flame(0.72)
	f.name = "Fire"
	p.add_child(f)
	f.position = Vector3(0, -0.16, -0.48)
	f.add_child(Kumbhalgarh._glow(1.5, Color(1.0, 0.42, 0.12), 0.42))
	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	tail.mesh = _comet()
	if _paint == null:
		_paint = _hot()
	tail.material_override = _paint
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail.position.z = -0.35
	tail.scale = Vector3(1, 2.3, 3.6)
	p.add_child(tail)
	_air.append({"p": p, "t": 0.0, "long": long, "spot": spot, "what": what, "way": signf(v.x)})
	return p


func _place(what: String, spot: Vector3, ahead := 0.0) -> Vector3:
	if what == "beast":
		return ele.global_transform * spot + ele.heading() * ele.speed * ahead
	if what == "man":
		return lv.hero.global_position + Vector3(0, 1.15, 0) + ele.heading() * ele.speed * ahead
	return spot


func _physics_process(delta: float) -> void:
	var mid := Vector3.ZERO
	for a in _air.duplicate():
		if not is_instance_valid(a.p):
			_air.erase(a)
			continue
		var p: Projectile3D = a.p
		if p._done or p.has_meta("spent"):
			_put_out(p)
			_air.erase(a)
			continue
		a.t += delta
		mid += p.global_position
		if a.what == "man" or not is_instance_valid(ele):
			continue
		var left: float = a.long - a.t
		if a.what == "beast" and left > 0.08:      # the animal walks: the arrow was aimed ahead of it
			var to := _place("beast", a.spot, left)
			var want := (to - p.global_position) / left + Vector3.UP * G * left * 0.5
			p.vel.x = lerpf(p.vel.x, want.x, minf(1.0, 9.0 * delta))
			p.vel.z = lerpf(p.vel.z, want.z, minf(1.0, 9.0 * delta))
			p.vel.y = lerpf(p.vel.y, want.y, minf(1.0, 9.0 * delta))
		if left <= 0.0:
			_air.erase(a)
			_lands(p, a.what)
	var n := _air.size()
	_light.light_energy = move_toward(_light.light_energy, 2.6 if n > 0 else 0.0, 5.0 * delta)
	if n > 0:
		lv.hero._above_t = maxf(lv.hero._above_t, 0.2)      # he holds the shield up, not out
		_light.global_position = _light.global_position.lerp(mid / n + Vector3(0, 0, 1.5), minf(1.0, 12.0 * delta))


func _lands(p: Projectile3D, what: String) -> void:
	if what == "ground":
		var at := p.global_position
		at.y = lv.ground_at(at.x, at.z)
		p._done = true
		p.global_position = at + Vector3(0, 0.22, 0)
		p.shiver()
		Combat3D.sparks(at, Vector3.UP, 6)
		Audio.sfx("spike", 0.2, -13.0)
		_burn(p, randf_range(2.2, 4.2), 1.5)
		return
	if guarded.call():
		turned += 1
		_put_out(p)
		p._glance(p.global_position, Vector3(ele.heading().x * 0.8, 0.5, randf_range(0.1, 0.8)).normalized(), false)
		Audio.sfx("block", 0.12, -4.0)
		lv.hero._blow_on_shield(false, true)
		return
	hits += 1
	struck.emit(p.global_position)
	Combat3D.sparks(p.global_position, Vector3.UP, 8)
	Audio.sfx("hit", 0.12, -7.0)
	p._done = true
	var keep := p.global_transform.translated(p.vel.normalized() * 0.16)
	p.get_parent().remove_child(p)
	ele._howdah.get_parent().add_child(p)
	p.global_transform = keep
	p.shiver()
	_in = _in.filter(func(o): return is_instance_valid(o))
	if _in.size() >= STUCK:
		(_in.pop_front() as Node).queue_free()
	_in.append(p)
	_burn(p, 5.0, 1.25)


func _burn(p: Projectile3D, secs: float, size: float) -> void:
	var tail := p.get_node_or_null("Tail")
	if tail:
		tail.queue_free()
	var f := p.get_node_or_null("Fire") as Node3D
	var tw := p.create_tween()
	if f:
		f.position = Vector3(0, -0.05, 0.05)
		f.scale = Vector3.ONE * 0.62 * size
		tw.tween_interval(secs * 0.55)
		tw.tween_property(f, "scale", Vector3.ONE * 0.04, secs * 0.45)
		tw.tween_callback(f.queue_free)
	tw.tween_property(p._mesh, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(p.queue_free)


static func _put_out(p: Projectile3D) -> void:
	for n in ["Tail", "Fire"]:
		var c := p.get_node_or_null(n)
		if c:
			c.queue_free()


func clear() -> void:
	for a in _air:
		if is_instance_valid(a.p):
			a.p.queue_free()
	_air.clear()
	for p in _in:
		if is_instance_valid(p):
			p.queue_free()
	_in.clear()
