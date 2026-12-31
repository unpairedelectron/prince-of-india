class_name Udaipur
extends SideLevel
## Chapter five: Gogunda and Udaipur. The last commander.
##   1. the lake: a crossing under arrows, and men who board him
##   2. the boats: three of them chained across the landing, and the chain
##   3. the ghat: the steps up to a barred gate, his men beside him
##   4. the roofs: from house to house, while Amar Singh sees to the gate
##   5. the court: alone at first, until the gate goes down
##   6. the chase: over the roofs after a man with a torch (RoofChase)
##   7. the terrace: the Faujdar, at sunset, and then the lamps
## GAMEPLAY - FICTIONAL. Pratap had Udaipur and Gogunda back in his later years
## (record), but no source seen says how, or names who held them.
## documentation/HISTORICAL_REFERENCES.md has what is known.

static var start_at := ""

const WATER := 0.0
const DECK := 0.9
const TOP := 4.8                 ## the street
const LOW := 5.4                 ## the lower court between the houses, and the palace
const GATE := Vector2(80.8, -5.0)
const COURT := Vector2(201.1, 235.0)
const COURT_GATE := Vector2(217.1, -7.0)
const ARENA := Vector2(247.0, 276.0)
const SHORE := 76.0              ## how far the boat has to go
const CHAIN_X := 45.4
const ROPE_X := 132.6
const AWNING := Vector2(141.4, 0.0)
## what there is to stand on; between two of these he has to jump
const FIRM := [Vector2(0.45, 12.55), Vector2(15.03, 23.77), Vector2(26.33, 35.07), Vector2(37.63, 46.37), Vector2(48.8, 110.8), Vector2(113.2, 123.2),
	Vector2(125.5, 133.5), Vector2(134.4, 170.4), Vector2(172.8, 182.8), Vector2(185.1, 330.0),
	# the roofs of the chase, out of sight of all that
	Vector2(470, 484), Vector2(486.3, 494.3), Vector2(496.7, 510.7), Vector2(513.1, 523.1), Vector2(525.6, 539.6), Vector2(542, 550), Vector2(552.5, 562.5), Vector2(564.9, 578.9),
	Vector2(581.5, 595.5), Vector2(598, 608), Vector2(610.4, 618.4), Vector2(621, 635), Vector2(637.5, 647.5), Vector2(649.9, 663.9), Vector2(666.5, 674.5), Vector2(677, 691)]
const HOP := [0.55, 0.55, 0.55, 0.55, 0.5, 0.5, 0.3, 0.55, 0.5, 0.0, 0.55, 0.5, 0.55, 0.55, 0.5, 0.5, 0.55, 0.55, 0.55, 0.5, 0.5, 0.55, 0.5, 0.55, 0.5]          ## how high a man goes over each gap

var path := PackedVector2Array([Vector2(-20, DECK), Vector2(46.37, DECK), Vector2(48.8, 0.15), Vector2(56.6, 2.4), Vector2(64.8, 2.4), Vector2(72.6, TOP), Vector2(89.1, TOP),
	Vector2(96.2, 8.4), Vector2(110.8, 8.4), Vector2(113.2, 8.9), Vector2(123.2, 8.9), Vector2(125.5, 8.4), Vector2(133.5, 8.4), Vector2(134.4, LOW), Vector2(148.7, LOW),
	Vector2(155.8, 9.0), Vector2(170.4, 9.0), Vector2(172.8, 9.4), Vector2(182.8, 9.4), Vector2(185.1, 9.0), Vector2(193.8, 9.0), Vector2(200.9, LOW), Vector2(330, LOW),
	Vector2(470, 9), Vector2(484, 9), Vector2(486.3, 9.3), Vector2(494.3, 9.3), Vector2(496.7, 8.8), Vector2(510.7, 8.8), Vector2(513.1, 9.2), Vector2(523.1, 9.2), Vector2(525.6, 9.6), Vector2(539.6, 9.6),
	Vector2(542, 9.2), Vector2(550, 9.2), Vector2(552.5, 8.6), Vector2(562.5, 8.6), Vector2(564.9, 9), Vector2(578.9, 9), Vector2(581.5, 9.4), Vector2(595.5, 9.4), Vector2(598, 9.8), Vector2(608, 9.8),
	Vector2(610.4, 9.4), Vector2(618.4, 9.4), Vector2(621, 8.9), Vector2(635, 8.9), Vector2(637.5, 9.3), Vector2(647.5, 9.3), Vector2(649.9, 8.8), Vector2(663.9, 8.8), Vector2(666.5, 9.2), Vector2(674.5, 9.2), Vector2(677, 8.6), Vector2(691, 8.6)])
var band: WarBand
var kit: FortKit
var chase: RoofChase
var boss: Foe3D
var garrison: Array[Warrior] = []
var slide := SHORE               ## how far off the shore still is
var overboard := 0               ## men who went into the lake
var falls := 0                   ## and how often he did
var volleys := 0
var cuts := 0                    ## at the chain
var cut_rope := false
var _phase := "intro"
var _shore: Node3D
var _lake: ShaderMaterial
var _afloat: Array = []          ## [node, height, phase]
var _boat: Node3D
var _naya: Array[Node3D] = []    ## the three across the landing
var _chains: Array[Node3D] = []
var _raider: Node3D              ## the boat that comes alongside
var _riders: Array = []          ## [foe, where on her deck]
var _fleet: Array = []           ## [boat, x, z, [[man, local place]]]
var _helms: Array = []           ## [man, his grip, oar, boat]
var _shafts: Array = []          ## arrows over the water
var _awning: MeshInstance3D
var _rope: Node3D
var _under: Array = []           ## the men beneath the awning
var _doors: Array = []
var _weights: Array[HeavyDoor] = []
var _gaters: Array[Warrior] = [] ## the men at the street gate
var _walls: Array = []
var _flags: Array[ShaderMaterial] = []
var _strips: Array = []
var _fires: Array[Vector3] = []
var _hearths: Array = []
var _lantern: OmniLight3D
var _lamps: ShaderMaterial
var _eye_at: Node3D
var _view := ""
var _day := 0.0
var _titled := 0.0
var _safe := 6.0
var _swing_was := 0.0
var _wet := false
var _missed := 0                 ## falls at one and the same gap,
var _missed_at := -1.0           ## and where its near side ends
var _shield: WarPrize
var _said_ms := -20000


func build() -> void:
	level_id = "udaipur"
	FortKit.material().set_shader_parameter("sat", 0.26)           # the pale stone of the ghats, not red sandstone
	hero_id = "pratap"
	captain_model = "faujdar"
	photographed(Scenery.AUTUMN)
	build_environment(Color("efd3a8"), load("res://assets/env/photo2/sky_dawn.jpg"))
	sky.set_shader_parameter("tex2", load("res://assets/env/photo/sky.jpg"))
	sky.set_shader_parameter("span", 0.46)
	scenery.leaf_tint = Color(0.80, 0.86, 0.62)
	for f: Vector2 in FIRM:
		var seg := PackedVector2Array([Vector2(f.x, _road(f.x))])
		for q in path:
			if q.x > f.x + 0.01 and q.x < f.y - 0.01:
				seg.append(q)
		seg.append(Vector2(f.y, _road(f.y)))
		footing(seg)
	_shore = Node3D.new()
	add_child(_shore)
	kit = FortKit.new()
	add_child(kit)
	seed(1559)
	_the_lake()
	_our_boats()
	_the_barrier()
	_the_ghat()
	_the_roofs()
	_the_court()
	_the_terrace()
	scenery.flush()
	kit.flush()
	RoofChase.plan(self)
	randomize()
	_people()
	_fights()
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.56, 0.24)
	_lantern.omni_range = 9.0
	_lantern.omni_attenuation = 1.3
	_lantern.light_energy = 0.0
	add_child(_lantern)
	cp_pos = Vector3(6.0, DECK + 0.1, 0)
	_set_slide(SHORE)
	_daylight(0.0)


func _road(x: float) -> float:
	return height_at(path, x)


## 0 on firm ground, else how far across a gap, 0..1.
func _gap(x: float) -> Vector2:
	if x < FIRM[0].x:
		return Vector2(0, 0)
	for i in FIRM.size() - 1:
		if x > FIRM[i].y and x < FIRM[i + 1].x:
			return Vector2(i, (x - FIRM[i].y) / (FIRM[i + 1].x - FIRM[i].y))
	return Vector2(-1, 0)


func over_gap(x: float) -> bool:
	return _gap(x).x >= 0.0


func firm(x: float, margin := 0.8) -> float:
	for i in FIRM.size():
		var f: Vector2 = FIRM[i]
		if x < f.y - margin or i == FIRM.size() - 1:
			return maxf(x, f.x + margin)
		if x < FIRM[i + 1].x + margin:                          # over the gap: the nearer side
			return f.y - margin if x - f.y < FIRM[i + 1].x - x else FIRM[i + 1].x + margin
	return x


func y(x: float) -> float:
	return _road(x)


func ground_at(x: float, _z: float) -> float:
	var g := _gap(x)
	return _road(x) + (HOP[int(g.x)] * sin(g.y * PI) if g.x >= 0.0 else 0.0)


# ------------------------------------------------------------------ evening

## 0 = the last of the afternoon, 0.5 = the sun on the hills, 1 = dusk.
func _daylight(k: float) -> void:
	_day = k
	var set_ := smoothstep(0.0, 0.55, k)
	var eve := smoothstep(0.50, 1.0, k)
	var haze := Color("efd3a8").lerp(Color("e79f7c"), set_).lerp(Color("5f4c7e"), eve)
	env.background_color = haze
	env.fog_light_color = haze
	fog = lerpf(0.0040, 0.0052, set_)
	env.ambient_light_color = Color("aab0c8").lerp(Color("949cc6"), set_).lerp(Color("6c74b4"), eve)
	env.ambient_light_energy = lerpf(lerpf(0.78, 0.82, set_), 0.94, eve)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.80, lerpf(-0.46, -0.26, set_), -0.40))
	sun.light_color = Color("ffe0b0").lerp(Color("ffbd80"), set_).lerp(Color("a48ed0"), eve)
	sun.light_energy = lerpf(lerpf(1.55, 1.30, set_), 0.42, eve)
	sky.set_shader_parameter("turn", smoothstep(0.35, 0.92, k))
	sky.set_shader_parameter("tint", Color.WHITE.lerp(Color(1.05, 0.90, 0.80), set_).lerp(Color(0.52, 0.46, 0.74), eve))
	Scenery.light(Color(1.05, 1.0, 0.90).lerp(Color(1.06, 0.84, 0.70), set_).lerp(Color(0.44, 0.41, 0.64), eve))
	FortKit.material().set_shader_parameter("tint", Color.WHITE.lerp(Color(1.0, 0.97, 0.94), set_).lerp(Color(0.80, 0.80, 0.98), eve))
	for s in _strips:
		var m := s[0] as ShaderMaterial
		m.set_shader_parameter("haze", (s[1] as Color).lerp(s[2], set_).lerp(s[3], eve))
		m.set_shader_parameter("tint", Color.WHITE.lerp(Color(1.06, 0.80, 0.70), set_).lerp(Color(0.40, 0.36, 0.60), eve))
	_lake.set_shader_parameter("haze", haze)
	_lake.set_shader_parameter("low", Color("f6dca6").lerp(Color("f0935e"), set_).lerp(Color("d07a72"), eve))
	_lake.set_shader_parameter("high", Color("7f9ca6").lerp(Color("8a6f92"), set_).lerp(Color("343a78"), eve))
	_lake.set_shader_parameter("deep", Color("123236").lerp(Color("1c2338"), set_).lerp(Color("0b1030"), eve))
	_lake.set_shader_parameter("hill", Color("b09a7c").lerp(Color("bb7f6c"), set_).lerp(Color("41345e"), eve))
	_lake.set_shader_parameter("town_tint", Color(0.92, 0.88, 0.80).lerp(Color(0.95, 0.68, 0.56), set_).lerp(Color(0.32, 0.29, 0.50), eve))
	_lake.set_shader_parameter("sun_color", Color("ffe9b8").lerp(Color("ffa25c"), set_))
	_lake.set_shader_parameter("glitter", lerpf(lerpf(0.9, 1.1, set_), 0.0, eve))
	for h in _hearths:
		(h as Sprite3D).modulate.a = lerpf(0.10, 0.42, smoothstep(0.35, 0.9, k))


func _light_for(x: float) -> float:
	return smoothstep(60.0, 200.0, x) * 0.20 + smoothstep(222.0, 250.0, x) * 0.20


func _fire(p: Vector3, size := 0.85, basket := true) -> Node3D:
	if basket:
		kit.put("brazier", p)
	var f := FortKit.flame(size)
	f.position = p + Vector3(0, 1.0 if basket else 0.0, 0)
	add_child(f)
	var g := Kumbhalgarh._glow(size * 3.6, Color(1.0, 0.42, 0.12), 0.1)
	g.position = f.position + Vector3(0, size * 0.4, 0.05)
	add_child(g)
	_hearths.append(g)
	_fires.append(f.position + Vector3(0, 0.6, 0.9))
	return f


func _by_firelight(delta: float) -> void:
	var at := hero.global_position + Vector3(0, 1.0, 0)
	var best := Vector3.INF
	for f in _fires:
		if absf(f.x - at.x) < 9.0 and (best == Vector3.INF or f.distance_squared_to(at) < best.distance_squared_to(at)):
			best = f
	var want := 0.0
	if best != Vector3.INF:
		if best.distance_to(_lantern.global_position) > 0.1:
			_lantern.light_energy = move_toward(_lantern.light_energy, 0.0, 5.0 * delta)
			if _lantern.light_energy <= 0.02:
				_lantern.global_position = best
			return
		want = (1.4 + 0.2 * sin(Time.get_ticks_msec() * 0.011) + 0.12 * sin(Time.get_ticks_msec() * 0.027)) * smoothstep(0.35, 0.85, _day)
	_lantern.light_energy = move_toward(_lantern.light_energy, want, 3.0 * delta)


# ------------------------------------------------------------------ the lake and its boats

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, a: Color, b: Color, c: Color, mh := 0.3) -> ShaderMaterial:
	var s := scenery.strip(tex, x, sy, z, w, haze, mist, flip, order, a, mh)
	s.reparent(_shore, false)
	_strips.append([s.material_override, a, b, c])
	return s.material_override


func _the_lake() -> void:
	var town: Texture2D = load("res://assets/env/photo2/city.webp")
	var far: Texture2D = load("res://assets/env/photo2/hills_wet.webp")
	for i in 5:
		_strip(far, -560 + i * 400.0, -46.0, -430, 400, 0.44, 0.40, i % 2 == 1, -50, Color("e9d3ad"), Color("dd9a80"), Color("5a4a7c"), 0.55)
	for i in range(-1, 3):                      # turned round to either side: one long shore, and the palace whole, with two towers
		_strip(town, TOWN.x + TOWN.y * (0.5 + i), -1.0, -128, TOWN.y, 0.14, 0.16, absi(i) == 1, -40, Color("eed6b0"), Color("e3a184"), Color("5c4c7e"), 0.16)
	var wood: Texture2D = load("res://assets/env/photo2/wood.webp")
	var shore := scenery.row(wood, TOWN.x - 196.0, TOWN.x - 24.0, -127.0, 58.0, func(_x): return -1.6, 0.24, 0.20, -39, Color("eed6b0"), 0.16)
	(shore[-1].material_override as ShaderMaterial).set_shader_parameter("ends", 0.16)      # it thins out towards the palace
	shore[-1].position.x -= 5.0
	var beyond := scenery.row(wood, TOWN.x + TOWN.y * 2.0 + 22.0, TOWN.x + TOWN.y * 2.0 + 195.0, -127.0, 58.0, func(_x): return -1.6, 0.24, 0.20, -39, Color("eed6b0"), 0.16)
	(beyond[0].material_override as ShaderMaterial).set_shader_parameter("ends", 0.16)
	beyond[0].position.x += 5.0
	for middle: MeshInstance3D in [shore[1], beyond[1]]:                                  # it stands before the joints of the two beside it
		middle.scale = Vector3(1.28, 1.05, 1.0)
		middle.position.z += 0.4
		var m := middle.material_override as ShaderMaterial
		m.set_shader_parameter("ends", 0.11)
		m.render_priority += 1
	for s in shore + beyond:
		s.reparent(_shore, false)
		_strips.append([s.material_override, Color("eed6b0"), Color("e3a184"), Color("5c4c7e")])
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1700, 436)
	q.subdivide_depth = 6
	mi.mesh = q
	mi.position = Vector3(140, WATER, -430 + 218 + 16)
	mi.extra_cull_margin = 100.0
	_lake = ShaderMaterial.new()
	_lake.shader = preload("res://shaders/lake.gdshader")
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.022
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 6.0
	t.generate_mipmaps = true
	t.noise = n
	_lake.set_shader_parameter("ripple", t)
	_lake.set_shader_parameter("town", town)
	_lake.set_shader_parameter("town_z", -128.0)
	_lake.set_shader_parameter("town_at", Vector4(TOWN.x, TOWN.y, -1.0, TOWN.y * town.get_height() / town.get_width()))
	_lake.set_shader_parameter("wood", wood)
	_lake.set_shader_parameter("wood_at", Vector4(TOWN.x - 196.0, TOWN.x + TOWN.y * 2.0 + 22.0, 58.0, 58.0 * wood.get_height() / wood.get_width()))
	_lake.set_shader_parameter("quay", Vector2(GHAT_X, 3.0))
	_lake.render_priority = -30
	mi.material_override = _lake
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

const GHAT_X := 48.8
const TOWN := Vector2(-30.0, 176.0)      ## where the town across the water begins, and how long its picture is


func _float(piece: String, x: float, z: float, on: Node = null) -> Node3D:
	var n := Node3D.new()
	n.add_child(FortKit.single(piece))
	(on if on else self).add_child(n)
	n.position = Vector3(x, 0, z)
	_afloat.append([n, 0.0, randf() * TAU])
	return n


func _helmsman(boat: Node3D, model: String) -> void:
	var w := Warrior.enlist(self, model, Vector2.ZERO, 1.0, false)
	w.carried = true
	if not w._blade.is_empty():
		(w._blade.mesh as MeshInstance3D).visible = false
	w._anim.play("idle")
	var o := FortKit.single("oar")
	boat.add_child(o)
	o.scale = Vector3.ONE * 1.4
	_helms.append([w, GripHold.give(w._model), o, boat, randf() * TAU])


func _our_boats() -> void:
	_boat = _float("nao", 6.5, 0)
	banner(Vector3.ZERO, SideLevel.MEWAR, 3.6)
	for k in [2, 1]:                            # his colours go with her, over the bow
		var n := get_child(get_child_count() - k) as Node3D
		n.position += Vector3(5.6, 0.9, -0.9)
		n.reparent(_boat, false)
	_helmsman(_boat, "bhil")
	for f in [[-4.0, -10.5, ["mewar", "bhama", "mewar"]], [3.5, -19.0, ["mewar", "mewar", "bhil"]]]:
		var b := _float("nao", f[0], f[1])
		var crew: Array = []
		for i in f[2].size():
			var w := Warrior.enlist(self, f[2][i], Vector2.ZERO, 1.0, false)
			w.carried = true
			w.rotation.y = -PI * 0.5 + randf_range(-0.3, 0.5)
			w._anim.play("guard" if i % 2 == 0 and not w.archer else "idle")
			w._anim.seek(randf() * 2.0)
			crew.append([w, Vector3(-1.4 + i * 1.9, DECK, -0.2 - (i % 2) * 0.9)])
		_helmsman(b, "mewar")
		_fleet.append([b, f[0], f[1], crew])


func _the_barrier() -> void:
	for x in [19.4, 30.7, 42.0]:
		var n := _float("naya", x, 0, _shore)
		_naya.append(n)
		banner(Vector3.ZERO, SideLevel.MUGHAL, 1.0)
		var pole := get_child(get_child_count() - 2) as Node3D
		var cloth := get_child(get_child_count() - 1) as Node3D
		pole.queue_free()
		cloth.position = Vector3(0.62, 3.75, -2.2)
		cloth.scale = Vector3.ONE * 0.72
		cloth.reparent(n, false)
	for x in [14.0, 25.05, 36.35, 47.5]:
		if x < 15.0:
			continue
		var c := _iron_chain()
		c.position = Vector3(x, 1.75, -0.45)
		_shore.add_child(c)
		_chains.append(c)
	var p := FortKit.single("post")
	p.position = Vector3(CHAIN_X + 0.5, DECK, -0.55)
	_shore.add_child(p)


## Two metres of it, sagging between the bows: every link turned across the last.
func _iron_chain() -> Node3D:
	var link := TorusMesh.new()
	link.inner_radius = 0.034
	link.outer_radius = 0.066
	link.rings = 14
	link.ring_segments = 6
	link.material = Projectile3D._mat(Color("6b5a4c"), 0.35, 0.55)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = 19
	for i in 19:
		var u := i / 18.0
		var along := Vector3(1.94, -0.62 * PI * cos(u * PI), 0).normalized()
		var side := Vector3(0, 0, 1)
		var b := Basis(along * 1.5, side, along.cross(side)) * Basis(Vector3.RIGHT, 0.45 if i % 2 else 0.45 + PI * 0.5)
		mm.set_instance_transform(i, Transform3D(b, Vector3(-0.97 + 1.94 * u, -0.62 * sin(u * PI), 0)))
	var c := MultiMeshInstance3D.new()
	c.multimesh = mm
	return c


# ------------------------------------------------------------------ the town

func _put(prop: String, x: float, z: float, at_y: float, s: Vector3, sink := 0.05) -> void:
	scenery.add(prop, Vector3(x, at_y - sink, z), s, randf() * TAU)


func _the_ghat() -> void:
	kit.put("ghat", Vector3(52.8, 0, 0))
	kit.put("landing", Vector3(60.8, 2.4, 0))
	kit.put("ghat", Vector3(68.8, 2.4, 0))
	kit.put("landing", Vector3(76.8, TOP, 0))
	kit.put("landing", Vector3(84.8, TOP, 0))
	for x in [92.8, 100.8, 108.8]:                        # the street goes on behind the houses
		kit.put("landing", Vector3(x, TOP, -8.0))
	kit.put("kiosk", Vector3(59.6, 2.4, -6.4))
	kit.put("shrine", Vector3(67.4, 3.4, -9.6))
	kit.put("kiosk", Vector3(50.2, -0.9, -8.6), 0.0, Vector3.ONE * 1.1)
	kit.put("kiosk", Vector3(73.6, TOP - 0.2, -9.4), 0.0, Vector3.ONE * 0.9)
	for h in [[53.0, -17.0, 0.2, "house_c"], [62.6, -18.0, 2.0, "house_a"], [71.6, -17.0, 3.4, "house_b"], [46.0, -20.0, -0.4, "house_a"], [38.6, -23.0, -0.6, "house_b"]]:
		kit.put(h[3], Vector3(h[0], h[2], h[1]))
	kit.put("dwar", Vector3(GATE.x, TOP, GATE.y - 0.9))
	kit.put("leaf_l", Vector3(GATE.x - 1.75, TOP, GATE.y - 0.5))
	kit.put("leaf_r", Vector3(GATE.x + 1.75, TOP, GATE.y - 0.5))
	kit.put("house_b", Vector3(GATE.x + 7.6, TOP, GATE.y - 1.2))
	kit.put("stair", Vector3(92.8, TOP, 0))
	_flags.append(banner(Vector3(GATE.x - 4.4, TOP, GATE.y + 0.5), SideLevel.MUGHAL, 4.6))
	_flags.append(banner(Vector3(57.2, 2.4, -3.4), SideLevel.MUGHAL, 4.2))
	for p in [["pots", 58.2, 2.4, -3.2], ["pots", 77.0, TOP, -3.6], ["line", 63.6, 2.4, -8.6], ["cot", 86.4, TOP, -3.4], ["pots", 88.0, TOP, -3.0]]:
		kit.put(p[0], Vector3(p[1], p[2], p[3]), randf_range(-0.3, 0.3))
	for t in [[56.2, -13.4, 1.6, 0.9], [66.0, -14.0, 3.4, 1.0], [47.6, -14.5, -0.6, 0.8]]:
		_put("neem%d" % (randi() % 2), t[0], t[1], t[2], Vector3.ONE * t[3])


func _the_roofs() -> void:
	for r in [["roof_14", 103.8, 8.4], ["roof_10", 118.2, 8.9], ["roof_8", 129.5, 8.4], ["roof_14", 141.4, LOW], ["roof_14", 163.4, 9.0], ["roof_10", 177.8, 9.4], ["roof_8", 189.1, 9.0]]:
		kit.put(r[0], Vector3(r[1], r[2], 0))
	kit.put("stair", Vector3(152.4, LOW, 0))
	kit.put("down", Vector3(197.1, LOW, 0))
	# the houses behind: their upper floors and roofs against the sky
	var kinds := ["house_a", "house_c", "house_b"]
	var x := 97.0
	var i := 0
	while x < 199.0:
		var k: String = kinds[(i * 2 + i / 3) % 3]
		var w: float = {"house_a": 9.0, "house_b": 7.4, "house_c": 11.0}[k]
		kit.put(k, Vector3(x + w * 0.5, [3.6, 4.6, 1.8, 5.2, 2.6][i % 5], -8.6 - (i % 3) * 2.4))
		x += w + [0.5, 2.6, 0.8, 4.0][i % 4]
		i += 1
	x = 101.0
	while x < 196.0:                                      # and a second rank, down the slope to the water
		kit.put(kinds[i % 3], Vector3(x, [0.4, 2.0, -0.6][i % 3], -24.0 - (i % 2) * 5.0))
		x += [15.0, 21.0, 13.0][i % 3]
		i += 1
	for p in [["line", 102.2, 8.4, -4.0], ["cot", 107.6, 8.4, -4.1], ["pots", 99.4, 8.4, -4.2], ["pots", 116.0, 8.9, -4.1], ["line", 120.2, 8.9, -4.3], ["pots", 131.6, 8.4, -4.2],
			["pots", 147.4, LOW, -4.0], ["cot", 137.0, LOW, -4.2], ["cot", 159.4, 9.0, -4.0], ["line", 164.4, 9.0, -4.2], ["pots", 168.6, 9.0, -4.0], ["pots", 175.2, 9.4, -4.1], ["line", 179.6, 9.4, -4.2], ["pots", 191.6, 9.0, -4.0]]:
		kit.put(p[0], Vector3(p[1], p[2], p[3]), randf_range(-0.25, 0.25))
	for t in [[111.9, -7.4, 1.05], [124.4, -7.0, 0.95], [171.6, -7.6, 1.0], [184.0, -7.2, 0.95]]:       # neem trees in the lanes between
		_put("neem%d" % (randi() % 2), t[0], t[1], 4.6, Vector3.ONE * t[2])
	kit.put("frame", Vector3(AWNING.x, LOW, AWNING.y))
	_awning = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.9, 4.8)
	pm.subdivide_width = 34
	pm.subdivide_depth = 20
	_awning.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/awning.gdshader")
	_awning.material_override = m
	_awning.position = Vector3(AWNING.x, LOW, AWNING.y - 0.8)
	_awning.custom_aabb = AABB(Vector3(-4.5, -0.5, -3), Vector3(9, 4, 6))
	add_child(_awning)
	_rope = Node3D.new()
	add_child(_rope)
	kit.put("post", Vector3(ROPE_X + 0.4, 8.4, -0.75))
	var a := Vector3(ROPE_X + 0.42, 9.35, -0.75)
	var b := Vector3(AWNING.x - 3.85, LOW + 2.74, -0.75)
	var r := MeshInstance3D.new()
	r.mesh = Foe3D._rod(0.022, 1.0)
	r.material_override = flat_mat(Color("8a6f45"))
	_rope.add_child(r)
	r.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) * 0.5)
	for f in [[109.6, 8.4, -2.6], [121.6, 8.9, -2.8], [174.2, 9.4, -2.7]]:
		var fl := Pigeons.new()
		add_child(fl)
		fl.position = Vector3(f[0], f[1], f[2])


func _the_court() -> void:
	for x in [205.1, 213.1, 221.1, 229.1, 237.1, 245.1, 285.1, 293.1]:
		kit.put("landing", Vector3(x, LOW, 0))
	for x in [253.1, 261.1, 269.1, 277.1]:               # out here the lake comes right up behind him
		kit.put("landing", Vector3(x, LOW, 1.35), 0.0, Vector3(1, 1, 0.5))
	kit.put("court", Vector3(209.1 - 0.0, LOW, COURT_GATE.y - 1.4))
	kit.put("dwar", Vector3(COURT_GATE.x, LOW, COURT_GATE.y))
	for s in [-1.0, 1.0]:
		var d := FortKit.single("leaf_l" if s < 0.0 else "leaf_r")
		d.position = Vector3(COURT_GATE.x + s * 1.75, LOW, COURT_GATE.y + 0.4)
		add_child(d)
		_doors.append(d)
		_weights.append(HeavyDoor.hang(d, s > 0.0))
	kit.put("court", Vector3(225.1, LOW, COURT_GATE.y - 1.4))
	kit.put("court", Vector3(233.1, LOW, COURT_GATE.y - 1.4))
	kit.put("house_c", Vector3(201.0, LOW, -15.0))
	kit.put("house_a", Vector3(217.0, LOW + 1.0, -21.0))
	kit.put("pool", Vector3(225.6, LOW, -4.6))
	var w := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.68
	c.bottom_radius = 1.68
	c.height = 0.02
	w.mesh = c
	w.scale = Vector3(1.35, 1, 1)
	w.position = Vector3(225.6, LOW + 0.24, -4.6)
	w.material_override = flat_mat(Color(0.13, 0.20, 0.22), 0.15)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	kit.put("pots", Vector3(206.6, LOW, -3.6))
	kit.put("cot", Vector3(210.4, LOW, -4.4), 0.2)
	_put("neem1", 204.2, -5.4, LOW, Vector3.ONE * 0.8)
	_put("neem0", 231.4, -4.9, LOW, Vector3.ONE * 0.75)
	for x in [213.4, 220.8]:
		_fire(Vector3(x, LOW, -4.9), 0.7)
	_flags.append(banner(Vector3(213.0, LOW, -5.6), SideLevel.MUGHAL, 5.2))
	kit.put("pier", Vector3(238.4, LOW, -3.0))


func _the_terrace() -> void:
	for x in [253.1, 261.1, 269.1, 277.1]:
		kit.put("jrail", Vector3(x, LOW, -5.0), 0.0, Vector3(1, 0.72, 1))
	kit.put("baradari", Vector3(243.6, LOW, -7.4))
	kit.put("baradari", Vector3(287.4, LOW, -7.2))
	kit.put("kiosk", Vector3(296.8, LOW - 0.4, -9.0))
	for x in [251.4, 262.2, 273.0]:
		_fire(Vector3(x, LOW, -4.1), 0.8)
	_flags.append(banner(Vector3(256.4, LOW, -4.6), SideLevel.MUGHAL, 5.0))
	_flags.append(banner(Vector3(280.2, LOW, -4.6), SideLevel.MUGHAL, 5.0))
	kit.put("pots", Vector3(258.0, LOW, -4.3))
	kit.put("pots", Vector3(283.0, LOW, -4.4))
	# the lamps, waiting for dark
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 2.2)
	q.center_offset = Vector3(0, -0.264, 0)
	mm.mesh = q
	mm.instance_count = 130
	for i in mm.instance_count:
		var d := pow(randf(), 1.7)
		var z := lerpf(-22.0, -150.0, d)
		var x := 262.0 + randf_range(-1.0, 1.0) * (14.0 + 62.0 * d)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 1.9, d)), Vector3(x, WATER + 0.06, z)))
		mm.set_instance_custom_data(i, Color(randf(), d * 0.75 + randf() * 0.2, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	_lamps = ShaderMaterial.new()
	_lamps.shader = preload("res://shaders/lamps.gdshader")
	_lamps.render_priority = -20
	mi.material_override = _lamps
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.name = "Lamps"
	add_child(mi)


# ------------------------------------------------------------------ the men

func _people() -> void:
	band = WarBand.new()
	band.level = self
	add_child(band)
	band.command("amar", Vector2(8.4, -1.2))                       # Amar Singh, his son, goes first
	band.recruit("mewar", Vector2(4.6, -1.35))
	band.recruit("bhil", Vector2(3.2, -1.7))
	band.edge = 2.2
	band.limit = 11.6
	band.narrow = Vector2(-4.0, 48.0)
	for p in [[58.0, -3.6, "paidal"], [63.0, -2.4, "sipahi"], [77.0, -2.6, "paidal"], [79.4, -3.2, "paidal"], [84.0, -2.4, "sipahi"]]:
		band.rival(p[0], p[1], p[2])


func _fights() -> void:
	# the ghat
	for p in [[60.0, "minion"], [61.6, "minion"], [63.0, "soldier"], [64.2, "minion"], [70.6, "minion"], [74.0, "minion"], [75.4, "spear"], [77.0, "minion"],
			[78.8, "archer"], [80.4, "minion"], [82.0, "brute"], [83.6, "minion"], [85.0, "alam"]]:
		foe_later(p[1], p[0], y(p[0]))
	# the roofs
	for p in [[104.0, "minion"], [106.0, "minion"], [108.0, "spear"], [117.0, "minion"], [119.6, "soldier"], [121.4, "archer"], [129.4, "minion"],
			[138.8, "minion"], [140.6, "minion"], [142.4, "soldier"], [144.0, "minion"],
			[160.4, "minion"], [162.6, "spear"], [164.4, "minion"], [168.0, "archer"], [177.0, "minion"], [179.6, "brute"], [181.4, "minion"], [190.2, "archer"], [188.4, "soldier"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(50.0, func():
		band.narrow = Vector2(INF, INF)
		hud.objective("Up the ghat with your men."))
	trigger(114.0, func(): hud.objective("Over the roofs to the palace."))
	trigger(COURT.x + 2.2, _enter_court)
	trigger(ARENA.x + 4.0, _boss_start)
	checkpoint(16.6, DECK)
	checkpoint(39.0, DECK)
	checkpoint(57.6, 2.4)
	GroundHold.at(self, 66.5, -2.5, [["minion", "minion", "spear"], ["soldier", "minion", "archer", "minion"]])
	checkpoint(97.6, 8.4)
	checkpoint(126.6, 8.4)
	checkpoint(157.0, 9.0)
	checkpoint(186.2, 9.0)


func spawned(f: Foe3D) -> void:
	_keep_to(f)
	f.defeated.connect(_over_he_goes)
	if absf(f.global_position.x - AWNING.x) < 4.2 and not cut_rope:       # they take their rest in the shade
		f.set_physics_process(false)
		f._anim.play("idle")
		f.rotation.y = -PI * 0.5 * (1.0 if _under.size() % 2 == 0 else -1.0)
		_under.append(f)


## Struck down at the edge, he goes over it: nobody is left lying on thin air.
func _over_he_goes(f: Foe3D) -> void:
	if is_inf(f.ground.x) or f == boss:
		return
	var way := signf(f.velocity.x) if absf(f.velocity.x) > 0.2 else signf(f.global_position.x - hero.global_position.x)
	var edge := (f.ground.y if way > 0.0 else f.ground.x) + way * 0.35
	var left := absf(edge - f.global_position.x)
	if left < 2.1 and absf(edge) < 300.0:
		f.set_meta("over", way * (left + 1.1) / 0.5)
		f.velocity.y = maxf(f.velocity.y, 3.0)
		f.collision_mask = 0


## He fights on the boat or the roof he stands on.
func _keep_to(f: Foe3D) -> void:
	for g: Vector2 in FIRM:
		if f.global_position.x > g.x - 0.4 and f.global_position.x < g.y + 0.4:
			f.ground = Vector2(g.x + 0.35, g.y - 0.35)


func _foes(from: float, to: float) -> int:
	var n := 0
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.global_position.x > from and f.global_position.x < to:
			n += 1
	for p in _pending:
		if p[0] > from and p[0] < to:
			n += 1
	return n


func _block(x: float) -> void:
	var w := StaticBody3D.new()
	w.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 14, 4)
	cs.shape = sh
	w.add_child(cs)
	w.position = Vector3(x, y(x) + 6.0, 0)
	add_child(w)
	w.add_to_group("unseen")
	_walls.append(w)


func _unblock() -> void:
	for w in _walls:
		w.queue_free()
	_walls.clear()


func _look_from(p: Vector3) -> void:
	if _eye_at == null:
		_eye_at = Node3D.new()
		add_child(_eye_at)
	_eye_at.global_position = p
	cam.target = _eye_at


func _walk_path(pts: Array, pace := 3.4, clip := "jog") -> void:
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero._go(Hero3D.S.MOVE)
	var a := hero.global_position
	for b: Vector3 in pts:
		var secs := maxf(0.1, a.distance_to(b) / pace)
		var dir := (b - a).normalized()
		var t := 0.0
		while t < secs:
			var d := get_physics_process_delta_time()
			t += d
			hero.global_position = a.lerp(b, minf(1.0, t / secs))
			hero.rotation.y = lerp_angle(hero.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 9.0 * d))
			hero._play(clip, 0.2, pace / (3.4 if clip == "jog" else 1.9))
			await get_tree().physics_frame
		a = b


# ------------------------------------------------------------------ water

func _splash(at: Vector3, size := 1.0) -> void:
	at.y = WATER + 0.05
	var white := Combat3D._ramp(Color(0.97, 0.94, 0.86, 0.95), Color(0.85, 0.88, 0.88, 0))
	Combat3D._burst("drops%d" % int(size * 10.0), at, int(18 * size) + 6, 0.8, 0.07 * sqrt(size), Combat3D._mat_spark(), white, Vector2(1.8, 5.4 * sqrt(size)), Vector3.UP, 30.0)
	if size > 0.5:                              # and the sheet of water a man throws up
		Combat3D._burst("sheet%d" % int(size * 10.0), at, 14, 0.62, 0.42 * size, Combat3D._mat_smoke(), Combat3D._ramp(Color(0.95, 0.94, 0.88, 0.62), Color(0.9, 0.92, 0.92, 0)), Vector2(1.6, 4.2), Vector3.UP, 24.0, Vector3(0, -8.0, 0))
	var ring := Kumbhalgarh._glow(1.0, Color(0.96, 0.92, 0.82), 0.5)
	ring.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ring.axis = Vector3.AXIS_Y
	add_child(ring)
	ring.global_position = at
	ring.scale = Vector3.ONE * 0.4 * size
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.4, 1, 2.0) * size, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(ring.queue_free)


func _set_slide(k: float) -> void:
	slide = k
	_shore.position.x = k
	kit.position.x = k
	scenery.position.x = k
	_lake.set_shader_parameter("slide", k)
	_lake.set_shader_parameter("quay", Vector2(GHAT_X + k, 3.0))


func _drift(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for a in _afloat:
		var n: Node3D = a[0]
		if not is_instance_valid(n):
			continue
		n.position.y = 0.028 * sin(t * 1.15 + a[2]) - a[1]
		n.rotation = Vector3(0.010 * sin(t * 0.9 + a[2] * 1.7), 0, 0.007 * sin(t * 1.05 + a[2]))
	for h in _helms:
		var b: Node3D = h[3]
		var w: Warrior = h[0]
		var o: Node3D = h[2]
		if not is_instance_valid(w):
			continue
		var way := sin(t * 1.5 + h[4])
		o.position = Vector3(-5.5, 1.80, -1.75)
		o.rotation = Vector3(0, way * 0.15, 0.285 + 0.05 * cos(t * 1.5 + h[4]))
		w.global_position = b.global_position + Vector3(-3.55 + 0.05 * way, DECK, -1.75 + 0.42 + way * 0.10)
		w.rotation.y = 0.35 + way * 0.10
		if h[1]:
			h[1].left = o.global_transform * Vector3(1.05, 0.03, 0)
			h[1].right = o.global_transform * Vector3(1.45, 0.03, 0)
	for f in _fleet:
		var b: Node3D = f[0]
		b.position.x = move_toward(b.position.x, f[1] + 0.5 * sin(t * 0.4 + f[2]), 7.0 * delta)
		b.position.z = move_toward(b.position.z, f[2], 2.4 * delta)
		for c in f[3]:
			if is_instance_valid(c[0]) and c[0].carried:
				c[0].global_position = b.global_position + c[1]
	# the four hulls nearest the lens sit in the water
	var hulls: Array = [Vector4(_boat.position.x, 6.6, -0.6, 2.5)]
	if _raider:
		hulls.append(Vector4(_raider.position.x, 4.8, _raider.position.z - 0.45, 2.3))
	for f in _fleet:
		hulls.append(Vector4(f[0].position.x, 6.6, f[0].position.z - 0.6, 2.5))
	if hero.global_position.x > 9.0 and slide < 30.0:
		hulls = [hulls[0]]
		for n in _naya:
			hulls.append(Vector4(n.position.x + slide, 4.8, -0.45, 2.3))
	while hulls.size() < 4:
		hulls.append(Vector4(-900, 1, 0, 1))
	_lake.set_shader_parameter("hulls", PackedVector4Array(hulls.slice(0, 4)))
	var u := (0.33 - (0.06 + cam.global_position.x * 0.00022)) / 0.62 - 0.5
	_lake.set_shader_parameter("sun_dir", Vector3(u * 1500.0, 118.0, -850.0).normalized())


## Arrows that reach the water go into it.
func _watch_arrows() -> void:
	for s in _shafts:
		if is_instance_valid(s) and s.global_position.y < WATER:
			_splash(s.global_position, 0.25)
			s.queue_free()
	_shafts = _shafts.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())


## Whoever goes over the side is out of the fight; the hero is pulled out again.
func _over_the_side() -> void:
	var hx := hero.global_position.x
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		var fx := f.global_position.x
		if f.has_meta("over"):
			f.velocity.x = f.get_meta("over")
		if f.global_position.y < _road(fx) - 1.3 and _gap(fx).x >= 0.0:
			_gone(f)
	if _wet or hero.state == Hero3D.S.DEAD:
		return
	if is_instance_valid(_grip):
		return
	if hero.is_on_floor():
		_high = hero.global_position.y
		if not over_gap(hx):
			_safe = firm(hx, 1.1)
			_leap_by_himself(hx)
	elif _catches(hx):
		pass
	elif hero.global_position.y < _road(hx) - (1.0 if hx < GHAT_X else 1.9) and _gap(hx).x >= 0.0:
		_pulled_out(hx < GHAT_X)


var _grip: LedgeCatch
var _high := 0.0                 ## how high he has been since he stood
var caught := 0                  ## edges he has caught

## He jumped, and it was a hand's breadth too short: he has the edge.
func _catches(hx: float) -> bool:
	_high = maxf(_high, hero.global_position.y)
	var g := _gap(hx)
	var to := 0.0
	var at := Vector3.ZERO
	for i in FIRM.size() - 1:
		var a: float = FIRM[i].y
		var b: float = FIRM[i + 1].x
		if b - a > 6.0:                          # not a gap: another part of the town
			continue
		if hx > a and hx < b + 0.1 and hero.forward().x > 0.0:
			to = 1.0
			at = Vector3(b, _road(b), 0)
		elif hx > a - 0.1 and hx < b and hero.forward().x < 0.0:
			to = -1.0
			at = Vector3(a, _road(a), 0)
	if to == 0.0 or _high < _road(_safe) + 0.45 or (g.x < 0.0 and hero.global_position.y > at.y - 0.12):
		return false
	var lake := hx < GHAT_X
	if not LedgeCatch.near(hero, at, to, 0.95 if lake else 1.5):
		return false
	_grip = LedgeCatch.reach(hero, at, to, 1.25 if lake else 2.1)
	caught += int(_grip != null)
	return _grip != null


## Twice in the water at one gap is enough: from then on he jumps it himself
## when he is run at it.
func _leap_by_himself(hx: float) -> void:
	if _missed < 2 or hero.velocity.x < 1.5 or not (hero.state in [Hero3D.S.MOVE, Hero3D.S.ATTACK, Hero3D.S.HEAVY]):
		return
	for f: Vector2 in FIRM:
		if absf(f.y - _missed_at) < 0.1 and f.y - hx < 0.4 and f.y > hx:
			hero._go(Hero3D.S.MOVE)               # in the middle of a swing as well
			hero.velocity.x = maxf(hero.velocity.x, 4.6)
			hero._buf = "jump"
			hero._buf_t = 0.1


func _gone(f: Foe3D) -> void:
	var lake := f.global_position.x < GHAT_X
	overboard += 1
	if lake:
		_splash(f.global_position, 1.6)
		Audio.sfx("splash", 0.1, -3.0)
		if overboard <= 2:
			hud.toast("OVERBOARD!", 1.2)
	else:
		Audio.sfx("fall", 0.05, -8.0)
	f.hp = 0.0
	if f.state != Foe3D.S.DEAD:
		f.defeated.emit(f)
	f.remove_from_group("foe3d")
	f.queue_free()


func _pulled_out(lake: bool) -> void:
	_wet = true
	falls += 1
	for f: Vector2 in FIRM:                      # the end he ran off
		if f.y < hero.global_position.x + 0.3 and f.y > _safe - 0.2:
			_missed = _missed + 1 if f.y == _missed_at else 1
			_missed_at = f.y
	if lake:
		_splash(hero.global_position, 1.8)
		Audio.sfx("splash", 0.05, 0.0)
	else:
		Audio.sfx("fall", 0.05, -4.0)
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero._model.visible = false
	hero.hp = maxf(1.0, hero.hp - 8.0)
	hero.health_changed.emit(hero.hp, hero.MAX_HP)
	await wait(0.55)
	hero.global_position = Vector3(_safe, y(_safe) + 0.05, 0)
	hero.rotation.y = -PI * 0.5
	hero._model.visible = true
	hero._go(Hero3D.S.MOVE)
	hero._act("getup", 0.0, 1.5)
	hero._iframes = 2.0
	if _missed >= 2:
		hud.toast("He has the measure of it now. Run, and he will jump.", 2.4)
	else:
		hud.toast(("His men pull him out." if lake else "His men help him back up.") + "  JUMP at the edge.", 2.0)
	if lake:
		_splash(Vector3(_safe, 0, 1.9), 0.6)
	await wait(0.75)
	hero.set_physics_process(true)
	_wet = false


## True once for every cut he makes, as the blade comes down.
func _swung() -> bool:
	var on := hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]
	var p: float = hero._anim.current_animation_position if on else 0.0
	var hit := on and p >= 0.24 and _swing_was < 0.24
	_swing_was = p
	return hit


# ------------------------------------------------------------------ act 1: the crossing

func _crossing() -> void:
	_phase = "lake"
	_block(0.75)
	_block(12.35)
	await _until(4.0)
	hud.objective("Across the lake to the ghats of Udaipur.")
	await _volley(false)
	await _until(3.5)
	await _alongside(["minion", "minion", "soldier"])
	await _until(2.0)
	await _volley(true)
	await _until(3.0)
	await _alongside(["minion", "soldier", "minion"])
	await _until(1.5)
	await _volley(true)
	while slide > 0.0 or hero.state == Hero3D.S.DEAD:
		await get_tree().physics_frame
	_bump()


## Waits, but not while he is down.
func _until(secs: float) -> void:
	var t := 0.0
	while t < secs or hero.state == Hero3D.S.DEAD:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _volley(fire: bool) -> void:
	volleys += 1
	Audio.sfx("arrow_volley", 0.05, -4.0)
	hud.prompt("SHIELD UP!  HOLD BLOCK")
	Audio.sfx("warn", 0.03, -5.0)
	for w in band.men:
		if w.clash == null and not w.archer:
			w.pose("block", 0.0)
			w._anim.seek(0.2, true)
			w._holding = 2.6
	await wait(0.75)
	var n := 16
	for i in n:
		if hero.state == Hero3D.S.DEAD:
			break
		var at_him := i % 4 == 1
		var to := hero.global_position + Vector3(randf_range(-0.12, 0.12), 1.2, 0) if at_him else Vector3(randf_range(-7.0, 18.0), 0.6, [-6.0, -3.4, 2.9, 4.2, -1.9][i % 5])
		var from := Vector3(to.x + randf_range(25.0, 31.0), 13.0 + randf_range(-1.5, 2.0), to.z - randf_range(3.0, 7.0) * (0.15 if at_him else 1.0))
		var p := Projectile3D.fire(self, "arrow", from, Combat3D.ballistic(from, to, 27.0, 9.8), 9.0 if at_him else 5.0, null)
		p.overhead = true
		p.gravity = 9.8
		p.drag = 0.0
		if fire and i % 2 == 0:
			var f := FortKit.flame(0.34)
			p.add_child(f)
			f.position = Vector3(0, -0.12, -0.3)
			var g := Kumbhalgarh._glow(1.3, Color(1.0, 0.45, 0.12), 0.4)
			p.add_child(g)
		_shafts.append(p)
		await wait(0.075)
	await wait(1.3)
	hud.prompt("")


## A boat of the garrison comes up on the bow, and her men jump across.
func _alongside(kinds: Array) -> void:
	_raider = _float("naya", 46.0, -0.0)
	var mark := banner(Vector3.ZERO, SideLevel.MUGHAL, 1.0)
	var pole := get_child(get_child_count() - 2) as Node3D
	var cloth := get_child(get_child_count() - 1) as Node3D
	pole.queue_free()
	cloth.position = Vector3(0.62, 3.75, -2.2)
	cloth.scale = Vector3.ONE * 0.72
	cloth.reparent(_raider, false)
	mark.set_shader_parameter("phase", 2.0)
	_riders.clear()
	for i in kinds.size():
		var f := foe(kinds[i], _raider.position.x - 3.4 + i * 1.5, DECK)
		f.set_physics_process(false)
		f._anim.play("guard")
		_riders.append([f, -3.4 + i * 1.5])
	hud.objective("They are coming alongside. Throw them back!")
	var t := 0.0
	_view = "raid"
	_look_from(Vector3(hero.global_position.x + 1.5, DECK, 0))
	while _raider.position.x > 18.95:
		var d := get_physics_process_delta_time()
		t += d
		_raider.position.x = move_toward(_raider.position.x, 18.9, minf(9.0, 1.2 + (_raider.position.x - 18.9) * 1.1) * d)
		_eye_at.global_position.x = lerpf(_eye_at.global_position.x, 12.6, 1.3 * d)
		for r in _riders:
			if is_instance_valid(r[0]) and r[0].alive():
				r[0].global_position = Vector3(_raider.position.x + r[1], DECK, 0)
		await get_tree().physics_frame
	Audio.sfx("heavy", 0.05, -6.0)
	cam.shake(2.5)
	for i in _riders.size():
		if is_instance_valid(_riders[i][0]) and _riders[i][0].alive():       # an archer may have been quicker
			await _leap(_riders[i][0], 11.2 - 0.5 * (i % 2))
			if i == 0:
				cam.target = hero
				_view = ""
			await _until(1.1)
	cam.target = hero
	_view = ""
	_riders.clear()
	while _foes(-5.0, 15.0) > 0 or hero.state == Hero3D.S.DEAD:
		await get_tree().physics_frame
	band.settle()
	hud.objective("Across the lake to the ghats of Udaipur.")
	var gone := _raider
	var tw := create_tween()                    # she drops back past us, empty
	tw.tween_property(gone, "position", Vector3(8.0, 0, -5.9), 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(gone, "position", Vector3(-46.0, 0, -5.9), 10.0)
	tw.tween_callback(func():
		_afloat = _afloat.filter(func(a): return a[0] != gone)
		if _raider == gone:
			_raider = null
		gone.queue_free())


func _leap(f: Foe3D, to_x: float) -> void:
	f._anim.speed_scale = 1.0
	f._anim.play("leap" if f._anim.has_animation("leap") else "air", 0.1)
	Audio.sfx("jump", 0.1, -8.0)
	var a := f.global_position
	var t := 0.0
	while t < 0.72:
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / 0.72)
		f.global_position = Vector3(lerpf(a.x, to_x, k), DECK + 1.15 * sin(k * PI) + 0.02, 0)
		await get_tree().physics_frame
	Audio.sfx("land", 0.1, -6.0)
	f.velocity = Vector3.ZERO
	f._go(Foe3D.S.CHASE)
	f._cool = 0.7
	f.set_physics_process(true)
	_keep_to(f)
	f.ground = Vector2(1.2, 12.15)


## The bow meets the first of the boats across the landing.
func _bump() -> void:
	_phase = "boats"
	cam.shake(5.0)
	Audio.sfx("heavy", 0.03, -2.0)
	_splash(Vector3(13.6, 0, 1.4), 1.2)
	hud.caption("THE LANDING IS SHUT", "Boats are chained across it. Jump from deck to deck.", 1.4)
	_unblock()
	_block(0.75)
	band.limit = INF
	for p in [[18.4, "minion"], [21.0, "minion"], [22.4, "soldier"], [29.4, "minion"], [31.6, "soldier"], [33.4, "archer"], [40.0, "minion"], [41.8, "minion"], [43.6, "soldier"]]:
		foe_later(p[1], p[0], DECK)
	hud.objective("Over the boats. Mind the gaps: JUMP.")


func _cut_the_chain() -> void:
	cuts += 1
	var at := Vector3(CHAIN_X + 0.9, DECK + 0.85, -0.45)
	Combat3D.sparks(at, Vector3(0.4, 1, 0.4), 26, true)
	Audio.sfx("parry", 0.1, 0.0)
	cam.shake(3.0)
	Combat3D.hitstop(0.05)
	if cuts < 3:
		hud.toast(["It bites!", "Once more!"][cuts - 1], 1.0)
		return
	_phase = "landing"
	hud.prompt("")
	Audio.sfx("guard_break", 0.03, -2.0)
	var last := _chains[_chains.size() - 1]
	var tw := create_tween()
	tw.tween_property(last, "rotation:z", -1.2, 0.3)
	tw.parallel().tween_property(last, "position:y", -1.4, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _splash(Vector3(47.6, 0, -0.4), 1.2))
	hud.caption("THE CHAIN IS CUT", "The other boats come in to land.", 1.6)
	for i in _fleet.size():                     # they come in beside him, one behind the other
		_fleet[i][1] = [44.0, 41.0][i]
		_fleet[i][2] = [-6.6, -12.0][i]
	hud.objective("Ashore, and up the ghat.")
	await wait(3.4)
	for f in _fleet:
		for c in f[3]:
			var w: Warrior = c[0]
			if not is_instance_valid(w):
				continue
			w.carried = false
			w.foot = Vector2(49.4 + randf() * 0.8, w.global_position.z)
			w.halt()
			band.men.append(w)
			await wait(0.22)
	band.narrow = Vector2(INF, INF)
	band.following = true


# ------------------------------------------------------------------ act 3 and 4: the gate, and round it by the roofs

func _the_gate_is_barred() -> void:
	_phase = "gate"
	band.settle()
	band.following = false
	hud.prompt("")
	cinematic(true)
	_look_from(Vector3(GATE.x + 1.0, TOP, -2.0))
	_view = "gate"
	var with_him: Array[Warrior] = []
	var i := 0
	for w in band.men:
		if not is_instance_valid(w) or w.clash:
			continue
		if with_him.size() < 2 and w != band.leader and w.who in ["mewar", "bhil"] and not (w.archer and with_him.any(func(o): return o.archer)):
			with_him.append(w)
			w.go(Vector2(GATE.x + 5.0 + with_him.size(), -1.6), 4.0)
			continue
		_gaters.append(w)
		w.go(Vector2(GATE.x + [-0.7, 0.75, -1.9, 1.9, -2.9, 2.9, -3.8][i % 7], GATE.y + 0.9 + [0.0, 0.1, 0.5, 0.6, 1.2, 1.3, 1.7][i % 7]), 4.4)
		i += 1
	await _walk_path([Vector3(GATE.x - 0.4, TOP, -2.2)], 3.6)
	hero.rotation.y = 0.0
	hero._play("idle", 0.3)
	hud.caption("THE GATE IS BARRED", "Amar Singh and his men set about it. The roofs are the quicker way in.", 2.4)
	await wait(0.9)
	_hew()
	await wait(1.9)
	await _walk_path([Vector3(GATE.x + 3.4, TOP, 0)], 3.8)
	hero.rotation.y = -PI * 0.5
	hero.set_physics_process(true)
	cam.target = hero
	_view = ""
	var typed: Array[Warrior] = []
	typed.append_array(with_him)
	band.leader = null
	band.men = typed
	band.following = true
	cinematic(false)
	_phase = "roofs"
	_unblock()
	hud.objective("Up the stair, and over the roofs.")


## They take turns at the gate, out of step.
func _hew() -> void:
	for w in _gaters:
		w.halt()
		w.posed = true
		w.rotation.y = 0.0
	while _phase in ["gate", "roofs"] and hero.global_position.x < 112.0:
		for w in _gaters.slice(0, 2):
			if not is_instance_valid(w):
				continue
			w.yaw = 0.0
			w.act("cleave", 0.15, 1.0)
			await wait(0.42)
			if absf(hero.global_position.x - GATE.x) < 16.0:
				Audio.sfx("block", 0.2, -9.0)
				Combat3D.splinters(Vector3(w.foot.x, TOP + 1.4, GATE.y - 0.4), Vector3(0, 0.4, 1))
			await wait(0.5)
	for w in _gaters:
		if is_instance_valid(w):
			w.queue_free()
	_gaters.clear()


func _drop_the_awning() -> void:
	cut_rope = true
	hud.prompt("")
	Audio.sfx("branch", 0.05, -2.0)
	_rope.visible = false
	var m := _awning.material_override as ShaderMaterial
	var spots: Array = []
	for f in _under:
		if is_instance_valid(f) and f.alive():
			spots.append(Vector4(f.global_position.x - AWNING.x, 0.8, 1.62, 0))
			f.set_physics_process(true)
			f._stagger = 5.2
			f._go(Foe3D.S.STAGGER)
			f._act("hithead", 0.05, 0.16)
	while spots.size() < 4:
		spots.append(Vector4(50, 50, 0, 0))
	m.set_shader_parameter("men", PackedVector4Array(spots))
	var tw := create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("drop", k), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Combat3D.dust(Vector3(AWNING.x, LOW + 0.2, 1.2), 2.2)
	Audio.sfx("land", 0.05, -2.0)
	hud.toast("DOWN IT COMES! NOW, WHILE THEY ARE CAUGHT!", 2.2)


func _wake_the_court() -> void:
	for f in _under:
		if is_instance_valid(f) and f.alive() and not f.is_physics_processing():
			f.set_physics_process(true)
			f.state = Foe3D.S.CHASE
			f._cool = 0.6


func _awning_men(delta: float) -> void:
	if _under.is_empty():
		return
	var m := _awning.material_override as ShaderMaterial
	if not cut_rope:
		return
	var spots: PackedVector4Array = m.get_shader_parameter("men")
	for i in mini(_under.size(), 4):
		var f = _under[i]
		var up: bool = is_instance_valid(f) and f.alive() and f.state == Foe3D.S.STAGGER and f._stagger > 3.0
		if is_instance_valid(f):
			f._model.visible = not up or spots[i].z < 1.0
		spots[i].z = move_toward(spots[i].z, 1.62 if up else 0.12, 3.2 * delta)
	m.set_shader_parameter("men", spots)


# ------------------------------------------------------------------ act 5: the court

func _enter_court() -> void:
	if _phase == "court":
		return
	_phase = "court"
	_block(COURT.x + 0.4)
	_block(COURT.y)
	cam.bounds = Vector2(COURT.x + 6.0, COURT.y - 6.0)
	cp_pos = Vector3(COURT.x + 3.0, LOW + 0.1, 0)
	checkpoints.append(cp_pos)
	hud.caption("THE PALACE COURT", "Hold them until the gate gives.", 1.4)
	hud.objective("Hold the court.")
	for p in [[214.0, "minion"], [216.0, "minion"], [218.0, "soldier"], [221.0, "minion"], [224.0, "spear"]]:
		foe_later(p[1], p[0], LOW)
	await _until(5.0)
	var t := 0.0
	while _foes(COURT.x, COURT.y) > 2 and t < 26.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if fmod(t, 1.6) < get_physics_process_delta_time():        # blows on the far side of the gate
			Audio.sfx("heavy", 0.1, -8.0)
			cam.shake(1.2)
			Combat3D.dust(Vector3(COURT_GATE.x + randf_range(-1.2, 1.2), LOW + 2.6, COURT_GATE.y + 0.6), 0.6)
			for d in _weights:
				d.jolt(3.0)
	if _phase != "court":
		return
	_gate_goes_down()


func _gate_goes_down() -> void:
	_phase = "together"
	Audio.sfx("gate", 0.02, 1.0)
	Audio.sfx("guard_break", 0.0, -2.0)
	cam.shake(6.0)
	for k in 4:
		Combat3D.dust(Vector3(COURT_GATE.x + randf_range(-1.4, 1.4), LOW + randf_range(0.2, 2.0), COURT_GATE.y + 0.8), 2.2)
		Combat3D.splinters(Vector3(COURT_GATE.x, LOW + 1.5, COURT_GATE.y + 0.7), Vector3(randf_range(-0.5, 0.5), 0.5, 1))
	_weights[0].swing(-1.72, 5.0)                 # in toward us: the blows came from outside
	_weights[1].swing(1.72, 4.1)
	hud.caption("THE GATE IS DOWN", "Amar Singh is through, and the men with him.", 1.6)
	var first := true
	for i in 4:                                 # few against many: his son goes first
		var w := Warrior.enlist(self, ["amar", "mewar", "punja" if MewarCampaign.won("hills") else "mewar", "bhama"][i],
			Vector2(COURT_GATE.x + [0.0, -0.8, 0.8, -0.3][i], COURT_GATE.y - 2.4 - i * 0.9), 1.0, i < 3)
		_come_through(w)
		if first:
			band.leader = w
			w._model.scale = Vector3.ONE * 1.04
			first = false
	band.may_help = true
	band.following = true
	for p in [[225.6, "minion"], [226.4, "minion"], [234.0, "minion"], [227.0, "minion"], [228.4, "minion"], [230.0, "soldier"], [231.4, "minion"], [232.6, "minion"], [229.2, "soldier"], [233.6, "brute"]]:
		foe_later(p[1], p[0], LOW)
	hud.objective("Clear the court together.")


## Under the arch first, and only then to his place: not across the leaves and the wall.
func _come_through(w: Warrior) -> void:
	w.go(Vector2(w.foot.x, COURT_GATE.y + 2.9), 5.0)
	await w.arrived
	if is_instance_valid(w) and not w.fallen:
		band.men.append(w)


## Act 6. One man has got away with a torch. When it is over Pratap is back in the court.
func _after_the_court() -> void:
	_phase = "chase"
	band.settle()
	_unblock()
	hud.prompt("")
	cinematic(true)
	bind_wounds()
	await wait(0.6)
	hud.caption("A MAN WITH A TORCH", "The garrison would sooner burn the city than give it back.\nOne of them has got up on the roofs, and there is straw on every other one.\nGAMEPLAY - FICTIONAL", 3.2)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(hud.fade, "color:a", 1.0, 0.6)
	await tw.finished
	band.following = false
	band.may_help = false
	cam.bounds = Vector2(-INF, INF)
	var waiting := _triggers                    # these are for the terrace: he only seems to pass them
	_triggers = []
	_far_shore(430.0)
	chase.open()
	Audio.play_music("ghati")
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.7)
	await wait(1.3)
	cinematic(false)
	chase.go()
	await chase.over
	cinematic(true)
	hud.objective("")
	await wait(0.5)
	hud.caption("NOT ONE ROOF BURNED" if chase.burning == 0 else ("ONE ROOF ON FIRE" if chase.burning == 1 else "%d ROOFS ON FIRE" % chase.burning),
		"The man goes down on his knees. Pratap lets him go home." if chase.burning == 0 else "The people are up there already with water.\nThe man goes down on his knees. Pratap lets him go home.", 3.0)
	await wait(3.4)
	tw = create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.8)
	await tw.finished
	chase.close()
	_far_shore(0.0)
	var x := COURT.y - 3.0
	hero.global_position = Vector3(x, LOW + 0.05, 0)
	hero.velocity = Vector3.ZERO
	hero.rotation.y = -PI * 0.5
	hero._go(Hero3D.S.MOVE)
	_safe = x
	cp_pos = hero.global_position
	cam._x = x + 1.5
	_triggers = waiting
	band.regroup(x)
	band.following = true
	band.may_help = true
	Audio.play_music("sanjh")
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.7)
	cinematic(false)
	_to_the_terrace()


## The painted shore and the city in the water move along with the chase.
func _far_shore(by: float) -> void:
	_shore.position.x = by
	_lake.set_shader_parameter("slide", by)
	_lake.set_shader_parameter("quay", Vector2(GHAT_X + by, 3.0))


func _to_the_terrace() -> void:
	_phase = "through"
	band.settle()
	_unblock()
	cam.bounds = Vector2(-INF, INF)
	hud.objective("Through the arch to the lake terrace.")
	bind_wounds()
	_enter_terrace()


# ------------------------------------------------------------------ act 6: the Faujdar

func _enter_terrace() -> void:
	if boss:
		return
	boss = foe("captain", 268.0, LOW, -1.0, "The Faujdar")
	_hold_back(boss, ARENA.x + 16.0)
	boss._model.scale = Vector3.ONE * 1.06
	for mi in boss._model.find_children("*_twin_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = false
	boss.max_hp = 640.0              # by now he fights with what the others left him (Gear, WarPrizes)
	boss.hp = 640.0
	boss.damage = 13.8
	boss.speed = 2.6
	boss.telegraph *= 1.12
	boss.poise = 0.78
	boss.guards = 5                   # a broad shield: light cuts ring on it until a heavy one breaks through
	boss.turning = 299.0
	boss.strings = [
		[["slash"], ["backcut", "slash"], ["cleave"], ["slash", "backcut"], ["slash~"]],
		[["slash", "backcut", "slash"], ["backcut", "cleave"], ["slash~", "backcut", "slash"], ["backcut", "slash", "backcut", "cleave"]]]
	boss.turned.connect(_second_blade)
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("The shield is always there. Hold ATTACK for a heavy cut, or turn his blow with BLOCK.", 3.0))
	for p in [[279.5, -3.4, "sipahi"], [281.0, -4.6, "paidal"], [282.6, -3.5, "sipahi"], [284.2, -4.2, "paidal"], [285.6, -3.3, "sipahi"], [287.0, -4.4, "paidal"]]:
		garrison.append(Warrior.enlist(self, p[2], Vector2(p[0], p[1]), -1.0))


func _boss_start() -> void:
	if Champion.bars(self, _boss_start):          # his guard stands before him
		return
	if _phase in ["boss", "won"]:
		return
	_enter_terrace()
	_phase = "boss"
	band.may_help = false             # the duel is his alone
	band.limit = ARENA.x + 1.0
	band.back = 1.5
	_unblock()
	_block(ARENA.x)
	_block(ARENA.y)
	cp_pos = Vector3(ARENA.x + 3.0, LOW + 0.2, 0)
	checkpoints.append(cp_pos)
	cam.bounds = Vector2(ARENA.x + 7.0, ARENA.y - 7.0)
	hud.show_boss(boss)
	_let_loose(boss)
	boss.state = Foe3D.S.CHASE
	hud.caption("THE FAUJDAR OF UDAIPUR", "The last commander. He stands behind a great steel shield.\nLight cuts ring on it. A HEAVY cut opens him, and so does a blow turned aside.", 2.8)
	_titled = 3.8
	hud.objective("Defeat the Faujdar.")
	Audio.play_music("duel")
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.alive():
			f.queue_free()
	_pending.clear()


## Half beaten, he throws the shield away and draws a second sword.
func _second_blade() -> void:
	boss.hold_off = 1.7
	boss.guards = 1
	boss.speed = 3.3
	boss.telegraph = maxf(0.40, boss.telegraph * 0.86)
	var side := signf(boss.global_position.x - hero.global_position.x + 0.01)
	var x := clampf(boss.global_position.x + side * 1.6, ARENA.x + 2.0, ARENA.y - 2.0)
	_shield = WarPrize.drop(self, boss, "faujdar_dhal", Vector3(x, LOW, -1.15))
	for mi in boss._model.find_children("*_twin_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = true
	Audio.sfx("swing_heavy", 0.05, -3.0)
	hud.toast("HE THROWS DOWN HIS SHIELD, AND DRAWS A SECOND SWORD", 2.6)
	var tw := create_tween()
	tw.tween_method(_daylight, _day, 0.66, 10.0)


func _boss_down() -> void:
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("THE FAUJDAR IS BEATEN", 2.6)
	hud.prompt("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("mewar")
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y + 4.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	await wait(1.3)
	await claim("faujdar_dhal", boss, _shield)
	await wait(0.4)
	await _let_them_go()
	await _light_the_lamps()
	complete("UDAIPUR", "Mewar lost Gogunda and Udaipur after Haldighati, and in his later years Pratap held them again. When, and how, the writers do not agree.\n\nThe crossing, the roofs, the man with the torch and the Faujdar are invented. Chittor, where his family had ruled, he never won back.")


## GAMEPLAY - FICTIONAL. The garrison gives up its swords and is let go.
func _let_them_go() -> void:
	cinematic(true)
	hero.rotation.y = -PI * 0.5
	band.limit = INF
	band.back = 0.0
	var x := minf(hero.global_position.x, ARENA.y - 9.0)
	for i in garrison.size():
		garrison[i].foot.x = minf(garrison[i].foot.x, x + 11.0 + i)
		garrison[i].go(Vector2(hero.global_position.x + 2.4 + i * 1.2, -1.0 - (i % 2) * 1.1), 3.4)
	var t := 0.0
	while t < 3.5 and garrison.any(func(w): return w.moving()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	for w in garrison:
		w.face(-1.0)
	await wait(0.3)
	for w in garrison:
		w.lay_down_sword()
		await wait(0.14)
	hud.caption("THE LAST GARRISON", "They leave their swords, and he lets them go.", 2.2)
	await wait(1.9)
	for w in garrison:                               # and away, unarmed
		w.rest = "idle"
		w.go(Vector2(ARENA.y + 22.0, w.foot.y), Warrior.WALK * 1.25)
		await wait(0.12)
	await wait(1.3)


func _light_the_lamps() -> void:
	_view = "lamps"
	Audio.play_music("sanjh")
	var x := clampf(hero.global_position.x, ARENA.x + 9.0, ARENA.y - 9.0)
	_look_from(Vector3(x, LOW, -1.4))
	band.following = false
	for i in band.men.size():                       # they come to the water's edge
		if band.men[i].clash == null:
			band.men[i].go(Vector2(x + [-2.8, 2.6, -4.6, 4.4, -6.2, 6.0, -7.6, 7.6][i % 8], [-4.1, -4.3, -3.7, -3.9, -4.3, -3.6, -3.9, -4.2][i % 8]), 3.0)
	var tw := create_tween()
	tw.tween_method(_daylight, _day, 1.0, 6.0)
	await _walk_path([Vector3(x - 0.2, LOW, -1.6), Vector3(x, LOW, -4.0)], 2.2, "walk")
	hero.rotation.y = 0.0
	hero._play("idle", 0.4)
	for w in band.men:
		w.halt()
		w.posed = true
		w.rest = "idle"
		w.play("idle")
		w.yaw = randf_range(-0.12, 0.12)
	var l := get_node("Lamps") as Node3D
	l.visible = true
	var lt := create_tween()
	lt.tween_method(func(k: float): _lamps.set_shader_parameter("lit", k), 0.0, 1.0, 6.5)
	Audio.sfx("checkpoint", 0.0, -8.0)
	var ft := create_tween()
	ft.tween_method(func(k: float):
		for m in _flags:
			SideLevel.turn_flag(m, k), 0.0, 1.0, 2.5)
	await wait(1.6)
	hud.caption("EVENING, UDAIPUR", "His father, Udai Singh, founded this city.\nThat night the people set lamps on the lake.\nGAMEPLAY - FICTIONAL", 4.4)
	await wait(6.4)


func kept() -> Array[String]:
	return ["overboard"]


func act() -> String:
	match _phase:
		"boats":
			return "boats"
		"landing", "gate":
			return "ghat"
		"roofs":
			return "roofs"
		"court", "together":
			return "court"
		"chase":
			return "chase"
		"boss":
			return "duel"
	return ""


func deed_done() -> bool:
	return overboard >= 4


# ------------------------------------------------------------------ running it

func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("wind")
	Audio.near_river(0.35)
	cam.distance = 10.5
	cam.lead = 2.0
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	cinematic(true)
	Audio.play_music("sanjh")
	cam.open_on(hero, Vector3(0.70, 1.60, 2.6), Vector3(0.30, 1.42, 0))
	hud.caption("GOGUNDA AND UDAIPUR", "After Kumbhalgarh. Late in the day.\nGogunda is his again. One garrison still sits in Udaipur, his father's city,\nand the way in is across the lake.", 3.8)
	await wait(4.4)
	cinematic(false)
	band.following = true
	hud.objective("Across the lake to the ghats of Udaipur.")
	_crossing()


## Test shortcut (start_at, or SIDE_START=boats|ghat|roofs|awning|court|chase|duel).
func _skip_to(to: String) -> void:
	Audio.play_music("sanjh")
	var x: float = {"boats": 8.0, "ghat": 50.6, "roofs": 97.8, "awning": 126.8, "court": 186.6, "chase": 230.0, "duel": ARENA.x - 4.0}.get(to, 6.0)
	if to in ["boats", "ghat", "roofs"]:
		x = at(x)
	for t in _triggers:
		if t[0] < x:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 3.0)
	for r in band._rivals:
		if r[0] < x + 4.0:
			r[4] = true
	_set_slide(0.0)
	band.narrow = Vector2(-4.0, 48.0)
	band.edge = -INF if to != "boats" else 2.2
	band.limit = INF
	band.following = true
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	cp_pos = hero.global_position
	_safe = x
	cam._x = x + 2.0
	if to == "boats":
		_bump()
		_pending = _pending.filter(func(p): return p[0] > x + 3.0)
		return
	_phase = {"ghat": "landing", "roofs": "roofs", "awning": "roofs", "court": "roofs", "duel": "through"}.get(to, "landing")
	if to == "ghat":
		for f in _fleet:
			for c in f[3]:
				c[0].carried = false
				band.men.append(c[0])
	elif to in ["roofs", "awning", "court"]:
		for w in [band.leader]:
			band.men.erase(w)
			w.queue_free()
		band.leader = null
	else:
		for m in ["mewar", "bhama", "mewar"]:
			band.recruit(m, Vector2(x - 2.0, -2.0))
		_doors[0].rotation.y = -1.72
		_doors[1].rotation.y = 1.72
		_pending.clear()
		if to != "chase":
			_enter_terrace()
	for i in band.men.size():
		band.men[i].foot = band._spot(i, x)
		band.men[i].halt()
	_daylight(_light_for(x))
	if to == "chase":
		_after_the_court()


func tick(delta: float) -> void:
	if hero == null:
		return
	_by_firelight(delta)
	var hx := hero.global_position.x
	if boss == null and _phase != "intro":
		var want := _light_for(hx)
		if want > _day + 0.002:
			_daylight(move_toward(_day, want, 0.05 * delta))
	match _phase:
		"boats":
			band.edge = maxf(band.edge, 2.2 if hx < 14.0 else -INF)
			if hx > 37.8 and _foes(14.0, 48.0) == 0 and _riders.is_empty():
				band.settle()
				if hud._prompt.text == "":
					hud.prompt("ATTACK: CUT THE CHAIN" if absf(hx - CHAIN_X) < 1.5 else ("TO THE CHAIN  »" if hx < CHAIN_X else "«  TO THE CHAIN"))
				elif hud._prompt.text.contains("TO THE CHAIN") and absf(hx - CHAIN_X) < 1.5:
					hud.prompt("ATTACK: CUT THE CHAIN")
			hero.global_position.x = minf(hx, 45.9)
		"landing":
			hero.global_position.x = minf(hx, GATE.x + 6.8)
			if hx > 74.0 and _foes(50.0, 92.0) == 0:
				band.settle()
				if hx > GATE.x - 5.0 and band.in_fight() == 0 and hero.state == Hero3D.S.MOVE and hero.is_on_floor():
					_the_gate_is_barred()
		"roofs":
			if not cut_rope and not _under.is_empty():
				var live: bool = _under.any(func(f): return is_instance_valid(f) and f.alive())
				if live and absf(hx - ROPE_X) < 1.9 and _foes(125.0, 133.6) == 0:
					if hud._prompt.text == "":
						hud.prompt("ATTACK: CUT THE ROPE")
				elif hud._prompt.text == "ATTACK: CUT THE ROPE":
					hud.prompt("")
				if hx > 134.4:
					_wake_the_court()
		"together":
			if _foes(COURT.x, COURT.y) == 0:
				_after_the_court()


func on_respawn() -> void:
	hud.prompt("")
	_wet = false
	hero._model.visible = true
	_safe = cp_pos.x
	if _phase == "chase":
		chase.again()
		return
	band.regroup(cp_pos.x)
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()


func _physics_process(d: float) -> void:
	if cam == null or hero == null:
		return
	_titled -= d
	_drift(d)
	_watch_arrows()
	_over_the_side()
	_awning_men(d)
	if _phase == "lake" and hero.state != Hero3D.S.DEAD:
		# she holds back a little while there is fighting on deck
		var pace := 2.3 if _foes(-5.0, 15.0) == 0 else 1.0
		var least := 0.0 if volleys >= 3 else 13.0
		if slide > least:
			_set_slide(maxf(least, slide - pace * smoothstep(-1.0, 9.0, slide) * d))
	if hero.input_enabled and _swung():
		if _phase == "boats" and hud._prompt.text == "ATTACK: CUT THE CHAIN" and absf(hero.global_position.x - CHAIN_X) < 1.7:
			_cut_the_chain()
		elif hud._prompt.text == "ATTACK: CUT THE ROPE" and not cut_rope:
			_drop_the_awning()
	cam.focus = null if hero.state == Hero3D.S.DEAD or _view != "" or _titled > 0.0 or _phase in ["gate", "chase"] else hero._nearest_foe(4.5)
	var close := cam.focus != null
	var set_: Array = [6.9 if close else 9.4, 2.4, 1.45 if close else 1.9, 2.2]       # distance, height, aim, lead
	if _view == "gate":
		set_ = [11.5, 2.5, 2.7, 0.0]
	elif _view == "raid":
		set_ = [13.6, 2.9, 1.7, 0.0]
	elif _view == "lamps":
		set_ = [11.6, 2.9, 2.35, 0.0]
	elif _phase in ["intro", "lake"]:
		set_ = [7.6 if close else 10.6, 2.5, 1.5 if close else 2.0, 1.6]
	elif _phase == "roofs":
		set_ = [7.2 if close else 9.8, 2.8, 1.45 if close else 1.9, 2.6]
	elif _phase == "chase":
		set_ = [11.0, 2.9, 1.7, 3.4]
	elif _phase in ["court", "together"]:
		set_ = [7.6 if close else 10.2, 2.5, 1.5 if close else 2.1, 1.6]
	elif _phase in ["boss", "won"]:
		set_ = [7.2 if close else 9.4, 2.35, 1.72 if close else 1.95, 1.6]
	var k := 0.05 if _view == "" else 0.03
	cam.distance = lerpf(cam.distance, set_[0], k)
	cam.height = lerpf(cam.height, set_[1], k)
	cam.look_up = lerpf(cam.look_up, set_[2], k)
	cam.lead = lerpf(cam.lead, set_[3], k)


func _exit_tree() -> void:
	super()
	FortKit.material().set_shader_parameter("tint", Color.WHITE)
	FortKit.material().set_shader_parameter("sat", 0.72)
