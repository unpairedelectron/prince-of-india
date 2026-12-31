class_name Kumbhalgarh
extends SideLevel
## KUMBHALGARH, after Dewair. The fourth chapter: a night, and the morning after.
##   Act 1 "Under the Wall": with Bhamashah and a few men along the foot of the
##          great wall, past the watch, and up it on ladders under falling stones.
##   Act 2 "The Wall": along the wall walk, above the cloud, to the main gate.
##   Act 3 "The Gate": unbar it from inside; Amar Singh brings in the rest.
##          Then up the hill on the garrison's own elephant (ElephantRoad).
##   Act 4 "The Guns": up the road under the fort's guns, take them, and turn
##          one on the palace gate.
##   Act 5 Abdullah Khan on the terrace, as the sun comes up; then the great lamp.
## GAMEPLAY - FICTIONAL: the climb, the guns, the duel and its outcome. Sources
## differ on when and how the fort was won back (HISTORICAL_REFERENCES.md).

const TOP := 13.0                ## the wall, ground to parapet
const WALL_Z := -8.5
const FAR_WALL := Vector2(-21.0, -4.2)   ## the first stretch stands back, across a dry ditch: z, and its foot
const CORNER_X := 29.0
const WALL_FOOT := 2.9
const LADDER_X := 47.6           ## at a gap in the parapet
const WALK := Vector2(118.0, 270.0)
const YARD := Vector2(330.0, 386.0)
const GATE_X := 354.0
const GATE_Z := -8.6
const YARD_Y := 24.0
const ROAD := Vector2(386.0, 446.0)
const HIGH := 36.0               ## the battery, and the palace terrace
const GUN_X := 461.0
const PALACE_GATE := 487.0
const ARENA := Vector2(496.0, 530.0)
const LAMP_X := 510.0
const EDGE_Z := -6.6             ## where the terrace ends and the sky begins
const LOG_RUN := Vector2(164.0, 213.0)

## Debug builds and tests can start at "climb", "wall", "gate", "elephant", "guns", "gun" or "duel".
static var start_at := ""

var foot := PackedVector2Array([Vector2(-36, 0.0), Vector2(0, 0.2), Vector2(14, 1.0), Vector2(30, 2.6), Vector2(38, 3.0), Vector2(84, 3.0)])
var walk := PackedVector2Array([Vector2(118, 16), Vector2(135, 16), Vector2(141, 19), Vector2(167, 19), Vector2(173, 22), Vector2(191, 22),
	Vector2(197, 25), Vector2(215, 25), Vector2(221, 28), Vector2(278, 28)])
var road := PackedVector2Array([Vector2(322, YARD_Y), Vector2(386, YARD_Y), Vector2(402, 27.0), Vector2(410, 27.6), Vector2(428, 32.0), Vector2(434, 32.4),
	Vector2(446, HIGH), Vector2(580, HIGH)])
var profile := PackedVector2Array()
var band: WarBand
var mount_road: ElephantRoad
var kit: FortKit
var boss: Foe3D
var hold: ClimbHold              ## the hero on the ladder
var garrison: Array[Warrior] = []
var stoners: Array[Warrior] = []  ## men on the parapet with stones
var rollers: Array[Warrior] = []  ## men at the head of the stairs with burning logs
var woken := false               ## the watch gave the alarm
var climbed := 0.0
var _on := 0.0                   ## 0..1: from the ground on to the rungs
var _on_from: Array = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
var _grip := 0
var slips := 0                   ## times he fell from the ladder: each makes the next climb kinder
var shots := 0                   ## our gun: fired, and how many struck the gate
var struck := 0
var _phase := "intro"
var _ropes: Array = []           ## [ladder transform, Warrior or null, his ClimbHold, how high]
var _stones: Array = []          ## [node, velocity, spin, done]
var _stone_t := 1.0
var _slip := 0.0
var _aside_t := 0.0
var _logs: Array = []            ## [node, x, speed, struck him]
var _log_t := 0.6
var _shot_t := 3.0
var _guns: Array[Node3D] = []
var _aim := 0.0
var _aim_t := 0.0
var _reload := 0.0
var _dots: Array[MeshInstance3D] = []
var _mark: Sprite3D
var _palace_doors: Array = []
var _grips: Array = []            ## his hands and his son's, while they work at the gate
var _palace_weights: Array[HeavyDoor] = []
var _leaves: Array = []
var _weights: Array[HeavyDoor] = []
var _beam: Node3D
var _beam_down := Vector3(GATE_X - 2.5, YARD_Y + 0.17, GATE_Z + 3.0)      ## where it is thrown down, clear of the way in
var _walls: Array = []
var _flags: Array[ShaderMaterial] = []
var _strips: Array = []          ## [material, night haze, dawn haze, night tint, dawn tint]
var _mists: Array = []
var _paved: Array[StandardMaterial3D] = []
var _land: Node3D                ## the far country: it keeps its height against the lens
var _fires: Array[Vector3] = []
var _lantern: OmniLight3D
var _lamp_fire: Array = []
var _eye_at: Node3D
var _view := ""
var _day := 0.0
var _titled := 0.0
var _said_ms := -20000
var _told_fast := false


func build() -> void:
	level_id = "kumbhalgarh"
	motes = Color(1.0, 0.72, 0.34, 0.5)
	hero_id = "pratap"
	captain_model = "abdulla"
	photographed(Scenery.AUTUMN)
	build_environment(Color("2b426c"), load("res://assets/env/photo2/sky_night.jpg"))
	sky.set_shader_parameter("tex2", load("res://assets/env/photo2/sky_dawn.jpg"))
	sky.set_shader_parameter("span", 0.46)
	sky.set_shader_parameter("cut", Vector4(-0.445, 1.43, 0.70, 0.005))      # the moon round, and out from behind his bars
	ground_tint = Color(0.64, 0.71, 0.82)
	meadow = 0.7
	near_shade = 0.40
	scenery.leaf_tint = Color(0.36, 0.52, 0.46)
	scenery.grass_tint = Color(0.38, 0.52, 0.46)
	scenery.rock_tint = Color(0.60, 0.66, 0.78)
	profile.append_array(foot)
	profile.append_array(walk)
	profile.append_array(road)
	profile.append_array(ElephantRoad.line())
	ground(foot)
	footing(walk)
	ground(road)
	ground(ElephantRoad.line())
	kit = FortKit.new()
	add_child(kit)
	seed(1583)
	_far_country()
	_under_the_wall()
	_wall_walk()
	_gate_yard()
	_hill_road()
	_terrace()
	mount_road = ElephantRoad.plan(self)
	scenery.flush()
	kit.flush()
	randomize()
	_people()
	_fights()
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.56, 0.24)
	_lantern.omni_range = 9.0
	_lantern.omni_attenuation = 1.3
	_lantern.light_energy = 0.0
	add_child(_lantern)
	cp_pos = Vector3(-8, 0.4, 0)
	_daylight(0.0)


func y(x: float) -> float:
	return height_at(profile, x)


func ground_y(p: PackedVector2Array, x: float, z: float) -> float:
	if x > ElephantRoad.FROM - 15.0:
		return ElephantRoad.side(self, x, z)
	var h := super(p, x, z)
	if x < 100.0:                    # the ditch, then level ground at the foot of the wall
		var ditch := FAR_WALL.y + 0.5 * sin(x * 0.35)
		return lerpf(lerpf(h, height_at(p, x), smoothstep(-16.0, -10.0, z)), ditch, smoothstep(-4.4, -13.0, z) * smoothstep(CORNER_X + 2.0, CORNER_X - 8.0, x))
	var flat := lerpf(h, height_at(p, x), smoothstep(-24.0, -13.0, z))
	# the hill falls away behind the road, and more steeply behind the terrace
	var lip := lerpf(-19.0, EDGE_Z - 0.6, smoothstep(ROAD.y - 6.0, ROAD.y + 6.0, x))
	return flat - smoothstep(lip, lip - 9.0, z) * 26.0 * smoothstep(384.0, 398.0, x)


func ground_at(x: float, z: float) -> float:
	if x < 100.0 and z < WALL_Z - 0.2:
		return WALL_FOOT + TOP + 0.38
	if x > WALK.x - 4.0 and x < WALK.y + 12.0:
		return y(x)
	return ground_y(road if x > 300.0 else foot, x, z)


# ------------------------------------------------------------------ night and morning

## 0 = deep night, 0.5 = the grey before sunrise, 1 = the sun on the cloud.
func _daylight(k: float) -> void:
	_day = k
	var grey := smoothstep(0.12, 0.55, k)
	var gold := smoothstep(0.55, 1.0, k)
	Scenery.light(Color(0.30, 0.42, 0.64).lerp(Color(0.56, 0.66, 0.84), grey).lerp(Color(1.12, 1.0, 0.86), gold))
	var haze := Color("2b426c").lerp(Color("7088ae"), grey).lerp(Color("eec09a"), gold)
	env.background_color = haze
	env.fog_light_color = haze
	fog = lerpf(0.0062, 0.0040, k)
	env.ambient_light_color = Color("6f8cc4").lerp(Color("93a5cc"), grey).lerp(Color("b6aebd"), gold)
	env.ambient_light_energy = lerpf(lerpf(1.02, 1.08, grey), 0.80, gold)
	if k < 0.5:                      # the moon, from the left
		sun.look_at_from_position(Vector3.ZERO, Vector3(0.70, -0.62, -0.06))
		sun.light_color = Color("b4cdfa")
		sun.light_energy = lerpf(1.02, 0.18, smoothstep(0.15, 0.5, k))
	else:                            # the sun, from the right
		sun.look_at_from_position(Vector3.ZERO, Vector3(-0.78, -0.40, -0.22))
		sun.light_color = Color("ffb487").lerp(Color("ffdcae"), gold)
		sun.light_energy = lerpf(0.18, 1.55, smoothstep(0.5, 0.95, k))
	sky.set_shader_parameter("turn", smoothstep(0.30, 0.85, k))
	sky.set_shader_parameter("tint", Color(0.92, 0.96, 1.0).lerp(Color(0.70, 0.78, 0.94), grey).lerp(Color(1.06, 0.98, 0.92), gold))
	FortKit.material().set_shader_parameter("tint", Color(0.62, 0.74, 0.87).lerp(Color(0.80, 0.86, 1.0), grey).lerp(Color.WHITE, gold))
	FortKit.material().set_shader_parameter("sat", lerpf(0.34, 0.72, gold))
	for m in _paved:
		m.albedo_color = Color(0.44, 0.47, 0.56).lerp(Color(0.52, 0.54, 0.62), grey).lerp(Color(0.56, 0.57, 0.55), gold)
	for s in _strips:
		var m := s[0] as ShaderMaterial
		m.set_shader_parameter("haze", (s[1] as Color).lerp(Color("7f97bb"), grey).lerp(s[2], gold))
		m.set_shader_parameter("tint", (s[3] as Color).lerp((s[3] as Color).lerp(Color.WHITE, 0.45), grey).lerp(s[4], gold))
		m.set_shader_parameter("glow", 1.0 - gold)
	for m in _mists:
		(m as ShaderMaterial).set_shader_parameter("color", Color("5f7cab").lerp(Color("93a8c8"), grey).lerp(Color("f3d6bb"), gold))


func _light_for(x: float) -> float:
	if x > ElephantRoad.FROM - 15.0:
		return 0.15
	if x > ARENA.x - 6.0:
		return 0.60
	return smoothstep(200.0, 262.0, x) * 0.14 + smoothstep(YARD.y, PALACE_GATE, x) * 0.40


func _fire(p: Vector3, size := 0.85, basket := true) -> Node3D:
	if basket:
		kit.put("brazier", p)
	var f := FortKit.flame(size)
	f.position = p + Vector3(0, 1.0 if basket else 0.0, 0)
	add_child(f)
	var g := _glow(size * 3.6, Color(1.0, 0.42, 0.12), 0.34)
	g.position = f.position + Vector3(0, size * 0.4, 0.05)
	add_child(g)
	_fires.append(f.position + Vector3(0, 0.6, 0.9))
	return f


static var _halo: GradientTexture2D

static func halo() -> GradientTexture2D:
	if _halo == null:
		_halo = GradientTexture2D.new()
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 64
		_halo.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.35, Color(1, 1, 1, 0.34))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_halo.gradient = g
	return _halo


static func _glow(size: float, c: Color, a: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = halo()
	s.pixel_size = size / 64.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.modulate = Color(c, a)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## One real light follows him from fire to fire: enough for faces, cheap enough for a phone.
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
		want = (1.65 + 0.22 * sin(Time.get_ticks_msec() * 0.011) + 0.13 * sin(Time.get_ticks_msec() * 0.027)) * (1.0 - 0.75 * smoothstep(0.55, 1.0, _day))
	_lantern.light_energy = move_toward(_lantern.light_energy, want, 3.0 * delta)


# ------------------------------------------------------------------ the country

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, night: Color, dawn: Color, dark: Color, bright: Color, mh := 0.3) -> ShaderMaterial:
	var s := scenery.strip(tex, x, sy, z, w, haze, mist, flip, order, night, mh)
	s.reparent(_land, false)
	_strips.append([s.material_override, night, dawn, dark, bright])
	return s.material_override


func _far_country() -> void:
	_land = Node3D.new()
	add_child(_land)
	var far: Texture2D = load("res://assets/env/photo2/hills_wet.webp")
	var ridge: Texture2D = load("res://assets/env/photo2/kumbh.webp")
	var cloud: Texture2D = load("res://assets/env/clouds.webp")
	for i in 6:                                        # each picture is turned round beside the next, so that they join
		_strip(far, -700 + i * 470.0, -130, -610, 470, 0.52, 0.55, i % 2 == 1, -50, Color("4a69a0"), Color("e9c3a6"), Color(0.42, 0.56, 0.95), Color(1.15, 1.0, 0.92), 0.5)
	var c := _strip(cloud, 240, -186, -470, 1560, 0.30, 0.0, false, -46, Color("4a648f"), Color("f0cdb2"), Color(0.42, 0.52, 0.74), Color(1.18, 1.02, 0.92))
	c.set_shader_parameter("slide", 0.0004)
	for i in 4:
		_strip(ridge, -150 + i * 240.0, -39.0, -215, 240, 0.16, 0.45, i % 2 == 1, -40, Color("3f5d92"), Color("dfb79c"), Color(0.40, 0.52, 0.84), Color(1.25, 1.06, 0.94), 0.34)
	for i in 3:
		c = _strip(cloud, 60 + i * 260.0, -37.5, -118, 262, 0.06, 0.0, i == 1, -30 + i, Color("506a96"), Color("f2cfb4"), Color(0.46, 0.56, 0.78), Color(1.24, 1.06, 0.94))


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if prop.begins_with("grass"):
		sink = (0.24 if z > 1.5 else 0.12) * s.y
	scenery.add(prop, Vector3(x, ground_y(foot if x < 100.0 else road, x, z) - sink, z), s, randf() * TAU)


func _under_the_wall() -> void:
	for k in range(-9, 4):                                     # back across the ditch, against the sky
		kit.put("great", Vector3(k * 8.0 + 1.0, FAR_WALL.y, FAR_WALL.x))
	for x in [-33.0, -8.0, 14.0]:
		kit.put("kumbha", Vector3(x, FAR_WALL.y, FAR_WALL.x - 0.4))
	for k in 2:                                                # then it turns out toward the path
		kit.put("great", Vector3(CORNER_X, WALL_FOOT, -13.6 - k * 8.0), -PI * 0.5)
	kit.put("kumbha", Vector3(CORNER_X + 1.4, WALL_FOOT, -11.2))
	for k in 7:
		kit.put("great", Vector3(CORNER_X + 5.0 + k * 8.0, WALL_FOOT, WALL_Z))
	kit.put("kumbha", Vector3(70.0, WALL_FOOT, WALL_Z - 0.6))
	for x in [-24.0, -15.0, 2.0, 7.5, 22.0]:                   # torches along the parapet
		_fire(Vector3(x, FAR_WALL.y + TOP + 1.5, FAR_WALL.x - 0.2), 1.3, false)
	for x in [36.0, 57.0]:
		_fire(Vector3(x, WALL_FOOT + TOP + 1.5, WALL_Z - 0.3), 0.7, false)
	_fire(Vector3(24.0, y(24.0), -2.9))
	for dx in [-3.2, 0.0, 3.2]:
		var l := FortKit.single("ladder")
		l.position = Vector3(LADDER_X + dx, y(LADDER_X) - 0.05, WALL_Z + 2.95)
		l.rotation.x = -0.151
		add_child(l)
		_ropes.append([l.transform, null, null, 0.3, l])
		_set_ladder(_ropes.size() - 1, LAID, 0.0)             # they lie in the grass along the wall
	var x := -36.0
	while x < 84.0:                                           # scrub and boulders at the foot of the wall
		var near_ladder := absf(x - LADDER_X) < 8.0
		if randf() < 0.75 and not near_ladder:
			_put("rock%d" % (randi() % 6), x, randf_range(-9.0 if x < 20.0 else -6.0, -3.6), Vector3(randf_range(0.8, 1.5), randf_range(0.5, 1.1), 1.0) * randf_range(0.7, 1.5), 0.15)
		if randf() < 0.42 and not near_ladder and absf(x - 24.0) > 4.0:
			_put("dhok%d" % (randi() % 4), x + 1.5, randf_range(-5.8, -4.8), Vector3.ONE * randf_range(0.62, 0.9))
		_put("rock%d" % (randi() % 6), x, randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.35), 0.5), 0.1)
		x += randf_range(3.0, 7.0)
	for i in 420:
		var gx := randf_range(-36, 84)
		var gz := randf_range(-6.4, 4.6)
		if absf(gz) < 1.5 or absf(gx - LADDER_X) < 4.6 and gz < 0.0:
			continue
		var s := randf_range(0.6, 1.2) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.3), s))
	x = -30.0
	while x < 80.0:
		_mist(x, randf_range(-6.5, -4.4), y(x) - 0.5, 0.42)
		x += randf_range(22.0, 30.0)


func _mist(x: float, z: float, at_y: float, amount: float, size := Vector2(44, 3.4)) -> void:
	var card := FortKit.mist(size)
	card.position = Vector3(x, at_y, z)
	card.material_override.set_shader_parameter("amount", amount)
	add_child(card)
	_mists.append(card.material_override)


func _wall_walk() -> void:
	var x := WALK.x
	var pieces := ["walk", "walk", "steps", "walk", "drumtop", "walk", "steps", "walk", "walk", "steps", "drumtop", "walk", "steps", "walk", "drumtop", "walk", "drumtop", "walk", "walk"]
	x += 4.0
	for p in pieces:                                          # eight metres each; stairs rise from x-3 to x+3
		kit.put(p, Vector3(x, y(x - 3.9), 0))
		if p == "drumtop":
			_fire(Vector3(x - 2.4, y(x), -4.6))
		x += 8.0
	kit.put("chhatri", Vector3(156.6, 19.0, -5.4), 0.0, Vector3.ONE * 1.25)
	kit.put("stores", Vector3(203.4, 25.0, -4.9), 0.2)
	kit.put("chhatri", Vector3(236.6, 28.0, -5.4), 0.0, Vector3.ONE * 1.25)
	kit.put("stores", Vector3(188.4, 22.0, -2.7), 0.05)
	kit.put("inner", Vector3(268.0, 28.0, -5.2))               # the tower over the gate, and its stair door
	kit.put("inner", Vector3(276.0, 28.0, -5.2))
	_fire(Vector3(262.6, 28.0, -2.9))
	for bx in [130.0, 161.0, 187.0, 212.0, 247.0]:
		_flags.append(banner(Vector3(bx, y(bx), -3.1), SideLevel.MUGHAL, 5.2))
	for mx in [130.0, 176.0, 222.0]:                         # cloud drifting over the parapet
		_mist(mx, -7.0, y(mx) - 1.6, 0.30, Vector2(54, 3.8))


func _gate_yard() -> void:
	var flags := _paving(Vector2(YARD.x - 8.0, YARD.y + 4.0), 9.0, YARD_Y)
	flags.position.z = -1.0
	_worn_edge(flags, YARD.y, 1.0)
	kit.put("pol", Vector3(GATE_X, YARD_Y, GATE_Z))
	for k in 6:
		if k < 3:
			kit.put("inner", Vector3(GATE_X - 12.2 - k * 8.0, YARD_Y, GATE_Z - 0.4))
		kit.put("inner", Vector3(GATE_X + 12.2 + k * 8.0, YARD_Y, GATE_Z - 0.4))
	for side in [-1.0, 1.0]:
		var l := FortKit.single("leaf_l" if side < 0.0 else "leaf_r")
		l.position = Vector3(GATE_X + side * 1.75, YARD_Y, GATE_Z + 0.24)
		add_child(l)
		_leaves.append(l)
		_weights.append(HeavyDoor.hang(l, side > 0.0))
	_beam = FortKit.single("beam")
	_beam.position = Vector3(GATE_X, YARD_Y + 1.72, GATE_Z + 0.62)
	add_child(_beam)
	for bx in [-3.1, 3.1, -16.2, 16.2]:
		_fire(Vector3(GATE_X + bx, YARD_Y, GATE_Z + (1.7 if absf(bx) < 4.0 else 2.4)))
	kit.put("stores", Vector3(GATE_X - 9.6, YARD_Y, GATE_Z + 1.0), 0.1)
	kit.put("stores", Vector3(GATE_X + 11.0, YARD_Y, GATE_Z + 1.0), -0.2)
	for bx in [-8.4, 8.4]:
		_flags.append(banner(Vector3(GATE_X + bx, YARD_Y, GATE_Z + 1.6), SideLevel.MUGHAL, 6.0))
	for k in 5:                                               # the way up to the gate from outside
		_put("rock%d" % (randi() % 6), GATE_X + randf_range(-5, 5), -20.0 - k * 2.0, Vector3.ONE * randf_range(1.2, 2.4), 0.3)
	_mist(GATE_X, GATE_Z - 7.5, YARD_Y - 0.3, 0.5, Vector2(26, 3.4))


func _paving(xs: Vector2, half: float, at_y: float, z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(xs.y - xs.x, half * 2.0)
	pm.subdivide_width = int((xs.y - xs.x) / 3.0)
	pm.subdivide_depth = 6
	mi.mesh = pm
	var m := flags_mat(pm.size, Color(0.55, 0.57, 0.56))
	mi.material_override = m
	_paved.append(m)
	mi.position = Vector3((xs.x + xs.y) * 0.5, at_y + 0.012, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The courses of slabs in the paving picture: where each lies and where its joints are, in 700ths.
const COURSES := [[12, 152, [188, 463]], [152, 249, [10, 363]], [249, 361, [238, 640]], [361, 466, [155, 488]], [466, 586, [14, 362]], [586, 712, [232, 588]]]

## Paving does not end along a ruler: from `from_x` each course runs on over the
## ground to a joint of its own, and grass grows where it stops. `way` is +1 or -1.
func _worn_edge(flags: MeshInstance3D, from_x: float, way: float) -> void:
	var size := (flags.mesh as PlaneMesh).size
	var corner := flags.position - Vector3(size.x, 0, size.y) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tile in ceili(size.y / 4.2):
		for c in COURSES:
			var v := Vector2(tile + c[0] / 700.0, tile + c[1] / 700.0)
			var z := Vector2(corner.z + v.x * 4.2, corner.z + v.y * 4.2)
			if z.y > corner.z + size.y + 0.1:
				continue
			var ends: Array[float] = []
			var first := floori((from_x - corner.x) / 4.2) - 1
			for t in range(first, first + 3):
				for j in c[2]:
					var x: float = corner.x + (t + j / 700.0) * 4.2
					if (x - from_x) * way > 0.25 and (x - from_x) * way < 3.0:
						ends.append(x)
			if ends.is_empty():
				continue
			var end: float = ends.pick_random()
			var n := ceili(absf(end - from_x) / 0.6)
			for k in n:
				var a := lerpf(from_x, end, float(k) / n)
				var b := lerpf(from_x, end, float(k + 1) / n)
				if way < 0.0:
					var swap := a
					a = b
					b = swap
				for q in [[a, 0], [b, 0], [b, 1], [a, 0], [b, 1], [a, 1]]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2((q[0] - corner.x) / 4.2, v[q[1]]))
					st.add_vertex(Vector3(q[0], ground_y(road, q[0], z[q[1]]) + 0.03, z[q[1]]))
			for k in 3:
				var gz := randf_range(z.x, z.y)
				if absf(gz) > 0.9:
					var s := randf_range(0.35, 0.8)
					var gx := end + way * randf_range(-0.1, 0.5)
					_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s, s))
			if randf() < 0.4 and absf(z.x) > 1.2:
				_put("rock%d" % (randi() % 6), end + way * 0.4, z.x, Vector3(0.3, 0.16, 0.28) * randf_range(0.7, 1.4), 0.05)
	var m := flags.material_override.duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3.ONE
	_paved.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _hill_road() -> void:
	for t in [[394.0, -13.0, 1.0, 0.0], [421.0, -14.5, 1.15, PI], [441.0, -12.2, 0.85, 0.0]]:      # temples stand all over this hill
		kit.put("temple", Vector3(t[0], ground_y(road, t[0], t[1]) - 0.1, t[1]), t[3], Vector3.ONE * t[2])
	for bx in [390.0, 414.0, 433.0]:
		_fire(Vector3(bx, ground_y(road, bx, -3.4), -3.4))
	var x := 384.0
	while x < 456.0:
		_put("rock%d" % (randi() % 6), x, randf_range(-7.5, -3.8), Vector3(randf_range(0.8, 1.5), randf_range(0.5, 1.0), 1.0) * randf_range(0.6, 1.4), 0.15)
		if randf() < 0.5:
			_put("dhok%d" % (randi() % 3), x + 1.0, randf_range(-11.0, -6.0), Vector3.ONE * randf_range(0.7, 1.0))
		_put("rock%d" % (randi() % 6), x, randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.35), 0.5), 0.1)
		x += randf_range(3.5, 7.0)
	for i in 260:
		var gx := randf_range(384, 456)
		var gz := randf_range(-15.0, 4.6)
		if absf(gz) < 1.6:
			continue
		var s := randf_range(0.6, 1.2) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.3), s))
	# the battery
	_worn_edge(_paving(Vector2(452.0, PALACE_GATE + 8.0), 10.5, HIGH, 4.0), 452.0, -1.0)     # it runs on under the camera: the gun is seen from far off
	for k in 2:
		var g := FortKit.single("gun")
		g.position = Vector3(GUN_X + k * 5.2, HIGH, -1.7 - k * 1.5)
		g.scale = Vector3.ONE * 1.12
		add_child(g)
		_guns.append(g)
	for gx in [455.0, 463.0, 471.0, 479.0]:
		kit.put("rail", Vector3(gx, HIGH, EDGE_Z))
	kit.put("stores", Vector3(471.0, HIGH, -4.9), 0.3)
	_fire(Vector3(456.5, HIGH, -4.6))
	_fire(Vector3(477.0, HIGH, -4.8))
	_flags.append(banner(Vector3(458.6, HIGH, -5.0), SideLevel.MUGHAL, 6.0))


func _terrace() -> void:
	kit.put("polside", Vector3(PALACE_GATE, HIGH, 0))
	for side in [-1.0, 1.0]:                                  # its doors, shut across the road
		var l := FortKit.single("door_l" if side < 0.0 else "door_r")
		l.position = Vector3(PALACE_GATE - 0.5, HIGH, side * 1.75)
		l.rotation.y = -PI * 0.5
		add_child(l)
		_palace_doors.append(l)
		_palace_weights.append(HeavyDoor.hang(l, side > 0.0))
	_paving(Vector2(PALACE_GATE + 7.0, 555.0), 8.0, HIGH)
	for k in 5:
		kit.put("rail", Vector3(ARENA.x + 1.0 + k * 8.0, HIGH, EDGE_Z))
	kit.put("palace", Vector3(545.0, HIGH, -7.4))
	kit.put("lamp", Vector3(LAMP_X, HIGH, -4.6))
	kit.put("chhatri", Vector3(ARENA.x + 2.2, HIGH, -5.1), 0.0, Vector3.ONE * 1.3)
	kit.put("chhatri", Vector3(ARENA.y - 1.4, HIGH, -5.1), 0.0, Vector3.ONE * 1.3)
	for bx in [ARENA.x + 6.6, 523.6]:
		_flags.append(banner(Vector3(bx, HIGH, -5.6), SideLevel.MUGHAL, 4.3))
	for bx in [ARENA.x + 9.4, 520.4, 535.0]:
		_fire(Vector3(bx, HIGH, -5.0))


# ------------------------------------------------------------------ the men

func _people() -> void:
	band = WarBand.new()
	band.level = self
	add_child(band)
	# Bhamashah, his minister, leads the climbers; the rest wait outside with Amar Singh
	band.command("bhama", Vector2(-6.2, WarBand.LEAD.y))
	band.recruit("mewar", Vector2(-9.7, -2.1))
	band.recruit("mewar" if not MewarCampaign.won("hills") else "bhil", Vector2(-8.6, -2.35))
	for p in [[36.0, -2.2, "paidal"], [152.0, -2.0, "paidal"], [184.0, -2.1, "sipahi"], [209.0, -1.9, "paidal"], [240.0, -2.2, "sipahi"],
			[366.0, -2.4, "paidal"], [372.0, -2.0, "paidal"], [407.0, -2.0, "sipahi"], [432.0, -2.2, "paidal"], [449.0, -2.4, "paidal"], [455.0, -2.0, "sipahi"]]:
		band.rival(p[0], p[1], p[2])


func _fights() -> void:
	# under the wall: two on watch, then the picket at the fire
	for p in [[8.5, "minion"], [22.5, "soldier"], [34.0, "minion"], [36.0, "minion"], [38.0, "soldier"], [40.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	# the wall
	for p in [[131.0, "minion"], [133.0, "minion"], [147.0, "minion"], [149.0, "soldier"], [151.0, "minion"], [153.0, "minion"], [164.0, "archer"],
			[181.0, "minion"], [183.0, "soldier"], [185.0, "minion"], [203.0, "minion"], [205.0, "minion"], [207.0, "spear"], [209.0, "minion"],
			[229.0, "minion"], [231.0, "minion"], [233.0, "brute"]]:
		foe_later(p[1], p[0], y(p[0]))
	# the yard
	for p in [[341.0, "minion"], [343.0, "minion"], [346.0, "soldier"], [349.0, "minion"], [351.0, "minion"], [357.0, "spear"], [359.0, "minion"], [364.0, "archer"]]:
		foe_later(p[1], p[0], YARD_Y)
	# up the road, and at the guns
	for p in [[392.0, "minion"], [394.0, "alam"], [396.0, "minion"], [406.0, "minion"], [408.0, "minion"], [418.0, "minion"], [420.0, "spear"], [422.0, "minion"],
			[431.0, "minion"], [433.0, "minion"], [440.0, "spear"], [442.0, "minion"], [450.0, "minion"], [452.0, "minion"], [454.0, "brute"], [456.0, "minion"], [458.0, "soldier"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(2.0, func(): hud.objective("Along the foot of the wall. Two men are on watch: reach them while they look away."))
	trigger(29.0, func(): hud.objective("Clear the ground below the low stretch of the wall."))
	trigger(126.0, func(): hud.objective("Along the wall to the main gate."))
	trigger(LOG_RUN.x + 2.0, _logs_start)
	trigger(228.0, func(): hud.objective("A brute: he cannot be blocked. DODGE his blows, then strike."))
	trigger(WALK.y - 4.6, _down_to_the_gate)
	trigger(388.0, _under_fire)
	trigger(PALACE_GATE + 3.0, _enter_terrace)
	trigger(ARENA.x + 6.0, _boss_start)
	checkpoint(28.0, y(28.0))
	checkpoint(160.0, y(160.0))
	GroundHold.at(self, 154.0, -2.2, [["minion", "minion", "spear"], ["soldier", "minion", "archer", "minion"]])
	checkpoint(216.0, y(216.0))
	checkpoint(412.0, y(412.0))
	checkpoint(447.0, HIGH)


func spawned(f: Foe3D) -> void:
	if f.global_position.x < 26.0:            # the watch
		f.watch(2.6 if f.archetype == "minion" else 3.0, 1.5, 0.6)
		f.spotted.connect(func(_w):
			if not woken:
				woken = true
				hud.toast("HE HAS SEEN YOU! There will be more men on the wall.", 2.6)
				Audio.sfx("warn", 0.02, -3.0))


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


## Moves him, his men and the camera to another part of the fort behind a black screen.
func _cut_to(x: float) -> void:
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	hero.rotation.y = -PI * 0.5
	hero.velocity = Vector3.ZERO
	hero._go(Hero3D.S.MOVE)
	hero._play("idle", 0.0)
	hero.set_physics_process(true)
	cp_pos = hero.global_position
	cam.target = hero
	cam._x = x + 2.0
	cam.distance = 9.4
	cam.height = 2.6
	cam.look_up = 1.9
	band.edge = -INF
	band.following = true
	for i in band.men.size():
		var w := band.men[i]
		w.carried = false
		w.posed = false
		w.halt()
		w.foot = band._spot(i, x)
		w.yaw = 1.0


func _fade(to: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", to, secs)
	await tw.finished


## He walks a path of his own: into the picture, or back out of it.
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


# ------------------------------------------------------------------ act 1: up the wall

func _to_the_ladders() -> void:
	_phase = "ladders"
	hud.prompt("")
	band.following = false
	hud.toast("THE LADDERS!", 1.8)
	hud.objective("Up the wall.")
	cinematic(true)
	while band.men.size() < 2:
		band.recruit("mewar", Vector2(LADDER_X - 14.0, -3.6))
	for n in 2:                                   # his men take the ladders on either side
		_ropes[n * 2][1] = band.men[n]
		_ropes[n * 2][3] = 0.3
	if _ladders_up():
		for k in [0, 2]:
			_ropes[k][1].go(Vector2(_ropes[k][0].origin.x, _ropes[k][0].origin.z + 0.8), 4.4)
		await _step_to(LADDER_X)
	else:
		hero.set_physics_process(false)
		for k in [2, 0]:
			_raise(k, 0.25 if k == 2 else 0.6)
		await _raise(1, 0.0)
	await _walk_path([Vector3(LADDER_X, y(LADDER_X), WALL_Z + 3.7)], 3.2, "walk" if hero.global_position.z < -3.0 else "jog")
	hero.rotation.y = 0.0
	var late := 0.0
	while late < 2.5 and (not _ladders_up() or [0, 2].any(func(k): return is_instance_valid(_ropes[k][1]) and _ropes[k][1].moving())):
		late += get_physics_process_delta_time()
		hero._play("idle", 0.2)
		await get_tree().physics_frame
	if hold == null:
		hold = ClimbHold.give(hero._model)
	hold.ladder = _ropes[1][0]
	hold.active = true
	hold.guard = 0.0
	hold.loose = 0.0
	hold.influence = 0.0
	_on = 0.0
	_on_from[1] = hero.global_transform
	_hang_cloak(hero._model)
	climbed = 0.3
	hold.at = climbed
	hero.empty_hands()
	for tag in ["_weapon_", "_tegha_", "_shamshir_", "_gurz_", "_tabar_"]:       # both hands for the ladder
		for mi in hero._model.find_children("*" + tag + "*", "MeshInstance3D", true, false):
			(mi as Node3D).visible = false
	for k in [0, 2]:
		var r: Array = _ropes[k]
		var w: Warrior = r[1]
		if is_instance_valid(w):
			w.halt()
			w.posed = false
			w.carried = true
			_on_from[k] = w.global_transform
			if r[2] == null:
				r[2] = ClimbHold.give(w._model)
			if r[2]:
				r[2].ladder = r[0]
				r[2].active = true
				r[2].influence = 0.0
			if not w._blade.is_empty():
				(w._blade.mesh as MeshInstance3D).visible = false
			w._anim.play("idle", 0.3)
			_hang_cloak(w._model)
	_man_the_parapet()
	_phase = "climb"
	_stone_t = 1.5
	hud.set_climbing(true)
	cinematic(false)
	hud.prompt("PUSH UP TO CLIMB")
	hud.objective("Climb. When a stone falls, hold BLOCK: the shield goes over your head.")


## On a ladder a cloak hangs clear of his back.
func _hang_cloak(model: Node, out := 0.36) -> void:
	var c := PaintedLook.cloak_of(model)
	if c:
		c.set_shader_parameter("stream", out)
		c.set_shader_parameter("near_side", 0.0)


const LAID := 0.035              ## how steep a ladder lies in the grass
const HANDS := 1.95              ## how high a man holds it over his head
const FAR := 6.0                 ## where he takes it up, from its foot

func _ladders_up() -> bool:
	return _ropes.all(func(r): return r[4].has_meta("up"))


## Steepness from the grass to upright; then how far it has gone over against the wall.
func _set_ladder(k: int, e: float, lean: float) -> void:
	var r: Array = _ropes[k]
	var l: Node3D = r[4]
	var low := 1.0 - smoothstep(0.95, 1.5, e)
	l.basis = Basis(Vector3.RIGHT, -0.151 * lean) * Basis(Vector3.BACK, PI * 0.5 - e)
	l.position = r[0].origin + Vector3(0, 0.27 * cos(e), 0.40 * k * low)


## A man takes it up over his head and walks in under it to its foot, hand under
## hand, until it stands; then it goes over by itself, and strikes the wall.
func _raise(k: int, after: float) -> void:
	var r: Array = _ropes[k]
	var foot: Vector3 = r[0].origin
	var his := k == 1
	var w: Warrior = r[1]
	var z := foot.z + 0.40 * k + 0.34
	var ground := y(LADDER_X)
	if his:
		await _walk_path([Vector3(foot.x - FAR, ground, z)], 5.2)
	else:
		if absf(w.foot.x - (foot.x - FAR)) > 7.0:
			w.foot.x = foot.x - FAR - signf(foot.x - FAR - w.foot.x) * 7.0
		w.go(Vector2(foot.x - FAR, z), 5.6)
		await wait(after)
		var most := 0.0
		while is_instance_valid(w) and w.moving() and most < 2.2:
			most += get_physics_process_delta_time()
			await get_tree().physics_frame
	var g: GripHold = null
	if his:
		hero.empty_hands()
		for tag in ["_weapon_", "_tegha_", "_shamshir_", "_gurz_", "_tabar_"]:
			for mi in hero._model.find_children("*" + tag + "*", "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
		g = GripHold.give(hero._model)
	elif is_instance_valid(w):
		w.halt()
		w.posed = true
		if not w._blade.is_empty():
			(w._blade.mesh as MeshInstance3D).visible = false
		g = GripHold.give(w._model)
	const TAKE := 0.30
	const LIFT := 0.50
	const WALK_IN := 1.55
	const PUSH := 0.34
	const FALL := 0.42
	var stage := 0
	var t := 0.0
	Audio.sfx("creak", 0.1, -13.0, 1.25)
	while t < TAKE + LIFT + WALK_IN + PUSH + FALL:
		t += get_physics_process_delta_time()
		var up := smoothstep(0.0, 1.0, clampf((t - TAKE) / LIFT, 0.0, 1.0))
		var c := clampf((t - TAKE - LIFT) / WALK_IN, 0.0, 1.0)
		c = lerpf(c, smoothstep(0.0, 1.0, c), 0.6)
		var push := clampf((t - TAKE - LIFT - WALK_IN) / PUSH, 0.0, 1.0)
		var over := clampf((t - TAKE - LIFT - WALK_IN - PUSH) / FALL, 0.0, 1.0)
		var d := lerpf(FAR, 0.62, c)
		var high := lerpf(0.42, HANDS, up)
		var e := lerpf(LAID, atan2(HANDS, FAR), up) if up < 1.0 else atan2(HANDS, d)
		e = lerpf(e, PI * 0.5, push)
		_set_ladder(k, e, over * over)
		if stage == 0 and push > 0.0:
			stage = 1
			Audio.sfx("creak", 0.1, -11.0, 0.9)
		var l: Node3D = r[4]
		var s := minf(high / maxf(sin(e), 0.07), 6.0)
		var k_hold := smoothstep(0.0, TAKE, t) * (1.0 - smoothstep(0.1, 0.7, over))
		var walking := c > 0.02 and c < 0.97
		var clip := "walk"
		var pace := 1.75 if walking else 1.0
		if not walking:
			clip = "idle"
		var stand := Vector3(foot.x - d, ground, lerpf(z, foot.z + 0.55, smoothstep(0.6, 1.0, c)))
		if his:
			hero.global_position = stand
			hero.rotation.y = lerp_angle(hero.rotation.y, -PI * 0.5 * (1.0 - 0.8 * push), 0.2)
			hero._play(clip, 0.2, pace)
		elif is_instance_valid(w):
			w.foot = Vector2(stand.x, stand.z)
			w.yaw = 1.0 - 0.8 * push
			w.pose(clip, pace)
		if is_instance_valid(g):
			var swap := 0.14 * sin(t * 11.0) if walking else 0.0      # hand under hand
			g.left = l.global_transform * Vector3(-0.24, s + 0.16 + swap, 0.04)
			g.right = l.global_transform * Vector3(-0.24, s - 0.16 - swap, 0.04)
			g.k = k_hold
		await get_tree().physics_frame
	r[4].set_meta("up", true)
	Audio.sfx("stone", 0.1, -5.0)
	Audio.sfx("heavy", 0.1, -10.0)
	cam.shake(2.5)
	for side in [-0.25, 0.25]:
		Combat3D.dust(Vector3(foot.x + side, ground + TOP, WALL_Z + 0.9), 0.8)
	Combat3D.dust(foot + Vector3(0, 0.1, 0.1), 0.6)
	if is_instance_valid(g):
		g.queue_free()
	if is_instance_valid(w):
		w.posed = false
	var tw := create_tween()                      # it comes back a hand's breadth, and lies still
	tw.tween_method(func(q: float): _set_ladder(k, PI * 0.5, 1.0 - 0.10 * sin(q * PI) * (1.0 - q)), 0.0, 1.0, 0.30)


## Men with stones, up on the parapet. If the watch gave the alarm there are more.
func _man_the_parapet() -> void:
	for w in stoners:
		if is_instance_valid(w):
			w.queue_free()
	stoners.clear()
	for dx in ([-1.6, 1.6, 4.8] if woken else [-1.6, 1.6]):
		var w := Warrior.enlist(self, "paidal", Vector2(LADDER_X + dx, WALL_Z - 1.0), 0.0, false)
		w.yaw = 2.0
		w.rest = "idle"
		w.posed = true
		if not w._blade.is_empty():
			(w._blade.mesh as MeshInstance3D).visible = false
		stoners.append(w)


func _up_input() -> float:
	if not hero.input_enabled:
		return 0.0
	var up := Input.get_action_strength("move_up") - Input.get_action_strength("move_down")
	if absf(up) < 0.2:                           # the way he has been going all along counts as up
		up = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	return up


func _climb(delta: float) -> void:
	if hero.state == Hero3D.S.DEAD:              # he falls; at the bottom he tries again
		if hold.active:
			hold.active = false
			hud.prompt("")
			hero.set_physics_process(true)
		return
	_on = move_toward(_on, 1.0, delta / 0.42)
	var up := _up_input() if _on >= 1.0 else 0.0
	var shield := hero.input_enabled and Input.is_action_pressed("block")
	_aside_t -= delta
	if _aside_t <= 0.0 and hero.input_enabled and Input.is_action_just_pressed("dodge") and not shield:
		_aside_t = 0.95
		hold.aside = -1.0 if hold.aside > 0.0 else 1.0
		Audio.sfx("dodge", 0.1, -8.0)
	hold.aside = move_toward(hold.aside, 0.0 if _aside_t < 0.35 else signf(hold.aside), 5.0 * delta)
	hold.guard = move_toward(hold.guard, 1.0 if shield else 0.0, 7.0 * delta)
	hero.stamina = minf(hero.MAX_ST, hero.stamina + (12.0 if shield else 30.0) * delta)
	hero.stamina_changed.emit(hero.stamina, hero.MAX_ST)
	hero._iframes = maxf(0.0, hero._iframes - delta)
	hold.influence = smoothstep(0.0, 0.8, _on)
	hold.loose = move_toward(hold.loose, 1.0 if _slip > 0.0 else 0.0, (12.0 if _slip > 0.0 else 4.0) * delta)
	if _slip > 0.0:                              # struck: he loses his footing for a moment
		_slip -= delta
		climbed = maxf(0.3, climbed - 2.6 * delta)
	elif shield:
		pass
	elif absf(up) > 0.2 and _aside_t < 0.35:
		climbed = clampf(climbed + up * 1.65 * delta, 0.3, TOP + 0.1)
		if climbed > 1.6 and hud._prompt.text == "PUSH UP TO CLIMB":
			hud.prompt("")
	if climbed < 1.6 and hud._prompt.text == "" and _slip <= 0.0:
		hud.prompt("PUSH UP TO CLIMB")
	hold.at = climbed
	if hold.grip() != _grip:                     # a hand and a foot have found the next rung
		_grip = hold.grip()
		if _slip <= 0.0 and _on >= 1.0:
			Audio.sfx("step", 0.12, -10.0)
			if _grip % 5 == 0:
				Audio.sfx("creak", 0.15, -19.0, 1.5)
	hero.global_transform = _on_to(1, hold.body())
	hero._play("idle", 0.3)
	_stone_t -= delta
	if _stone_t <= 0.0 and climbed < TOP - 2.4:
		_stone_t = ((1.9 if woken else 2.3) - 0.45 * climbed / TOP) * (1.0 + 0.28 * mini(slips, 4))
		_throw_stone()
	_climb_men(delta)
	if climbed >= TOP - 0.05:
		_over_the_wall()


## From where he stood to his place on the ladder: a step in, and up.
func _on_to(k: int, b: Transform3D) -> Transform3D:
	if _on >= 1.0:
		return b
	var s := smoothstep(0.0, 1.0, _on)
	var o: Transform3D = (_on_from[k] as Transform3D).orthonormalized().interpolate_with(b.orthonormalized(), s)
	o.origin.y += 0.07 * sin(s * PI)
	return o


func _climb_men(delta: float) -> void:
	for k in [0, 2]:
		var r: Array = _ropes[k]
		var w: Warrior = r[1]
		if not is_instance_valid(w) or r[2] == null:
			continue
		var h: ClimbHold = r[2]
		var held := false
		for s in _stones:
			if not s[3] and absf(s[0].position.x - r[0].origin.x) < 0.8 and s[0].position.y > w.global_position.y:
				held = true
		h.guard = move_toward(h.guard, 1.0 if held else 0.0, 6.0 * delta)
		# they keep about level with him, one a little ahead and one a little behind
		var want := climbed + (0.9 if k == 0 else -0.7)
		h.influence = smoothstep(0.0, 0.8, _on)
		if h.guard < 0.2 and _on >= 1.0:
			r[3] = move_toward(r[3], clampf(want, 0.3, TOP), 1.8 * delta)
		h.at = r[3]
		w.global_transform = _on_to(k, h.body())


func _throw_stone() -> void:
	stoners = stoners.filter(func(w): return is_instance_valid(w) and not w.fallen)
	if stoners.is_empty():
		return
	var at_him := randf() < 0.78 or _stones.is_empty()
	var x: float = LADDER_X if at_him else LADDER_X + (3.2 if randf() < 0.5 else -3.2)
	var w: Warrior = stoners[0]
	for s in stoners:
		if absf(s.foot.x - x) < absf(w.foot.x - x):
			w = s
	w.act("cleave", 0.1, 1.0, 0.05)
	if at_him:
		hud.prompt("SHIELD UP!")
		Audio.sfx("warn", 0.05, -9.0)
	for k in 5:                                  # grit comes down first
		Combat3D.dust(Vector3(x + randf_range(-0.3, 0.3), WALL_FOOT + TOP - 0.4, WALL_Z + 1.0), 0.35)
	await wait(0.5)
	if _phase != "climb":
		return
	var mi := MeshInstance3D.new()
	var part: Array = Scenery._load("rock%d" % (randi() % 6))[0]
	mi.mesh = part[0]
	mi.material_override = Scenery.material("rock", Color(1.35, 1.25, 1.10))
	add_child(mi)
	mi.scale = Vector3.ONE * randf_range(0.26, 0.34)
	mi.position = Vector3(x + randf_range(-0.06, 0.06), WALL_FOOT + TOP + 1.7, WALL_Z + 1.15)
	mi.set_meta("shadow", at_him)
	_stones.append([mi, Vector3(0, -1.0, 0.25), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-5, 5)), false])


func _fall_stones(delta: float) -> void:
	for s in _stones:
		var mi: MeshInstance3D = s[0]
		s[1].y -= 11.0 * delta
		mi.position += s[1] * delta
		mi.rotation += s[2] * delta
		if not s[3]:
			# down the ladder it was dropped on
			for k in 3:
				var r: Array = _ropes[k]
				if absf(mi.position.x - r[0].origin.x) > 0.7:
					continue
				var rung: Vector3 = r[0] * Vector3(0, maxf(0.0, mi.position.y - r[0].origin.y), 0.32)
				mi.position.z = lerpf(mi.position.z, rung.z, minf(1.0, 6.0 * delta))
				var man: Node3D = hero if k == 1 else r[1]
				if is_instance_valid(man) and mi.position.y < man.global_position.y + 2.15 and mi.position.y > man.global_position.y:
					_stone_lands(s, man, k == 1)
		if mi.position.y < y(LADDER_X) + 0.1:
			Combat3D.dust(mi.position, 0.9)
			Audio.sfx("stone", 0.15, -8.0)
			mi.queue_free()
			s[0] = null
	_stones = _stones.filter(func(s): return s[0] != null)


func _stone_lands(s: Array, man: Node3D, his: bool) -> void:
	s[3] = true
	var side := -1.0 if randf() < 0.5 else 1.0
	var at: Vector3 = s[0].position
	if his:
		if hud._prompt.text == "SHIELD UP!":
			hud.prompt("")
		if hero.state == Hero3D.S.DEAD:
			return
		if absf(hold.aside) > 0.55:              # past his shoulder
			s[3] = true
			return
		if hold.guard > 0.6:
			hero._use_stamina(16.0 * hero._block_k)
			Combat3D.sparks(at, Vector3.UP, 14)
			Audio.sfx("block", 0.08, 0.0)
			Combat3D.rumble(3.0, 30)
		else:
			hero._go(Hero3D.S.MOVE)
			hero.take_hit({"damage": 14.0 * pow(0.8, mini(slips, 4)), "dir": Vector3(0, 0, 1), "unblockable": true})
			if hero.state != Hero3D.S.DEAD:
				hero._go(Hero3D.S.MOVE)
			_slip = 0.55
	else:
		Combat3D.sparks(at, Vector3.UP, 10)
		Audio.sfx("block", 0.1, -7.0)
	s[1] = Vector3(side * randf_range(1.6, 2.6), 2.2, 1.9)


func _over_the_wall() -> void:
	_phase = "over"
	hud.set_climbing(false)
	hud.prompt("")
	cinematic(true)
	for w in stoners:                            # they do not wait for him
		if is_instance_valid(w):
			w.posed = false
			w.go(Vector2(w.foot.x + 14.0, w.foot.y), 5.0)
	# a hand on the stone at either side, a high step into the gap, and he is through
	var from := hero.global_position
	var sill := Vector3(LADDER_X - 0.15, WALL_FOOT + TOP + 0.14, WALL_Z - 0.1)
	var g := GripHold.give(hero._model)
	var fade := create_tween()
	fade.tween_interval(0.85)
	fade.tween_property(hud.fade, "color:a", 1.0, 0.4)
	Audio.sfx("step", 0.1, -5.0)
	var t := 0.0
	while t < 1.3:
		t += get_physics_process_delta_time()
		var k := smoothstep(0.0, 0.62, t)
		var on := clampf((t - 0.62) / 0.68, 0.0, 1.0)
		hold.influence = 1.0 - smoothstep(0.0, 0.5, t)
		hero.global_position = from.lerp(sill, k) + Vector3(0, 0.22 * sin(k * PI), -1.7 * on)
		hero.rotation = Vector3(-0.30 * sin(k * PI), 0, 0)
		hero._play("walk", 0.25, 1.3)
		if is_instance_valid(g):
			g.left = sill + Vector3(-0.36, 0.95, 0.25)
			g.right = sill + Vector3(0.36, 0.95, 0.25)
			g.k = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.5, 0.75, t))
		await get_tree().physics_frame
	hero.rotation = Vector3.ZERO
	hold.active = false
	hold.influence = 1.0
	if is_instance_valid(g):
		g.queue_free()
	for w in stoners:
		if is_instance_valid(w):
			w.queue_free()
	stoners.clear()
	for s in _stones:
		s[0].queue_free()
	_stones.clear()
	for r in _ropes:
		if r[2]:
			r[2].active = false
		if is_instance_valid(r[1]):
			_hang_cloak(r[1]._model, 0.0)
		if is_instance_valid(r[1]) and not r[1]._blade.is_empty() and not r[1].archer:
			(r[1]._blade.mesh as MeshInstance3D).visible = true
	hero.arm()
	_phase = "top"
	_cut_to(WALK.x + 6.0)
	checkpoints.append(cp_pos)
	_block(WALK.x + 1.0)
	# he comes down from the parapet toward us, his men on either side of him
	hero.set_physics_process(false)
	hero.rotation.y = PI
	band.following = false
	for i in band.men.size():
		band.men[i].foot = Vector2(WALK.x + 6.0 + [-2.0, 2.3, -3.5, 3.9, -4.9][i % 5], -2.9 + 0.5 * (i % 2))
	_fade(0.0, 0.35)
	hero._act("air", 0.0)
	var drop := 0.0
	while drop < 0.42:
		drop += get_physics_process_delta_time()
		var q := minf(1.0, drop / 0.42)
		hero.global_position = Vector3(WALK.x + 6.0, 16.0 + 1.25 * (1.0 - q * q), lerpf(-4.3, -3.2, q))
		await get_tree().physics_frame
	hero._act("landing" if hero._anim.has_animation("landing") else "idle", 0.05)
	Audio.sfx("land", 0.1, -4.0)
	Combat3D.dust(hero.global_position + Vector3(0, 0.05, 0), 0.8)
	hud.caption("ON THE WALL", "The cloud lies in the valley below.\nWalls 4.5 metres thick run for miles along these ridges.", 2.2)
	await wait(0.35)
	await _walk_path([Vector3(WALK.x + 7.0, 16.0, 0.0)], 2.4, "walk")
	hero.rotation.y = -PI * 0.5
	hero.set_physics_process(true)
	await wait(1.6)
	band.following = true
	cinematic(false)
	_phase = "wall"
	hud.objective("Along the wall to the main gate.")


# ------------------------------------------------------------------ act 2: the wall

## At the head of the long stairs they set light to logs and let them go.
func _logs_start() -> void:
	if _phase != "wall" or rollers.size() > 0:
		return
	for k in 2:
		var w := Warrior.enlist(self, "paidal", Vector2(LOG_RUN.y + 1.6 + k * 1.3, -0.6 - k * 0.9), -1.0)
		w.posed = true
		w.rest = "idle"
		rollers.append(w)
	_log_t = 0.4
	hud.toast("BURNING LOGS! JUMP OVER THEM.", 2.6)
	hud.objective("Up the stairs. Jump the logs, or roll through.")


func _roll_logs(delta: float) -> void:
	var hx := hero.global_position.x
	if not rollers.is_empty():
		_log_t -= delta
		if hx > LOG_RUN.y - 6.5:                    # he is on them: now they fight
			for w in rollers:
				if is_instance_valid(w):
					var f := foe("minion", w.foot.x, y(w.foot.x))
					f.state = Foe3D.S.CHASE
					w.queue_free()
			rollers.clear()
		elif _log_t <= 0.0 and hx > LOG_RUN.x and hero.state != Hero3D.S.DEAD:
			_log_t = 2.7
			if is_instance_valid(rollers[0]):
				rollers[0].act("cleave", 0.1, 1.0, 0.1)
			var l := Node3D.new()
			var mi := FortKit.single("log")
			mi.scale = Vector3(1.0, 1.0, 0.62)
			l.add_child(mi)
			for z in [-0.75, 0.0, 0.75]:
				var f := FortKit.flame(0.95)
				f.position = Vector3(0, 0.02, z)
				l.add_child(f)
			var g := _glow(3.4, Color(1.0, 0.42, 0.12), 0.30)
			g.position = Vector3(0, 0.4, 0.8)
			l.add_child(g)
			add_child(l)
			l.position = Vector3(LOG_RUN.y, y(LOG_RUN.y) + 0.27, 0)
			_logs.append([l, LOG_RUN.y, 5.4, false, 0.0])
			Audio.sfx("stone", 0.1, -5.0)
	for l in _logs:
		var n: Node3D = l[0]
		var was := y(l[1])
		l[1] -= l[2] * delta
		var drop := was - y(l[1])
		l[2] = clampf(l[2] + drop * 1.6, 4.8, 7.2)
		l[4] += delta
		n.position = Vector3(l[1], y(l[1]) + 0.27 + (absf(sin(l[4] * 9.0)) * 0.13 if drop > 0.01 else 0.0), 0)
		(n.get_child(0) as Node3D).rotation.z += l[2] / 0.27 * delta
		if not l[3] and absf(l[1] - hx) < 0.55 and hero.global_position.y - y(hx) < 0.42 and hero.state != Hero3D.S.DEAD:
			if hero.take_hit({"damage": 13.0, "dir": Vector3(-1, 0, 0), "unblockable": true}) == "hit":
				l[3] = true
		if l[1] < LOG_RUN.x - 22.0 or l[1] < hx - 16.0:
			Combat3D.dust(n.position, 1.0)
			n.queue_free()
			l[0] = null
	_logs = _logs.filter(func(l): return l[0] != null)


## Through the stair door of the tower, and down inside it.
func _down_to_the_gate() -> void:
	if _phase != "wall":
		return
	_phase = "stair"
	cinematic(true)
	hud.prompt("")
	var t := 0.0
	while _foes(250.0, 290.0) > 0 and t < 25.0:        # nobody left at his back
		if hero.input_enabled == false:
			cinematic(false)
		hero.global_position.x = minf(hero.global_position.x, WALK.y - 4.0)
		t += get_physics_process_delta_time()
		await get_tree().physics_frame
	cinematic(true)
	await wait(0.2)
	if hero.state == Hero3D.S.DEAD:
		_phase = "wall"
		for tr in _triggers:
			if tr[0] == WALK.y - 4.6:
				tr[2] = false
		return
	for i in band.men.size():
		if band.men[i].clash == null:
			band.men[i].go(Vector2(WALK.y - 3.6 + i * 0.4, -4.2), 4.4)
	var fade := create_tween()
	fade.tween_interval(0.6)
	fade.tween_property(hud.fade, "color:a", 1.0, 0.5)
	await _walk_path([Vector3(WALK.y - 4.0, 28.0, -1.6), Vector3(WALK.y - 4.0, 28.0, -4.6)], 4.2)
	await wait(0.35)
	_enter_yard()


# ------------------------------------------------------------------ act 3: the gate, from inside

func _enter_yard() -> void:
	_unblock()
	_clear_wall()
	_cut_to(YARD.x + 3.0)
	checkpoints.append(cp_pos)
	_block(YARD.x)
	_block(YARD.y - 6.0)
	cam.bounds = Vector2(YARD.x + 7.0, YARD.y - 8.0)
	_phase = "yard"
	_fade(0.0, 0.6)
	hud.caption("THE GATE", "Amar Singh waits outside with the rest of the men.", 1.6)
	await wait(1.5)
	cinematic(false)
	hud.objective("Beat the guard, then lift the beam from the gate.")


func _clear_wall() -> void:
	for l in _logs:
		if l[0]:
			l[0].queue_free()
	_logs.clear()
	for w in rollers:
		if is_instance_valid(w):
			w.queue_free()
	rollers.clear()
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.global_position.x < YARD.x - 10.0:
			f.queue_free()
	_pending = _pending.filter(func(p): return p[0] > YARD.x)


## Pratap's hands, and his son's, for the beam and the leaves; and their arms again after it.
func _free_hands(on: bool, a: Warrior) -> void:
	if on:
		hero.empty_hands()
		for tag in ["_weapon_", "_tegha_", "_shamshir_", "_gurz_", "_tabar_"]:
			for mi in hero._model.find_children("*" + tag + "*", "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
		_grips = [GripHold.give(hero._model), null]
	else:
		hero.arm()
	if is_instance_valid(a):
		if not a._blade.is_empty():
			(a._blade.mesh as MeshInstance3D).visible = not on
		if on:
			_grips[1] = GripHold.give(a._model)
			a.halt()
		a.posed = on
	if on:
		for g in _grips:
			if g:
				g.k = 0.0
	else:
		for g in _grips:
			if is_instance_valid(g):
				g.queue_free()
		_grips.clear()


## Puts one of the two at this place, his face along `turn`; k: how firmly his hands hold.
func _place_man(who: int, a: Warrior, at: Vector3, turn: float, clip: String, speed: float, l: Vector3, r: Vector3, k: float) -> void:
	if who == 0:
		hero.global_position = at
		hero.rotation.y = lerp_angle(hero.rotation.y, turn, 0.2)
		hero._play(clip, 0.2, speed)
	elif is_instance_valid(a):
		a.foot = Vector2(at.x, at.z)
		a.yaw = -lerp_angle(a.rotation.y, turn, 0.2) / (PI * 0.5)
		a.pose(clip, speed)
	var g: GripHold = _grips[who]
	if is_instance_valid(g):
		g.left = l
		g.right = r
		g.k = k


## Both under it: it sticks, comes up, and is carried clear, a man to each end.
func _carry_the_beam(a: Warrior) -> void:
	var from := _beam.position
	var at0 := [hero.global_position, Vector3(a.foot.x, YARD_Y, a.foot.y) if is_instance_valid(a) else Vector3.ZERO]
	const STEP := 0.35
	const HEAVE := 0.95
	const CARRY := 2.1
	const LOWER := 0.45
	var t := 0.0
	var loose := false
	Audio.sfx("creak", 0.05, -9.0, 0.8)
	while t < STEP + HEAVE + CARRY + LOWER:
		var d := get_physics_process_delta_time()
		t += d
		var u := clampf((t - STEP) / HEAVE, 0.0, 1.0)
		var c := smoothstep(0.0, 1.0, clampf((t - STEP - HEAVE) / CARRY, 0.0, 1.0))
		var w := clampf((t - STEP - HEAVE - CARRY) / LOWER, 0.0, 1.0)
		var up := 0.30 * smoothstep(0.45, 1.0, u)                       # out of its sockets
		var strain := sin(t * 46.0) * 0.006 * smoothstep(0.05, 0.2, u) * (1.0 - smoothstep(0.42, 0.55, u))
		if not loose and u > 0.45:
			loose = true
			Audio.sfx("gate", 0.05, -6.0)
			Combat3D.dust(from + Vector3(-2.3, 0.1, 0.1), 0.8)
			Combat3D.dust(from + Vector3(2.3, 0.1, 0.1), 0.8)
		var out := from.lerp(Vector3(_beam_down.x, from.y, _beam_down.z), c)
		out.z = lerpf(from.z, _beam_down.z, smoothstep(0.0, 0.75, c))      # back from the doors first, then round
		var turn := 1.42 * smoothstep(0.18, 1.0, c)
		var high := from.y + up + strain - 0.62 * smoothstep(0.0, 0.5, c) - 0.45 * w * w
		high += sin(t * 9.0) * 0.012 * sin(PI * c)
		_beam.position = Vector3(out.x, high, out.z)
		_beam.rotation.y = turn
		var hold := smoothstep(0.0, STEP, t)
		var b := Basis(Vector3.UP, turn)
		var go := sin(PI * clampf((t - STEP - HEAVE) / CARRY, 0.0, 1.0))
		for who in 2:
			var along := -1.35 if who == 0 else 1.35
			var stand := Vector3(_beam.position.x, YARD_Y, _beam.position.z) + b * Vector3(along, 0, 0.50)
			stand = (at0[who] as Vector3).lerp(stand, smoothstep(0.0, STEP, t)) if t < STEP else stand
			var under := _beam.position + b * Vector3(along, -0.15, 0.04)
			_place_man(who, a, stand, turn, "walk" if go > 0.12 else "idle", -(0.4 + 0.8 * go) if go > 0.12 else 1.0,
				under + b * Vector3(-0.24, 0, 0), under + b * Vector3(0.24, 0, 0), hold)
		await get_tree().physics_frame
	# let go: the last half metre it falls
	var v := 1.6
	while _beam.position.y > _beam_down.y:
		var d := get_physics_process_delta_time()
		v += 9.8 * d
		_beam.position.y = maxf(_beam_down.y, _beam.position.y - v * d)
		for g in _grips:
			if is_instance_valid(g):
				g.k = move_toward(g.k, 0.0, 6.0 * d)
		await get_tree().physics_frame
	Audio.sfx("heavy", 0.05, -2.0, 0.8)
	for k in [-1.8, 0.0, 1.8]:
		Combat3D.dust(_beam.global_transform * Vector3(k, -0.1, 0), 1.4)
	cam.shake(3.0)
	var rock := create_tween()                                 # it rolls once and lies
	rock.tween_property(_beam, "position:y", _beam_down.y + 0.07, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rock.parallel().tween_property(_beam, "rotation:x", 0.10, 0.16)
	rock.tween_property(_beam, "position:y", _beam_down.y, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rock.tween_property(_beam, "rotation:x", 0.0, 0.14)
	for g in _grips:
		if is_instance_valid(g):
			g.k = 0.0


## A man to a leaf: they lean back on the irons, and it comes, slowly and then not.
func _haul_the_leaves(a: Warrior) -> void:
	const FAR := 1.42                 # from the hinge to where he has hold
	const SWING := 2.5
	const OPEN := 1.62
	var mine := 1                     # he takes the right one, his son the left: each the nearer
	var spot := func(i: int, open: float, back: float) -> Vector3:
		var s := -1.0 if i == 0 else 1.0
		return _leaves[i].position + Basis(Vector3.UP, s * open) * Vector3(-s * FAR, 0, back)
	if is_instance_valid(a):
		a.posed = false
		var p: Vector3 = spot.call(0, 0.0, 0.62)
		a.go(Vector2(p.x, p.z), 3.0)
	await _walk_path([Vector3(GATE_X - 0.2, YARD_Y, GATE_Z + 2.6), spot.call(mine, 0.0, 0.62)], 3.4)
	if is_instance_valid(a):
		a.halt()
		a.posed = true
	var t := 0.0
	while t < SWING + 0.35:
		var d := get_physics_process_delta_time()
		t += d
		var u := clampf((t - 0.35) / SWING, 0.0, 1.0)
		var open := OPEN * (0.25 * u * u + 0.75 * smoothstep(0.08, 1.0, u))
		_weights[0].haul(-open * (0.97 + 0.03 * u), d)
		_weights[1].haul(open, d)
		var hold := minf(smoothstep(0.0, 0.3, t), 1.0 - smoothstep(SWING + 0.1, SWING + 0.35, t))
		var go := absf(_weights[1].speed) * FAR
		for who in 2:
			var i := mine if who == 0 else 0
			var s := -1.0 if i == 0 else 1.0
			var lf: Node3D = _leaves[i]
			var lean := 0.50 + 0.10 * sin(PI * u)
			var x := lf.global_transform * Vector3(-s * FAR, 1.28, 0.20)
			_place_man(who, a, spot.call(i, open, lean), s * open, "walk" if go > 0.2 else "idle", -clampf(go / 1.5, 0.4, 1.3) if go > 0.2 else 1.0,
				x + lf.global_basis * Vector3(-0.09, -0.12, 0), x + lf.global_basis * Vector3(0.09, 0.12, 0), hold)
		await get_tree().physics_frame
	for w in _weights:
		w._knock(1.0, 1.75)


func _open_the_gate() -> void:
	_phase = "beam"
	hud.prompt("")
	cinematic(true)
	band.following = false
	var a: Warrior = band.leader
	if is_instance_valid(a) and a.clash == null:
		a.go(Vector2(GATE_X + 1.35, GATE_Z + 1.5), 4.4)
	var n := 0
	for w in band.men:                        # the others keep clear of the work
		if is_instance_valid(w) and w != a and w.clash == null:
			w.go(Vector2(GATE_X - 7.2 - n * 1.0, [-2.6, -1.2, -3.4][n % 3]), 4.0)
			n += 1
	_look_from(Vector3(GATE_X, YARD_Y, -3.0))
	_view = "gate"
	await _walk_path([Vector3(GATE_X - 1.35, YARD_Y, -3.0), Vector3(GATE_X - 1.35, YARD_Y, GATE_Z + 1.16)], 4.2)
	_free_hands(true, a)
	await _carry_the_beam(a)
	# the men outside: they are there before the leaves part
	var came: Array[Warrior] = []
	for i in 7:
		var w := Warrior.enlist(self, "amar" if i == 0 else ["mewar", "mewar", "bhil"][i % 3], Vector2(GATE_X + [0.0, -0.9, 0.9, -0.5, 0.6, -0.9, 0.3][i], -14.5 - i * 1.25), 1.0, i < 3)
		w.posed = true
		w.yaw = 2.0
		w.pose("guard", 1.0)
		if i in [1, 2]:
			var f := FortKit.flame(0.5)
			w.add_child(f)
			f.position = Vector3(-0.42, 1.75, -0.2)
		came.append(w)
	await _haul_the_leaves(a)
	_free_hands(false, a)
	hud.caption("THE GATE IS OPEN", "Kunwar Amar Singh brings in the rest.", 1.8)
	Audio.sfx("victory", 0.0, -8.0)
	for i in came.size():
		came[i].posed = false
		came[i].go(Vector2(GATE_X + (i - 3) * 0.35, GATE_Z + 3.4), 5.0)
	await wait(1.5)
	hero._act("cleave", 0.25, 0.7)
	for i in came.size():
		var w := came[i]
		if i < 4:
			w.go(Vector2(GATE_X + 4.0 + i * 1.4, [-1.3, -2.2, -2.8, -1.9][i]), 4.6)
			band.men.append(w)
		else:                                     # these hold the gate behind him
			w.go(Vector2(GATE_X - 3.0 + (i - 4) * 2.9, GATE_Z + 3.0), 4.0)
			w.arrived.connect(func(): w.yaw = 1.0)
	await wait(1.3)
	await _walk_path([Vector3(GATE_X - 1.0, YARD_Y, 0.0)], 4.0)
	hero.rotation.y = -PI * 0.5
	hero.set_physics_process(true)
	_view = ""
	cam.target = hero
	_unblock()
	await wait(0.3)
	hud.caption("THE STABLE BY THE GATE", "The garrison has barred the road up the hill.\nBut it has left one of its war elephants behind.\nGAMEPLAY - FICTIONAL", 3.2)
	var tw2 := create_tween()
	tw2.tween_interval(2.0)
	tw2.tween_property(hud.fade, "color:a", 1.0, 0.6)
	await tw2.finished
	await _by_elephant()
	_on_foot_again()


## Up the hill. The screen is black when this is called, and when it is over.
func _by_elephant() -> void:
	_phase = "elephant"
	_view = "elephant"
	var waiting := [_triggers, _pending, checkpoints]       # the road he will walk later: he only seems to pass it
	_triggers = []
	_pending = []
	checkpoints = []
	band.following = false
	band.may_help = false
	_land.position.x = 330.0
	mount_road.open()
	cam.distance = 13.0
	cam.height = 2.9
	cam.look_up = 2.7
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.8)
	await wait(0.9)
	hud.toast("It walks by itself. Watch the road.", 2.6)
	cinematic(false)
	mount_road.go()
	await mount_road.over
	cinematic(true)
	hud.objective("")
	var left := mount_road.heart
	hud.caption(["IT STILL STANDS", "IT STILL STANDS", "IT CAME THROUGH", "IT CAME THROUGH", "THEY RAN FROM IT", "THEY RAN FROM IT", "NOTHING STOPPED IT"][left],
		("The men at the bend have seen it, and half of them are gone.\n" if left >= 4 else "It is bleeding, and the men at the bend have seen that too.\n") + "The guns would kill it here. Pratap sends it back, and goes on foot.", 3.4)
	Audio.sfx("trumpet", 0.03, -2.0)
	mount_road.ele.act("trumpet")
	await wait(3.8)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.8)
	await tw.finished
	mount_road.close()
	_land.position.x = 0.0
	_triggers = waiting[0]
	_pending = waiting[1]
	checkpoints = waiting[2]
	if left >= 4:
		_pending = _pending.filter(func(p): return p[1] != "minion" or p[0] > 410.0)
	_view = ""


func _on_foot_again() -> void:
	_cut_to(ROAD.x - 3.0)
	_unblock()
	_block(ROAD.x - 8.0)
	cam.bounds = Vector2(ROAD.x - 2.0, INF)
	band.may_help = true
	checkpoints.append(cp_pos)
	_phase = "road"
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.7)
	cinematic(false)
	hud.objective("Up the road to the palace.")


func _look_from(p: Vector3) -> void:
	if _eye_at == null:
		_eye_at = Node3D.new()
		add_child(_eye_at)
	_eye_at.global_position = p
	_eye_at.rotation = Vector3.ZERO
	cam.focus = null
	cam.target = _eye_at


# ------------------------------------------------------------------ act 4: the guns

func _under_fire() -> void:
	if _phase == "road":
		hud.toast("THE FORT'S GUNS! Do not stand where the ground glows.", 3.0)
		hud.objective("Up the road. Keep out of the glowing circles until you reach the guns.")
		_shot_t = 0.8


## One gun, one ball: the flash above, a glow where it will land, then the blow.
func _bombard(delta: float) -> void:
	_shot_t -= delta
	var hx := hero.global_position.x
	if _shot_t > 0.0 or hx < ROAD.x or hx > ROAD.y - 3.0 or hero.state == Hero3D.S.DEAD:
		return
	_shot_t = randf_range(3.0, 3.9)
	var g: Node3D = _guns[randi() % 2]
	var from := g.position + Vector3(-1.6, 1.35, 0)
	Combat3D.flash(from, Color(1.0, 0.7, 0.35), 4.0, 0.0, 0.18)
	Combat3D.smoke(from, Vector3(-1, 0.2, 0))
	Audio.sfx("cannon", 0.06, -5.0)
	cam.shake(1.5)
	var x := clampf(hx + hero.velocity.x * 0.85 + randf_range(-0.5, 0.5), ROAD.x - 1.0, ROAD.y - 1.0)
	_ball(from, Vector3(x, y(x), 0.0))


const BLAST := 1.75

func _ball(from: Vector3, to: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(BLAST * 2.5, BLAST * 1.9)
	ring.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow(1.0, Color.WHITE, 1.0).free()
	m.albedo_texture = _halo
	m.albedo_color = Color(1.0, 0.30, 0.08, 0.0)
	m.disable_fog = true
	ring.material_override = m
	add_child(ring)
	var slope := atan2(y(to.x + 0.8) - y(to.x - 0.8), 1.6)
	ring.position = to + Vector3(0, 0.10, 0)
	ring.rotation.z = slope
	var ball := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.16
	sp.height = 0.32
	sp.radial_segments = 12
	sp.rings = 6
	ball.mesh = sp
	ball.material_override = flat_mat(Color("17161a"), 0.6)
	add_child(ball)
	var secs := 1.25
	var t := 0.0
	while t < secs:
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / secs)
		ball.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * from.distance_to(to) * 0.22, 0)
		ring.set_meta("ring", t)
		m.albedo_color.a = 0.25 + 0.75 * k * (0.75 + 0.25 * sin(t * 26.0))
		ring.scale = Vector3.ONE * lerpf(1.25, 0.95, k)
		await get_tree().physics_frame
	ball.queue_free()
	ring.queue_free()
	Combat3D.flash(to + Vector3(0, 0.4, 0.3), Color(1.0, 0.66, 0.3), 3.0, 0.0, 0.14)
	for k in 3:
		Combat3D.dust(to + Vector3(randf_range(-0.7, 0.7), 0.1, randf_range(-0.2, 0.5)), 2.2)
	Audio.sfx("crumble", 0.1, -3.0)
	Combat3D.rumble(6.0, 60)
	if hero.is_on_floor() and absf(hero.global_position.x - to.x) < BLAST:
		hero.take_hit({"damage": 20.0, "dir": Vector3(signf(hero.global_position.x - to.x + 0.01), 0, 0), "unblockable": true, "knock": true})
	for f in get_tree().get_nodes_in_group("foe3d"):          # it does not choose whom it hits
		if f.alive() and f.archetype != "brute" and absf(f.global_position.x - to.x) < BLAST * 0.8:
			f.take_hit({"damage": 60.0, "heavy": true, "dir": Vector3(signf(f.global_position.x - to.x + 0.01), 0, 0)})


func _take_the_gun() -> void:
	_phase = "taking"
	hud.prompt("")
	cinematic(true)
	band.limit = GUN_X + 2.0
	await _walk_path([Vector3(GUN_X - 2.5, HIGH, 0.0)], 4.0)
	hero.rotation.y = -PI * 0.5
	hud.caption("THE GUNS ARE OURS", "Turn one on the palace gate.", 1.7)
	var g := _guns[0]
	for i in mini(3, band.men.size()):             # they put their shoulders to it
		var w := band.men[i]
		if w.clash == null:
			w.go(Vector2(GUN_X - 1.9 - i * 0.7, -1.2 - i * 0.9), 4.0)
	await wait(0.8)
	Audio.sfx("gate", 0.1, -8.0)
	var tw := create_tween()
	tw.tween_property(g, "rotation:y", PI, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_view = "gun"
	_look_from(Vector3((GUN_X + PALACE_GATE) * 0.5 + 0.6, HIGH, 0))
	await wait(0.9)
	cinematic(false)
	hero.set_physics_process(false)
	_phase = "gun"
	_reload = 0.2
	_aim_t = 0.0
	shots = 0
	struck = 0
	hud.show_only(["attack"])
	hud.prompt("ATTACK TO FIRE")
	hud.objective("Fire when the line of shot lies on the gate.")


const SHOT := 31.0
const DROP := 9.8

func _muzzle() -> Vector3:
	return _guns[0].position + Vector3(1.75, 1.42, 0)


## Where the ball crosses the line of the gate, above its sill.
func _lands(up: float) -> float:
	var from := _muzzle()
	var t := (PALACE_GATE - 0.6 - from.x) / (SHOT * cos(up))
	return from.y + SHOT * sin(up) * t - 0.5 * DROP * t * t - HIGH


func _on_mark(up: float, slack := 0.0) -> bool:
	var h := _lands(up)
	return h > 0.1 - slack and h < 4.2 + slack


func _lay_the_gun(delta: float) -> void:
	_aim_t += delta * (1.0 + 0.12 * struck)
	_reload -= delta
	_aim = deg_to_rad(12.5 + 10.5 * sin(_aim_t * 1.35))        # the crew raises and lowers it; he gives the word
	var ready := _reload <= 0.0
	if _dots.is_empty():
		for i in 22:
			var d := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.11
			s.height = 0.22
			s.radial_segments = 8
			s.rings = 4
			d.mesh = s
			d.material_override = flat_mat(Color("ffd98a"), 0.9, true)
			(d.material_override as StandardMaterial3D).disable_fog = true
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(d)
			_dots.append(d)
	var on := _on_mark(_aim)
	var from := _muzzle()
	var span := (PALACE_GATE - 0.9 - from.x) / (SHOT * cos(_aim))
	for i in _dots.size():
		var t := span * (i + 1) / _dots.size()
		var p := from + Vector3(SHOT * cos(_aim) * t, SHOT * sin(_aim) * t - 0.5 * DROP * t * t, 0.4)
		_dots[i].visible = ready and p.y > HIGH + 0.05
		_dots[i].position = p
		(_dots[i].material_override as StandardMaterial3D).albedo_color = Color("ffc24d") if on else Color("b9c6e2")
		_dots[i].scale = Vector3.ONE * (1.5 if on else 1.0)
	(_guns[0] as Node3D).rotation.z = -(_aim - 0.16) * 0.35
	if ready and hero.input_enabled and Input.is_action_just_pressed("attack"):
		_fire_the_gun()


func _fire_the_gun() -> void:
	shots += 1
	_reload = 2.3
	hud.prompt("")
	var from := _muzzle()
	var v := Vector3(cos(_aim), sin(_aim), 0) * SHOT
	var hit := _on_mark(_aim, 0.35)       # a thumb is a little late: the edge of the gate counts
	hero._act("cleave", 0.1, 1.2)
	Audio.sfx("cannon", 0.04, 0.0)
	Combat3D.flash(from, Color(1.0, 0.7, 0.35), 5.0, 0.0, 0.2)
	for k in 3:
		Combat3D.smoke(from + Vector3(k * 0.4, 0, 0), Vector3(1, 0.2, 0))
	cam.shake(5.0)
	var g := _guns[0]
	var tw := create_tween()
	tw.tween_property(g, "position:x", GUN_X - 0.7, 0.09)
	tw.tween_property(g, "position:x", GUN_X, 1.1).set_trans(Tween.TRANS_QUAD)
	var ball := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.2
	sp.height = 0.4
	ball.mesh = sp
	ball.material_override = flat_mat(Color("17161a"), 0.6)
	add_child(ball)
	var t := 0.0
	while true:
		t += get_physics_process_delta_time()
		var p := from + v * t + Vector3(0, -0.5 * DROP * t * t, 0)
		ball.position = p
		if p.x >= PALACE_GATE - 0.6 or p.y <= HIGH or t > 4.0:
			break
		await get_tree().physics_frame
	var at := ball.position
	ball.queue_free()
	Audio.sfx("crumble", 0.08, -1.0)
	Combat3D.dust(at, 2.6)
	if not hit:
		hud.toast("Too high." if at.y > HIGH + 1.0 else "Too low.", 1.2)
		if _phase == "gun":
			hud.prompt("ATTACK TO FIRE")
		return
	struck += 1
	Combat3D.splinters(at, Vector3(-1, 0.4, 0.3))
	Combat3D.flash(at, Color(1.0, 0.7, 0.4), 3.0, 0.0, 0.14)
	Audio.sfx("gate", 0.05, 0.0)
	cam.shake(6.0)
	if struck < 3:
		hud.toast(["The gate cracks!", "One more!"][struck - 1], 1.4)
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_palace_weights[i].hang_worse(Vector3(-0.02 * struck, -s * 0.07 * struck, 0))
			_palace_weights[i].jolt(-4.0)
		hud.prompt("ATTACK TO FIRE")
		return
	_gate_falls(at)


func _gate_falls(at: Vector3) -> void:
	_phase = "breach"
	hud.prompt("")
	hud.show_only([])
	for d in _dots:
		d.queue_free()
	_dots.clear()
	slowmo(0.4, 0.9)
	Audio.sfx("guard_break", 0.0, 0.0)
	for k in 5:
		Combat3D.dust(at + Vector3(randf_range(-0.5, 1.5), randf_range(-1.6, 1.4), randf_range(-1.2, 1.2)), 2.8)
		Combat3D.splinters(at + Vector3(0, randf_range(-1, 1), randf_range(-1, 1)), Vector3(-0.6, 0.6, randf_range(-0.6, 0.6)))
	_palace_weights[0].swing(1.6, 5.4)                       # away from the gun, both of them
	_palace_weights[1].topple(1.8, Vector3(3.0, 0, 0))
	hud.caption("THE PALACE GATE IS DOWN", "", 1.4)
	hero._act("cleave", 0.25, 0.7)
	for w in band.men:
		if w.clash == null:
			w.hail(1.2)
	await wait(1.7)
	_view = ""
	cam.target = hero
	hero.set_physics_process(true)
	hero._go(Hero3D.S.MOVE)
	band.limit = INF
	cp_pos = Vector3(GUN_X + 1.0, HIGH + 0.2, 0)
	checkpoints.append(cp_pos)
	_phase = "charge"
	for p in [[0.5, "minion"], [2.0, "minion"], [3.6, "soldier"], [5.0, "minion"], [6.4, "minion"], [8.0, "soldier"]]:
		foe_later(p[1], PALACE_GATE + p[0], HIGH)
	hud.objective("They come out to meet you. Into the palace!")


# ------------------------------------------------------------------ act 5: the terrace

func _enter_terrace() -> void:
	if boss:
		return
	boss = foe("captain", 522.0, HIGH, -1.0, "Abdullah Khan")
	_hold_back(boss, ARENA.x + 18.5)
	boss._model.scale = Vector3.ONE * 1.07
	boss.max_hp = 500.0
	boss.hp = 500.0
	boss.damage = 12.0
	boss.speed = 2.7
	boss.telegraph *= 1.10
	boss.poise = 0.80
	boss.weight = 1.8                 # a mace: the shield holds, the arm behind it pays
	boss.sticks = 1.9
	boss.turning = 250.0
	boss.strings = [
		[["cleave"], ["slash"], ["slash", "cleave"], ["backcut"]],
		[["slash", "cleave"], ["cleave", "cleave"], ["backcut", "slash"], ["slash~", "cleave"]]]
	boss.turned.connect(_sunrise)
	boss.defeated.connect(func(_f): _boss_down())
	boss.held_fast.connect(func():
		if not _told_fast:
			_told_fast = true
			hud.toast("THE MACE IS STUCK. NOW!", 1.8))
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))
	for p in [[534.5, -3.4, "sipahi"], [536.0, -4.6, "paidal"], [537.6, -3.5, "sipahi"], [539.2, -4.7, "paidal"], [540.6, -3.3, "sipahi"], [542.0, -4.4, "paidal"]]:
		garrison.append(Warrior.enlist(self, p[2], Vector2(p[0], p[1]), -1.0))


func _boss_start() -> void:
	if Champion.bars(self, _boss_start):          # his guard stands before him
		return
	if _phase in ["boss", "won"] or boss == null:
		return
	_phase = "boss"
	band.may_help = false             # the duel is his alone
	band.limit = ARENA.x + 1.0
	band.back = 1.5
	_unblock()
	_block(ARENA.x)
	_block(ARENA.y)
	cp_pos = Vector3(ARENA.x + 3.0, HIGH + 0.2, 0)
	checkpoints.append(cp_pos)
	cam.bounds = Vector2(ARENA.x + 7.0, ARENA.y - 7.0)
	hud.show_boss(boss)
	_let_loose(boss)
	boss.state = Foe3D.S.CHASE
	hud.caption("ABDULLAH KHAN", "He holds the fort, and he fights with a mace. Blocking it wears your arm out.\nDODGE the great blow: the mace sticks in the stones, and he is open.", 2.6)
	_titled = 3.6
	hud.objective("Defeat Abdullah Khan.")
	Audio.play_music("duel")
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.alive():
			f.queue_free()
	_pending.clear()


## Half beaten, he throws off his cloak; and the sun comes up on the two of them.
func _sunrise() -> void:
	boss.hold_off = 1.4
	boss.speed = 3.2
	boss.telegraph = maxf(0.42, boss.telegraph * 0.90)
	hud.toast("THE SUN IS COMING UP", 2.2)
	for mi in boss._model.find_children("*cloak*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = false
	var tw := create_tween()
	tw.tween_method(_daylight, _day, 0.86, 9.0)


func _boss_down() -> void:
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("ABDULLAH KHAN FALLS", 2.6)
	hud.prompt("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("mewar")
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y + 4.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	if _day < 0.86:
		_daylight(0.86)
	await wait(1.3)
	await claim("khan_gurz", boss)
	await wait(0.5)
	await _surrender()
	await _light_the_lamp()
	complete("KUMBHALGARH", "The fort was taken for Akbar in 1578, and Mewar won it back in the years after Dewair. Writers differ on the year, and on whether there was a fight at all.\n\nThe climb, the ride on the elephant, the guns and the duel are invented. The great lamps are an old story told of Rana Kumbha, who built the fort.")


## GAMEPLAY - FICTIONAL. The garrison lays down its swords and is spared.
func _surrender() -> void:
	cinematic(true)
	hero.rotation.y = -PI * 0.5
	band.limit = INF
	band.back = 0.0
	var x := minf(hero.global_position.x, ARENA.y - 9.0)
	for i in garrison.size():
		garrison[i].foot.x = minf(garrison[i].foot.x, x + 11.0 + i)
		garrison[i].go(Vector2(hero.global_position.x + 2.3 + i * 1.25, -0.9 - (i % 2) * 1.1), 3.4)
	var t := 0.0
	while t < 3.5 and garrison.any(func(w): return w.moving()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	for w in garrison:
		w.face(-1.0)
	await wait(0.35)
	for w in garrison:
		w.lay_down_sword()
		await wait(0.18)
	hud.caption("THE GARRISON LAYS DOWN ITS SWORDS", "Pratap spares every man of it.", 2.2)
	await wait(2.6)


## TRADITIONAL ACCOUNT. Rana Kumbha is said to have burned great lamps on the
## fort, so that the farmers in the valley could work by night.
func _light_the_lamp() -> void:
	var stand := Vector3(LAMP_X - 1.75, HIGH, -3.3)
	_view = "lamp"
	_look_from(Vector3(LAMP_X + 4.4, HIGH, -2.0))
	band.following = false
	for i in band.men.size():                      # they gather round, clear of the lamp
		if band.men[i].clash == null:
			band.men[i].go(Vector2(LAMP_X + [-3.4, 3.4, 5.0, 6.4, 7.7, 9.0, 10.2, 11.4][i % 8], [-3.6, -3.4, -2.3, -3.5, -2.4, -3.6, -2.5, -3.4][i % 8]), 3.4)
	await _walk_path([Vector3(LAMP_X - 2.4, HIGH, -1.2), stand], 2.4, "walk")
	hero.rotation.y = -0.75
	hero._act("block", 0.3, 0.45)
	await wait(0.7)
	var f := FortKit.flame(0.6)
	f.position = Vector3(LAMP_X, HIGH + 2.62, -4.55)
	add_child(f)
	var g := _glow(9.0, Color(1.0, 0.55, 0.2), 0.0)
	g.position = f.position + Vector3(0, 0.7, 0.2)
	add_child(g)
	_lamp_fire = [f, g]
	_fires.append(f.position + Vector3(0, 0.6, 1.2))
	Audio.sfx("checkpoint", 0.0, -4.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(f, "scale", Vector3.ONE * 2.5, 1.8)
	tw.tween_property(g, "modulate:a", 0.6, 1.8)
	tw.tween_method(_daylight, _day, 1.0, 5.0)
	tw.tween_method(func(k: float):
		for m in _flags:
			SideLevel.turn_flag(m, k), 0.0, 1.0, 2.5)
	await wait(1.0)
	hud.caption("THE LAMP OF KUMBHALGARH", "It is told that Rana Kumbha, who built this fort, burned great lamps on it,\nso that the farmers in the valley below could work by night.\nTRADITIONAL ACCOUNT", 4.2)
	hero.rotation.y = -0.4
	hero._play("idle", 0.4)
	for w in band.men:
		w.halt()
	await wait(2.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.6)
	hero._act("cleave", 0.3, 0.6)
	await wait(3.6)


func kept() -> Array[String]:
	return ["woken"]


func act() -> String:
	match _phase:
		"foot":
			return "foot" if cp_pos.x > 20.0 else ""
		"climb":
			return "climb"
		"wall":
			return "wall"
		"yard":
			return "gate"
		"elephant":
			return "elephant"
		"road":
			return "guns"
		"gun", "charge":
			return "gun"
		"boss":
			return "duel"
	return ""


func deed_done() -> bool:
	return not woken


# ------------------------------------------------------------------ running it

func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("wind")
	cam.distance = 8.6
	cam.lead = 2.2
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	cinematic(true)
	Audio.play_music("raat")
	cam.open_on(hero, Vector3(1.55, 1.62, 2.25), Vector3(0.30, 1.42, 0))
	hud.caption("KUMBHALGARH", "After Dewair.  A night with a late moon.\nThe great fort of his fathers has been in Mughal hands since 1578.\nBhamashah, his minister and an old soldier, has found a low stretch of the wall.", 3.8)
	await wait(4.6)
	cinematic(false)
	band.following = true
	_phase = "foot"


## Test shortcut (start_at, or SIDE_START=climb|wall|gate|guns|gun|duel).
func _skip_to(to: String) -> void:
	Audio.play_music("raat")
	var x: float = {"climb": LADDER_X - 5.0, "wall": WALK.x + 6.0, "gate": YARD.x + 3.0, "elephant": YARD.y, "guns": YARD.y, "gun": GUN_X - 6.0, "duel": ARENA.x - 2.0}.get(to, 0.0)
	if to in ["foot", "wall", "guns"]:
		x = at(x)
	for t in _triggers:
		if t[0] < x:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 4.0)
	for r in band._rivals:
		if r[0] < x + 4.0:
			r[4] = true
	_phase = {"climb": "foot", "wall": "wall", "gate": "yard", "elephant": "road", "guns": "road", "gun": "road", "duel": "charge"}.get(to, "foot")
	if to == "gate":
		_enter_yard()
	else:
		_cut_to(x)
	if to in ["elephant", "guns", "gun", "duel"]:
		for i in 4:
			band.recruit("amar" if i == 0 else "mewar", band._spot(i, x))
		_leaves[0].rotation.y = -1.72
		_leaves[1].rotation.y = 1.72
		_beam.position = _beam_down
		_beam.rotation.y = 1.42
	if to in ["gun", "duel"]:
		_pending.clear()
	if to == "duel":
		_palace_doors[0].rotation.y = -PI * 0.5 + 1.6
		_palace_doors[1].rotation = Vector3(-1.52, -PI * 0.5, 0)
		_palace_doors[1].position += Vector3(0.9, 0.16, 0)
		_guns[0].rotation.y = PI
		_enter_terrace()
	_daylight(_light_for(x))
	if to == "elephant":
		hud.fade.color.a = 1.0
		cinematic(true)
		await _by_elephant()
		_on_foot_again()


func tick(delta: float) -> void:
	if hero == null:
		return
	_by_firelight(delta)
	if _phase == "intro":
		return
	var hx := hero.global_position.x
	var want := _light_for(hx)
	if _phase in ["wall", "road", "charge", "boss"] and want > _day + 0.002 and boss == null:
		_daylight(move_toward(_day, want, 0.05 * delta))
	match _phase:
		"foot":
			# the wall's low stretch is as far as the path goes
			hero.global_position.x = minf(hx, LADDER_X + 6.0)
			if hx > LADDER_X - 6.0 and _foes(26.0, 80.0) == 0:
				band.settle()
			if hx > LADDER_X - (1.6 if _ladders_up() else 6.8) and _foes(26.0, 80.0) == 0 and band.in_fight() == 0 and hero.state == Hero3D.S.MOVE and hero.is_on_floor():
				_to_the_ladders()
		"yard":
			# up to the wall and no further: whoever comes running from the road stands
			# behind it, and if he counted, the gate would never open
			if _foes(YARD.x, YARD.y - 6.0) == 0:
				band.settle()
				var way := "TO THE GATE  »" if hx < GATE_X else "«  TO THE GATE"
				if hud._prompt.text != way:
					hud.prompt(way)
				if absf(hx - GATE_X) < 1.6 and band.in_fight() == 0 and hero.state == Hero3D.S.MOVE and hero.is_on_floor():
					_open_the_gate()
		"road":
			hero.global_position.x = minf(hx, PALACE_GATE - 6.0)
			if hx > GUN_X - 8.0 and _foes(444.0, PALACE_GATE) == 0:
				band.settle()
			if hx > GUN_X - 4.0 and _foes(444.0, PALACE_GATE) == 0 and band.in_fight() == 0 and hero.state == Hero3D.S.MOVE and hero.is_on_floor():
				_take_the_gun()


func on_respawn() -> void:
	hud.prompt("")
	if _phase == "elephant":
		mount_road.again()
		return
	band.regroup(cp_pos.x)
	match _phase:
		"climb":                         # back at the foot of the ladders, and up again
			_phase = "foot"
			slips += 1
			hud.set_climbing(false)
			if hold:
				hold.active = false
			for s in _stones:
				s[0].queue_free()
			_stones.clear()
			for r in _ropes:
				if is_instance_valid(r[1]):
					r[1].carried = false
					if r[2]:
						r[2].active = false
					if not r[1]._blade.is_empty() and not r[1].archer:
						(r[1]._blade.mesh as MeshInstance3D).visible = true
			hero.arm()
			hero.global_position = Vector3(LADDER_X - 5.0, y(LADDER_X) + 0.2, 0)
			band.following = true
		"wall":
			for l in _logs:
				if l[0]:
					l[0].queue_free()
			_logs.clear()
			_log_t = 1.2
			if rollers.is_empty() and cp_pos.x < LOG_RUN.x:
				for t in _triggers:
					if t[0] == LOG_RUN.x + 2.0:
						t[2] = false
		"road":
			_shot_t = 3.0
		"boss":
			if is_instance_valid(boss):
				boss.rally()


func _physics_process(d: float) -> void:
	if cam == null or hero == null:
		return
	_titled -= d
	_land.position.y = cam.global_position.y - (60.0 if hero.global_position.x < 100.0 else 0.0)      # below the wall there is only sky over it
	match _phase:
		"climb":
			_climb(d)
			_fall_stones(d)
		"wall", "stair":
			_roll_logs(d)
		"road":
			_bombard(d)
		"gun":
			_lay_the_gun(d)
	cam.focus = null if hero.state == Hero3D.S.DEAD or _view != "" or _titled > 0.0 or _phase in ["climb", "over", "ladders", "top"] else hero._nearest_foe(4.5)
	var close := cam.focus != null
	var set_: Array = [6.6 if close else 8.8, 1.6, 1.35 if close else 1.8, 2.2]       # distance, height, aim, lead
	if _view == "gate":
		set_ = [10.5, 2.3, 2.5, 0.0]
	elif _view == "gun":
		set_ = [21.5, 3.6, 3.7, 0.0]
	elif _view == "lamp":
		set_ = [9.6, 2.0, 2.6, 0.0]
	elif _view == "elephant":
		set_ = [13.0, 2.9, 2.7, 3.6]
	elif _phase in ["climb", "over"]:
		set_ = [9.8, 2.0, 2.45, 0.0]
	elif _phase == "ladders":
		set_ = [11.0, 2.0, 2.5, 0.0]
	elif _phase in ["top", "wall", "stair"]:
		set_ = [7.0 if close else 9.4, 2.7, 1.45 if close else 1.9, 2.2]             # above the parapet, over the cloud
	elif _phase in ["boss", "won"]:
		set_ = [7.0 if close else 9.2, 2.5, 1.45 if close else 1.9, 1.6]
	elif _phase in ["road", "charge"]:
		set_ = [7.0 if close else 9.6, 2.1, 1.4 if close else 2.0, 2.4]
	var k := 0.05 if _view == "" else 0.04
	cam.distance = lerpf(cam.distance, set_[0], k)
	cam.height = lerpf(cam.height, set_[1], k)
	cam.look_up = lerpf(cam.look_up, set_[2], k)
	cam.lead = lerpf(cam.lead, set_[3], k)


func _exit_tree() -> void:
	FortKit.material().set_shader_parameter("tint", Color.WHITE)       # the other chapters share the stone
	FortKit.material().set_shader_parameter("sat", 0.72)
