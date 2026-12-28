class_name RaftRide
extends Node3D
## GAMEPLAY - FICTIONAL. The captain has fallen, and the grain he guarded has to
## reach the villages below before the garrison at Gogunda sends more men. The
## rains have filled the river: Pratap takes it down on a raft of bamboo.
##   a tree leans across the stream: JUMP
##   the garrison has strung a rope from bank to bank: ATTACK, and it parts
##   archers on the far bank: hold BLOCK
##   a shoal: the raft runs aground, and men leap aboard
## A mistake costs a sack of grain and a bruise, never the way. The raft goes on
## by itself; whoever does nothing at all still arrives, with less.

signal over

const FROM := 690.0
const TO := 1150.0
const START := 716.0
const LANDING := 1112.0
const SHOAL := 948.0
const DECK := 0.30                ## the poles above the water
const HALF := 3.6                 ## half as long as the raft
const SACKS := 8
const PACE := 5.2
## the water: level, then two stretches of rapids
const WATER := [Vector2(FROM - 20.0, 3.0), Vector2(880.0, 3.0), Vector2(892.0, 2.2), Vector2(904.0, 1.9), Vector2(918.0, 0.6), Vector2(928.0, 0.2),
	Vector2(1040.0, 0.2), Vector2(1052.0, -0.8), Vector2(1064.0, -1.1), Vector2(1078.0, -2.5), Vector2(1088.0, -2.8), Vector2(TO + 10.0, -2.8)]
const RAPIDS := [Vector2(878.0, 930.0), Vector2(1038.0, 1090.0)]
const TREES := [746.0, 772.0, 858.0, 910.0, 1002.0, 1030.0, 1070.0]
const ROPES := [796.0, 818.0, 874.0, 1016.0, 1052.0]
const BOWS := [832.0, 970.0]      ## the archers wake when the raft comes by here

var lv: SideLevel
var deck := PackedVector2Array()
var x := START                    ## the middle of the raft
var speed := 0.0
var going := false
var sacks := SACKS
var falls := 0
var hurts := {"tree": 0, "rope": 0}
var cleared := {"tree": 0, "rope": 0}
var aground := false
var boarders: Array = []
var _raft: Node3D
var _pile: Array[MeshInstance3D] = []
var _from := START
var _eye: Node3D
var _poleman: Warrior
var _pole: Node3D
var _tip := Vector3.ZERO          ## where the pole's foot is, in the world
var _planted := false
var _lift := 0.0                  ## how far it is on its way to the next hold
var _lift_from := Vector3.ZERO
var _lean := 0.0
var _hands: GripHold
var _water: ShaderMaterial
var _passed := {}
var _lines := {}                  ## rope x -> [far half, near half]
var _shafts: Array = []
var _bowmen: Array = []           ## [man, where he wakes]
var _folk: Array[Warrior] = []
var _shoaled := false
var _wood: Scenery
var _t := 0.0
var _heave := 0.0                 ## how far she has gone down under a weight, and how fast
var _heave_v := 0.0
var _pitch := 0.0                 ## bow up
var _pitch_v := 0.0
var _side := 0.0                  ## at the landing she is worked in to the bank
var _stood := true
var _under := 0.0
var _spray := 0.0
var _moored: Node3D


static func plan(level: Hills) -> RaftRide:
	var r := RaftRide.new()
	r.name = "RaftRide"
	r.lv = level
	for p: Vector2 in WATER:
		r.deck.append(p + Vector2(0, DECK))
	level.raft = r                         # the land asks it where the river lies
	level.add_child(r)
	return r


func water_at(at: float) -> float:
	return SideLevel.height_at(deck, at) - DECK


## The bed of the river, the far bank and the near one.
func bed(at: float, z: float) -> float:
	var w := water_at(at)
	if z > 0.0:
		return w - 1.0 + smoothstep(3.9, 7.0, z) * 1.35
	return w - 1.0 + smoothstep(-5.0, -7.2, z) * 1.75 + smoothstep(-8.0, -30.0, z) * (4.0 + 2.4 * lv._hills.get_noise_2d(at * 0.7, z)) + smoothstep(-7.0, -11.0, z) * 0.5 * lv._hills.get_noise_1d(at * 2.0)


# ------------------------------------------------------------------ the river (built with the level, out of sight)

func _ready() -> void:
	process_priority = 20
	seed(1577)
	var shade := lv.near_shade
	var mat := lv.ground_mat
	lv.ground(deck)                        # its footing is the deck of the raft, all the way down
	lv.ground_mat.set_shader_parameter("wet", 0.7)
	lv.ground_mat.set_shader_parameter("turf", Color(0.92, 1.0, 0.86))
	lv.ground_mat = mat
	lv.near_shade = shade
	_surface()
	_wood = Scenery.new()
	add_child(_wood)
	_wood.leaf_tint = lv.scenery.leaf_tint
	_wood.wood_tint = lv.scenery.wood_tint
	_wood.grass_tint = lv.scenery.grass_tint
	_wood.rock_tint = lv.scenery.rock_tint
	_banks()
	for t in TREES:
		_leaning(t)
	_wood.flush()
	lv._wood_edge(700.0, 1200.0, func(_x): return -7.0)
	for i in 3:
		lv._strip(load("res://assets/env/photo2/hills_wet.webp"), 740.0 + i * 190.0, -36.0, -190, 260, 0.38, 0.42, i % 2 == 0, -40 - i % 2, Color("8ea1a6"), Color("cdd4bf"), 0.34)
	for r in ROPES:
		_string(r)
	_build_raft()
	visible = false
	randomize()


func _put(prop: String, at: float, z: float, s: Vector3, sink := 0.08) -> void:
	if prop.begins_with("grass"):
		sink = 0.26 if z > 1.5 else 0.12
	_wood.add(prop, Vector3(at, bed(at, z) - sink * s.y, z), s, randf() * TAU)


func _surface() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int((TO - FROM) / 3.0)
	for i in n:
		var a := lerpf(FROM, TO, i / float(n))
		var b := lerpf(FROM, TO, (i + 1) / float(n))
		var q := [[a, -7.4], [b, -7.4], [b, 6.8], [a, 6.8]]
		for k in [0, 1, 2, 0, 2, 3]:
			var c: Array = q[k]
			var white := 0.0
			for r: Vector2 in RAPIDS:
				white = maxf(white, smoothstep(r.x, r.x + 9.0, c[0]) * smoothstep(r.y, r.y - 9.0, c[0]))
			st.set_color(Color(white, 0, 0))
			st.set_uv(Vector2(c[0], (c[1] + 7.4) / 14.2))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(c[0], water_at(c[0]), c[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	_water = ShaderMaterial.new()
	_water.shader = preload("res://shaders/stream.gdshader")
	_water.set_shader_parameter("ripple", FortKit.noise())
	mi.material_override = _water
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _banks() -> void:
	var at := FROM + 4.0
	while at < TO - 4.0:
		if randf() < 0.55:
			_put("teak%d" % (randi() % 3), at + randf_range(-2, 2), randf_range(-14.0, -10.5), Vector3.ONE * randf_range(0.85, 1.15))
		elif randf() < 0.6:
			_put("bamboo%d" % (randi() % 2), at, randf_range(-13.0, -10.0), Vector3.ONE * randf_range(0.8, 1.1))
		for k in 2:
			_put(["dhok0", "dhok2", "teak1", "teak2", "dhok1"].pick_random(), at + randf_range(-5, 5), randf_range(-34.0, -17.0), Vector3.ONE * randf_range(1.0, 1.4))
		_put("shrub%d" % (randi() % 2), at + randf_range(-4, 4), randf_range(-18.0, -12.0), Vector3.ONE * randf_range(1.1, 1.8))
		at += randf_range(6.0, 10.0)
	at = FROM + 2.0
	while at < TO - 2.0:
		_put("fern%d" % (randi() % 3), at, randf_range(-10.0, -7.6), Vector3.ONE * randf_range(0.8, 1.4))
		if randf() < 0.5:
			_put("shrub%d" % (randi() % 2), at + 1.0, randf_range(-12.0, -8.4), Vector3.ONE * randf_range(0.8, 1.3))
		if randf() < 0.7:
			_put("rock%d" % (randi() % 6), at + randf_range(-1, 1), randf_range(-7.6, -6.4), Vector3(1.2, 0.8, 1.0) * randf_range(0.6, 1.5), 0.3)
		if randf() < 0.4:
			_put("rock%d" % (randi() % 6), at, randf_range(5.8, 6.6), Vector3(1.0, 0.5, 0.7) * randf_range(0.6, 1.0), 0.3)
		at += randf_range(2.4, 4.4)
	for i in 420:
		var far := i % 3 != 0
		_put("grass%d" % (randi() % 4), randf_range(FROM, TO), randf_range(-11.0, -6.9) if far else randf_range(6.3, 7.4), Vector3.ONE * randf_range(0.6, 1.1))
	for r: Vector2 in RAPIDS:                       # stones that break the water, clear of the raft
		at = r.x
		while at < r.y:
			var z: float = [randf_range(-6.0, -3.4), randf_range(3.4, 4.8)].pick_random()
			var s := randf_range(0.7, 1.5) * (0.6 if z > 0.0 else 1.0)
			_wood.add("rock%d" % (randi() % 6), Vector3(at, water_at(at) - 0.25 * s, z), Vector3.ONE * s, randf() * TAU)
			at += randf_range(1.6, 3.4)
	for k in 9:                                     # the shoal it runs on to
		var s := randf_range(0.5, 1.0)
		_wood.add("rock%d" % (randi() % 6), Vector3(SHOAL + HALF + randf_range(0.4, 3.0), water_at(SHOAL) - 0.12, randf_range(-3.6, -1.9) if k % 3 else randf_range(1.6, 2.6)), Vector3(1.3, 0.42, 1.0) * s, randf() * TAU)


## A tree the flood has undercut: its foot on the far bank, its crown in the river.
func _leaning(at: float) -> void:
	var w := water_at(at)
	var a := Vector3(at + 0.5, w + 4.14, -7.6)          # it clears the deck, knee-high where he stands
	var b := Vector3(at - 0.2, w - 0.35, 3.1)
	for part in Scenery._load("deadwood0"):
		var mesh: Mesh = part[0]
		var box := mesh.get_aabb()
		var long := box.get_longest_axis_index()
		var dir := (b - a).normalized()
		var axis := Vector3.ZERO
		axis[long] = 1.0
		var turn := Quaternion(axis, dir)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Scenery.material("mossy", Color(0.90, 0.84, 0.74))
		var s := Vector3.ONE * 1.0
		s[long] = (b - a).length() / box.size[long]
		mi.basis = Basis(turn) * Basis.from_scale(s)
		mi.position = (a + b) * 0.5 - mi.basis * box.get_center()
		add_child(mi)
	for k in 3:
		_wood.add("rock%d" % (randi() % 6), Vector3(at + randf_range(-1.4, 1.8), bed(at, -8.0) + 0.1, randf_range(-9.0, -7.6)), Vector3.ONE * randf_range(0.8, 1.4), randf() * TAU)
	_wood.add("shrub%d" % (randi() % 2), Vector3(at + 0.6, a.y - 0.7, a.z - 0.5), Vector3.ONE * 1.1, randf() * TAU)
	_wood.add("creeper%d" % (randi() % 2), Vector3(at + 0.35, a.y - 0.1, a.z + 1.2), Vector3.ONE * 0.7, 0.0)


func _rod(a: Vector3, b: Vector3) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.032
	c.bottom_radius = 0.032
	c.height = (b - a).length()
	c.radial_segments = 6
	c.rings = 1
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.46, 0.37, 0.24)
	m.roughness = 1.0
	mi.material_override = m
	mi.position.y = -c.height * 0.5
	pivot.add_child(mi)
	pivot.position = a
	pivot.basis = Basis(Quaternion(Vector3.DOWN, (b - a).normalized()))
	return pivot


## A rope from bank to bank, breast-high over the raft.
func _string(at: float) -> void:
	for h in _lines.get(at, []):
		if is_instance_valid(h):
			h.queue_free()
	var y := water_at(at) + DECK
	var mid := Vector3(at, y + 1.18, 0.0)
	var far := Vector3(at + 0.2, bed(at, -7.6) + 1.7, -7.6)
	var near := Vector3(at - 0.1, bed(at, 7.2) + 1.2, 7.2)
	_lines[at] = [_rod(far, mid), _rod(near, mid)]
	if not _passed.has("post%d" % int(at)):
		_passed["post%d" % int(at)] = true
		for p: Vector3 in [far, near]:
			var post := FortKit.single("bridge_post")
			post.position = Vector3(p.x, p.y - 1.55, p.z)
			post.scale = Vector3(0.7, 0.95, 0.7)
			add_child(post)


func _parts_rope(at: float) -> void:
	for h: Node3D in _lines[at]:
		var tw := h.create_tween()
		tw.tween_property(h, "quaternion", Quaternion.IDENTITY, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


# ------------------------------------------------------------------ the raft

## One sack out of the heap.
static func _one_sack() -> ArrayMesh:
	var whole := FortKit.part("sacks")
	var a := whole.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var key := {}
	var id := PackedInt32Array()
	for p in v:
		var k := p.snapped(Vector3.ONE * 0.0005)
		if not key.has(k):
			key[k] = key.size()
		id.append(key[k])
	var root := PackedInt32Array(range(key.size()))
	var find := func(i: int) -> int:
		while root[i] != i:
			i = root[i]
		return i
	for i in range(0, ix.size(), 3):
		for k in [1, 2]:
			var p: int = find.call(id[ix[i]])
			root[find.call(id[ix[i + k]])] = p
	var first := -1
	for i in v.size():
		if first < 0 or v[i].distance_to(Vector3(-1.05, 0.15, 0.0)) < v[first].distance_to(Vector3(-1.05, 0.15, 0.0)):
			first = i
	var mine: int = find.call(id[first])
	var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if find.call(id[ix[i]]) == mine:
			keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
	a[Mesh.ARRAY_INDEX] = keep
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _build_raft() -> void:
	_raft = Node3D.new()
	add_child(_raft)
	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = FortKit.part("plank")
	var list: Array[Transform3D] = []
	for i in 9:                                     # the poles, laid along her
		var z := -1.42 + i * 0.32
		var long := HALF * 2.0 / 1.59 * (1.0 - 0.035 * float((i * 5) % 4))
		list.append(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.25, long)), Vector3(0.05 * float((i * 3) % 5) - 0.1, -0.075, z)))
	for bx in [-2.9, 0.1, 3.0]:                     # and three across that hold them
		list.append(Transform3D(Basis.from_scale(Vector3(0.62, 1.0, 1.86)), Vector3(bx, -0.015, -0.15)))
	poles.instance_count = list.size()
	for i in list.size():
		poles.set_instance_transform(i, list[i])
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = poles
	mm.material_override = FortKit.material()
	_raft.add_child(mm)
	var sack := _one_sack()
	var mid := sack.get_aabb().get_center() - Vector3(0, sack.get_aabb().size.y * 0.5, 0)
	for i in SACKS:                                 # behind him, out of the way of his feet
		var mi := MeshInstance3D.new()
		mi.mesh = sack
		mi.material_override = FortKit.material()
		var spot: Vector3 = [Vector3(-1.9, 0.02, -1.05), Vector3(-0.85, 0.02, -1.08), Vector3(0.2, 0.02, -1.04), Vector3(1.25, 0.02, -1.1), Vector3(2.3, 0.02, -1.06), Vector3(-1.35, 0.33, -1.1), Vector3(-0.3, 0.33, -1.06), Vector3(0.75, 0.33, -1.1)][i]
		mi.scale = Vector3(0.9, 0.86, 0.9)
		mi.position = spot - mid * 0.9
		_raft.add_child(mi)
		_pile.append(mi)
	_eye = Node3D.new()
	add_child(_eye)
	_pole = _bamboo()
	add_child(_pole)
	_place()


## The boatman's pole, foot at the bottom: a length of bamboo with its joints.
const POLE := 4.7
func _bamboo() -> Node3D:
	var st := SurfaceTool.new()
	var c := CylinderMesh.new()
	c.radial_segments = 7
	c.rings = 1
	c.bottom_radius = 0.042
	c.top_radius = 0.030
	c.height = POLE
	st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, POLE * 0.5, 0)))
	for i in 9:
		var j := CylinderMesh.new()
		j.radial_segments = 7
		j.rings = 1
		j.bottom_radius = 0.049 - 0.0012 * i
		j.top_radius = j.bottom_radius
		j.height = 0.035
		st.append_from(j, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.3 + i * 0.5, 0)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.50, 0.27)
	m.roughness = 0.75
	mi.material_override = m
	return mi


## A weight comes down on her, or a stone lifts her: `at` along her, + is the bow.
func jolt(down: float, at := 0.0) -> void:
	_heave_v -= down
	_pitch_v -= down * at * 0.30


func _float(delta: float) -> void:
	_heave_v += (-_heave * 70.0 - _heave_v * 6.0) * delta
	_heave = clampf(_heave + _heave_v * delta, -0.16, 0.10)
	var rest := 0.022 if aground else -0.0035 * (speed - PACE if going else 0.0)     # her bow sits up on the stones
	_pitch_v += ((rest - _pitch) * 60.0 - _pitch_v * 5.0) * delta
	_pitch = clampf(_pitch + _pitch_v * delta, -0.07, 0.07)


func _place() -> void:
	var y := water_at(x) + DECK
	var tilt := atan2(water_at(x + 2.5) - water_at(x - 2.5), 5.0)
	var rough := _white(x)
	var loose := 0.25 if aground else 1.0
	_raft.position = Vector3(x, y + _heave + loose * (0.025 * sin(_t * 2.1) + rough * 0.05 * sin(_t * 7.0)), _side)
	_raft.rotation = Vector3(loose * (0.012 * sin(_t * 1.6) + rough * 0.03 * sin(_t * 5.3)), 0.05 * sin(clampf(-_side / 4.0, 0.0, 1.0) * PI), tilt + _pitch + loose * (0.008 * sin(_t * 1.9) + rough * 0.02 * sin(_t * 6.1)))
	_water.set_shader_parameter("raft", Vector2(x, speed))
	_water.set_shader_parameter("raft_z", _side)


## Whoever stands on her goes up and down with her.
func _deck_at(at: float) -> float:
	return (_raft.global_transform * Vector3(at - x, 0, 0)).y - (lv.y(at))


func _white(at: float) -> float:
	for r: Vector2 in RAPIDS:
		if at > r.x and at < r.y:
			return minf(1.0, minf(at - r.x, r.y - at) / 6.0)
	return 0.0


# ------------------------------------------------------------------ the ride

## The screen is black when this is called.
func open() -> void:
	visible = true
	var hero := lv.hero
	for b in BOWS:
		for k in 2:
			var w := Warrior.enlist(lv, "paidal", Vector2(b + 13.0 + k * 2.6, -7.9 - k * 0.5), -1.0, false, true)
			_bowmen.append([w, b])
	for p in [["kisan", 1.5, -7.6], ["stri", 3.4, -8.1], ["kisan", 6.0, -7.9], ["bhil", 8.2, -7.7]]:
		var w := Warrior.enlist(lv, p[0], Vector2(LANDING + p[1], p[2]), -1.0, false)
		w.rest = "idle"
		_folk.append(w)
	_side = 0.0
	_poleman = Warrior.enlist(lv, "bhil", Vector2(x - 3.0, -1.0), 1.0, false)
	_poleman.carried = true
	_poleman.learn("kneel", "kisan")
	if not _poleman._blade.is_empty():
		(_poleman._blade.mesh as Node3D).visible = false
	_poleman._anim.play("idle")
	_planted = false
	_lift = 1.0
	_hands = GripHold.give(_poleman._model)
	hero.revive(Vector3(x + 0.6, lv.y(x) + 0.05, 0))
	hero.rotation.y = -PI * 0.5
	lv.cp_pos = hero.global_position
	_look()
	_crew(0.0)
	lv.cam.focus = null
	lv.cam.target = _eye
	lv.cam.bounds = Vector2(-INF, INF)
	lv.cam._x = _eye.global_position.x


func go() -> void:
	going = true
	_count()


func _count() -> void:
	lv.hud.objective("Bring the grain down the river.  Sacks: %d of %d" % [sacks, SACKS])


func _look() -> void:
	# the lens trails what it follows by a third of a second
	_eye.global_position = Vector3(x + 2.5 + speed * 0.33, water_at(x) + DECK, 0)


## He sets the pole on the bed beside her stern, leans on it while she goes by,
## draws it out and sets it again. In white water he only steers with it.
func _crew(delta: float) -> void:
	if not is_instance_valid(_poleman):
		return
	var low := TREES.any(func(t): return t - (x - 3.0) < 5.0 and t - (x - 3.0) > -0.8)
	_poleman._anim.speed_scale = 1.0
	if low != (_poleman._anim.current_animation == "kneel"):
		_poleman._anim.play("kneel" if low else "idle", 0.25)
	var feet := Vector3(-2.95, 0.03, -1.0)
	var stern := _raft.position.x - 3.0
	var z := _side - 1.78
	var floor_ := water_at(stern) - 0.95
	var steer := _white(x) > 0.3
	var want_lean := 0.0
	if low:                                          # flat along the deck, and himself with it
		_planted = false
		_lift = 0.0
		_tip = _tip.lerp(_raft.global_transform * Vector3(-5.9, 0.55, -1.45), minf(1.0, 9.0 * delta))
		_lift_from = _tip
	elif steer:
		_planted = false
		_lift = 0.0
		_tip = _tip.lerp(Vector3(stern - 2.5, water_at(stern - 2.5) - 0.35, z + 0.35 * sin(_t * 2.3)), minf(1.0, 7.0 * delta))
		_lift_from = _tip
		want_lean = 0.10 * sin(_t * 2.3)
	elif _planted:
		var back := stern - _tip.x                    # how far she has gone past it
		want_lean = 0.10 + 0.30 * clampf(back / 2.0, 0.0, 1.0)
		if aground:                                   # and she does not come
			want_lean = 0.30 + 0.10 * sin(_t * 3.4)
		if back > 2.3:
			_planted = false
			_lift = 0.0
			_lift_from = _tip
			splash(_tip, 0.25)
	else:
		_lift += delta / 0.85
		var to := Vector3(stern + (0.15 if not aground else -1.2) + speed * 0.10, floor_, z)
		var k := smoothstep(0.0, 1.0, minf(_lift, 1.0))
		_lift_from.x += speed * delta                 # it comes along with him
		_tip = _lift_from.lerp(to, k) + Vector3(0, 1.75 * sin(k * PI), 0)
		if _lift >= 1.0:
			_planted = true
			_tip = to
			splash(_tip, 0.35)
			if speed > 1.0:
				_pitch_v += 0.045
	_lean = lerpf(_lean, want_lean, minf(1.0, 7.0 * delta))
	_poleman.global_position = _raft.global_transform * feet
	_poleman.rotation = Vector3(-_lean, -PI * 0.5 + 0.30, 0)
	# the pole runs from its foot through his hands
	var chest := _poleman.global_transform * Vector3(-0.16, 0.62 if low else 1.22, -0.36)
	var up := (chest - _tip).normalized()
	_pole.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), _tip)
	if _hands:
		_hands.left = chest - up * 0.24
		_hands.right = chest + up * 0.24


## Last of all before the picture, when he has turned whichever way he will.
func _process(_delta: float) -> void:
	if visible and lv.hero:
		lv.hero._model.position = lv.hero.global_basis.orthonormalized().inverse() * Vector3(0, _under, _side)


func _physics_process(delta: float) -> void:
	if not visible or lv.hero == null:
		return
	_t += delta
	_watch_arrows()
	_over_the_side()
	var hero := lv.hero
	var dead := hero.state == Hero3D.S.DEAD
	var want := 0.0
	if going and not aground and not dead:
		want = PACE + _white(x) * 2.0
		if x > LANDING - 16.0:
			want = lerpf(0.9, PACE, clampf((LANDING - x) / 16.0, 0.0, 1.0))
	speed = move_toward(speed, want, (3.0 if want > speed else 9.0) * delta)
	var was := x
	x += speed * delta
	var step := Vector3(x - was, lv.y(x) - lv.y(was), 0)
	if going:
		_side = -4.1 * smoothstep(LANDING - 15.0, LANDING - 1.0, x)      # in to the bank
	_float(delta)
	_place()
	_bow_wave(delta)
	if not dead:
		var hx := hero.global_position.x
		hero.global_position += step
		hero.global_position.x = clampf(hero.global_position.x, x - 1.5, x + 2.9)
		if not aground and hero.global_position.x < x + 0.5 and absf(hero.velocity.x) < 0.3 and hero.state == Hero3D.S.MOVE:
			hero.global_position.x += 0.7 * delta            # back to his place, clear of the helmsman
		if going:
			_meet(hx, hero.global_position.x)
	var stands := hero.is_on_floor() or dead
	if stands and not _stood:
		jolt(0.55, clampf(hero.global_position.x - x, -2.0, 3.0))
	_stood = stands
	# his footing stays in midstream (there is firm ground nowhere else); what is seen of him goes with the raft
	_under = lerpf(_under, _deck_at(hero.global_position.x) if stands else 0.0, minf(1.0, 18.0 * delta))
	for f in boarders:
		if is_instance_valid(f) and f.alive():
			f.global_position += step
	_look()
	_crew(delta)
	if going and x >= LANDING - 0.4:
		going = false
		lv.hud.prompt("")
		_touch_the_bank()
		over.emit()


## Water thrown up where she meets the rapids.
func _bow_wave(delta: float) -> void:
	_spray -= delta * clampf(speed / PACE, 0.0, 1.6)
	if _spray > 0.0 or speed < 1.0:
		return
	var rough := _white(x)
	_spray = 0.42 - 0.24 * rough
	var side := 1.15 if randf() < 0.65 else -1.35
	splash(Vector3(x + HALF + 0.05, 0, _side + side * randf_range(0.4, 1.0)), 0.22 + 0.24 * rough)
	if rough > 0.6 and randf() < 0.35:
		jolt(randf_range(0.15, 0.4), randf_range(0.5, 2.5))


## She slides up on the bed under the bank; the men of the village make her fast.
func _touch_the_bank() -> void:
	jolt(0.35, -1.5)
	lv.cam.shake(2.0)
	Audio.sfx("stone", 0.1, -10.0)
	splash(Vector3(x + HALF, 0, _side - 0.6), 0.45)
	var post := FortKit.single("bridge_post")
	var at := Vector3(x + 5.6, 0, -7.2)
	at.y = bed(at.x, at.z)
	post.position = at - Vector3(0, 0.15, 0)
	post.scale = Vector3(0.7, 0.8, 0.7)
	add_child(post)
	var bow := _raft.global_transform * Vector3(3.0, 0.06, -1.3)
	_moored = _rod(at + Vector3(0, 0.85, 0), bow)
	_moored.visible = false
	await lv.wait(1.3)
	if is_instance_valid(_moored) and visible:
		_moored.visible = true
		Audio.sfx("creak", 0.1, -12.0, 1.2)
		_pitch_v += 0.05


## What lies ahead of him, and what he has just come to.
func _meet(was: float, now: float) -> void:
	var hero := lv.hero
	var say := ""
	for t: float in TREES:
		var gap := t - now
		if gap > 0.0 and gap < 9.0:
			say = "JUMP!" if gap < 3.7 else "A tree across the stream"
		if was < t and now >= t and not _passed.has(t):
			_passed[t] = true
			if hero.global_position.y - lv.y(now) > 0.3 or hero.state == Hero3D.S.DODGE:
				cleared.tree += 1
			else:
				hurts.tree += 1
				_bruise("tree")
	for r: float in ROPES:
		if _passed.has(r):
			continue
		var gap := r - now
		if gap > 0.0 and gap < 9.0:
			say = "ATTACK: CUT IT!" if gap < 4.0 else "A rope across the stream"
		if gap < 2.8 and gap > -0.2 and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and hero._t > hero._cut.hit - 0.02 and hero._t < hero._cut.hit + 0.30:
			_passed[r] = true
			cleared.rope += 1
			_parts_rope(r)
			Combat3D.splinters(Vector3(r, lv.y(r) + 1.2, 0.1), Vector3(0.4, 0.8, 0.3))
			Combat3D.hitstop(0.05)
			Audio.sfx("branch", 0.1, -2.0)
			say = ""
		elif gap <= 0.1:
			_passed[r] = true
			hurts.rope += 1
			_parts_rope(r)
			_bruise("rope")
			say = ""
	for b: float in BOWS:
		if x > b and not _passed.has(b):
			_passed[b] = true
			_volley(b)
	if not _shoaled and x >= SHOAL - 0.3:
		_shoaled = true
		_run_aground()
	if not aground and not _raining:
		lv.hud.prompt(say)


var _raining := false


func _bruise(by: String) -> void:
	var hero := lv.hero
	lv.cam.shake(5.0)
	Audio.sfx("heavy", 0.05, -3.0)
	jolt(0.5, -1.0)
	hero.take_hit({"damage": 9.0 if falls == 0 else 3.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	if sacks > 0:
		sacks -= 1
		_overboard(_pile[sacks])
		_count()
	if hurts[by] <= 2:
		lv.hud.toast({"tree": "A sack is gone. JUMP as the tree comes up to him.", "rope": "A sack is gone. Cut the rope before it reaches him."}[by], 2.2)


func _overboard(sack: MeshInstance3D) -> void:
	var at := sack.position
	var tw := sack.create_tween()
	tw.tween_method(func(k: float):
		sack.position = at + Vector3(-1.6 * k, 1.1 * sin(k * PI) - 0.8 * k, -1.7 * k)
		sack.rotation.z = k * 2.4, 0.0, 1.0, 0.6)
	tw.tween_callback(func():
		sack.visible = false
		splash(sack.global_position, 1.1))


func splash(at: Vector3, size := 1.0) -> void:
	at.y = water_at(at.x) + 0.05
	Combat3D._burst("drops%d" % int(size * 10.0), at, int(18 * size) + 6, 0.8, 0.07 * sqrt(size), Combat3D._mat_spark(), Combat3D._ramp(Color(0.95, 0.97, 0.95, 0.95), Color(0.85, 0.9, 0.9, 0)), Vector2(1.8, 5.4 * sqrt(size)), Vector3.UP, 30.0)
	if size > 0.5:
		Combat3D._burst("sheet%d" % int(size * 10.0), at, 14, 0.62, 0.42 * size, Combat3D._mat_smoke(), Combat3D._ramp(Color(0.93, 0.96, 0.95, 0.62), Color(0.9, 0.92, 0.92, 0)), Vector2(1.6, 4.2), Vector3.UP, 24.0, Vector3(0, -8.0, 0))
		Audio.sfx("splash", 0.1, -4.0)


# ------------------------------------------------------------------ arrows

func _volley(b: float) -> void:
	_raining = true
	lv.hud.prompt("SHIELD UP!  HOLD BLOCK")
	Audio.sfx("warn", 0.03, -5.0)
	var men: Array = _bowmen.filter(func(m): return m[1] == b and is_instance_valid(m[0]))
	for m in men:
		m[0].bend(lv.hero.global_position + Vector3(4.0, 1.2, 0), 0.6)
		m[0]._holding = 3.4
	await lv.wait(1.0)
	Audio.sfx("arrow_volley", 0.05, -5.0)
	for i in 9:
		if not is_inside_tree() or not visible:
			return
		var hero := lv.hero
		if hero.state == Hero3D.S.DEAD:
			break
		if men.is_empty():
			break
		var w: Warrior = men[i % men.size()][0]
		w.face(hero.global_position.x - w.foot.x)
		var from := w.bow_at()
		var at_him := i % 3 == 1
		var to := hero.global_position + Vector3(0, 1.15, 0)
		if not at_him:                              # the rest go into the river, short of the raft and beyond it
			to = Vector3(hero.global_position.x + randf_range(-4.0, 6.0), water_at(x) - 0.2, [-3.6, 3.4, -4.4][i % 3])
		var far := from.distance_to(to)
		to.x += speed * far / 25.0                  # where the raft will be by then
		var p := Projectile3D.fire(lv, "arrow", from, Combat3D.ballistic(from, to, 26.0, 9.8), (7.0 if falls == 0 else 2.0) if at_him else 0.0, null)
		p.overhead = true
		p.friendly = not at_him
		_shafts.append(p)
		await lv.wait(0.2)
	await lv.wait(0.9)
	_raining = false


## Nothing is left sticking in the air over the river.
func _watch_arrows() -> void:
	for p in lv.get_children():                    # his own too, when he has the bow
		if p is Projectile3D and not p in _shafts:
			_shafts.append(p)
	for s in _shafts:
		if is_instance_valid(s) and not s.is_queued_for_deletion() and (s.global_position.y < water_at(s.global_position.x) + 0.05 or (s._done and s.get_parent() == lv)):
			if s.global_position.y < water_at(s.global_position.x) + 0.05:
				splash(s.global_position, 0.25)
			s.queue_free()
	_shafts = _shafts.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())


# ------------------------------------------------------------------ the shoal

func _run_aground() -> void:
	aground = true
	lv.cam.shake(6.0)
	Audio.sfx("heavy", 0.03, -2.0)
	Audio.sfx("stone", 0.1, -2.0)
	splash(Vector3(x + HALF, 0, 0.8), 1.4)
	splash(Vector3(x + HALF, 0, -1.3), 0.9)
	_pitch_v += 0.55
	_heave_v += 0.35
	for i in sacks:                                 # the load jumps
		var s := _pile[i]
		var sat := s.position
		var tw := s.create_tween()
		tw.tween_interval(0.012 * (SACKS - i))
		tw.tween_method(func(k: float): s.position = sat + Vector3(0.05 * sin(k * PI), 0.10 * absf(sin(k * PI * 2.0)) * (1.0 - k), 0), 0.0, 1.0, 0.45)
	lv.hud.prompt("")
	lv.hud.toast("Aground! They come over the stones.", 2.0)
	for f in boarders:
		if is_instance_valid(f):
			f.queue_free()
	boarders.clear()
	for kind in ["minion", "minion", "soldier"]:
		while lv.hero.state == Hero3D.S.DEAD:
			return                                  # (again() sends the raft back)
		await _aboard(kind)
		await lv.wait(1.1)
		if not aground:
			return
	while boarders.any(func(f): return is_instance_valid(f) and f.alive()):
		await get_tree().physics_frame
		if not aground:
			return
	if lv.hero.state == Hero3D.S.DEAD:
		return
	await lv.wait(0.7)
	lv.hud.toast("She floats. On!", 1.6)
	aground = false
	_pitch_v -= 0.25
	Audio.sfx("stone", 0.1, -8.0)
	splash(Vector3(x + HALF, 0, 0.6), 0.45)
	_from = x
	lv.cp_pos = Vector3(x + 0.6, lv.y(x) + 0.05, 0)


## From the stones at her bow on to the raft.
func _aboard(kind: String) -> void:
	var f := lv.foe(kind, x + HALF + 3.6, lv.y(x))
	boarders.append(f)
	f.set_physics_process(false)
	f.defeated.connect(_goes_over)
	f._anim.speed_scale = 1.15
	f._anim.play("run" if f._anim.has_animation("run") else "jog", 0.0)
	var bank := Vector3(x + HALF + 6.2, bed(x + HALF + 6.2, -7.9), -7.9)
	var a := Vector3(x + HALF + 1.5, water_at(x) + 0.05, -1.6)
	var b := Vector3(x + 2.7, lv.y(x) + 0.02, 0)
	var run := 0.0
	var wet := 0.0
	while run < 1.15:                               # down the bank and through the shallows
		var dt := get_physics_process_delta_time()
		run += dt
		wet -= dt
		if not is_instance_valid(f):
			return
		var at := bank.lerp(a, minf(1.0, run / 1.15))
		at.y = maxf(bed(at.x, at.z), water_at(at.x) - 0.25)
		at.y = lerpf(at.y, a.y, smoothstep(0.8, 1.15, run))
		f.global_position = at
		f.rotation.y = atan2(-(a.x - bank.x), -(a.z - bank.z))
		if at.z > -6.3 and wet <= 0.0:
			wet = 0.17
			splash(at, 0.4)
			Audio.sfx("splash", 0.2, -20.0)
		await get_tree().physics_frame
	f.rotation.y = PI * 0.5
	f._anim.speed_scale = 1.0
	f._anim.play("leap" if f._anim.has_animation("leap") else "air", 0.1)
	Audio.sfx("jump", 0.1, -8.0)
	var t := 0.0
	while t < 0.72:
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / 0.72)
		if not is_instance_valid(f):
			return
		f.global_position = a.lerp(b, k) + Vector3(0, 1.1 * sin(k * PI), 0)
		await get_tree().physics_frame
	Audio.sfx("land", 0.1, -6.0)
	jolt(0.7, 2.7)
	f.velocity = Vector3.ZERO
	f._go(Foe3D.S.CHASE)
	f._cool = 0.7
	f.ground = Vector2(x - 2.4, x + 3.0)
	f.set_physics_process(true)


## Struck down, he goes off the bow or the stern: the raft has no room for him.
func _goes_over(f: Foe3D) -> void:
	var way := signf(f.global_position.x - lv.hero.global_position.x)
	var left := absf(x + way * (HALF + 0.9) - f.global_position.x)
	f.set_meta("over", way * maxf(3.0, left / 0.55))
	f.velocity.y = maxf(f.velocity.y, 3.2)
	f.collision_mask = 0


func _over_the_side() -> void:
	for f in boarders:
		if is_instance_valid(f) and f.has_meta("over"):
			f.velocity.x = f.get_meta("over")
			if f.global_position.y < water_at(f.global_position.x) - 0.35:
				splash(f.global_position, 1.6)
				f.queue_free()
	boarders = boarders.filter(func(f): return is_instance_valid(f) and not f.is_queued_for_deletion())


# ------------------------------------------------------------------ after a fall

## Back to where this stretch began, with the grain that is left.
func again() -> void:
	falls += 1
	x = _from
	speed = 0.0
	aground = false
	_raining = false
	_shoaled = _from >= SHOAL - 0.5
	for f in boarders:
		if is_instance_valid(f):
			f.queue_free()
	boarders.clear()
	for t: float in TREES:
		if t > x:
			_passed.erase(t)
	for r: float in ROPES:
		if r > x and _passed.has(r):
			_passed.erase(r)
			_string(r)
	for b: float in BOWS:
		if b > x:
			_passed.erase(b)
	lv.hero.global_position = Vector3(x + 0.6, lv.y(x) + 0.05, 0)
	_place()
	_look()
	lv.cam._x = _eye.global_position.x
	lv.hud.prompt("")
	going = true
	_count()


## Everyone and everything of it leaves the stage.
func close() -> void:
	visible = false
	going = false
	if lv.hero:
		lv.hero._model.position = Vector3.ZERO
	for w in [_poleman] + _folk + _bowmen.map(func(m): return m[0]):
		if is_instance_valid(w):
			w.queue_free()
	for s in _shafts:
		if is_instance_valid(s):
			s.queue_free()


## Those who wait at the landing.
func welcome() -> void:
	for i in _folk.size():
		if is_instance_valid(_folk[i]):
			_folk[i].go(Vector2(LANDING + [5.0, 1.4, 6.6, 3.2][i % 4], [-7.4, -7.0, -7.6, -7.1][i % 4]), 2.2)
