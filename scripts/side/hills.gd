class_name Hills
extends SideLevel
## THE ARAVALLI HILLS, the rains of 1576. The second chapter: on foot, with
## Rana Punja's Bhils, against a column that carries grain to Gogunda.
##   Act 1 "The High Path": rain covers his steps and tall grass hides him. A
##          man on watch who has not seen him falls to one cut.
##   Act 2 "The Ambush": his signal closes the road before and behind. Each
##          guard beaten, the Bhils lead that part of the ponies away.
##   Act 3 "Vanish": the relief comes up the road; he runs for the rope bridge
##          with them at his heels.
##   Act 4 The captain of the column, below the falls, with the bridge gone.
##   Act 5 "The River": the grain goes down the flooded stream on a raft (RaftRide).
##   After it, some years on: the hidden camp and Bhamashah's gift (HiddenCamp).
## GAMEPLAY - FICTIONAL: the raid, the column, its captain and the duel.
## INSPIRED BY HISTORY (no source opened yet): the army at Gogunda short of grain, and the Bhils at
## Mewar's side (documentation/HISTORICAL_REFERENCES.md).

const EDGE := 126.0              ## where the high path looks down on the road
const ROAD := Vector2(144.0, 262.0)
const MACHANS := [149.0, 185.0, 222.0]
const DECK := 3.56               ## floor of a machan above the ground
const PONIES := [Vector2(150.0, 161.0), Vector2(184.0, 195.0), Vector2(221.0, 232.0)]
const GROUPS := [Vector2(140.0, 172.0), Vector2(172.0, 208.0), Vector2(208.0, 250.0)]
const LOGS := [276.0, 303.0, 331.0, 362.0]
const GAPS := [Vector2(288.0, 289.5), Vector2(345.0, 346.6)]
const DEADFALL := 338.0
const BRIDGE := Vector2(384.0, 400.0)
const ARENA := Vector2(411.0, 441.0)
const FALLS_X := 427.0
## Tall grass beside the high path. While he is in it nobody sees him from afar.
## There is some between any two men on watch, so each can be reached unseen.
const COVER := [Vector2(12.0, 20.5), Vector2(35.0, 43.0), Vector2(48.3, 50.3), Vector2(58.0, 67.0), Vector2(72.4, 74.6), Vector2(78.4, 80.6),
	Vector2(88.0, 96.5), Vector2(102.3, 104.3), Vector2(107.8, 109.8), Vector2(113.3, 114.9)]

## Debug builds and tests can start at "ambush", "vanish", "duel", "raft" or "camp".
static var start_at := ""

var profile := PackedVector2Array()
var band: WarBand
var kit: FortKit
var bridge: RopeBridge
var boss: Foe3D
var ponies: Array = [[], [], []]
var bows: Array[Warrior] = []        ## Bhils on the machans
var pursuers: Array[Warrior] = []
var chase_x := NAN                   ## the first of the men behind him
var seen := 0                        ## how often he was noticed on the high path
var freed := 0                       ## parts of the column led away
var caught := 0
var _phase := "intro"
var _lead_man: Warrior
var _bow_t := 2.0
var _arrow_t := 2.0
var _hint := ""
var _said_ms := -20000
var _walls := {}
var _rain: ShaderMaterial
var _rain_card: ColorRect
var _shafts: Array = []
var _strips: Array = []
var _mists: Array = []
var _pools: Array = []
var _eye_at: Node3D                  ## what the camera looks at when it leaves him
var _view := ""
var _day := 0.0
var _shield: Node3D
var camp: HiddenCamp
var raft: RaftRide
var close_up := 0.0                  ## the camera this near, for a scene he only looks on at
var _titled := 0.0                   ## his name is on the screen: the camera stays wide


func build() -> void:
	level_id = "hills"
	motes = Color(0, 0, 0, 0)            # rain
	hero_id = "pratap"
	captain_model = "salar"
	photographed(Scenery.FOREST, "res://assets/env/photo2/earth")
	build_environment(Color("93a5a6"), load("res://assets/env/photo2/sky_rain.jpg"))
	sky.set_shader_parameter("tex2", load("res://assets/env/photo2/sky_dawn.jpg"))
	sky.set_shader_parameter("span", 0.46)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.62, -0.78, -0.42))
	ground_tint = Color(1.55, 1.50, 1.40)
	meadow = 1.0
	near_shade = 0.34
	Scenery.moss = Color("56702f")
	scenery.leaf_tint = Color(0.55, 0.84, 0.46)
	scenery.grass_tint = Color(0.50, 0.84, 0.42)
	scenery.rock_tint = Color(0.70, 0.74, 0.76)
	scenery.wood_tint = Color(0.80, 0.90, 0.72)
	for kind in ["rock", "cliff"]:
		var rm := Scenery.material(kind, scenery.rock_tint)
		rm.set_shader_parameter("grey", 0.62)
		rm.set_shader_parameter("dust", Color("56643f") if kind == "cliff" else Color("5d6750"))
	profile = PackedVector2Array([
		Vector2(-44, 11.2), Vector2(-6, 10.2), Vector2(22, 10.5), Vector2(34, 9.9), Vector2(36, 9.4), Vector2(56, 9.0),
		Vector2(74, 9.7), Vector2(90, 9.5), Vector2(92.5, 8.8), Vector2(112, 8.9), Vector2(EDGE, 9.0),
		Vector2(127.8, 6.6), Vector2(131.4, 6.2), Vector2(133.2, 3.6), Vector2(136.8, 3.2), Vector2(138.4, 0.9), Vector2(144, 0.1), Vector2(150, 0.0),
		Vector2(262, 0.0), Vector2(GAPS[0].x - 0.01, 0.8), Vector2(GAPS[0].x, 0.1), Vector2(GAPS[0].y, 0.1), Vector2(GAPS[0].y + 0.01, 0.85),
		Vector2(318, 2.4), Vector2(GAPS[1].x - 0.01, 3.2), Vector2(GAPS[1].x, 2.5), Vector2(GAPS[1].y, 2.5), Vector2(GAPS[1].y + 0.01, 3.2),
		Vector2(370, 4.4), Vector2(BRIDGE.x, 4.6), Vector2(BRIDGE.x + 0.7, -9.5), Vector2(BRIDGE.y - 0.7, -9.5), Vector2(BRIDGE.y, 4.6),
		Vector2(410, 4.5), Vector2(470, 4.5)])
	ground(profile)
	ground_mat.set_shader_parameter("wet", 1.0)
	ground_mat.set_shader_parameter("face_gain", 2.1)
	ground_mat.set_shader_parameter("turf", Color(0.92, 1.0, 0.86))
	kit = FortKit.new()
	add_child(kit)
	_country()
	_falls_and_gorge()
	_made_things()
	_people()
	_high_path()
	_road()
	_flight()
	_weather()
	camp = HiddenCamp.plan(self)
	RaftRide.plan(self)
	cp_pos = Vector3(-6, 10.4, 0)
	_daylight(0.0)


func y(x: float) -> float:
	if bridge and not bridge.gone and x > BRIDGE.x and x < BRIDGE.y:
		return bridge.deck(x)
	if x > RaftRide.FROM - 10.0:
		return height_at(raft.deck, x)
	return height_at(profile if x < 520.0 else camp.profile, x)


## Banks close in on the road and the ravine; the gorge runs back out of sight.
func ground_y(p: PackedVector2Array, x: float, z: float) -> float:
	var h := super(p, x, z)
	if raft and x > RaftRide.FROM - 25.0:
		return raft.bed(x, z)
	if x > 520.0:                                      # the camp lies in a hollow
		return h + smoothstep(-8.0, -20.0, z) * 3.4
	var bank := smoothstep(-4.5, -15.0, z)
	for g in GAPS:                                     # the streams rise a little way up the bank
		if x > g.x - 0.05 and x < g.y + 0.05:
			h += (height_at(p, g.x - 0.2) - height_at(p, x)) * smoothstep(-4.2, -7.0, z)
	if x > BRIDGE.x - 1.5 and x < BRIDGE.y + 1.5:
		return minf(h, height_at(p, x) + 1.0)
	var steep := smoothstep(134.0, 150.0, x) * 4.6 + smoothstep(262.0, 290.0, x) * 1.6 - smoothstep(366.0, 380.0, x) * 3.0
	if x > ARENA.x - 6.0:
		steep = -0.2
		bank = smoothstep(-3.0, -5.0, z)            # the pool lies here
		h = height_at(p, x)
	elif x < 134.0:
		steep = 1.6 * smoothstep(0.0, 1.0, _hills.get_noise_1d(x * 0.8) + 0.4)
	return h + bank * steep


func ground_at(x: float, z: float) -> float:
	for m in MACHANS:
		if absf(x - m) < 1.8 and z < -5.2 and z > -7.8:
			return ground_y(profile, m, -6.4) + DECK
	if x > BRIDGE.x and x < BRIDGE.y and absf(z) < 1.3:
		return y(x)
	if raft and x > RaftRide.FROM - 10.0:              # on the raft, or on the bank
		return raft.water_at(x) + RaftRide.DECK if absf(z) < 2.0 else raft.bed(x, z)
	return ground_y(profile if x < 520.0 else camp.profile, x, z)


# ------------------------------------------------------------------ rain and light

## 0 = the heart of the rain, 1 = sun on the falls.
func _daylight(k: float) -> void:
	_day = k
	Scenery.light(Color(0.84, 0.92, 0.95).lerp(Color(1.18, 1.10, 0.92), smoothstep(0.2, 1.0, k)))
	sky.set_shader_parameter("turn", smoothstep(0.45, 1.0, k) * 0.8)
	var haze := Color("879a9d").lerp(Color("d9dcc2"), smoothstep(0.35, 1.0, k))
	env.background_color = haze
	env.fog_light_color = haze
	fog = lerpf(0.0092, 0.0055, k)
	env.ambient_light_color = Color("8ea3ae").lerp(Color("aebbc0"), k)
	env.ambient_light_energy = lerpf(1.02, 0.86, k)
	sun.light_color = Color("d6e2e4").lerp(Color("ffe3b0"), smoothstep(0.2, 1.0, k))
	sun.light_energy = lerpf(0.80, 1.50, smoothstep(0.1, 1.0, k))
	sky.set_shader_parameter("tint", Color(1.05, 1.12, 1.14).lerp(Color(1.05, 1.02, 0.94), k))
	for s in _strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", (s[1] as Color).lerp(s[2], k))
		(s[0] as ShaderMaterial).set_shader_parameter("gain", lerpf(0.80, 1.18, k))
	for m in _mists:
		(m as ShaderMaterial).set_shader_parameter("amount", lerpf(0.40, 0.20, k))
		(m as ShaderMaterial).set_shader_parameter("color", Color("a3b4b8").lerp(Color("e6e6d2"), k))
	for m in _shafts:
		(m as ShaderMaterial).set_shader_parameter("amount", 0.34 * smoothstep(0.55, 1.0, k))
	if _rain:
		var r := 1.0 - smoothstep(0.35, 0.8, k)
		_rain.set_shader_parameter("amount", r * lerpf(1.0, 0.75, smoothstep(0.0, 0.4, k)))
		_rain_card.visible = r > 0.01


func _light_for(x: float) -> float:
	if x > ARENA.x - 9.0:
		return 0.72
	return smoothstep(100.0, 200.0, x) * 0.22 + smoothstep(330.0, 400.0, x) * 0.22


func _weather() -> void:
	var cl := CanvasLayer.new()          # under the buttons, over the picture
	cl.layer = 1
	_rain_card = ColorRect.new()
	_rain_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain = ShaderMaterial.new()
	_rain.shader = preload("res://shaders/rain.gdshader")
	_rain_card.material = _rain
	_rain_card.resized.connect(func(): _rain.set_shader_parameter("wide", _rain_card.size.x / maxf(1.0, _rain_card.size.y)))
	cl.add_child(_rain_card)
	add_child(cl)


# ------------------------------------------------------------------ the country

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, wet: Color, dry: Color, mh := 0.3, slope := 0.30) -> void:
	var s := scenery.rise(tex, x, sy, z, w, haze, mist, flip, order, wet, mh, slope)
	_strips.append([s.material_override, wet, dry])


## The edge of the great wood, one long line of it.
func _wood_edge(from: float, to: float, foot: Callable) -> void:
	for s in scenery.row(load("res://assets/env/photo2/wood.webp"), from, to, -64.0, 84.0, foot, 0.42, 0.46, -30, Color("879a9c"), 0.30):
		_strips.append([s.material_override, Color("879a9c"), Color("c4cdb0")])


func _open(x: float) -> bool:
	return x < BRIDGE.x - 2.4 or x > BRIDGE.y + 2.4


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if not _open(x) or (x > ARENA.x - 5.0 and z < -3.4 and z > -16.0):
		return
	if prop.begins_with("grass"):
		sink = (0.24 if z > 1.5 else 0.12) * s.y
	if prop.begins_with("teak") or prop.begins_with("bamboo"):
		for m in MACHANS:
			if absf(x - m) < 3.0 and z > -10.0:
				return
	scenery.add(prop, Vector3(x, ground_y(profile, x, z) - sink, z), s, randf() * TAU)


func _covered(x: float) -> bool:
	for c in COVER:
		if x > c.x and x < c.y:
			return true
	return false


func _country() -> void:
	seed(1577)
	var range := load("res://assets/env/photo2/hills_wet.webp")
	for i in 6:
		_strip(range, -330 + i * 400.0, -62, -520, 540, 0.62, 0.50, i % 2 == 1, -50 - i % 2, Color("93a5ab"), Color("d3d8c8"), 0.42)
	for i in 5:
		_strip(range, -120 + i * 190.0, [-20.0, -32.0, -36.0, -34.0, -34.0][i], -190, 260, 0.52, 0.45, i % 2 == 0, -40 - i % 2, Color("8ea1a6"), Color("cdd4bf"), 0.34)
	_wood_edge(-110.0, 700.0, func(x: float): return height_at(profile, clampf(x, -44.0, 460.0)) - 4.0)
	# the wood: teak standing back from the path, bamboo in clumps, all of it over fern
	var x := -44.0
	while x < 470.0:
		var gorge := smoothstep(262.0, 292.0, x) * (1.0 - smoothstep(372.0, 384.0, x))
		var falls := x > ARENA.x - 8.0
		if not falls:
			if randf() < 0.80 - 0.35 * gorge:
				_put("teak%d" % (randi() % 3), x, randf_range(-11.0, -6.6) - gorge * 2.0, Vector3(1.0, randf_range(0.9, 1.15), 1.0) * randf_range(0.80, 1.05))
			# one farther back; beyond them the painted wood takes over (more only costs frames)
			_put("teak%d" % (randi() % 3), x + randf_range(-4, 4), randf_range(-34, -13), Vector3.ONE * randf_range(1.0, 1.4))
			if randf() < 0.42:
				_put("bamboo%d" % (randi() % 2), x + randf_range(-3, 3), randf_range(-9.0, -4.6), Vector3.ONE * randf_range(0.75, 1.1), 0.1)
		elif absf(x - FALLS_X) > 17.0:
			_put("teak%d" % (randi() % 3), x, randf_range(-24, -17), Vector3.ONE * randf_range(0.9, 1.2))
		x += randf_range(5.0, 9.5)
	x = -42.0
	while x < 470.0:                                   # undergrowth behind the path
		_put("fern%d" % (randi() % 3), x, randf_range(-6.2, -2.2), Vector3.ONE * randf_range(0.75, 1.25))
		if randf() < 0.55:
			_put("shrub%d" % (randi() % 2), x + randf_range(-1, 1), randf_range(-8.5, -3.4), Vector3.ONE * randf_range(0.8, 1.45))
		if randf() < 0.5:
			_put("fern%d" % (randi() % 3), x + randf_range(-1, 1), randf_range(-12.0, -6.0), Vector3.ONE * randf_range(1.0, 1.7))
		x += randf_range(1.5, 2.9)
	x = -40.0
	while x < 470.0:                                   # and at the frame's edge, low
		if randf() < 0.45:
			_put("fern%d" % (randi() % 3), x, randf_range(3.0, 4.4), Vector3.ONE * randf_range(0.5, 0.8), 0.12)
		if randf() < 0.5:
			_put("rock%d" % (randi() % 6), x + randf_range(-1, 1), randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.34), 0.5), 0.1)
		x += randf_range(2.2, 5.0)
	for i in 1500:
		var gx := randf_range(-44, 470)
		var gz := randf_range(-15, 4.6)
		if absf(gz) < 1.5 or _hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.25:
			continue
		var s := randf_range(0.6, 1.1) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.9, 1.4), s))
	for c in COVER:                                    # the tall grass he goes through
		var gx: float = c.x
		while gx < c.y:
			for gz in [-1.35, -0.75, 0.62, 1.15]:
				var s := randf_range(1.05, 1.35)
				_put("grasstall", gx + randf_range(-0.3, 0.3), gz + randf_range(-0.25, 0.25), Vector3(s, s * randf_range(1.35, 1.7) * (0.40 if gz > 0.0 else 1.0), s))      # before him no higher than his belt: the watchers do not see him, you do
			gx += 0.42
	x = -40.0
	while x < 382.0:                                   # wet rock: shoulders on the hill, walls along the road and the ravine
		var wall := smoothstep(140.0, 156.0, x)
		var h := lerpf(randf_range(1.2, 2.6), randf_range(1.6, 3.2), wall)
		_put("rock%d" % (randi() % 6), x + randf_range(-2, 2), randf_range(-15, -8), Vector3(randf_range(0.9, 1.5), randf_range(0.6, 1.0), randf_range(0.8, 1.2)) * h, h * 0.36)      # deep enough that no rock stands on its toe
		x += randf_range(6.0, 13.0)
	x = 268.0
	while x < 380.0:                                   # cliffs of the ravine
		var i := randi() % 3
		var w: float = [17.0, 15.0, 20.0][i]
		var z := randf_range(-13.5, -11.0)
		scenery.add("cliff%d" % i, Vector3(x + w * 0.5, ground_y(profile, minf(x + w * 0.5, 378.0), -8.0) - 1.2, z), Vector3(1, randf_range(0.8, 1.05), 1), randf_range(-0.16, 0.16))
		for k in 3:
			var at := Vector3(x + randf_range(2.0, w - 2.0), y(x) + randf_range(4.6, 7.2), z + 1.5)
			var big := randf_range(0.9, 1.4)
			var turn := randf_range(-0.3, 0.3)
			if at.x < 372.0:                              # the last wall ends at the gorge
				scenery.add("creeper%d" % (k % 2), at, Vector3.ONE * big, turn)
		x += w * randf_range(0.78, 0.98)
	for e in [128.0, 133.0, 138.0]:                    # the ledges down to the road
		for k in 5:
			scenery.add("rock%d" % (randi() % 6), Vector3(e + randf_range(-1.0, 1.2), y(e) - 0.7, -2.6 - k * 1.7), Vector3.ONE * randf_range(1.2, 2.1), randf() * TAU)
		scenery.add("rock%d" % (randi() % 6), Vector3(e, y(e) - 0.9, 2.9), Vector3(1.4, 0.8, 0.9), randf() * TAU)
		for k in 9:                                    # and what grows on them
			var lz: float = [-1.9, -2.8, -3.9, -5.2, 2.4, 3.2, 4.2, -6.5, 5.2][k]
			var lx: float = e + randf_range(-1.6, 1.4)
			scenery.add("fern%d" % (k % 3), Vector3(lx, ground_y(profile, lx, lz) - 0.15, lz), Vector3.ONE * randf_range(0.6, 1.1), randf() * TAU)
	for g in GAPS:                                     # stones along the two streams
		for k in 7:
			for s in [g.x - 0.5, g.y + 0.5]:
				scenery.add("rock%d" % (randi() % 6), Vector3(s + randf_range(-0.2, 0.2), y(g.x - 0.6) - 0.55, -1.9 - k * 1.2), Vector3.ONE * randf_range(0.6, 1.0), randf() * TAU)
			for s in [g.x - 0.35, g.y + 0.35]:
				var fz := 2.3 + k * 1.05 + randf_range(-0.3, 0.3)
				scenery.add("rock%d" % (randi() % 6), Vector3(s + randf_range(-0.35, 0.35), y(g.x - 0.6) - 0.62, fz), Vector3(randf_range(0.6, 1.1), randf_range(0.5, 0.75), randf_range(0.7, 1.2)), randf() * TAU)
				if k < 4:
					scenery.add("fern%d" % (randi() % 3), Vector3(s + signf(s - g.x - 0.7) * randf_range(0.2, 0.6), y(g.x - 0.6) - 0.1, fz + 0.4), Vector3.ONE * randf_range(0.4, 0.7), randf() * TAU)
					scenery.add("fern%d" % (randi() % 3), Vector3(s + signf(s - g.x - 0.7) * randf_range(0.2, 0.6), y(g.x - 0.6) - 0.1, -1.9 - k * 1.1), Vector3.ONE * randf_range(0.5, 0.9), randf() * TAU)


func _water(at: Vector3, size: Vector2, deep: Color, bright: Color) -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	w.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/river.gdshader")
	m.set_shader_parameter("ripple", FortKit.noise())
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("sky", bright)
	m.set_shader_parameter("foam", Color(0.92, 0.95, 0.94))
	w.material_override = m
	w.position = at
	add_child(w)
	_pools.append(m)


func _falls_and_gorge() -> void:
	# the gorge under the bridge
	_water(Vector3((BRIDGE.x + BRIDGE.y) * 0.5, -5.6, -46.0), Vector2(BRIDGE.y - BRIDGE.x + 4.0, 120.0), Color(0.10, 0.17, 0.16), Color(0.55, 0.64, 0.66))
	for side in [BRIDGE.x, BRIDGE.y]:
		var into := 1.0 if side == BRIDGE.x else -1.0
		var z := -54.0
		while z < 9.0:
			for tier in 4:
				var s := randf_range(1.7, 2.6)
				var foot: float = height_at(profile, side - into * 1.5) - 1.7 - tier * 2.4
				var zz := z + randf_range(-0.8, 0.8)
				if tier == 0 and zz > -4.0:          # (nothing between us and the bridge)
					foot -= 1.0 if zz < 2.0 else 2.2
				scenery.add("rock%d" % (randi() % 6), Vector3(side + into * randf_range(-0.5, 0.35), foot, zz), Vector3(s * 0.8, s, s), randf() * TAU)
			z += 3.4
	for z in [-14.0, -20.0, -27.0, -36.0]:             # woods on both lips of it
		for side in [BRIDGE.x - randf_range(4.0, 7.0), BRIDGE.y + randf_range(4.0, 7.0)]:
			scenery.add("teak%d" % (randi() % 3), Vector3(side, 4.4, z), Vector3.ONE * randf_range(0.9, 1.2), randf() * TAU)
	for g in GAPS:                                     # running water in the two streams
		_water(Vector3((g.x + g.y) * 0.5, y(g.x + 0.3) + 0.16, 0.8), Vector2(g.y - g.x, 15.0), Color(0.16, 0.24, 0.22), Color(0.62, 0.70, 0.70))
	# the falls
	var base := y(FALLS_X) - 0.35
	var cliff: Texture2D = load("res://assets/env/photo2/falls.webp")
	var wide := 56.0
	var tall := wide * cliff.get_height() / cliff.get_width()
	# the wall with the falls, and on the right the same rock carried on, turned round
	for part in [[FALLS_X, wide, Vector2(0.0, 1.0), 0.05], [FALLS_X + wide * 0.68, wide * 0.36, Vector2(1.0, 0.64), 0.0]]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(part[1], tall)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/falls_photo.gdshader")
		m.set_shader_parameter("tex", cliff)
		m.set_shader_parameter("noise", FortKit.noise())
		m.set_shader_parameter("part", part[2])
		m.set_shader_parameter("slope", part[3])
		m.set_shader_parameter("haze_amount", 0.08)
		m.render_priority = -20
		mi.material_override = m
		mi.position = Vector3(part[0], base - tall * 0.115 + tall * 0.5, -13.4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_strips.append([m, Color("879a9c"), Color("c4cdb0")])
	for t in [[-30.0, -12.8, "teak0", 1.0], [-26.6, -12.9, "crag0", 1.5], [-25.0, -12.6, "crag0", 1.1], [-27.0, -12.2, "dhok0", 1.2], [-22.5, -12.2, "shrub0", 1.6], [-19.0, -11.6, "fern0", 1.8], [31.0, -11.0, "teak1", 0.95], [36.0, -11.5, "bamboo0", 1.0]]:
		scenery.add(t[2], Vector3(FALLS_X + t[0], base, t[1]), Vector3.ONE * t[3])
	_water(Vector3(FALLS_X, y(FALLS_X) - 0.10, -8.6), Vector2(33.0, 10.4), Color(0.13, 0.22, 0.21), Color(0.62, 0.70, 0.70))
	for i in 46:                                       # stones round the pool
		var a := randf() * TAU
		var p := Vector2(FALLS_X + cos(a) * randf_range(14.5, 17.0), -8.6 + sin(a) * 5.4)
		if p.y > -3.4:
			p.y = randf_range(-3.9, -3.1)
		var s := randf_range(0.35, 1.0)
		scenery.add("rock%d" % (randi() % 6), Vector3(p.x, y(FALLS_X) - 0.18 * s, p.y), Vector3(s, s * 0.7, s), randf() * TAU)
	for i in 26:
		var fx := FALLS_X + randf_range(-20.0, 20.0)
		if absf(fx - FALLS_X) > 3.4:
			scenery.add("fern%d" % (randi() % 3), Vector3(fx, y(FALLS_X) - 0.1, randf_range(-3.9, -3.2) if i % 2 else randf_range(-13.0, -11.6)), Vector3.ONE * randf_range(0.7, 1.3), randf() * TAU)
	for k in 3:                                        # spray
		var card := FortKit.mist(Vector2(13.0 - k * 2.0, 3.6))
		card.position = Vector3(FALLS_X + (k - 1) * 3.0, y(FALLS_X) - 0.3, -10.4 + k * 0.9)
		add_child(card)
		_mists.append(card.material_override)
	for k in 5:                                        # sun through the leaves above
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(3.2 + k % 2 * 1.4, 17.0)
		mi.mesh = q
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/shaft.gdshader")
		sm.set_shader_parameter("noise", FortKit.noise())
		sm.set_shader_parameter("phase", k * 0.23)
		mi.material_override = sm
		mi.position = Vector3(FALLS_X - 12.0 + k * 6.0, y(FALLS_X) + 6.0, -9.0 + (k % 3) * 1.8)
		mi.rotation.z = 0.55
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_shafts.append(sm)


# ------------------------------------------------------------------ made things

func _made_things() -> void:
	for m in MACHANS:
		var gy := ground_y(profile, m, -6.4)
		kit.put("machan", Vector3(m, gy, -6.4))
		for t in [[-2.1, -7.6, 0.95], [2.3, -7.9, 0.85]]:
			scenery.add("teak%d" % (randi() % 3), Vector3(m + t[0], ground_y(profile, m + t[0], t[1]) - 0.1, t[1]), Vector3.ONE * t[2], randf() * TAU)
		for k in 6:                                    # leaves tied along its rail and round its feet
			scenery.add("shrub%d" % (k % 2), Vector3(m - 1.5 + k * 0.6, gy + (DECK - 0.12 if k % 3 else -0.1), -5.35), Vector3.ONE * randf_range(0.42, 0.62), randf() * TAU)
	bridge = RopeBridge.sling(self, Vector3(BRIDGE.x - 0.2, 4.6, 0), Vector3(BRIDGE.y + 0.2, 4.6, 0))
	for x in LOGS:                                     # fallen trunks across the ravine path
		var trunk := StaticBody3D.new()
		trunk.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.5, 0.62, 4.0)
		cs.shape = sh
		cs.position.y = 0.31
		trunk.add_child(cs)
		trunk.position = Vector3(x, y(x) - 0.02, 0)
		add_child(trunk)
		scenery.add("deadwood0", Vector3(x, y(x) - 0.04, -0.5), Vector3(1.0, 0.95, 1.0), PI * 0.5 + randf_range(-0.12, 0.12))
	kit.put("sacks", Vector3(ARENA.x - 3.5, y(ARENA.x), -2.7), 0.2)      # what the captain got across
	kit.put("sacks", Vector3(ARENA.y + 1.5, y(ARENA.x), -2.4), -0.4, Vector3.ONE * 0.9)
	kit.put("stores", Vector3(ARENA.y + 5.0, y(ARENA.x), -3.4), 0.1)
	# last, so that nothing above is laid out differently: what covers the broken edges of the land
	for e in [EDGE, 131.6, 137.0]:
		var ez := -19.0
		while ez < 5.4:
			ez += randf_range(0.45, 1.3)
			if absf(ez) < 1.7:
				continue
			var what: String = ["grass0", "grass1", "grass2", "grass3", "fern0", "fern1", "fern2", "rock1", "rock4", "shrub1"].pick_random() if ez < 0.0 else ["grass0", "grass2", "fern1", "rock4"].pick_random()
			_put(what, e + randf_range(-0.5, 0.35), ez, Vector3.ONE * randf_range(0.5, 1.0) * (1.0 if ez < 0.0 else 0.7), 0.12)
	for t in [["dhok1", 402.4, -13.5, 1.0], ["shrub0", 401.6, -9.6, 1.1], ["dhok0", 405.2, -17.5, 1.2], ["dhok2", 401.8, -24.0, 1.3], ["shrub1", 404.0, -11.0, 1.2], ["fern1", 401.4, -8.2, 1.2],
			["rock3", 401.6, -16.0, 2.2], ["rock2", 402.0, -20.0, 2.6], ["rock3", 400.9, -25.0, 3.2], ["rock0", 401.2, -29.5, 3.6], ["shrub0", 400.9, -22.5, 1.8], ["shrub1", 400.7, -27.0, 2.2], ["dhok0", 402.6, -32.0, 1.6]]:
		scenery.add(t[0], Vector3(t[1], ground_y(profile, maxf(t[1], BRIDGE.y + 0.2), t[2]) - 0.25, t[2]), Vector3.ONE * float(t[3]), t[1] * 7.0)
	scenery.flush()
	# it is the season: a cock dances for his hens in the rain
	for b in [[8.4, -3.5, true, true], [11.6, -4.6, false, false], [5.6, -6.2, false, false], [61.5, -5.8, true, false], [63.6, -6.8, false, false]]:
		Peafowl.by(self, Vector3(b[0], ground_y(profile, b[0], b[1]), b[1]), b[2], b[3])
	kit.flush()
	var x := -30.0
	while x < 380.0:
		var mz := randf_range(-10.0, -6.0)
		var card := FortKit.mist(Vector2(randf_range(36, 54), randf_range(3.0, 5.0)))
		card.position = Vector3(x, ground_y(profile, x, mz) - 0.12, mz)
		add_child(card)
		_mists.append(card.material_override)
		x += randf_range(22.0, 32.0)
	randomize()


# ------------------------------------------------------------------ the men

func _people() -> void:
	band = WarBand.new()
	band.level = self
	add_child(band)
	# Rana Punja, who led the Bhils at Haldighati, leads them here (the raid itself is invented)
	band.command("punja", Vector2(-4.2, WarBand.LEAD.y))
	for i in range(1, 4):
		band.recruit("mewar" if i < 3 else "bhil", Vector2(-6.2, 0) + WarBand.STATION[i])
	band.may_help = false
	_block(EDGE + 1.0)                   # nobody goes down before the signal


func _block(x: float) -> void:
	if _walls.has(x):
		return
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
	_walls[x] = w


func _unblock(x: float) -> void:
	if _walls.has(x):
		_walls[x].queue_free()
		_walls.erase(x)


func _foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


# ------------------------------------------------------------------ act 1: the high path

## [x, kind, looks away for, looks back for, where in that he begins]
const WATCH := [
	[25.0, "minion", 3.6, 1.4, 1.2],
	[47.0, "minion", 3.0, 1.6, 0.0], [52.5, "minion", 3.0, 1.6, 1.4],
	[71.0, "minion", 2.8, 1.7, 0.4], [76.8, "soldier", 2.8, 1.7, 2.0], [82.8, "minion", 2.6, 1.7, 0.8],
	[101.0, "minion", 2.8, 1.8, 0.0], [106.5, "soldier", 2.6, 1.8, 1.0], [112.0, "minion", 2.8, 1.8, 1.9], [117.0, "minion", 2.6, 1.6, 0.6],
]


func _high_path() -> void:
	for w in WATCH:
		foe_later(w[1], w[0], y(w[0]))
	trigger(10.0, func(): _tell("Scouts watch the path. In tall grass they cannot see you from afar."))
	trigger(17.0, func(): _tell("When his eye is dim he is looking away: go up behind him and strike."))
	trigger(EDGE - 5.0, _overlook)
	checkpoint(33.0, y(33.0))
	checkpoint(57.0, y(57.0))
	checkpoint(86.0, y(86.0))
	checkpoint(118.0, y(118.0))


func _tell(t: String) -> void:
	hud.toast(t, 4.2)


func spawned(f: Foe3D) -> void:
	var x := f.global_position.x
	if x < EDGE:
		for w in WATCH:
			if absf(w[0] - x) < 0.3:
				f.watch(w[2], w[3], w[4])
				f.spotted.connect(_spotted)


## One man's shout brings those near him. Farther on they hear only the rain.
func _spotted(by: Foe3D) -> void:
	seen += 1
	Audio.sfx("warn", 0.04, -3.0)
	hud.toast("SEEN!", 1.6)
	for f in _foes():
		if f.watching and absf(f.global_position.x - by.global_position.x) < 12.0:
			f.notice()


func _sneak() -> void:
	var hx := hero.global_position.x
	var fight := _foes().any(func(f): return not f.watching and f.state != Foe3D.S.IDLE and absf(f.global_position.x - hx) < 14.0)
	band.may_help = fight
	band.limit = INF if fight or band.in_fight() > 0 else hx - 5.0        # they hang back while he goes ahead
	var say := ""
	if not fight:
		for f in _foes():
			var d: float = (f.global_position.x - hx) * signf(hero.forward().x)
			if f.watching and d > 0.0 and d < 2.3 and not f.looking_back():
				say = "STRIKE!"
	_prompt(say)


func _prompt(t: String) -> void:
	if t != _hint:
		_hint = t
		hud.prompt(t)


# ------------------------------------------------------------------ act 2: the ambush

func _road() -> void:
	for g in 3:
		for k in 3:
			var x := lerpf(PONIES[g].x, PONIES[g].y, k / 2.0)
			ponies[g].append([x, -2.7 - (k % 2) * 0.9])
	for p in [[154.0, "minion"], [156.5, "minion"], [159.0, "soldier"], [161.0, "minion"], [163.0, "minion"], [166.0, "archer"],
			[187.0, "minion"], [189.0, "minion"], [191.0, "alam"], [193.0, "minion"], [195.0, "minion"], [197.0, "soldier"], [199.0, "minion"], [203.0, "archer"],
			[222.0, "minion"], [224.0, "minion"], [226.0, "soldier"], [228.0, "minion"], [230.0, "minion"], [233.0, "brute"]]:
		foe_later(p[1], p[0], 0.0)
	GroundHold.at(self, 208.0, -2.5, [["minion", "spear", "minion"], ["minion", "soldier", "minion", "minion"]])
	checkpoint(146.0, y(146.0))
	checkpoint(180.0, 0.0)
	checkpoint(214.0, 0.0)
	checkpoint(252.0, 0.0)
	trigger(228.0, func(): hud.objective("A brute: he cannot be blocked. DODGE his blows, then strike."))
	trigger(216.0, _captain_flees)
	trigger(251.0, func():
		if freed < 3:
			hud.toast("There are still guards at the ponies.", 2.4))
	trigger(257.0, _vanish)


func _set_ponies() -> void:
	for g in 3:
		for k in ponies[g].size():
			if ponies[g][k] is Array:
				var at: Array = ponies[g][k]
				ponies[g][k] = Pony.tether(self, Vector2(at[0], at[1]), 1.0)


func _man_machans() -> void:
	for m in MACHANS:
		var w := Warrior.enlist(self, "bhil", Vector2(m, -6.1), 1.0, false)
		w.rest = "idle"
		bows.append(w)


## From the edge he sees the whole column, and gives the signal himself.
func _overlook() -> void:
	if _phase != "path":
		return
	while _foes().any(func(f): return not f.watching and f.global_position.x < EDGE) or band.in_fight() > 0:
		await get_tree().physics_frame           # not with a man still on his back
	if _phase != "path" or hero.state == Hero3D.S.DEAD:
		return
	_phase = "overlook"
	_prompt("")
	if seen == 0:
		hud.toast("Past them all, and nobody saw him.", 2.6)
	hud.objective("")
	_set_ponies()
	_man_machans()
	for p in _pending:                   # the first guards stand by the first ponies
		if p[0] < 167.0:
			spawned(foe(p[1], p[0], p[2], [-1.0, 1.0][int(p[0]) % 2]))
	_pending = _pending.filter(func(p): return p[0] >= 167.0)
	cinematic(true)
	band.may_help = false
	band.limit = INF
	await _step_to(EDGE - 2.6)
	hero._act("idle", 0.3)
	hero.rotation.y = -PI * 0.5
	_look_from(hero.global_position + Vector3(2.0, 0, 0))
	_view = "far"
	hud.caption("THE COLUMN", "Grain for the army at Gogunda. Rana Punja's archers are in the trees.", 2.6)
	var tw := create_tween()
	tw.tween_property(_eye_at, "global_position", Vector3(153.0, 1.2, 0), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(3.6)
	cinematic(false)
	hero.input_enabled = false
	_prompt("ATTACK: give the signal")
	var t := 0.0
	while t < 9.0 and not Input.is_action_just_pressed("attack"):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_prompt("")
	await _signal()
	_view = ""
	var back := create_tween()
	back.tween_property(_eye_at, "global_position", hero.global_position + Vector3(2.0, 0, 0), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await back.finished
	cam.target = hero
	hero.set_physics_process(true)
	hero.input_enabled = true
	_unblock(EDGE + 1.0)
	band.may_help = true
	_phase = "road"
	hud.objective("Down to the road! Beat the guards, and the Bhils will lead the ponies away.")


func _look_from(p: Vector3) -> void:
	if _eye_at == null:
		_eye_at = Node3D.new()
		add_child(_eye_at)
	_eye_at.global_position = p
	_eye_at.rotation = Vector3.ZERO
	cam.focus = null
	cam.target = _eye_at


func _signal() -> void:
	hero._act("cleave", 0.2, 0.8)
	Audio.sfx("warn", 0.0, 1.0, 0.8)                # the horn
	for w in band.men:
		w.hail(1.6)
	await wait(0.7)
	# rocks come down the bank before and behind
	_boulder(Vector2(146.5, -12.0), Vector2(145.6, -2.6), 0.95)
	_boulder(Vector2(171.0, -13.0), Vector2(172.4, -2.7), 1.15, 0.25)
	_boulder(Vector2(168.5, -14.0), Vector2(169.8, -3.4), 0.7, 0.45)
	_boulder(Vector2(251.0, -13.0), Vector2(250.6, -2.9), 1.2, 0.3)
	for p in ponies[0]:
		p.shy(randf_range(0.3, 0.9))
	await wait(0.7)
	var front := _foes().filter(func(f): return f.global_position.x > 150.0 and f.archetype == "minion")
	front.sort_custom(func(p, q): return p.global_position.x < q.global_position.x)
	for k in mini(2, front.size()):                 # the first arrows are for the men in front
		front[k].hp = 4.0
		bows[0].loose_at(front[k])
		await wait(0.95)
	await wait(0.6)


## A rock let go at the top of the bank: it rolls, bounces and stops by the road.
func _boulder(from: Vector2, to: Vector2, size: float, after := 0.0) -> void:
	if after > 0.0:
		await wait(after)
	var mi := MeshInstance3D.new()
	var part: Array = Scenery._load("rock%d" % (randi() % 6))[0]
	mi.mesh = part[0]
	mi.material_override = Scenery.material("rock", scenery.rock_tint)
	add_child(mi)
	mi.scale = Vector3.ONE * size
	var spin := Vector3(randf_range(0.7, 1.0), randf_range(-0.2, 0.2), randf_range(-0.4, 0.4)).normalized()
	var secs := 1.05
	var t := 0.0
	var hit := false
	while t < secs:
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / secs)
		var p := from.lerp(to, k * k * 0.6 + k * 0.4)
		var hop := absf(sin(k * PI * 2.5)) * 0.9 * (1.0 - k)
		mi.position = Vector3(p.x, ground_y(profile, p.x, p.y) + 0.42 * size + hop, p.y)
		mi.basis = Basis(spin, k * 7.0).scaled(Vector3.ONE * size)
		if k > 0.55 and not hit:
			hit = true
			Combat3D.dust(mi.position, 1.6)
			Audio.sfx("stone", 0.1, -2.0)
		await get_tree().physics_frame
	Combat3D.dust(mi.position + Vector3(0, -0.2, 0.4), 2.4)
	Audio.sfx("crumble", 0.1, -5.0)
	cam.shake(3.0)


## The guards of one part of the column are all down.
func _part_beaten(g: int) -> bool:
	for p in _pending:
		if p[0] > GROUPS[g].x and p[0] < GROUPS[g].y:
			return false
	for f in _foes():
		if f != boss and f.global_position.x > GROUPS[g].x - 16.0 and f.global_position.x < GROUPS[g].y + 6.0:
			return false
	return band.in_fight() == 0 and hero.global_position.x > PONIES[g].x - 6.0


## The Bhils come out of the trees for the ponies.
func _lead_away(g: int) -> void:
	freed += 1
	var mid: float = (PONIES[g].x + PONIES[g].y) * 0.5
	hud.toast(["The first ponies are away. Two more to go.", "The second string is away. One more.", "All the grain is away!"][freed - 1], 2.8)
	Audio.sfx("supply", 0.0, -8.0)
	if freed == 3:
		_unblock(255.0)
		hud.objective("The road is won. Go on before their relief comes.")
	var w := Warrior.enlist(self, "bhil", Vector2(mid - 1.0, -13.0), 1.0, false)
	_lead_man = w
	w.go(Vector2(PONIES[g].y + 1.6, -3.4), 4.2)
	await w.arrived
	var k := 0
	for p: Pony in ponies[g]:
		var out := Vector2(PONIES[g].y + 7.0 + k, -19.0 - k)
		get_tree().create_timer(0.9 * (2 - k), false).timeout.connect(func():
			if is_instance_valid(p):
				p.go(out, 2.0))
		k += 1
	await wait(0.4)
	if is_instance_valid(w):
		w.go(Vector2(PONIES[g].y + 9.0, -20.0), 2.0)
	await wait(13.0)
	if is_instance_valid(w):
		w.queue_free()
	for p in ponies[g]:
		if is_instance_valid(p):
			p.queue_free()


## The captain leaves his column to its fate.
func _captain_flees() -> void:
	var c := Warrior.enlist(self, "salar", Vector2(238.0, -1.7), -1.0)
	hud.toast("Their captain runs for the bridge!", 2.6)
	await wait(0.6)
	if is_instance_valid(c):
		c.go(Vector2(292.0, -1.6), 6.6)
		await c.arrived
	if is_instance_valid(c):
		c.queue_free()


func _machan_bows(delta: float) -> void:
	_bow_t -= delta
	if _bow_t > 0.0:
		return
	var hx := hero.global_position.x
	var best: Foe3D = null
	for f: Foe3D in _foes():
		var d := absf(f.global_position.x - hx)
		if d > 3.4 and d < 15.0 and f.archetype in ["minion", "soldier", "archer"] and (best == null or f.ranged):
			best = f
	if best == null:
		return
	for w in bows:
		if is_instance_valid(w) and absf(w.foot.x - best.global_position.x) < 14.0 and w._holding <= 0.0:
			_bow_t = 2.8
			w.loose_at(best)
			return


# ------------------------------------------------------------------ act 3: vanish

func _flight() -> void:
	for x in [297.0, 324.0, 355.0]:
		foe_later("minion", x, y(x))
	checkpoint(271.0, y(271.0))
	checkpoint(312.0, y(312.0))
	checkpoint(352.0, y(352.0))
	trigger(DEADFALL, _deadfall)
	trigger(376.0, func(): hud.objective("Over the bridge!"))
	trigger(BRIDGE.y + 2.6, _cut_bridge)


func _vanish() -> void:
	if _phase != "road":
		return
	_phase = "warned"
	cinematic(true)
	band.may_help = false
	for f in _foes():
		if f.global_position.x < 262.0:
			f.queue_free()
	chase_x = hero.global_position.x - 25.0
	for i in 7:
		var w := Warrior.enlist(self, "sipahi" if i in [1, 4] else "paidal", Vector2(chase_x - [0.0, 0.9, 1.9, 2.6, 3.8, 4.6, 5.8][i], [-0.5, -1.5, -0.7, -2.1, -1.2, -0.4, -1.8][i]), 1.0, i < 3)
		w.posed = true
		pursuers.append(w)
	_look_from(hero.global_position)
	_view = "chase"
	Audio.sfx("warn", 0.0, 0.0, 0.9)
	hud.caption("VANISH", "The relief is coming up the road, too many to fight.\nThe grain is safe. Run for the bridge.", 2.0)
	create_tween().tween_property(_eye_at, "global_position:x", hero.global_position.x - 13.0, 0.9).set_trans(Tween.TRANS_SINE)
	var t := 0.0
	while t < 2.3:
		t += get_physics_process_delta_time()
		chase_x = minf(chase_x + 4.6 * get_physics_process_delta_time(), hero.global_position.x - 12.0)
		_run_pursuers(4.6)
		await get_tree().physics_frame
	cam.target = hero
	_view = ""
	cinematic(false)
	_phase = "flight"
	band.ahead = 5.6
	hud.objective("RUN! Jump the logs and the streams.")


func _run_pursuers(pace: float) -> void:
	pursuers = pursuers.filter(func(w): return is_instance_valid(w))
	for i in pursuers.size():
		var w := pursuers[i]
		var at: float = chase_x - [0.0, 0.9, 1.9, 2.6, 3.8, 4.6, 5.8][i]
		w.foot.x = minf(at, BRIDGE.x - 1.2 - i * 0.7)
		w.yaw = 1.0
		if w.foot.x < at - 0.01 or pace < 0.5:
			w.pose("guard", 1.0)
		else:
			w.pose("sprint" if pace > 4.0 else "jog", clampf(pace / 5.6, 0.7, 1.2))


## The men behind him gain when he stumbles and lose ground when he runs well.
func _chase(delta: float) -> void:
	var hx := hero.global_position.x
	if hero.state == Hero3D.S.DEAD:
		_run_pursuers(0.0)
		return
	var gap := hx - chase_x
	var pace := clampf(5.35 + (gap - 6.2) * 0.42, 3.6, 7.4)
	var held := _foes().any(func(f): return absf(f.global_position.x - hx) < 3.0)
	if held:                              # somebody is in his way: they are blown too
		pace *= 0.5
	chase_x += pace * delta
	_run_pursuers(pace)
	if gap < 1.25 and hero._iframes <= 0.0 and hero.state != Hero3D.S.DODGE and hero.is_on_floor():
		caught += 1
		if not pursuers.is_empty():
			pursuers[0].act("slash", 0.05, 1.4, 0.1)
		Audio.sfx("swing", 0.1, -3.0)
		hero.take_hit({"damage": 9.0, "dir": Vector3(1, 0, 0), "unblockable": true})
		chase_x = hx - 7.0
		hud.toast("Too slow! Keep running.", 1.4)
	_arrow_t -= delta
	if _arrow_t <= 0.0 and hx < BRIDGE.x - 2.0:      # arrows drop where he was; none into the bridge
		_arrow_t = randf_range(1.6, 2.6)
		for k in 2:
			var at := Vector3(hx - randf_range(0.6, 2.6), y(hx) + 0.1, randf_range(-1.2, 0.9))
			var from := Vector3(chase_x - 6.0, y(chase_x) + 5.0, at.z - 1.0)
			var p := Projectile3D.fire(self, "arrow", from, Combat3D.ballistic(from, at, 24.0, 9.8), 0.0, self)
			p.friendly = true
		Audio.sfx("arrow_volley", 0.05, -9.0)


## The Bhils above let their logs go.
func _deadfall() -> void:
	if _phase != "flight":
		return
	hud.toast("The Bhils bring the hillside down behind him!", 2.4)
	var x0 := hero.global_position.x - 3.4
	Audio.sfx("branch", 0.05, 2.0)
	for k in 5:
		_log(x0 - k * 0.62, 0.10 * k)
	await wait(0.95)
	cam.shake(6.0)
	Audio.sfx("crumble", 0.05, 0.0)
	chase_x = minf(chase_x, x0 - 7.0)
	for i in pursuers.size():
		if i in [2, 5] and is_instance_valid(pursuers[i]):
			pursuers[i].queue_free()          # they have to go round


func _log(x: float, after: float) -> void:
	await wait(after)
	var mi := FortKit.single("log")
	add_child(mi)
	var t := 0.0
	var secs := 0.85
	var to_z := randf_range(-0.7, 0.3)
	var yaw := PI * 0.5 + randf_range(-0.25, 0.25)
	while t < secs:
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / secs)
		var z := lerpf(-9.0, to_z, k * k)
		mi.position = Vector3(x, lerpf(ground_y(profile, x, -9.0) + 1.6, y(x) + 0.27, k * k) + absf(sin(k * 9.0)) * 0.45 * (1.0 - k), z)
		mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, k * 11.0)
		await get_tree().physics_frame
	Combat3D.dust(mi.position + Vector3(0, 0, 0.4), 1.8)
	Audio.sfx("stone", 0.2, -4.0)
	await wait(14.0)
	mi.queue_free()


func _cut_bridge() -> void:
	if _phase != "flight":
		return
	_phase = "bridge"
	cinematic(true)
	_block(BRIDGE.y + 0.8)
	band.ahead = 0.0
	band.edge = BRIDGE.y + 1.4
	chase_x = maxf(chase_x, BRIDGE.x - 9.0)
	var p: Warrior = band.leader
	await _step_to(BRIDGE.y + 5.2)
	hero.rotation.y = PI * 0.5
	hero._act("idle", 0.3)
	_look_from(Vector3(BRIDGE.y - 2.6, y(BRIDGE.y + 2.0), 0))
	_view = "bridge"
	if is_instance_valid(p):
		p.halt()
		p.posed = true
		p.foot = Vector2(BRIDGE.y + 0.9, -0.9)
		p.yaw = -1.0
		p.pose("guard", 1.0)
	var t := 0.0
	while t < 1.3:                          # they come up to the far post
		t += get_physics_process_delta_time()
		chase_x = minf(chase_x + 5.6 * get_physics_process_delta_time(), BRIDGE.x - 1.0)
		_run_pursuers(5.6)
		await get_tree().physics_frame
	if is_instance_valid(p):
		p.act("cleave", 0.1, 1.2, 0.1)
	await wait(0.32)
	bridge.cut()
	for a in find_children("*", "Projectile3D", true, false):     # what stuck in it goes with it
		if a.global_position.x > BRIDGE.x - 0.5 and a.global_position.x < BRIDGE.y + 0.5:
			a.queue_free()
	cam.shake(5.0)
	_run_pursuers(0.0)
	slowmo(0.6, 0.8)
	hud.caption("THE BRIDGE IS CUT", "Nobody follows. And nobody can help the captain now.", 2.4)
	await wait(3.0)
	if is_instance_valid(p):
		p.posed = false
	_phase = "clear"
	_view = ""
	cam.target = hero
	hero.set_physics_process(true)
	cinematic(false)
	chase_x = NAN
	_meet_salar()
	hud.objective("The captain of the column is at the falls.")


# ------------------------------------------------------------------ act 4: the falls

func _meet_salar() -> void:
	if boss:
		return
	boss = foe("captain", 430.0, y(430.0), -1.0, "The Qafila-Salar")
	_hold_back(boss, ARENA.x + 17.5)
	boss.max_hp = 480.0
	boss.hp = 480.0
	boss.damage = 11.5
	boss.speed = 3.3
	boss.telegraph *= 0.92
	boss.poise = 0.85
	boss.turning = 240.0
	boss.strings = [
		[["slash", "backcut"], ["slash~"], ["backcut", "slash~"], ["cleave"]],
		[["slash", "backcut", "slash"], ["backcut~", "slash"], ["cleave"], ["slash", "backcut~"], ["backcut", "slash", "cleave"]]]
	boss.turned.connect(_throws_down_shield)
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))


func _boss_start() -> void:
	if Champion.bars(self, _boss_start):          # his guard stands before him
		return
	if _phase != "clear" or boss == null:
		return
	_phase = "boss"
	band.may_help = false
	band.limit = ARENA.x + 1.5
	band.back = 1.4
	_block(ARENA.x)
	_block(ARENA.y)
	checkpoint(ARENA.x + 3.0, y(ARENA.x))
	cp_pos = checkpoints[checkpoints.size() - 1]
	cam.bounds = Vector2(ARENA.x + 7.0, ARENA.y - 7.0)
	hud.show_boss(boss)
	_let_loose(boss)
	boss.state = Foe3D.S.CHASE
	hud.caption("THE QAFILA-SALAR", "Captain of the supply column. Light, fast cuts, one after another:\nturn the first aside and he is open.", 1.8)
	_titled = 2.9
	hud.objective("Defeat the captain of the column.")
	Audio.play_music("duel")


## At half strength he fights without it, and quicker.
func _throws_down_shield() -> void:
	hud.toast("HE THROWS DOWN HIS SHIELD", 2.2)
	Audio.sfx("warn", 0.0, -4.0)
	boss.hold_off = 1.6
	boss.guards = 1
	boss.poise = 1.5
	boss.speed = 4.1
	boss.telegraph = maxf(0.36, boss.telegraph * 0.86)
	for mi in boss._model.find_children("*_shield_*", "MeshInstance3D", true, false):
		var held := mi as MeshInstance3D
		var sk := held.get_node_or_null(held.skeleton) as Skeleton3D
		if sk == null:
			held.visible = false
			continue
		var bone := sk.find_bone("LeftForeArm")
		var lies := MeshInstance3D.new()
		lies.mesh = held.mesh
		for i in held.mesh.get_surface_count():
			lies.set_surface_override_material(i, held.get_surface_override_material(i))
		add_child(lies)
		var from := sk.global_transform * sk.get_bone_global_pose(bone) * sk.get_bone_global_rest(bone).affine_inverse()
		held.visible = false
		var mid := lies.mesh.get_aabb().get_center()
		var start := from * mid
		var side := signf(boss.global_position.x - hero.global_position.x + 0.01)
		var spot := Vector3(clampf(boss.global_position.x + side * 1.6, ARENA.x + 1.0, ARENA.y - 1.0), y(boss.global_position.x) + 0.12, -1.5)
		# it lands on its face and rocks flat
		var out := (from.basis * Vector3(1, 0, 0)).normalized()
		var size := lies.mesh.get_aabb().size
		if size.y < minf(size.x, size.z):
			out = (from.basis * Vector3.UP).normalized()
		elif size.z < minf(size.x, size.y):
			out = (from.basis * Vector3.BACK).normalized()
		var flat := (Basis(Quaternion(out, Vector3.UP)) * from.basis).orthonormalized()
		var sc := from.basis.get_scale()
		_shield = lies
		var tw := lies.create_tween()
		tw.tween_method(func(t: float):
			var b := (Basis(Vector3.UP, (1.0 - t) * 5.0) * from.basis.orthonormalized().slerp(flat, t)).scaled_local(sc)
			var p := start.lerp(spot, t) + Vector3(0, sin(t * PI) * 0.7, 0)
			lies.global_transform = Transform3D(b, p - b * mid), 0.0, 1.0, 0.6)
		tw.tween_callback(func():
			Audio.sfx("block", 0.05, -2.0, 0.8)
			Combat3D.dust(spot, 0.8))


func _boss_down() -> void:
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("THE CAPTAIN FALLS", 2.6)
	hud.prompt("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("mewar")
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y + 2.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	await wait(1.3)
	await claim("salar_shamshir", boss)
	await wait(0.6)
	cinematic(true)
	hero.rotation.y = PI * 0.5
	band.limit = INF
	band.back = 0.0
	band.following = false
	var x := hero.global_position.x
	for i in band.men.size():
		band.men[i].go(Vector2(x - 2.0 - i * 1.25, [-0.7, -1.7, -0.9, -1.9][i % 4]), 3.0)
	await wait(2.2)
	for w in band.men:
		w.halt()
		w.face(1.0)
	hud.caption("THE GRAIN IS FOR THE HILL VILLAGES", "And Rana Punja's archers will march with him when the time comes.\nGAMEPLAY - FICTIONAL", 3.0)
	await wait(1.0)
	for w in band.men:
		w.hail(2.0)
	hero._act("cleave", 0.25, 0.7)
	await wait(3.6)
	won()
	create_tween().tween_property(hud.fade, "color:a", 1.0, 1.4)
	await wait(1.6)
	await _down_the_river()
	_to_the_camp()


## Act 5. The screen is black when this is called, and when it is over.
func _down_the_river() -> void:
	_clear_stage()
	_phase = "raft"
	_view = "raft"
	_daylight(1.0)
	raft.open()
	cam.distance = 12.0
	cam.height = 2.7
	cam.look_up = 1.25
	Audio.near_river(1.0)
	Audio.play_music("ghati")
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.8)
	hud.caption("DOWN THE RIVER", "The rains have filled every stream. The grain goes down on a raft,\npast the men that the garrison has sent to stop it.\nGAMEPLAY - FICTIONAL", 3.2)
	await wait(4.2)
	cinematic(false)
	raft.go()
	await raft.over
	cinematic(true)
	hud.objective("")
	hero.rotation.y = -PI * 0.5
	raft.welcome()
	Audio.play_music("mewar")
	hud.caption("%s OF %d SACKS" % [str(raft.sacks) if raft.sacks < RaftRide.SACKS else "ALL", RaftRide.SACKS], "Nobody in these villages goes hungry this month." if raft.sacks > 2 else "It is little. They share it.", 3.2)
	await wait(1.6)
	hero._act("cleave", 0.25, 0.7)
	await wait(3.0)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 1.0)
	await tw.finished
	raft.close()


func _to_the_camp() -> void:
	_clear_stage()
	_phase = "camp"
	_view = "camp"
	cam.target = hero
	hud.fade.color.a = 1.0
	camp.over.connect(func(): complete("THE ARAVALLI HILLS", "After Haldighati the imperial army held Gogunda, but little grain reached it over the hill roads, and it went hungry there. Bhil archers had fought at Pratap's side, led by Rana Punja. Tradition holds that Bhamashah's gift paid for the army that came down to Dewair.\n\nThe raid, the column, its captain, the duel, the raft and this camp are invented."))
	camp.open()


## Nobody and nothing of the raid is left about.
func _clear_stage() -> void:
	for t in _triggers:
		t[2] = true
	_pending.clear()
	for f in get_tree().get_nodes_in_group("foe3d"):       # anyone he slipped past years ago
		f.queue_free()
	for w in band.men + bows + pursuers:
		if is_instance_valid(w):
			w.queue_free()
	band.men.clear()
	bows.clear()
	pursuers.clear()
	band.following = false
	if is_instance_valid(boss):
		boss.queue_free()
	hud._boss_box.visible = false
	hero.hidden = false


func kept() -> Array[String]:
	return ["seen", "freed"]


func act() -> String:
	match _phase:
		"path":
			return "ambush" if cp_pos.x > 30.0 else ""
		"road":
			return "road"
		"flight", "bridge":
			return "vanish"
		"boss":
			return "duel"
		"raft", "camp":
			return _phase
	return ""


func deed_done() -> bool:
	return seen == 0


# ------------------------------------------------------------------ running it

func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("rain")
	cam.distance = 8.8
	cam.lead = 2.2
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	cinematic(true)
	Audio.play_music("varsha")
	cam.open_on(hero, Vector3(1.55, 1.62, 2.25), Vector3(0.30, 1.42, 0))
	hud.caption("THE ARAVALLI HILLS", "The rains, 1576.  The imperial army holds Gogunda, and its grain must come by the hill roads.\nRana Punja and his Bhils know every one of them.", 3.8)
	await wait(4.4)
	cinematic(false)
	band.following = true
	_phase = "path"
	hud.objective("Along the high path, and quietly.")


## Test shortcut (start_at, or SIDE_START=ambush|vanish|duel|camp).
func _skip_to(to: String) -> void:
	if to == "camp":
		hud.fade.color.a = 1.0
		cinematic(true)
		_to_the_camp()
		return
	if to == "raft":
		hud.fade.color.a = 1.0
		cinematic(true)
		await _down_the_river()
		_to_the_camp()
		return
	Audio.play_music("varsha")
	var x: float = {"ambush": EDGE - 9.0, "vanish": 254.0, "duel": BRIDGE.y + 5.0, "road": EDGE + 3.0}.get(to, 0.0)
	if not back_in.is_empty() and to in ["ambush", "road"]:
		x = back_in.x if to == "ambush" else at(x)
	for t in _triggers:
		if t[0] < x:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 3.0 and to != "duel")
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	cp_pos = hero.global_position
	cam._x = x
	band.following = true
	band.regroup(x)
	_daylight(_light_for(x))
	if to != "ambush":
		_unblock(EDGE + 1.0)
	match to:
		"ambush":
			_phase = "path"
		"road":
			_phase = "road"
			for g in freed:
				ponies[g] = []
			_set_ponies()
			_man_machans()
			hud.objective("Down to the road! Beat the guards, and the Bhils will lead the ponies away.")
		"vanish":
			_phase = "road"
			freed = 3
			ponies = [[], [], []]
		"duel":
			_phase = "clear"
			freed = 3
			ponies = [[], [], []]
			bridge.gone = true
			bridge._fall = 3.5
			bridge._body.queue_free()
			_block(BRIDGE.y + 0.8)
			band.edge = BRIDGE.y + 1.4
			band.regroup(x)
			_meet_salar()


func tick(delta: float) -> void:
	if hero == null or _phase in ["intro", "camp", "raft"]:
		return
	var hx := hero.global_position.x
	hero.hidden = _phase == "path" and _covered(hx) and hero.state in [Hero3D.S.MOVE, Hero3D.S.BLOCK]
	Audio.near_river(clampf(maxf(1.0 - absf(hx - (BRIDGE.x + BRIDGE.y) * 0.5) / 30.0, 1.0 - absf(hx - FALLS_X) / 26.0), 0.0, 1.0))
	var want := _light_for(hx) if _phase != "won" else 1.0
	if absf(want - _day) > 0.002:
		_daylight(move_toward(_day, maxf(want, _day), (0.10 if _phase in ["clear", "boss", "won"] else 0.05) * delta))
	match _phase:
		"path":
			_sneak()
		"road":
			_machan_bows(delta)
			if freed < 3:
				if hx > 240.0:
					_block(255.0)
				if not ponies[freed].is_empty() and _part_beaten(freed):
					_lead_away(freed)
				# a guard who hangs back out of sight comes up
				if hx > 250.0:
					for f in _foes():
						if hx - f.global_position.x > 22.0:
							f.global_position = Vector3(hx - 13.0, y(hx - 13.0) + 0.1, 0)
							f.state = Foe3D.S.CHASE
		"flight":
			_chase(delta)
		"clear":
			if hx > ARENA.x + 3.0:
				_boss_start()


func on_respawn() -> void:
	_prompt("")
	hero.hidden = false
	if _phase == "raft":
		raft.again()
		return
	if _phase == "path":
		for f in _foes():               # those who had seen him go back to their watch
			if not f.watching and f.global_position.x < EDGE:
				var x: float = f.global_position.x
				f.queue_free()
				foe_later(f.archetype, _post(x), y(_post(x)))
		band.may_help = false
	band.regroup(cp_pos.x)
	if _phase == "flight":
		chase_x = cp_pos.x - 11.0
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()


## The nearest post on the path with nobody at it.
func _post(x: float) -> float:
	var best: float = WATCH[0][0]
	for w in WATCH:
		var taken := _foes().any(func(f): return f.watching and absf(f.global_position.x - w[0]) < 0.4) \
			or _pending.any(func(p): return absf(p[0] - w[0]) < 0.4)
		if not taken and absf(w[0] - x) < absf(best - x):
			best = w[0]
	return best


func _physics_process(d: float) -> void:
	_titled -= d
	if cam == null or hero == null:
		return
	for w in band.men:                    # in single file over the bridge
		if is_instance_valid(w) and w.foot.x > BRIDGE.x - 1.0 and w.foot.x < BRIDGE.y + 1.0 and not w.posed:
			w.foot.y = maxf(w.foot.y, -0.42)
	var dist := 8.8
	var high := 1.5
	var up := 1.75
	var lead := 2.2
	cam.focus = null
	if close_up > 0.0:
		dist = close_up
		up = 1.2
		lead = 1.5
	elif _view == "camp":
		dist = 9.4
		up = 1.75
		lead = 2.4
	elif _view == "raft":
		dist = 10.6 if raft.aground else 12.0
		high = 2.7
		up = 1.25
		lead = 0.0
	elif _view == "hills":
		dist = 15.5
		high = 1.6
		up = 3.1
		lead = 0.0
	elif _view == "far":
		dist = 14.5
		high = 3.4
		up = 1.4
	elif _view == "bridge":
		dist = 13.0
		high = 1.2
		up = 0.4
	elif _view == "chase" or _phase == "flight":
		dist = 10.8
		lead = -0.3
		up = 1.9
	elif hero.state != Hero3D.S.DEAD and cam.target == hero:
		cam.focus = hero._nearest_foe(4.5)
		if cam.focus and (cam.focus as Foe3D).watching:
			cam.focus = null
		if _titled > 0.0:
			cam.focus = null
		var falls := _phase in ["clear", "boss", "won"] and hero.global_position.x > ARENA.x - 5.0
		if cam.focus:
			dist = 8.4 if falls else 6.8
			up = 1.9 if falls else 1.35
		elif falls:
			dist = 11.0
			up = 2.9
		elif _phase == "path":            # room to see the next man on watch, clear of the buttons
			dist = 10.4
			lead = 3.9
	cam.lead = lerpf(cam.lead, lead, 0.05)
	var ease_ := 0.05 if _view != "hills" else 0.014
	cam.distance = lerpf(cam.distance, dist, ease_)
	cam.height = lerpf(cam.height, high, ease_)
	cam.look_up = lerpf(cam.look_up, up, ease_)
