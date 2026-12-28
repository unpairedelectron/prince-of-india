class_name BhalaHold
extends SkeletonModifier3D
## The bhala in Pratap's hands on foot. His clips are sword clips; the arms, hips
## and spine are laid over them. Standing and walking he holds it in both hands
## with the point forward; he draws it back and drives it home; in a wide cut it
## follows the sword hand like a long blade; behind the shield it is in his right
## hand alone. From one hold to the next it goes over in a tenth of a second.

const REAR := Vector3(-0.17, 0.98, 0.02)  ## the hand at the hip, in the skeleton's space (he looks along +Z)
const FORE := Vector3(0.02, 1.13, 0.42)   ## and the one that guides
const GRIP := 0.62                        ## from the rear hand to the middle of the shaft
const HEAD := Bhala.LEN * 0.5 + 0.34      ## from the middle to the point
const CHANGE := 0.10
const STANDING := ["idle", "guard", "walk", "jog", "run", "sprint"]
const BONES := ["Hips", "LowerBack", "Spine1", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "LeftFingerBase", "LeftHandFinger1",
	"RightArm", "RightForeArm", "RightHand", "RightFingerBase", "RightHandFinger1"]

var hero: Hero3D
var spear: Node3D
var way := Vector3.FORWARD       ## the sword's direction in the bones of his hand
var push := 0.0                  ## -1 drawn back, 1 driven home
var drive := NAN                 ## the last form moves it by itself
var rise := 0.0                  ## and how much its point rises then
var plunge := false              ## point down, in both hands, out of the sky
var whirl := false               ## round and round over his head
var level := false               ## held out before him in the charge
var _b := {}
var _mode := ""
var _t := 0.0
var _spin := 0.0
var _choke := 0.0                ## how far the shaft has slid back through his hands: somebody is close
var _was_rear := REAR
var _was_dir := Vector3(0, 0, 1)
var _from_rear := REAR
var _from_dir := Vector3(0, 0, 1)
var _twist := 0.0
var _streaks: Array = []
var _due: Array = []
var slack := 0.0                 ## for the tests: how far a palm is from the shaft it should hold
var _next := 0


static func give(h: Hero3D) -> BhalaHold:
	var sk := h._model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0 or sk.find_bone("LeftFingerBase") < 0 or h._blade.is_empty():
		return null
	var o := BhalaHold.new()
	o.name = "BhalaHold"
	o.hero = h
	o.way = (h._blade.tip as Vector3).normalized()
	o.active = false
	sk.add_child(o)
	sk.move_child(o, 0)                  # the shield arm is laid over it, not the other way round
	return o


func _ready() -> void:
	var sk := get_skeleton()
	for n in BONES:
		_b[n] = sk.find_bone(n)
	spear = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Bhala.model()
	spear.add_child(mi)
	spear.visible = false
	add_child(spear)


func show_it(on: bool) -> void:
	active = on
	spear.visible = on
	push = 0.0
	_mode = ""


## From the rear hand to the point, in the world.
func line() -> Array:
	var t := spear.global_transform
	return [t * Vector3(0, 0, GRIP - _choke), t * Vector3(0, 0, -HEAD)]


func _wanted() -> String:
	var clip := String(hero._anim.current_animation)
	if whirl:
		return "whirl"
	if plunge:
		return "plunge"
	if level or not is_nan(drive):
		return "thrust"
	if hero._cut.has("thrust") and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]:
		return "thrust"
	if hero.state == Hero3D.S.BLOCK or clip == "block":
		return "shield"
	if clip == "roll" or clip == "air":
		return "trail"
	return "guard" if clip in STANDING else "follow"


## Where in the thrust he is.
func _reached() -> float:
	if level:
		return 1.0
	if not is_nan(drive):
		return drive
	var t: float = hero._t
	var hit: float = hero._cut.hit
	if t < hit - 0.06:
		return -smoothstep(0.0, hit - 0.06, t)
	if t < hit:
		return lerpf(-1.0, 1.0, (t - hit + 0.06) / 0.06)
	return 1.0 - smoothstep(hit + 0.11, float(hero._cut.cancel) + 0.08, t)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _b.is_empty() or _b.LeftHand < 0 or not is_instance_valid(hero):
		return
	var mode := _wanted()
	if mode != _mode:
		_from_rear = _was_rear
		_from_dir = _was_dir
		_t = 0.0 if _mode != "" else CHANGE
		_mode = mode
	_t += delta
	var want := _reached() if mode == "thrust" else 0.0
	push = move_toward(push, want, (40.0 if not is_nan(drive) else 60.0 if mode == "thrust" else 9.0) * delta)
	var hand := _palm(sk, "Right")
	var side := 0.0
	var both := 0.0
	var rear := hand
	var dir := (sk.get_bone_global_pose(_b.RightHand).basis.orthonormalized() * way).normalized()
	match mode:
		"guard", "thrust":
			var fast := 0.45 if String(hero._anim.current_animation) in ["run", "sprint", "jog"] else 1.0
			side = (0.75 - 0.45 * maxf(push, 0.0) + 0.15 * maxf(-push, 0.0)) * fast
			both = 1.0
		"shield":
			side = 0.0
	_twist = move_toward(_twist, side, 7.0 * delta)
	if _twist > 0.0:                          # the left shoulder leads; the thrust turns him in
		_turn(sk, _b.Hips, -0.40 * _twist)
		_turn(sk, _b.LowerBack, -0.25 * _twist)
		_turn(sk, _b.Spine1, -0.30 * _twist)
		_turn(sk, _b.Neck, 0.45 * _twist)
		_turn(sk, _b.Head, 0.45 * _twist)
	var hips := sk.get_bone_global_pose(_b.Hips).origin
	var low := Vector3(hips.x, hips.y - 0.94, hips.z)      # he crouches, runs, reels: the spear goes with him
	match mode:
		"guard", "thrust":
			var tilt: float = 0.0 if mode != "thrust" else float(hero._cut.get("thrust", 0.0)) if is_nan(drive) else rise
			dir = (FORE - REAR).normalized().slerp(Vector3(0, 0.04 + tilt, 1).normalized(), clampf(absf(push), 0.0, 1.0))
			rear = low + REAR + dir * (0.50 * maxf(push, 0.0) - 0.26 * maxf(-push, 0.0)) + Vector3(0, 0.16, 0) * maxf(push, 0.0)
		"plunge":
			dir = Vector3(0, -1.0, 0.34).normalized()
			rear = low + Vector3(-0.10, 1.62, 0.16)
			both = 1.0
		"whirl":
			_spin += 15.0 * delta
			dir = Vector3(sin(_spin), 0.05, cos(_spin)).normalized()
			rear = low + Vector3(-0.12, 2.02, 0.10)
		"shield":
			dir = Vector3(0.0, 0.16, 1.0).normalized()
			rear = low + Vector3(-0.27, 1.02, -0.06)
		"trail":
			dir = Vector3(0.0, 0.10, 1.0).normalized()
			rear = low + Vector3(-0.24, 0.92, 0.10)
	var w := smoothstep(0.0, 1.0, clampf(_t / CHANGE, 0.0, 1.0))
	if w < 1.0:
		rear = (_from_rear + low).lerp(rear, w)
		dir = _from_dir.slerp(dir, w).normalized() if _from_dir.dot(dir) > -0.99 else dir
	_was_rear = rear - low
	_was_dir = dir
	_choke = move_toward(_choke, _room(), 9.0 * delta)
	var ahead := GRIP - _choke + HEAD
	if hero.is_on_floor() and not whirl and hero._turning != "over":    # neither end goes into the earth
		var lowest := (0.06 - rear.y) / ahead
		if dir.y < lowest:
			dir = _tilted(dir, lowest)
		var behind := Bhala.LEN - (HEAD - 0.34 + GRIP - _choke)
		if behind > 0.05 and rear.y - dir.y * behind < 0.05:
			dir = _tilted(dir, (rear.y - 0.05) / behind)
	if mode != "follow":                       # no further than his arm is long
		var past := rear.distance_to(sk.get_bone_global_pose(_b.RightArm).origin) - _arm(sk, "Right")
		if past > 0.0:
			rear -= dir * minf(past * 1.3, 0.3)
	if mode != "follow" or w < 1.0:
		_take_hold(sk, "Right", rear, Vector3(-0.7, -0.4, -0.8), 1.0)
		if mode != "follow":
			_close(sk, "Right")
	var fore := rear + dir * lerpf(0.46, 0.34, maxf(push, 0.0))
	if mode == "follow":                       # the left hand helps where it can get to
		both = clampf((0.70 - sk.get_bone_global_pose(_b.LeftArm).origin.distance_to(fore)) / 0.14, 0.0, 1.0)
	elif both > 0.0:                           # the hand slides back along the shaft until it can hold it
		for i in 6:
			if fore.distance_to(sk.get_bone_global_pose(_b.LeftArm).origin) < _arm(sk, "Left") or fore.distance_to(rear) < 0.14:
				break
			fore -= dir * 0.06
	if both > 0.0:
		_take_hold(sk, "Left", fore, Vector3(0.6, -1.0, 0.1), both)
		if both > 0.5:
			_close(sk, "Left")
	spear.transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.97 else Vector3.FORWARD), rear + dir * (GRIP - _choke))
	var from := rear - dir * Bhala.LEN
	slack = _palm(sk, "Right").distance_to(Geometry3D.get_closest_point_to_segment(_palm(sk, "Right"), from, rear + dir * 2.0))
	if both > 0.99:
		slack = maxf(slack, _palm(sk, "Left").distance_to(Geometry3D.get_closest_point_to_segment(_palm(sk, "Left"), from, rear + dir * 2.0)))
	if not _due.is_empty() and (push > 0.95 or _mode != "thrust"):
		var l := line()
		var along: Vector3 = (l[1] - l[0]).normalized()
		streak(l[0] + along * 0.55 + Vector3(0, 0, 0.10), signf(along.x), asin(clampf(along.y, -0.95, 0.95)), _due[0], _due[1], _due[2], _due[3])
		_due = []


## Somebody stands closer than the spear is long: he takes it shorter.
func _room() -> float:
	var f := hero._nearest_foe(3.2)
	if f == null or (f.global_position.x - hero.global_position.x) * hero.forward().x < 0.0:
		return 0.0
	return clampf(2.55 - absf(f.global_position.x - hero.global_position.x) / 0.93, 0.0, 0.85)


func _tilted(d: Vector3, y: float) -> Vector3:
	y = clampf(y, -0.95, 0.95)
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.01:
		flat = Vector3(0, 0, 1)
	return flat.normalized() * sqrt(1.0 - y * y) + Vector3(0, y, 0)


## From the shoulder to the palm of a stretched arm.
func _arm(sk: Skeleton3D, side: String) -> float:
	var a := sk.get_bone_global_pose(_b[side + "Arm"]).origin
	var b := sk.get_bone_global_pose(_b[side + "ForeArm"]).origin
	var c := sk.get_bone_global_pose(_b[side + "Hand"]).origin
	return a.distance_to(b) + b.distance_to(c)


## The arm goes there, and then as much further as the palm still is from it.
func _take_hold(sk: Skeleton3D, side: String, at: Vector3, elbow: Vector3, k: float) -> void:
	var wrist: int = _b[side + "Hand"]
	for i in 2:
		var to := at - (_palm(sk, side) - sk.get_bone_global_pose(wrist).origin)
		BowHold._reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], wrist, to, elbow, k)


func _palm(sk: Skeleton3D, side: String) -> Vector3:
	return sk.get_bone_global_pose(_b[side + "Hand"]).origin.lerp(sk.get_bone_global_pose(_b[side + "FingerBase"]).origin, 0.9)


func _turn(sk: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(Vector3.UP, angle) * g.basis
	sk.set_bone_global_pose(bone, g)


func _close(sk: Skeleton3D, side: String) -> void:
	for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
		var i: int = _b[side + f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1]))


# ------------------------------------------------------------------ the light of a thrust

static var _shapes := {}


## A thrust has no edge that could draw a stroke: a line of light runs out along
## the shaft and past the point.
func streak(at: Vector3, dx: float, tilt: float, long: float, wide: float, lit: Variant, secs := 0.16) -> void:
	if _streaks.is_empty():
		for i in 4:
			var n := MeshInstance3D.new()
			n.top_level = true
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
			n.material_override = m
			n.visible = false
			add_child(n)
			_streaks.append(n)
	var s: MeshInstance3D = _streaks[_next]
	_next = (_next + 1) % _streaks.size()
	var mat := s.material_override as StandardMaterial3D
	s.mesh = _dart(lit)
	mat.albedo_color = Color.WHITE
	s.global_transform = Transform3D(Basis(Vector3.BACK, tilt * dx) * Basis.from_scale(Vector3(dx * long * 0.35, wide, 1.0)), at)
	s.visible = true
	var tw := s.create_tween()
	var whole := Basis(Vector3.BACK, tilt * dx) * Basis.from_scale(Vector3(dx * long, wide, 1.0))
	tw.tween_method(func(k: float):
		var b := (s.global_transform.basis as Basis)
		b.x = whole.x * lerpf(0.35, 1.0, minf(1.0, k * 3.0))
		b.y = whole.y * (1.0 - k * k)
		s.global_transform.basis = b
		mat.albedo_color.a = 1.0 - k * k, 0.0, 0.98, secs)
	tw.tween_callback(func(): s.visible = false)


## One metre long from the origin along +X, painted as the strokes are: a dark
## rim, the colour and a bright heart, thin where it began, fullest near the
## point, with two loose hairs of the brush beside it.
## `lit`: false for bare steel, true for the storm, or the name of an Element.
static func _dart(lit: Variant) -> ArrayMesh:
	if _shapes.has(lit):
		return _shapes[lit]
	var k: Dictionary = Element.KINDS[lit if lit is String else "gale"]
	var coats := [[k.tail, 1.0], [k.glow, 0.74], [k.core, 0.34]] if lit is String or lit else [[Color(0.40, 0.47, 0.56, 0.45), 1.0], [Color(0.88, 0.92, 0.97, 0.85), 0.70], [Color(1, 1, 1), 0.36]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in coats.size():
		_brush(st, 0.05 * c, 1.0 - 0.035 * c, 0.0, 0.5 * coats[c][1], coats[c][0], 0.012 * c)
	_brush(st, 0.02, 0.62, 0.62, 0.05, coats[1][0], 0.0)
	_brush(st, 0.16, 0.80, -0.70, 0.04, coats[1][0], 0.0)
	_shapes[lit] = st.commit()
	return _shapes[lit]


static func _brush(st: SurfaceTool, x0: float, x1: float, y: float, wide: float, c: Color, z: float) -> void:
	const N := 18
	for i in N:
		var a := float(i) / N
		var b := float(i + 1) / N
		for v in [[a, -1.0], [b, -1.0], [b, 1.0], [a, -1.0], [b, 1.0], [a, 1.0]]:
			var u: float = v[0]
			var full := pow(u, 0.8) * sqrt(maxf(0.0, 1.0 - pow(u, 5.0))) * (1.0 + 0.10 * sin(u * 17.0 + float(v[1])))
			st.set_color(Color(c, c.a * smoothstep(0.0, 0.25, u)))
			st.add_vertex(Vector3(lerpf(x0, x1, u), y * (0.35 + 0.65 * u) * 0.5 + float(v[1]) * wide * full, z))


## Asked for now, painted when the spear is out: exactly along the shaft.
func paint(long: float, wide: float, lit: bool, secs := 0.16) -> void:
	_due = [long, wide, lit, secs]
