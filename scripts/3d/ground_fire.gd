class_name GroundFire
extends Node3D
## Burning oil on the ground: whoever stands in it is burnt, no shield helps.
## It can be jumped, rolled through, or waited out.

const HALF := 1.15               ## metres to each side
const LASTS := 4.2
var by: Foe3D
var harm := 7.0
var burnt := 0                   ## how often it has caught the hero
signal caught
var _t := 0.0
var _bite := 0.0
var _glow: StandardMaterial3D
var _flames: Array[Node3D] = []


static func at(where: Vector3, who: Foe3D, dmg: float) -> GroundFire:
	var g := GroundFire.new()
	g.by = who
	g.harm = dmg
	who.get_parent().add_child(g)
	g.global_position = where
	return g


func _ready() -> void:
	for k in 9:
		var f := FortKit.flame(1.0)
		var tall := 1.05 + 0.85 * randf() * (1.0 - absf(k - 4.0) / 6.0)
		f.set_meta("tall", tall)
		f.position = Vector3((k - 4) * HALF * 0.235 + randf_range(-0.05, 0.05), -0.04, [0.34, -0.22, 0.12][k % 3])
		f.scale = Vector3.ONE * 0.05
		add_child(f)
		_flames.append(f)
	var pool := MeshInstance3D.new()             # the burning pool and its light on the ground
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 3.4, 2.2)
	pool.mesh = pm
	ArrowRain.make_dark()
	_glow = ArrowRain._dark.duplicate()
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.albedo_color = Color(0, 0, 0, 0)
	pool.material_override = _glow
	pool.position.y = 0.05
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	Audio.sfx("crumble", 0.1, -6.0, 1.5)
	Combat3D.flash(global_position + Vector3(0, 0.5, 0.2), Color(1.0, 0.55, 0.2), 2.4, 0.0, 0.35)


func _physics_process(delta: float) -> void:
	_t += delta
	_bite -= delta
	var k := minf(1.0, _t / 0.22) * clampf((LASTS - _t) / 0.7, 0.0, 1.0)
	for f in _flames:
		f.scale = Vector3.ONE * maxf(0.05, k) * float(f.get_meta("tall"))
	_glow.albedo_color = Color(1.0, 0.42, 0.10, 0.75 * k * (0.88 + 0.12 * sin(_t * 17.0)))
	if _t >= LASTS:
		queue_free()
		return
	if _bite > 0.0 or k < 0.5 or not is_instance_valid(by) or by.hero == null:
		return
	var h := by.hero
	if absf(h.global_position.x - global_position.x) < HALF and h.is_on_floor() and absf(h.global_position.y - global_position.y) < 0.6 and h.mount == null:
		var res := h.take_hit({"damage": harm, "dir": Vector3(signf(h.global_position.x - global_position.x + 0.01), 0, 0), "source": null, "unblockable": true})
		if res == "hit":
			_bite = 0.9
			burnt += 1
			caught.emit()
