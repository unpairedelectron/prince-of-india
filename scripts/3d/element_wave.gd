class_name ElementWave
extends Node3D
## The wind of a great cut: a crescent that goes on a few steps along the lane
## after the blade has stopped, at the height of a man's chest. Thrown by a commander it can be caught on the shield, jumped or
## rolled through, and a well-timed shield sends it back. Thrown by Pratap it
## cuts whoever stands in its way, once.

signal caught

const HIGH := 1.15
const SPEED := 9.5

var id := "sun"
var by: Node3D                    ## Foe3D or Hero3D
var damage := 14.0
var dx := 1.0
var left := 9.0
var speed := SPEED
var returned := false
var _hit: Array = []
var _m: ShaderMaterial
var _puff := 0.0
var _far := 9.0


static func throw_it(who: Node3D, element: String, dir: float, dmg: float, far := 9.0, v := SPEED) -> ElementWave:
	var w := ElementWave.new()
	w.by = who
	w.id = element
	w.dx = signf(dir)
	w.damage = dmg
	w.left = far
	w._far = far
	w.speed = v
	who.get_parent().add_child(w)
	w.global_position = Vector3(who.global_position.x + w.dx * 0.9, who.global_position.y + HIGH, 0.15)
	return w


func _ready() -> void:
	add_to_group("element_wave")
	var mi := MeshInstance3D.new()
	mi.mesh = Element.band(150.0, 0.62)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m = Element.material(id)
	_m.set_shader_parameter("whole", true)
	_m.set_shader_parameter("power", 1.25)
	mi.material_override = _m
	mi.scale = Vector3(0.95, 0.85, 1.0)
	mi.position.x = -0.5
	add_child(mi)
	_turn()
	Audio.sfx("swing_heavy", 0.05, 0.0, float(Element.KINDS[id].sound))
	Combat3D.flash(global_position, Element.KINDS[id].glow, 1.8, 0.0, 0.2)


func _turn() -> void:
	rotation = Vector3(deg_to_rad(12.0), 0.0 if dx > 0.0 else PI, 0.0)


func hostile() -> bool:
	return by is Foe3D and not returned


func _physics_process(delta: float) -> void:
	var on := speed * delta
	global_position.x += dx * on
	left -= on
	var seen := 1.0
	if id == "mist" and hostile():               # half way it cannot be seen; the dust under it can
		var k := 1.0 - left / _far
		seen = clampf(absf(k - 0.45) * 7.0 - 0.6, 0.04, 1.0)
	_m.set_shader_parameter("power", 1.25 * clampf(left / 1.6, 0.0, 1.0) * seen)
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.09
		if id == "stone" or id == "mist" or id == "sand":
			Combat3D.dust(Vector3(global_position.x, global_position.y - HIGH + 0.08, 0.2), 1.3 if id == "stone" else 0.8)
		if seen > 0.3:
			Element.spray(id, global_position + Vector3(-dx * 0.3, randf_range(-0.6, 0.5), 0), Vector3(-dx, 0.4, 0), 5, 0.5)
	if id == "ember" and left <= 0.0 and hostile() and is_instance_valid(by) and (by as Foe3D).alive():      # it falls, and burns there a while
		GroundFire.at(Vector3(global_position.x, by.global_position.y, 0), by, damage * 0.6)
	if left <= 0.0 or not is_instance_valid(by):
		queue_free()
		return
	if hostile():
		_at_hero()
	else:
		_at_foes()


func _at_hero() -> void:
	var h: Hero3D = (by as Foe3D).hero
	if h == null or h in _hit or absf(h.global_position.x - global_position.x) > 0.55:
		return
	var low := global_position.y - HIGH
	if h.global_position.y - low > 0.95 or h.global_position.y - low < -1.6:
		return                                 # over it, or on another level
	if h._iframes > 0.0 or h.state == Hero3D.S.DODGE:
		return
	_hit.append(h)
	var r := h.take_hit({"damage": damage, "dir": Vector3(dx, 0, 0), "projectile": "wave", "weight": 1.2, "unblockable": id == "stone"})
	if r == "parried":                         # and back it goes, faster
		returned = true
		dx = -dx
		speed *= 1.5
		left = 11.0
		damage *= 1.9
		_hit.clear()
		_turn()
		return
	if r == "hit":
		caught.emit()
	Element.spray(id, global_position, Vector3(-dx, 0.6, 0), 14)
	left = minf(left, 0.7)


func _at_foes() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f in _hit or f.watching or absf(f.global_position.x - global_position.x) > 0.6 or absf(f.global_position.y + HIGH - global_position.y) > 1.4:
			continue
		_hit.append(f)
		f.take_hit({"damage": damage, "heavy": f.archetype != "captain" or returned, "dir": Vector3(dx, 0, 0), "projectile": "wave", "source": by if by is Hero3D else f.hero, "shake": 1.6 if returned else 0.6})
		f.flash_hit()
		Element.spray(id, f.global_position + Vector3(0, 1.2, 0.2), Vector3(dx, 0.5, 0), 14)
		Combat3D.cut_mark(f.global_position + Vector3(0, 1.2, 0.15), Vector3(dx, 0.2, 0), 1.4)
		Audio.sfx("hit", 0.12, 0.0)
		Combat3D.rumble(4.0, 30)
		if f.archetype == "captain":
			left = 0.0
