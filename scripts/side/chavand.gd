class_name Chavand
extends SideLevel
## CHAVAND, the winter of 1584-85 and the years after it. The last chapter.
##   Act 1 "The Beacons": by night along the ridge on another horse, lighting
##          the warning fires as he passes. Each one brings an archer to the pass.
##   Act 2 "The Pass": the hill villages go in behind a palisade while he and a
##          few men hold the road in front of it. Three attacks, two cribs of
##          rock on the bank, and men with torches who want the gate.
##          Then with a bow above the ford, against men with torches (FordBow).
##   Act 3 "The Vanguard": down into the camp of those who came for him.
##   Act 4 its commander, first from the saddle and then on foot, at sunrise.
##   The end: some years later, a walk through Chavand in peace.
## GAMEPLAY - FICTIONAL: the ride, the pass, the camp, its commander and the duel.
## INSPIRED BY HISTORY (no source opened yet): Akbar sent Jagannath Kachhwaha into Mewar in December 1584;
## he did not take Pratap. Chavand was his capital from 1585; he died there in
## January 1597 (documentation/HISTORICAL_REFERENCES.md).

const BEACONS := [92.0, 206.0, 318.0]
const LOGS := [44.0, 122.0, 168.0, 238.0, 286.0, 346.0]
const HALT := 398.0              ## the ride ends here
const GATE := 436.0
const FENCE := Vector2(415.0, 455.0)
const FENCE_Z := -5.2
const HOLD := Vector2(420.0, 493.0)
const CRIBS := [463.5, 482.5]    ## the rocks come down here,
const POSTS := [457.0, 476.0]    ## and their ropes are made fast here
const CAMP := Vector2(528.0, 612.0)
const ARENA := Vector2(619.0, 653.0)
const AFTER := Vector2(896.0, 987.0)      ## the walk at the end
const HILL := Vector2(956.0, -37.0)       ## where the palace stands

const WAVES := [
	{"say": "Hold the road until they are all inside.",
		"men": [[0.6, "minion"], [0.7, "minion"], [1.4, "soldier"], [0.8, "minion"], [2.6, "minion"], [0.7, "minion"], [0.9, "minion"], [1.6, "soldier"]]},
	{"say": "Men with torches! Cut them down before they reach the gate.",
		"men": [[0.4, "minion"], [0.8, "minion"], [1.2, "minion", true], [1.0, "soldier"], [1.8, "archer"], [1.4, "minion", true], [0.35, "minion", true], [0.7, "minion"], [2.8, "minion", true], [0.35, "minion", true], [0.6, "minion"], [0.9, "soldier"]]},
	{"say": "The last of the villages are coming, and all the rest behind them.",
		"men": [[0.4, "minion"], [0.5, "minion"], [0.5, "minion"], [1.6, "brute"], [0.8, "minion"], [0.6, "soldier"], [2.0, "minion", true], [0.35, "minion", true], [0.6, "minion"], [1.0, "archer"], [1.8, "minion"], [0.6, "soldier"], [1.0, "minion", true], [0.35, "minion", true]]},
]

## Debug builds and tests can start at "pass", "ford", "camp", "duel" or "after".
static var start_at := ""

var road := PackedVector2Array([Vector2(-60, 8.0), Vector2(-8, 8.2), Vector2(30, 8.6), Vector2(62, 9.8), Vector2(95, 10.6), Vector2(130, 9.2), Vector2(165, 8.6), Vector2(206, 10.4),
	Vector2(240, 9.4), Vector2(276, 8.2), Vector2(318, 10.0), Vector2(346, 8.6), Vector2(380, 4.0), Vector2(402, 1.2), Vector2(420, 0.2), Vector2(434, 0.0),
	Vector2(494, 0.0), Vector2(520, -0.7), Vector2(560, -1.6), Vector2(600, -1.8), Vector2(700, -1.8)])
var village := PackedVector2Array([Vector2(860, 0.0), Vector2(902, 0.0), Vector2(926, 0.5), Vector2(952, 0.9), Vector2(976, 1.5), Vector2(1040, 1.5)])

var bay: Chetak
var band: WarBand
var ford: FordBow
var kit: FortKit
var boss: Foe3D
var rider: Rider
var lit := 0                     ## beacons he lit himself
var inside := 0                  ## villages behind the palisade
var burnt := 0                   ## fires at the gate in this attack
var gate_lost := 0
var under_rocks := 0             ## men the rocks have caught
var passes := 0                  ## how often the commander has ridden at him
var unhorsed := false
var bows: Array[Warrior] = []    ## archers behind the palisade
var villagers: Array[Warrior] = []
var _phase := "intro"
var _beacons := {}               ## x -> lit
var _torch: HandTorch            ## in his left hand while he rides
var _cribs: Array = []
var _leaves: Array = []
var _token := 0                  ## which attack is running; an old one stops when it sees a new number
var _wave_n := 0
var _sent := false
var _told := {}
var _fires: Array[Vector3] = []
var _hearths: Array = []
var _gate_fires: Array = []
var _lantern: OmniLight3D
var _strips: Array = []
var _front: Scenery
var _later := false              ## what is being set out belongs to the years after
var _mists: Array = []
var _tints: Array = []           ## [material, night, dawn, the years after]
var _walls := {}
var _logs := {}
var _hint := ""
var _bow_t := 2.0
var _said_ms := -20000
var _eye_at: Node3D
var _view := ""
var _day := 0.0
var _want_day := 0.0
var _titled := 0.0
var _joust_token := 0
var _dusk := 0.0


func build() -> void:
	level_id = "chavand"
	motes = Color(0.78, 1.0, 0.40, 0.75)      # fireflies
	hero_id = "pratap"
	captain_model = "harawal"
	photographed(Scenery.AUTUMN)
	build_environment(Color("26395e"), load("res://assets/env/photo2/sky_night.jpg"))
	sky.set_shader_parameter("tex2", load("res://assets/env/photo2/sky_dawn.jpg"))
	sky.set_shader_parameter("span", 0.46)
	sky.set_shader_parameter("cut", Vector4(-0.445, 1.43, 0.70, 0.085))      # the moon round, and out from behind his bars
	ground_tint = Color(0.62, 0.68, 0.76)
	meadow = 0.8
	scenery.leaf_tint = Color(0.37, 0.52, 0.45)
	scenery.wood_tint = Color(0.36, 0.52, 0.46)
	scenery.grass_tint = Color(0.38, 0.51, 0.44)
	scenery.rock_tint = Color(0.59, 0.65, 0.76)
	scenery.culm_tint = Color(0.40, 0.52, 0.66)
	scenery.cane_tint = Color(0.22, 0.32, 0.31)
	_front = Scenery.new()                # what stands between us and them, dark but with its shapes
	_front.shade = 0.17
	add_child(_front)
	_front.leaf_tint = Color(0.24, 0.34, 0.36)
	_front.wood_tint = Color(0.23, 0.32, 0.35)
	_front.grass_tint = Color(0.25, 0.34, 0.36)
	_front.rock_tint = Color(0.30, 0.34, 0.40)
	ground(FordBow.line(), -56.0, 19.0)
	var ford_ground := ground_mat
	ground(road)
	var night_ground := ground_mat
	ground_tint = Color(0.92, 0.90, 0.72)
	meadow = 1.0
	ground(village)
	ground_mat.set_shader_parameter("turf", Color(0.98, 1.02, 0.74))
	_tints.append([night_ground, Color(0.62, 0.68, 0.76), Color(0.86, 0.80, 0.70), Color.WHITE])
	_tints.append([ford_ground, Color(0.62, 0.68, 0.76), Color(0.86, 0.80, 0.70), Color.WHITE])
	for part in [["leaf", scenery.wood_tint, Color(0.62, 0.74, 0.46), Color(0.78, 0.92, 0.50)], ["fern", scenery.wood_tint, Color(0.62, 0.76, 0.46), Color(0.82, 0.94, 0.52)],
			["foliage", scenery.leaf_tint, Color(0.66, 0.74, 0.50), Color(0.90, 0.94, 0.62)], ["grass", scenery.grass_tint, Color(0.68, 0.74, 0.46), Color(1.02, 0.90, 0.46)],
			["culm", scenery.culm_tint, Color(0.85, 0.88, 0.80), Color.WHITE], ["cane", scenery.cane_tint, Color(0.55, 0.68, 0.42), Color(0.80, 0.90, 0.50)],
			["foliage", _front.leaf_tint, Color(0.20, 0.19, 0.12), Color(0.5, 0.5, 0.3)], ["leaf", _front.wood_tint, Color(0.18, 0.18, 0.11), Color(0.5, 0.5, 0.3)], ["fern", _front.wood_tint, Color(0.20, 0.21, 0.12), Color(0.5, 0.5, 0.3)],
			["bark", _front.rock_tint, Color(0.20, 0.17, 0.14), Color(0.5, 0.45, 0.4)], ["grass", _front.grass_tint, Color(0.26, 0.26, 0.14), Color(0.6, 0.55, 0.3)],
			["bark", scenery.rock_tint, Color(0.80, 0.80, 0.70), Color(0.95, 0.92, 0.80)],
			["rock", scenery.rock_tint, Color(0.88, 0.82, 0.76), Color(1.0, 0.94, 0.84)], ["cliff", scenery.rock_tint, Color(0.84, 0.80, 0.74), Color(1.0, 0.94, 0.84)]]:
		_tints.append([Scenery.material(part[0], part[1]), part[1] * (_kind_tint(part[0])), part[2] * (_kind_tint(part[0])), part[3] * (_kind_tint(part[0]))])
	kit = FortKit.new()
	add_child(kit)
	seed(1585)
	_country()
	_the_ride()
	_the_pass()
	_the_camp()
	_the_village()
	ford = FordBow.plan(self)
	scenery.flush()
	for b in [[917.0, -5.0, true, true], [920.6, -6.2, false, false], [941.0, -5.4, true, false]]:      # peace: they have come back to the house
		Peafowl.by(self, Vector3(b[0], ground_y(_line(b[0]), b[0], b[1]), b[1]), b[2], b[3])
	_front.flush()
	kit.flush()
	randomize()
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.74, 0.50)      # warm, but a bay horse stays a bay
	_lantern.omni_range = 10.0
	_lantern.omni_attenuation = 1.2
	_lantern.light_energy = 0.0
	add_child(_lantern)
	band = WarBand.new()
	band.level = self
	add_child(band)
	band.may_help = false
	cp_pos = Vector3(-4, y(-4) + 0.2, 0)
	_daylight(0.0)


## Scenery darkens some of its kinds; what we set later has to keep to that.
func _kind_tint(kind: String) -> Color:
	return {"bark": Color(0.55, 0.47, 0.42), "culm": Color(0.62, 0.74, 0.36), "rock": Color(0.62, 0.60, 0.58), "cliff": Color(0.62, 0.60, 0.58)}.get(kind, Color.WHITE)


func _line(x: float) -> PackedVector2Array:
	if x > FordBow.FROM - 12.0:
		return FordBow.line()
	return village if x > 800.0 else road


func y(x: float) -> float:
	return height_at(_line(x), x)


func ground_y(p: PackedVector2Array, x: float, z: float) -> float:
	var h := super(p, x, z)
	if x > FordBow.FROM - 12.0:
		return FordBow.side(x, z)
	if x > 800.0:                    # fields, and the hill with the palace
		h = lerpf(h, height_at(p, x), smoothstep(-30.0, -14.0, z))
		var d := Vector2((x - HILL.x) / 1.25, z - HILL.y).length()
		return h + 7.0 * smoothstep(24.0, 11.5, d)
	var flat := smoothstep(FENCE.x - 14.0, FENCE.x, x) * (1.0 - smoothstep(ARENA.y + 4.0, ARENA.y + 16.0, x))
	h = lerpf(h, height_at(p, x), flat * smoothstep(-17.0, -10.0, z))
	var pinch := smoothstep(FENCE.y + 2.0, FENCE.y + 7.0, x) * (1.0 - smoothstep(HOLD.y + 6.0, HOLD.y + 18.0, x))
	return h + pinch * smoothstep(-3.6, -8.5, z) * 3.6 + smoothstep(-9.0, -26.0, z) * 3.0 * flat


func ground_at(x: float, z: float) -> float:
	var g := ground_y(_line(x), x, z)
	if x > FENCE.x and x < FENCE.y and absf(x - GATE) > 3.0 and z < FENCE_Z - 0.5 and z > FENCE_Z - 2.2:
		g += 1.15                      # the archers' step behind the stakes
	return g


# ------------------------------------------------------------------ light

## 0 = deep night, 0.5 = the grey before sunrise, 1 = the sun on the camp.
func _daylight(k: float) -> void:
	_day = k
	var grey := smoothstep(0.10, 0.55, k)
	var gold := smoothstep(0.55, 1.0, k)
	Scenery.light(Color(0.32, 0.44, 0.64).lerp(Color(0.56, 0.66, 0.82), grey).lerp(Color(1.10, 0.98, 0.84), gold))
	var haze := Color("304976").lerp(Color("7a8dac"), grey).lerp(Color("ecc49c"), gold)
	env.background_color = haze
	env.fog_light_color = haze
	fog = lerpf(0.0070, 0.0050, k)
	env.ambient_light_color = Color("6a87c0").lerp(Color("93a5cc"), grey).lerp(Color("b2aebf"), gold)
	env.ambient_light_energy = lerpf(lerpf(1.28, 1.12, grey), 0.80, gold)
	if k < 0.5:                      # the moon, over his shoulder
		sun.look_at_from_position(Vector3.ZERO, Vector3(0.66, -0.64, -0.16))
		sun.light_color = Color("b0c9f8")
		sun.light_energy = lerpf(1.55, 0.18, smoothstep(0.15, 0.5, k))
	else:                            # the sun, from the right
		sun.look_at_from_position(Vector3.ZERO, Vector3(-0.80, -0.38, -0.26))
		sun.light_color = Color("ffb082").lerp(Color("ffdaa8"), gold)
		sun.light_energy = lerpf(0.18, 1.55, smoothstep(0.5, 0.95, k))
	sky.set_shader_parameter("turn", smoothstep(0.30, 0.85, k))
	sky.set_shader_parameter("tint", Color(0.86, 0.92, 1.0).lerp(Color(0.72, 0.80, 0.94), grey).lerp(Color(1.06, 0.98, 0.92), gold))
	FortKit.material().set_shader_parameter("tint", Color(0.60, 0.70, 0.84).lerp(Color(0.80, 0.86, 1.0), grey).lerp(Color.WHITE, gold))
	FortKit.material().set_shader_parameter("sat", lerpf(0.55, 0.85, gold))
	for t in _tints:
		(t[0] as ShaderMaterial).set_shader_parameter("tint", (t[1] as Color).lerp(t[2], maxf(grey * 0.35, gold)))
	for s in _strips:
		var m := s[0] as ShaderMaterial
		m.set_shader_parameter("haze", Color("2c4470").lerp(Color("8296b6"), grey).lerp(Color("edc7a2"), gold))
		m.set_shader_parameter("tint", Color(0.50, 0.63, 0.84).lerp(Color(0.62, 0.70, 0.84), grey).lerp(Color(1.05, 0.92, 0.78), gold))
	for m in _mists:
		(m as ShaderMaterial).set_shader_parameter("color", Color("4d679a").lerp(Color("93a8c8"), grey).lerp(Color("f1d3b4"), gold))
	for h in _hearths:
		(h as Sprite3D).modulate.a = lerpf(0.36, 0.08, gold)


## Afternoon over the fields, twelve winters later.
func _years_after() -> void:
	for s in _strips:
		(s[1] as Node3D).visible = s[2]
	var haze := Color("ecd2a2")
	env.background_color = haze
	env.fog_light_color = haze
	fog = 0.0036
	env.ambient_light_color = Color("aab4cc")
	env.ambient_light_energy = 0.84
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.72, -0.52, -0.46))
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 1.6
	for t in ["tex", "tex2"]:
		sky.set_shader_parameter(t, load("res://assets/env/photo2/sky_dawn.jpg"))
	Scenery.light(Color(1.10, 1.03, 0.88))
	sky.set_shader_parameter("turn", 1.0)
	sky.set_shader_parameter("tint", Color.WHITE)
	FortKit.material().set_shader_parameter("tint", Color.WHITE)
	FortKit.material().set_shader_parameter("sat", 0.80)
	for t in _tints:
		(t[0] as ShaderMaterial).set_shader_parameter("tint", t[3])
	for s in _strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", Color("ecd6ae"))
		(s[0] as ShaderMaterial).set_shader_parameter("tint", Color(1.04, 1.0, 0.86))
	_lantern.light_energy = 0.0


func _light_for(x: float) -> float:
	if x > FordBow.FROM - 12.0:
		return 0.18
	if x > ARENA.x - 4.0:
		return 0.74
	return 0.30 * smoothstep(HOLD.y, CAMP.x, x) + 0.26 * smoothstep(CAMP.x + 20.0, CAMP.y, x)


func _fire(p: Vector3, size := 0.85, stand := "campfire") -> Node3D:
	if stand != "":
		kit.put(stand, p, randf() * TAU)
	var up: float = {"campfire": 0.10, "torch": 2.22, "brazier": 1.0, "beacon": 1.5}.get(stand, 0.0)
	return _flame(p + Vector3(0, up, 0), size)


func _flame(p: Vector3, size: float) -> Node3D:
	var f := FortKit.flame(size)
	f.position = p
	add_child(f)
	var g := Kumbhalgarh._glow(size * 3.6, Color(1.0, 0.42, 0.12), 0.36)
	g.position = Vector3(0, 0.4, 0.05)
	g.scale = Vector3.ONE / size
	f.add_child(g)
	_hearths.append(g)
	_fires.append(p + Vector3(0, 0.6, 0.9))
	return f


func _by_firelight(delta: float) -> void:
	var flick := 0.2 * sin(Time.get_ticks_msec() * 0.011) + 0.12 * sin(Time.get_ticks_msec() * 0.027)
	if _torch and is_instance_valid(_torch):
		_lantern.global_position = _torch.tip() + Vector3(0.1, 0.1, 2.6)      # clear of the horse's neck
		_lantern.light_energy = 1.7 + flick
		return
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
		want = (1.5 + flick) * (1.0 - smoothstep(0.35, 0.80, _day))
	_lantern.light_energy = move_toward(_lantern.light_energy, want, 3.0 * delta)


# ------------------------------------------------------------------ the country

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, mh := 0.3) -> void:
	var mi := scenery.rise(tex, x, sy, z, w, haze, mist, flip, order, Color("2c4470"), mh, 0.30)
	mi.visible = not _later
	_strips.append([mi.material_override, mi, _later])


func _wood_edge(from: float, to: float, foot: Callable) -> void:
	for s in scenery.row(load("res://assets/env/photo2/wood.webp"), from, to, -64.0, 84.0, foot, 0.24, 0.40, -30, Color("2c4470"), 0.30):
		s.visible = not _later
		_strips.append([s.material_override, s, _later])


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if prop.begins_with("grass"):
		sink = (0.24 if z > 1.5 else 0.12) * s.y
	scenery.add(prop, Vector3(x, ground_y(_line(x), x, z) - sink, z), s, randf() * TAU)


## Is there something of ours or theirs standing here, so that no tree may?
func _built(x: float, z: float) -> bool:
	if x > FENCE.x - 3.0 and x < FENCE.y + 2.0 and z < -2.0 and z > -15.0:
		return true
	for c in CRIBS:
		if absf(x - c) < 4.5 and z < -2.0 and z > -10.5:
			return true
	for b in BEACONS:
		if absf(x - b) < 3.0 and z > -6.0:
			return true
	return x > CAMP.x - 6.0 and x < ARENA.y + 6.0 and z > -14.0 and z < -2.4


func _country() -> void:
	var hills: Texture2D = load("res://assets/env/photo2/hills_wet.webp")
	for i in 5:
		_strip(hills, -300 + i * 400.0, -48, -520, 540, 0.56, 0.50, i % 2 == 1, -50 - i % 2, 0.42)
	for i in 6:
		_strip(hills, -120 + i * 190.0, -24.0, -190, 250, 0.38, 0.42, i % 2 == 0, -40 - i % 2, 0.34)
	_wood_edge(-110.0, 740.0, func(x: float): return y(clampf(x, -44.0, 700.0)) - 3.0)
	_later = true                    # the chapter's end lies in a wide valley
	for i in 4:
		_strip(hills, 560 + i * 300.0, -48, -520, 540, 0.46, 0.45, i % 2 == 1, -50 - i % 2, 0.42)
	for i in 4:
		_strip(hills, 800 + i * 120.0, -15.0, -190, 170, 0.26, 0.36, i % 2 == 0, -40 - i % 2, 0.34)
	_later = false
	var x := -52.0
	while x < 700.0:
		var riding := x < 404.0
		for k in 2:
			var z := randf_range(-11.0, -6.6) if k == 0 else randf_range(-32, -13)
			if k == 0 and randf() < (0.42 if riding else 0.6):
				continue
			var px := x + randf_range(-3, 3) * k
			if not _built(px, z):
				_put("teak%d" % (randi() % 3) if randf() < 0.6 else "dhok%d" % (randi() % 3), px, z, Vector3.ONE * randf_range(0.85, 1.25))
		if randf() < 0.3:
			var z := randf_range(-9.0, -4.8)
			if not _built(x + 2.0, z):
				_put("bamboo%d" % (randi() % 2), x + 2.0, z, Vector3.ONE * randf_range(0.75, 1.1), 0.1)
		x += randf_range(6.0, 11.0)
	x = -50.0
	while x < 700.0:                 # undergrowth, rocks, and what stands dark at the frame's edge
		var z := randf_range(-6.2, -2.4)
		if not _built(x, z):
			_put("fern%d" % (randi() % 3) if randf() < 0.6 else "shrub%d" % (randi() % 2), x, z, Vector3.ONE * randf_range(0.7, 1.2))
		if randf() < 0.45:
			z = randf_range(-13.0, -6.0)
			if not _built(x, z):
				var s := randf_range(1.0, 2.4)
				_put("rock%d" % (randi() % 6), x, z, Vector3(s * 1.2, s * 0.8, s), s * 0.16)
		if randf() < 0.5:
			_put("rock%d" % (randi() % 6), x + randf_range(-1, 1), randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.9), randf_range(0.2, 0.34), 0.5), 0.1)
		if randf() < 0.35:
			_put("fern%d" % (randi() % 3), x, randf_range(3.0, 4.4), Vector3.ONE * randf_range(0.5, 0.8), 0.12)
		x += randf_range(2.6, 4.8)
	for i in 1150:
		var gx := randf_range(-50, 700)
		var gz := randf_range(-13, 4.6)
		if absf(gz) < 1.5 or _hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.2 or _built(gx, gz):
			continue
		var s := randf_range(0.6, 1.1) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.9, 1.3), s))
	for i in 60:                     # the banks of the pass
		var bx := randf_range(FENCE.y + 3.0, HOLD.y + 10.0)
		var bz := randf_range(-9.4, -3.9)
		if not _built(bx, bz):
			_put(["fern0", "fern1", "fern2", "shrub0", "grass1", "grass2", "rock2", "rock4", "grass0"][i % 9], bx, bz, Vector3.ONE * randf_range(0.5, 1.1), 0.1)
	x = -40.0
	while x < 700.0:                 # near the lens: ferns and grass along the foot of the picture, and now and then a trunk
		var fz := randf_range(5.0, 5.9)
		var what: String = ["fern%d" % (randi() % 3), "grass%d" % (randi() % 4), "fern%d" % (randi() % 3)].pick_random()
		var fs := randf_range(0.9, 1.5) * (0.62 if what.begins_with("shrub") else 1.0)
		if x > FENCE.x - 6.0:        # where they fight on foot nothing may reach up to their knees
			what = ["fern%d" % (randi() % 3), "grass%d" % (randi() % 4)].pick_random()
			fs = randf_range(0.5, 0.75)
			fz += 0.5
		_front.add(what, Vector3(x, ground_y(road, x, fz) - 0.15, fz), Vector3.ONE * fs, randf() * TAU)
		x += randf_range(1.8, 5.4)
	for tx in [17.0, 79.0, 113.0, 151.0, 194.0, 229.0, 268.0, 309.0, 372.0]:
		_front.add("teak%d" % (randi() % 3), Vector3(tx, ground_y(road, tx, 5.6) - 0.3, 5.6), Vector3.ONE * randf_range(0.95, 1.15), randf() * TAU)
	for m in 9:
		var mx := -20.0 + m * 48.0
		_mist(mx, randf_range(-10.0, -6.5), Vector2(randf_range(38, 52), randf_range(2.6, 4.2)), 0.30)


func _mist(x: float, z: float, size: Vector2, amount: float) -> void:
	var card := FortKit.mist(size)
	card.position = Vector3(x, ground_y(_line(x), x, z) - 0.12, z)
	(card.material_override as ShaderMaterial).set_shader_parameter("amount", amount)
	add_child(card)
	_mists.append(card.material_override)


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


func _prompt(t: String) -> void:
	if t != _hint:
		_hint = t
		hud.prompt(t)


func _look_from(p: Vector3) -> void:
	if _eye_at == null:
		_eye_at = Node3D.new()
		add_child(_eye_at)
	_eye_at.global_position = p
	_eye_at.rotation = Vector3.ZERO
	cam.focus = null
	cam.target = _eye_at


# ------------------------------------------------------------------ act 1: the beacons

func _the_ride() -> void:
	for b in BEACONS:
		_beacons[b] = false
		kit.put("beacon", Vector3(b, ground_y(road, b, -2.9), -2.9))
		for k in 3:
			_put("rock%d" % (randi() % 6), b + [-2.0, 1.9, 0.6][k], [-3.6, -3.9, -4.8][k], Vector3.ONE * randf_range(0.7, 1.2), 0.2)
	for x in LOGS:
		var trunk := StaticBody3D.new()
		trunk.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.6, 0.86, 2.4)
		cs.shape = sh
		cs.position.y = 0.43
		trunk.add_child(cs)
		var parts := Scenery._load("deadwood0")
		for part in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = part[0]
			mi.material_override = Scenery.material("mossy", Color(0.62, 0.70, 0.80))
			mi.rotation.y = [0.92, -0.86, 1.02, -0.98, 0.84, -0.92][_logs.size() % 6]
			mi.scale = Vector3(1.0, 1.25, 1.2)
			mi.position.z = -0.5
			trunk.add_child(mi)
		trunk.position = Vector3(x, y(x) - 0.03, 0)
		add_child(trunk)
		_logs[x] = trunk
	for p in [[58.0, "minion"], [61.0, "minion"], [108.0, "minion"], [140.0, "minion"], [143.0, "minion"], [147.0, "soldier"], [182.0, "minion"], [186.0, "minion"], [222.0, "minion"],
			[252.0, "minion"], [255.0, "minion"], [259.0, "minion"], [300.0, "soldier"], [304.0, "minion"], [332.0, "minion"], [362.0, "minion"], [365.0, "minion"], [369.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(4.0, func(): hud.objective("Ride! ATTACK as you pass a beacon to light it. JUMP the fallen trees."))
	trigger(36.0, func(): hud.toast("JUMP!", 0.8))
	trigger(114.0, func(): hud.toast("JUMP!", 0.8))
	checkpoint(104.0, y(104.0))
	checkpoint(212.0, y(212.0))
	checkpoint(324.0, y(324.0))
	trigger(366.0, _garrison)
	trigger(HALT - 10.0, _reach_the_pass)


## Another horse: Chetak has no second.
func _saddle() -> void:
	bay = Chetak.new()
	bay.coat = "bay"
	add_child(bay)
	bay.global_position = Vector3(cp_pos.x, y(cp_pos.x) + 0.3, 0)
	bay.set_dir(1.0)
	bay.mount(hero)
	bay.learns = false               # here his men clear the way (_on_refused)
	bay.refused.connect(_on_refused)
	bay.obstacles.assign(LOGS)
	hud.set_riding(true)
	_torch = HandTorch.give(hero._model, 0.55, 2.4)      # the beacons are on that side; his sword arm stays free


var _balks := {}

func _on_refused(_n: int) -> void:
	var o := bay._next_obstacle()
	if is_nan(o):
		return
	_balks[o] = int(_balks.get(o, 0)) + 1
	if _balks[o] < 3:
		hud.toast("He wants a run at it. Tap JUMP as he comes to the tree.", 2.6)
		return
	hud.toast("Two Bhils drag the tree aside.", 2.4)
	bay.obstacles.erase(o)
	var t: StaticBody3D = _logs[o]
	t.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(t, "position:z", -4.6, 1.6).set_trans(Tween.TRANS_SINE)


func _ride_on() -> void:
	var hx := bay.global_position.x
	var say := ""
	for b in BEACONS:
		if _beacons[b]:
			continue
		var d: float = b - hx
		if d < 11.0 and d > -4.5:
			say = "ATTACK: light the beacon"
			if d < 7.0 and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]:
				_light(b, true)
				say = ""
		elif d <= -4.5:
			_light(b, false)
	_prompt(say)


## The fire goes from his torch to the wood, and the next hill answers.
func _light(b: float, his: bool) -> void:
	_beacons[b] = true
	var top := Vector3(b, ground_y(road, b, -2.9) + 1.7, -2.9)
	if his:
		lit += 1
		hud.toast(["The first beacon burns. The next hill has seen it.", "The second is lit. They are waking in the villages.", "The third! The whole range is awake."][lit - 1], 2.6)
		var spark := FortKit.flame(0.5)
		add_child(spark)
		var from: Vector3 = _torch.tip() if _torch else hero.global_position + Vector3(0, 1.6, 0)
		if _torch:
			_torch.out = 1.0
			create_tween().tween_callback(func():
				if is_instance_valid(_torch):
					_torch.out = 0.0).set_delay(0.55)
		var tw := create_tween()
		tw.tween_method(func(t: float): spark.global_position = from.lerp(top, t) + Vector3(0, sin(t * PI) * 1.1, 0), 0.0, 1.0, 0.45)
		await tw.finished
		spark.queue_free()
	else:
		hud.toast("He rides past. The watchman must climb down and light it.", 2.4)
		await wait(2.2)
	Audio.sfx("mount", 0.1, -2.0, 0.7)
	Combat3D.sparks(top, Vector3.UP, 26, true)
	var f := _flame(top - Vector3(0, 0.6, 0), 0.3)
	create_tween().tween_property(f, "scale", Vector3.ONE * 2.5, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 3:                      # far off, one after another
		await wait(1.1)
		var at := Vector3(b + 26.0 + k * 19.0, 21.0 + (k % 2) * 5.0, -62.0)
		var far := FortKit.flame(1.5)
		far.position = at
		add_child(far)
		var g := Kumbhalgarh._glow(9.0, Color(1.0, 0.45, 0.14), 0.42)
		g.position = at + Vector3(0, 0.6, 0.4)
		add_child(g)
		_hearths.append(g)


# ------------------------------------------------------------------ act 2: the pass

func _the_pass() -> void:
	var x := FENCE.x + 2.5
	while x < FENCE.y:
		if absf(x - GATE) > 4.0:
			kit.put("stockade", Vector3(x, 0.0 if x > 432.0 else y(x), FENCE_Z), randf_range(-0.03, 0.03))
		x += 5.0
	for s in [-1.0, 1.0]:
		kit.put("stockpost", Vector3(GATE + s * 2.25, 0, FENCE_Z))
		var leaf := FortKit.single("stockleaf")
		leaf.position = Vector3(GATE + s * 2.1, 0, FENCE_Z)
		leaf.scale.x = -s
		leaf.rotation.y = s * 1.75           # they stand open, inward
		add_child(leaf)
		_leaves.append([leaf, s])
		_fire(Vector3(GATE + s * 3.3, 0, FENCE_Z + 1.0), 0.6, "torch")
	var beam := FortKit.single("log")
	beam.position = Vector3(GATE, 3.95, FENCE_Z)
	beam.rotation.y = PI * 0.5
	beam.scale = Vector3(0.6, 0.6, 1.42)
	add_child(beam)
	for h in [["hut", 420.0, -13.5, 0.15], ["hut_b", 428.5, -15.5, -0.1], ["hut", 446.0, -14.5, -0.12], ["hut_b", 453.0, -12.5, 0.1], ["kothi", 424.8, -10.5, 0.0], ["kothi", 450.0, -10.2, 0.0]]:
		kit.put(h[0], Vector3(h[1], ground_y(road, h[1], h[2]) + 0.1, h[2]), h[3])
	_fire(Vector3(431.0, ground_y(road, 431.0, -9.6), -9.6), 1.0)
	_fire(Vector3(443.0, ground_y(road, 443.0, -9.0), -9.0), 0.9)
	kit.put("cart", Vector3(445.6, 0, -3.5), PI + 0.25)
	kit.put("sacks", Vector3(425.0, 0.1, -3.8), 0.2, Vector3.ONE * 0.8)
	for bx in [422.0, 450.5]:
		banner(Vector3(bx, 0, FENCE_Z - 0.6), SideLevel.MEWAR, 5.2)
	for i in CRIBS.size():
		_crib(i)
	_fire(Vector3(468.5, 0, -3.0), 0.6, "torch")
	_fire(Vector3(488.0, 0, -3.0), 0.6, "torch")
	for c in [[472.0, "cliff1"], [493.0, "cliff0"]]:
		scenery.add(c[1], Vector3(c[0], 1.4, -15.5), Vector3(1.0, 0.72, 1.0), randf_range(-0.1, 0.1))


## Rocks piled behind logs on the bank. One rope holds the logs.
func _crib(i: int) -> void:
	var x: float = CRIBS[i]
	var z := -7.0
	var gy := ground_y(road, x, z)
	var c := {"i": i, "x": x, "cut": false, "rocks": []}
	c.logs = FortKit.single("crib")
	c.logs.position = Vector3(x, gy, z)
	add_child(c.logs)
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = (Scenery._load("rock%d" % (k % 6))[0] as Array)[0]
		mi.material_override = Scenery.material("rock", scenery.rock_tint)
		add_child(mi)
		var s := randf_range(0.42, 0.62)
		mi.scale = Vector3.ONE * s
		mi.position = Vector3(x - 1.6 + (k % 5) * 0.8 + (0.4 if k > 4 else 0.0), gy + (0.30 if k < 5 else 1.0), z - 0.75 - (k % 2) * 0.35)
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		c.rocks.append([mi, mi.transform, s])
	var px: float = POSTS[i]
	var post := FortKit.single("ropepost")
	post.position = Vector3(px, 0, -1.35)
	add_child(post)
	c.rope = MeshInstance3D.new()             # the line from the stump up to the logs
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.028
	cm.radial_segments = 5
	cm.rings = 1
	c.rope.mesh = cm
	c.rope.material_override = flat_mat(Color("6f5a3a"))
	add_child(c.rope)
	var a := Vector3(px, 0.72, -1.4)
	var b := Vector3(x - 1.7, gy + 1.5, z + 0.5)
	cm.height = a.distance_to(b)
	c.rope.position = (a + b) * 0.5
	c.rope.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	c.home = c.logs.transform
	_cribs.append(c)


## Everything is piled up again (an attack begins from its beginning).
func _pile_up() -> void:
	for c in _cribs:
		c.cut = false
		c.logs.transform = c.home
		c.logs.visible = true
		c.rope.visible = true
		for r in c.rocks:
			(r[0] as Node3D).transform = r[1]
			(r[0] as Node3D).visible = true


func _near_rope() -> void:
	var hx := hero.global_position.x
	var say := ""
	for c in _cribs:
		if c.cut or absf(POSTS[c.i] - hx) > 1.5:
			continue
		var n := _foes().filter(func(f): return absf(f.global_position.x - c.x) < 4.2).size()
		if n == 0:
			say = "Wait until they are under the rocks"
			continue
		say = "ATTACK: cut the rope"
		if hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and hero._t > 0.1:
			_let_go(c)
			say = ""
	_prompt(say)


func _let_go(c: Dictionary) -> void:
	c.cut = true
	c.rope.visible = false
	Audio.sfx("branch", 0.05, 2.0)
	Combat3D.splinters(Vector3(POSTS[c.i], 0.8, -1.3), Vector3(-1, 0.4, 0))
	var logs: Node3D = c.logs
	create_tween().tween_property(logs, "rotation:x", 2.3, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)      # they fall over and lie on the bank
	for k in c.rocks.size():
		_tumble(c.rocks[k][0], c.x, c.rocks[k][2], 0.12 + 0.05 * k)
	await wait(0.72)
	Audio.sfx("crumble", 0.05, 1.0)
	cam.shake(8.0)
	Combat3D.rumble(7.0, 90)
	for f: Foe3D in _foes():
		var d: float = f.global_position.x - c.x
		if absf(d) < 4.2:
			under_rocks += 1
			f.take_hit({"damage": 75.0, "heavy": true, "dir": Vector3(signf(d + 0.01), 0, 0)})
			if f.alive():
				f.bowl_over(Vector3(signf(d + 0.01), 0, 0))
	if absf(hero.global_position.x - c.x) < 3.4 and hero._iframes <= 0.0:
		hero.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "unblockable": true, "knock": true})


func _tumble(mi: Node3D, x: float, size: float, after: float) -> void:
	await wait(after)
	if not is_instance_valid(mi):
		return
	var from := mi.position
	var to := Vector3(x + randf_range(-3.6, 3.6), 0, randf_range(-1.2, 1.9))
	var spin := Vector3(1.0, randf_range(-0.3, 0.3), randf_range(-0.4, 0.4)).normalized()
	var t := 0.0
	while t < 0.95 and is_instance_valid(mi):
		t += get_physics_process_delta_time()
		var k := minf(1.0, t / 0.95)
		var p := from.lerp(to, k * k * 0.5 + k * 0.5)
		mi.position = Vector3(p.x, maxf(ground_y(road, p.x, p.z), lerpf(from.y, 0.0, k * k)) + 0.36 * size + absf(sin(k * PI * 2.2)) * 0.8 * (1.0 - k), p.z)
		mi.basis = Basis(spin, k * 8.0).scaled(Vector3.ONE * size)
		await get_tree().physics_frame
	if is_instance_valid(mi):
		Combat3D.dust(mi.position + Vector3(0, -0.1, 0.3), 1.8)
	await wait(5.0)                  # they lie where they fell for a while, then sink out of the way
	if is_instance_valid(mi) and mi.position.y < 2.0:
		create_tween().tween_property(mi, "position:y", -0.7, 1.2)


## Amar Singh and a few men wait at the palisade; an archer for every beacon lit.
func _garrison() -> void:
	if not band.men.is_empty():
		return
	band.command("amar", Vector2(HALT + 25.0, -1.9))
	for i in range(1, 4):
		band.recruit("mewar" if i < 3 else "bhil", Vector2(HALT + 25.0 - i * 1.6, -2.3 - (i % 2) * 0.6))
	for i in 1 + lit:
		var w := Warrior.enlist(self, "bhil", Vector2([428.5, 444.0, 421.5, 450.5][i], FENCE_Z - 1.2), 1.0, false)
		w.rest = "idle"
		bows.append(w)


func _reach_the_pass() -> void:
	_phase = "arrive"
	_prompt("")
	cinematic(true)
	bay.target_speed = 0.0
	for f in _foes():                    # men he has ridden past are left to the hills
		f.queue_free()
	_pending = _pending.filter(func(p): return p[0] > HOLD.y)
	await wait(1.7)
	Audio.sfx("snort", 0.05, -2.0)
	if hero.mount:
		bay.dismount(Vector3(bay.global_position.x + 1.2, bay.global_position.y + 0.3, 0))
	hud.set_riding(false)
	_torch.queue_free()
	_torch = null
	hero.rotation.y = -PI * 0.5
	bay.trample = false
	bay.halted = false
	bay.walk_to = -1.0                   # the horse goes back the way he came, out of the fight
	hud.caption("THE PASS", ("The beacons have done their work: the villages are already on the road.\n" if lit == 3 else "The villages are on the road, and the vanguard is close behind them.\n") \
		+ "Amar Singh holds the palisade. Until they are all inside, nobody may pass.", 3.0)
	_villages(0)
	_look_from(Vector3(hero.global_position.x + 3.0, y(hero.global_position.x), 0))
	_view = "gate"
	create_tween().tween_property(_eye_at, "global_position", Vector3(GATE + 3.0, 0.4, 0), 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(4.0)
	hero.global_position = Vector3(maxf(hero.global_position.x, HOLD.x + 1.0), y(HOLD.x + 1.0) + 0.1, 0)
	_begin_hold()


func _begin_hold() -> void:
	_view = ""
	cam.target = hero
	hero.set_physics_process(true)
	cinematic(false)
	_block(HOLD.x - 1.0)
	band.following = true
	band.limit = HOLD.y - 6.0
	band.may_help = true
	_phase = "hold"
	_attack(_wave_n)


func _attack(n: int) -> void:
	_token += 1
	var me := _token
	_wave_n = n
	burnt = 0
	_sent = false
	_pile_up()
	cp_pos = Vector3(438.0, y(438.0) + 0.2, 0)
	hud.objective(WAVES[n].say)
	if n == 0:
		get_tree().create_timer(7.0, false).timeout.connect(func():
			if _phase == "hold":
				hud.toast("Ropes hold rocks on the bank. Cut one when they are underneath.", 3.4))
	for m in WAVES[n].men:
		await wait(m[0] * 1.15)
		while hero.state == Hero3D.S.DEAD and me == _token:
			await get_tree().physics_frame
		if me != _token:
			return
		_send(m[1], m.size() > 2)
	_sent = true
	while me == _token and (not _foes().is_empty() or band.in_fight() > 0 or hero.state == Hero3D.S.DEAD):
		if _foes().is_empty():
			band.settle()
		await get_tree().physics_frame
	if me != _token:
		return
	inside = n + 1
	Audio.sfx("supply", 0.0, -8.0)
	_put_out()
	if n + 1 < WAVES.size():
		hud.toast(["The first village is inside. Two more on the road.", "The second is inside. One more."][n], 3.0)
		_villages(n + 1)
		await wait(3.6)
		if me == _token:
			_attack(n + 1)
	else:
		_all_inside()


## One of theirs, up the road from the right; a man with a torch runs for the gate.
func _send(kind: String, torch: bool) -> void:
	var x := clampf(hero.global_position.x + 17.0, HOLD.y - 4.0, HOLD.y + 14.0)
	var f := foe(kind, x, y(x))
	f.state = Foe3D.S.CHASE
	if not torch:
		return
	f.set_meta("torch", true)
	f.errand = GATE + randf_range(0.6, 2.2)
	f.errand_time = 1.6
	f.speed = 4.0
	var held := [HandTorch.give(f._model, 0.6)]      # in a list: he may outlive his torch
	f.defeated.connect(func(_f): _douse(held))
	f.errand_done.connect(_throw_torch.bind(f, held))


func _douse(held: Array) -> void:
	if not held.is_empty() and is_instance_valid(held[0]):
		held[0].queue_free()
	held.clear()


func _throw_torch(f: Foe3D, held: Array) -> void:
	if not f.alive() or _phase != "hold":
		return
	var from := f.global_position + Vector3(0, 1.6, 0)
	if not held.is_empty() and is_instance_valid(held[0]):
		from = held[0].tip()
	_douse(held)
	f.speed = 3.1
	var to := Vector3(GATE + [-4.6, 4.8, 9.6][burnt % 3], 1.5, FENCE_Z + 0.25)
	var spark := FortKit.flame(0.5)
	add_child(spark)
	var tw := create_tween()
	tw.tween_method(func(t: float): spark.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 1.4, 0), 0.0, 1.0, 0.6)
	await tw.finished
	spark.queue_free()
	if _phase != "hold":
		return
	burnt += 1
	Audio.sfx("mount", 0.1, 0.0, 0.7)
	for k in 3:
		_gate_fires.append(_flame(to + Vector3((k - 1) * 0.8, -1.1 + 0.3 * (k % 2), 0), 0.9 + 0.35 * (k % 2)))
	if burnt < 3:
		hud.toast(["The palisade is burning! Stop the men with torches.", "Another fire! One more and the gate is lost."][burnt - 1], 2.8)
	else:
		_gate_is_lost()


func _put_out() -> void:
	for f in _gate_fires:
		if is_instance_valid(f):
			_fires = _fires.filter(func(p): return absf(p.x - f.position.x) > 0.2 or p.z < FENCE_Z)
			for g in f.get_children():
				_hearths.erase(g)
			var tw := create_tween()
			tw.tween_property(f, "scale", Vector3.ONE * 0.05, 1.2)
			tw.tween_callback(f.queue_free)
	_gate_fires.clear()


## Three fires, and the attack has to be met again.
func _gate_is_lost() -> void:
	gate_lost += 1
	_token += 1
	hud.toast("THE GATE IS LOST", 2.6)
	cinematic(true)
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(hud.fade, "color:a", 1.0, 0.5)
	tw.tween_callback(func():
		hero.revive(Vector3(438.0, y(438.0) + 0.2, 0))
		on_respawn()
		cinematic(false))
	tw.tween_property(hud.fade, "color:a", 0.0, 0.5)


## A village comes along the back of the road and in at the gate.
func _villages(n: int) -> void:
	for k in 5:
		var who := "stri" if k % 2 == 0 else "kisan"
		var w := Warrior.enlist(self, who, Vector2(478.0 + n * 6.0 + k * 1.5 + randf_range(-0.2, 0.2), -2.7 - (k % 3) * 0.45), -1.0, false)
		w._model.scale = Vector3.ONE * (0.95 if who == "kisan" else 1.0)
		w.burden(k != 3)
		villagers.append(w)
		_go_in(w, 0.25 * k)


func _go_in(w: Warrior, after: float) -> void:
	await wait(after)
	if not is_instance_valid(w):
		return
	w.go(Vector2(GATE + 0.4, w.foot.y), 2.7)
	await w.arrived
	if is_instance_valid(w):
		w.go(Vector2(GATE + randf_range(-0.8, 0.8), -10.5), 2.2)
		await w.arrived
	if is_instance_valid(w):
		w.queue_free()


## Two of the guard inside put their shoulders to the leaves.
func _shut_the_gate() -> void:
	var at := func(l: Array, back: float) -> Vector2:
		var p: Vector3 = l[0].position + Basis(Vector3.UP, l[0].rotation.y) * Vector3(-l[1] * 1.5, 0, -back)
		return Vector2(p.x, p.z)
	var men: Array[Warrior] = []
	for i in 2:
		var w := Warrior.enlist(self, ["mewar", "bhil"][i], at.call(_leaves[i], 0.55), 1.0, false)
		w.posed = true
		if not w._blade.is_empty():
			(w._blade.mesh as MeshInstance3D).visible = false
		men.append(w)
	Audio.sfx("creak", 0.05, -5.0, 1.05)
	var t := 0.0
	const SHUT := 1.9
	while t < SHUT:
		t += get_physics_process_delta_time()
		var u := clampf(t / SHUT, 0.0, 1.0)
		var open := 1.75 * (1.0 - u * u * (1.6 - 0.6 * u))          # hard to start, and then it runs
		for i in 2:
			var l: Array = _leaves[i]
			l[0].rotation.y = l[1] * open
			var w := men[i]
			if is_instance_valid(w):
				w.foot = at.call(l, 0.55)
				w.yaw = 2.0 - l[1] * open / (PI * 0.5)       # his back to the houses, his face to the leaf
				w.pose("push", 1.1)
		await get_tree().physics_frame
	for l in _leaves:
		l[0].rotation.y = 0.0
	Audio.sfx("gate", 0.0, -3.0)
	Audio.sfx("heavy", 0.05, -8.0, 0.8)
	cam.shake(2.5)
	Combat3D.dust(Vector3(GATE, 0.1, FENCE_Z + 0.1), 1.6)
	for w in men:
		if is_instance_valid(w):
			w.pose("push", 0.0)
	var rock := create_tween()                         # they meet, and give a little
	for x in [0.05, 0.0]:
		rock.tween_property(_leaves[0][0], "rotation:y", x * _leaves[0][1], 0.09)
		rock.parallel().tween_property(_leaves[1][0], "rotation:y", x * _leaves[1][1], 0.09)
	await wait(2.0)
	for w in men:
		if is_instance_valid(w):
			w.queue_free()


## He gets his breath back.
func _rested() -> void:
	bind_wounds()


func _all_inside() -> void:
	_phase = "clear"
	_rested()
	_prompt("")
	_token += 1
	_shut_the_gate()
	_unblock(HOLD.x - 1.0)
	for w in band.men:
		if w.clash == null:
			w.hail(1.8)
	hud.caption("ALL OF THEM ARE INSIDE", "The vanguard falls back to its camp below. It will not wait there for the sun.", 2.8)
	band.limit = INF
	await wait(3.0)
	if bay and is_instance_valid(bay):
		bay.queue_free()
		bay = null
	cinematic(true)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.8)
	await tw.finished
	await _above_the_ford()
	_to_the_vanguard()


## With a bow above the ford. The screen is black when this is called, and when it is over.
func _above_the_ford() -> void:
	_phase = "ford"
	_view = "ford"
	var waiting := [_triggers, _pending, checkpoints]        # the road down to the camp: he only seems to pass it
	_triggers = []
	_pending = []
	checkpoints = []
	band.following = false
	band.may_help = false
	ford.open()
	cam.distance = 21.4
	cam.height = 4.6
	cam.look_up = 2.4
	cam.lead = 0.0
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.8)
	hud.caption("THE FORD", "Some of them go round by the stream with torches, to burn the houses\nthe villages have left. Pratap is there before them, with a bow.\nGAMEPLAY - FICTIONAL", 3.2)
	await wait(5.0)
	cinematic(false)
	ford.go()
	await ford.over
	await wait(0.8)
	cinematic(true)
	hud.objective("")
	var stand := FordBow.HOUSES.size() - ford.burning
	hud.caption("EVERY HOUSE STANDS" if ford.burning == 0 else "%d OF %d HOUSES STAND" % [stand, FordBow.HOUSES.size()],
		"The villages will come home to them." if ford.burning < 3 else "The people are alive, and they will build the others again.", 3.0)
	await wait(3.4)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.8)
	await tw.finished
	ford.close()
	_triggers = waiting[0]
	_pending = waiting[1]
	checkpoints = waiting[2]
	_view = ""


func _to_the_vanguard() -> void:
	var x := HOLD.y + 8.0
	cam.target = hero
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	hero.velocity = Vector3.ZERO
	hero.rotation.y = -PI * 0.5
	hero._go(Hero3D.S.MOVE)
	cam._x = x + 2.0
	cam.distance = 8.8
	cam.height = 1.6
	cam.look_up = 1.75
	_rested()
	cp_pos = hero.global_position
	band.regroup(x)
	band.following = true
	band.may_help = true
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.7)
	cinematic(false)
	_phase = "camp"
	Audio.play_music("dawn")
	hud.objective("Down the road, into the camp of the vanguard.")


func _palisade_bows(delta: float) -> void:
	_bow_t -= delta
	if _bow_t > 0.0:
		return
	var hx := hero.global_position.x
	var best: Foe3D = null
	for f: Foe3D in _foes():
		var d := absf(f.global_position.x - hx)
		if f.archetype in ["minion", "soldier", "spear", "archer"] and (d > 3.0 or not is_nan(f.errand)) and (best == null or not is_nan(f.errand)):
			best = f
	if best == null:
		return
	for w in bows:
		if is_instance_valid(w) and absf(w.foot.x - best.global_position.x) < 24.0 and w._holding <= 0.0:
			_bow_t = 4.2 / bows.size() + 0.9
			w.loose_at(best)
			return


# ------------------------------------------------------------------ act 3: the camp

func _the_camp() -> void:
	for t in [[532.0, -6.6, 0.10], [538.5, -9.8, -0.08], [545.0, -6.2, 0.06], [553.0, -8.8, 0.16], [560.0, -6.4, -0.1], [567.0, -10.4, 0.0], [574.0, -6.8, 0.12], [582.0, -9.0, -0.12], [589.0, -6.4, 0.04], [597.0, -9.6, 0.1], [604.0, -7.0, -0.06],
			[546.0, -15.0, 0.0], [562.0, -16.0, 0.1], [578.0, -15.5, -0.1], [594.0, -16.0, 0.0], [610.0, -14.5, 0.1]]:
		kit.put("tent", Vector3(t[0], ground_y(road, t[0], t[1]), t[1]), t[2])
	for f in [[535.4, -3.3], [549.5, -3.6], [564.0, -3.2], [578.6, -3.6], [593.0, -3.3], [608.0, -3.8]]:
		_fire(Vector3(f[0], ground_y(road, f[0], f[1]), f[1]), 0.95)
	for r in [[541.0, -3.6], [556.4, -3.9], [570.6, -4.1], [585.4, -3.7], [600.6, -4.0]]:
		kit.put("rack", Vector3(r[0], ground_y(road, r[0], r[1]), r[1]), randf() * TAU)
	for s in [["sacks", 552.6, -4.8, 0.3], ["stores", 567.6, -4.4, 0.1], ["cart", 580.6, -4.6, 0.2], ["sacks", 598.0, -4.6, -0.2]]:
		kit.put(s[0], Vector3(s[1], ground_y(road, s[1], s[2]), s[2]), s[3], Vector3.ONE * 0.9)
	for f in [[543.0, 3.6], [573.0, 3.7], [603.0, 3.6]]:      # low things at the frame's edge
		kit.put("rack", Vector3(f[0], ground_y(road, f[0], f[1]) - 0.9, f[1]), 0.4)
	for bx in [530.0, 562.6, 596.0]:
		banner(Vector3(bx, y(bx), -5.0), SideLevel.MUGHAL, 4.8)
	kit.put("pavilion", Vector3(636.0, ground_y(road, 636.0, -9.4), -9.4))
	for s in [-1.0, 1.0]:
		banner(Vector3(636.0 + s * 6.4, y(636.0), -6.6), SideLevel.MUGHAL, 6.0)
		_fire(Vector3(636.0 + s * 5.0, ground_y(road, 636.0, -5.2), -5.2), 0.9, "brazier")
		kit.put("rack", Vector3(636.0 + s * 8.6, ground_y(road, 636.0, -5.6), -5.6), 0.6)
		kit.put("tent", Vector3(636.0 + s * 12.0, ground_y(road, 636.0 + s * 12.0, -9.6), -9.6), 0.1 * s)
	for p in [[531.0, "minion"], [534.0, "minion"], [537.0, "minion"], [540.0, "soldier"], [544.0, "minion"],
			[555.0, "minion"], [557.0, "minion"], [559.0, "spear"], [561.0, "minion"], [563.0, "minion"], [568.0, "archer"],
			[565.0, "alam"], [566.0, "minion"], [570.0, "brute"], [598.0, "minion"], [600.0, "minion"], [602.0, "spear"]]:
		foe_later(p[1], p[0], y(p[0]))
	GroundHold.at(self, 548.0, -2.5, [["minion", "spear", "minion"], ["soldier", "minion", "archer", "minion"]])
	checkpoint(512.0, y(512.0))
	checkpoint(549.0, y(549.0))
	checkpoint(572.0, y(572.0))
	checkpoint(594.0, y(594.0))
	trigger(522.0, func(): hud.toast("They are still arming. Go through them before they can form a line.", 3.0))
	trigger(ARENA.x + 7.0, _he_mounts)


# ------------------------------------------------------------------ act 4: the commander of the vanguard

func _he_mounts() -> void:
	if _phase != "camp":
		return
	_phase = "mounting"
	_rested()
	band.may_help = false
	band.limit = ARENA.x + 1.0
	band.back = 1.4
	_block(ARENA.x)
	_block(ARENA.y)
	cp_pos = Vector3(ARENA.x + 6.0, y(ARENA.x) + 0.2, 0)
	cinematic(true)
	await _step_to(ARENA.x + 9.6)
	hero._act("guard" if hero._swordsman else "idle", 0.3)
	rider = Rider.saddle(self, "harawal", ARENA.y + 9.0, -1.0, "black")
	_look_from(hero.global_position + Vector3(2.0, 0, 0))
	_view = "rider"
	create_tween().tween_property(_eye_at, "global_position:x", ARENA.y + 2.5, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rider.charge(-1.0, 3.0)
	await wait(1.6)
	rider.rein()
	rider.rear()
	Audio.play_music("duel")
	hud.caption("THE HARAWAL-SARDAR", "Commander of the vanguard. He does not wait on foot.\nDODGE him as he comes, or ATTACK a moment before he reaches you.", 3.2)
	_titled = 3.6
	await wait(3.4)
	var tw := create_tween()
	tw.tween_property(_eye_at, "global_position:x", hero.global_position.x + 2.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_view = "joust"
	cam.target = hero
	hero.set_physics_process(true)
	cinematic(false)
	_phase = "joust"
	hud.objective("DODGE as he comes, or ATTACK just before he reaches you.")
	_joust()


## He rides at him, turns, and rides again. Two good cuts bring him down; and
## if none land, his horse has had enough after the fifth ride.
func _joust() -> void:
	_joust_token += 1
	var me := _joust_token
	var cuts := 0
	passes = 0
	while true:
		var d := signf(hero.global_position.x - rider.x)
		if d == 0.0:
			d = -1.0
		rider.charge(d)
		passes += 1
		Audio.sfx("neigh", 0.1, -6.0)
		var met := false
		var warned := false
		while (hero.global_position.x - rider.x) * d > -13.0 and (rider.x < ARENA.y + 13.0 or d < 0.0) and (rider.x > ARENA.x - 13.0 or d > 0.0):
			await get_tree().physics_frame
			if me != _joust_token or not is_instance_valid(rider):
				return
			if hero.state == Hero3D.S.MOVE and absf(hero.velocity.x) < 0.3:       # he does not take his eyes off him
				hero.rotation.y = lerp_angle(hero.rotation.y, PI * 0.5 * signf(hero.global_position.x - rider.x + 0.01), 0.14)
			var gap := (hero.global_position.x - rider.x) * d
			if gap < 7.5 and not warned:
				warned = true
				rider.cut()
				if passes == 1:
					slowmo(0.45, 0.9)
					hud.toast("NOW!", 0.9)
			if passes >= 5 and met and gap < -1.0:       # the horse has had enough
				_unhorse(d)
				return
			if met or hero.state == Hero3D.S.DEAD:
				continue
			var facing := signf(hero.forward().x) == -d
			if gap < 2.9 and gap > 0.2 and facing and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and hero._t > hero._cut.hit - 0.12 and hero._t < hero._cut.hit + 0.24:
				met = true
				cuts += 1
				hero._iframes = maxf(hero._iframes, 0.7)
				var at := hero.global_position + Vector3(-d * 1.1, 1.7, 0)
				Combat3D.sparks(at, Vector3(d, 0.6, 0), 34, true)
				Combat3D.impact(at, Vector3(d, 0.2, 0))
				Combat3D.hitstop(0.14)
				Audio.sfx("heavy", 0.05, 1.0)
				cam.shake(6.0)
				if cuts < 2:
					hud.toast("A cut! Once more and he is down.", 2.0)
			elif gap < 0.75:
				met = true
				if hero._iframes > 0.0 or hero.state == Hero3D.S.DODGE or hero.global_position.y > y(hero.global_position.x) + 1.1:
					hud.toast("Past him!", 1.0)
				else:
					hero.take_hit({"damage": 17.0, "dir": Vector3(d, 0, 0), "unblockable": true, "knock": true})
			if cuts >= 2:
				_unhorse(d)
				return
		rider.rein()
		var rest := 0.9
		while rest > 0.0 and is_instance_valid(rider):
			rest -= get_physics_process_delta_time()
			if hero.state == Hero3D.S.MOVE and absf(hero.velocity.x) < 0.3:
				hero.rotation.y = lerp_angle(hero.rotation.y, PI * 0.5 * signf(hero.global_position.x - rider.x + 0.01), 0.14)
			await get_tree().physics_frame
		if me != _joust_token:
			return


func _unhorse(d: float) -> void:
	unhorsed = true
	_joust_token += 1
	_phase = "falling"
	slowmo(0.35, 0.9)
	hud.toast("HE IS OUT OF THE SADDLE", 2.6)
	Audio.sfx("horse_hurt", 0.0, -2.0)
	rider.throw_off()
	var x := clampf(rider.x + d * 1.8, ARENA.x + 3.0, ARENA.y - 3.0)
	if absf(x - hero.global_position.x) < 3.0:
		x = clampf(hero.global_position.x + d * 3.4, ARENA.x + 2.0, ARENA.y - 2.0)
	rider.charge(d)
	var gone := rider
	rider = null
	get_tree().create_timer(5.0, false).timeout.connect(gone.queue_free)
	_meet(x, d)
	boss.global_position.y += 0.9
	boss.set_physics_process(false)
	boss.velocity = Vector3.ZERO
	boss._act("knock", 0.02, 1.0)
	var tw := create_tween()
	tw.tween_property(boss, "global_position", Vector3(clampf(x + d * 1.6, ARENA.x + 2.0, ARENA.y - 2.0), y(x) + 0.05, 0), 0.55).set_ease(Tween.EASE_IN)
	await tw.finished
	Combat3D.dust(boss.global_position + Vector3(0, 0.1, 0.4), 2.2)
	Audio.sfx("fall", 0.0, 0.0)
	await wait(0.9)
	boss._act("getup", 0.1, 1.1)
	await wait(1.1)
	boss.set_physics_process(true)
	_begin_duel()


func _meet(x: float, _d := 1.0) -> void:
	boss = foe("captain", x, y(x), -signf(x - hero.global_position.x + 0.01) if hero else -1.0, "The Harawal-Sardar")
	boss.max_hp = 665.0              # by now he fights with what the others left him (Gear, WarPrizes)
	boss.hp = 665.0
	boss.damage = 14.4
	boss.speed = 2.9
	boss.reach = 2.45                 # an axe on a long shaft
	boss.weight = 1.35
	boss.poise = 0.80
	boss.telegraph *= 1.04
	boss.turning = 312.5
	boss.strings = [
		[["slash"], ["cleave"], ["slash", "backcut"], ["backcut~"], ["slash", "cleave"]],
		[["slash", "backcut", "cleave"], ["cleave~"], ["backcut", "slash~"], ["slash", "slash", "backcut"], ["cleave", "backcut"]]]
	boss.turned.connect(func():
		hud.toast("HE THROWS OFF HIS CLOAK", 2.2)
		Audio.sfx("warn", 0.0, -4.0)
		for mi in boss._model.find_children("*_cloak", "MeshInstance3D", true, false):
			(mi as Node3D).visible = false
		boss.hold_off = 1.3
		boss.speed = 3.7
		boss.telegraph = maxf(0.38, boss.telegraph * 0.88))
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))


func entrance() -> bool:                    # he has ridden in, and been thrown
	return false


func _begin_duel() -> void:
	_phase = "boss"
	_view = ""
	cam.bounds = Vector2(ARENA.x + 7.0, ARENA.y - 7.0)
	hud.show_boss(boss)
	boss.state = Foe3D.S.CHASE
	boss.hold_off = 1.0
	hud.objective("His axe reaches farther than your sword. Step inside it, or let it go by.")


func _boss_down() -> void:
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("THE COMMANDER YIELDS", 2.6)
	_prompt("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("farewell")
	cam.bounds = Vector2(ARENA.x + 5.0, ARENA.y - 5.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	await wait(1.3)
	await claim("sardar_tabar", boss)
	await wait(0.6)
	cinematic(true)
	hud.caption("THEY DID NOT TAKE HIM", "For about a year Jagannath Kachhwaha's army hunted him through these hills. Then it went home without him,\nand no great army came against him again while he lived.\nINSPIRED BY HISTORY, as later histories tell it", 5.4)
	for w in band.men:
		w.hail(2.0)
	hero._act("cleave", 0.25, 0.7)
	won()
	await wait(7.2)
	create_tween().tween_property(hud.fade, "color:a", 1.0, 1.4)
	await wait(1.6)
	_come_home()


# ------------------------------------------------------------------ the years after

func _the_village() -> void:
	var g := func(x: float, z: float) -> Vector3: return Vector3(x, ground_y(village, x, z), z)
	var hy := ground_y(village, HILL.x, HILL.y)
	kit.put("mahal", Vector3(HILL.x, hy + 1.6, HILL.y))
	kit.put("scaffold", Vector3(HILL.x + 4.5, hy + 5.3, HILL.y + 3.6))
	for h in [["hut", 893.0, -9.5, 0.2], ["hut_b", 901.0, -12.5, -0.15], ["hut", 911.5, -9.0, 0.05], ["kothi", 906.4, -8.0, 0.0], ["hut_b", 920.5, -10.5, 0.2], ["kothi", 916.6, -7.4, 0.0], ["hut", 930.0, -9.2, -0.1],
			["hut_b", 939.0, -13.0, 0.1], ["hut", 878.0, -10.5, 0.0], ["hut", 1004.0, -12.0, -0.2], ["hut_b", 1013.0, -10.0, 0.1]]:
		kit.put(h[0], g.call(h[1], h[2]) + Vector3(0, 0.12, 0), h[3])
	kit.put("well", g.call(904.0, -4.4), 0.2)
	kit.put("cart", g.call(924.6, -4.8), PI - 0.2)
	kit.put("cot", g.call(909.6, -5.4), 0.1)
	kit.put("pots", g.call(914.0, -5.4), 0.2)
	kit.put("line", g.call(932.8, -4.8), 0.0)
	kit.put("sacks", g.call(927.8, -4.4), 0.3, Vector3.ONE * 0.7)
	kit.put("temple", g.call(985.0, -13.0) + Vector3(0, -0.05, 0), -PI * 0.5)
	kit.put("diya", g.call(982.6, -4.8))
	banner(g.call(989.8, -8.0), Color("c4551a"), 7.0)
	for s in [-1.0, 1.0]:
		kit.put("kiosk", g.call(HILL.x + s * 21.0, -24.0), 0.0, Vector3.ONE * 0.9)
	seed(1597)
	var x := 866.0
	while x < 1034.0:                # standing grain on both sides of the road, in strips with a path between them
		for row in 9:
			var z: float = [-3.2, -3.9, -15.5, -17.0, -18.5, -20.0, 3.4, 4.2, 5.1][row]
			if (row < 2 and (x > 898.0 and x < 936.0 or x > 974.0)) or (row in [2, 3, 4, 5] and x > 940.0 and x < 1000.0) or fmod(x, 23.0) < 1.6:
				continue
			var s := randf_range(0.8, 1.05) * (0.62 if z > 0.0 else 1.0)
			_put("grass%d" % (randi() % 4), x + randf_range(-0.2, 0.2), z + randf_range(-0.25, 0.25), Vector3(s, s * 1.35, s))
		x += 0.85
	x = 866.0
	while x < 1036.0:
		for z in [randf_range(-26.0, -21.0), randf_range(-52.0, -40.0)]:
			if absf(x - HILL.x) > 24.0 or z < -48.0:
				_put("dhok%d" % (randi() % 3), x + randf_range(-2, 2), z, Vector3.ONE * randf_range(0.9, 1.3))
		x += randf_range(8.0, 13.0)
	for t in [[888.0, -5.6], [918.0, -13.0], [944.0, -6.4], [970.0, -7.6], [997.0, -6.6]]:
		_put("neem%d" % (randi() % 2), t[0], t[1], Vector3.ONE * randf_range(1.0, 1.25))
	for i in 34:
		_put("shrub%d" % (i % 2), HILL.x + randf_range(-26, 26), HILL.y + randf_range(8.0, 15.0), Vector3.ONE * randf_range(0.7, 1.3))


## He is past fifty now.
func _grey() -> void:
	for n in ["*_hair", "*_hair_face"]:
		for mi in hero._model.find_children(n, "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
			if m:
				m = m.duplicate()
				var c: Color = m.get_shader_parameter("albedo")
				m.set_shader_parameter("albedo", Color(c.r * 2.6 + 0.30, c.g * 2.8 + 0.30, c.b * 3.0 + 0.30))
				(mi as MeshInstance3D).set_surface_override_material(0, m)


## The light goes from afternoon to evening as he walks.
func _evening(k: float) -> void:
	sky.set_shader_parameter("turn", 1.0 - k)
	sky.set_shader_parameter("tint", Color.WHITE)
	var haze := Color("ecd2a2").lerp(Color("e9a878"), k)
	env.background_color = haze
	env.fog_light_color = haze
	env.ambient_light_color = Color("aab4cc").lerp(Color("a79fc4"), k)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.72, lerpf(-0.52, -0.26, k), -0.46))
	sun.light_color = Color("ffe2b0").lerp(Color("ffb27a"), k)
	for s in _strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", Color("ecd6ae").lerp(Color("e8a880"), k))
		(s[0] as ShaderMaterial).set_shader_parameter("tint", Color(1.04, 1.0, 0.86).lerp(Color(1.0, 0.80, 0.72), k))


func _come_home() -> void:
	_phase = "after"
	for w in band.men + bows:
		if is_instance_valid(w):
			w.queue_free()
	band.men.clear()
	bows.clear()
	band.following = false
	if is_instance_valid(boss):
		boss.queue_free()
	hud._boss_box.visible = false
	_view = "home"
	cam.bounds = Vector2(-INF, INF)
	hero.dismount(Vector3(AFTER.x, y(AFTER.x) + 0.1, 0))
	hero.rotation.y = -PI * 0.5
	hero.set_physics_process(true)
	hero.be_at_peace()
	_grey()
	hud.set_peace(true)
	cp_pos = hero.global_position
	cam.target = hero
	cam._x = AFTER.x + 3.0
	cam.distance = 11.0
	_block(AFTER.x - 3.0)
	_block(AFTER.y + 3.0)
	_years_after()
	_at_home()
	Audio.play_music("mewar")
	hud.caption("CHAVAND", "His last capital, from 1585.  Some years later.", 3.6)
	create_tween().tween_property(hud.fade, "color:a", 0.0, 1.8)
	await wait(4.2)
	cinematic(false)
	hud.objective("Walk through Chavand.")
	for t in [[912.0, "THE FIELDS", "The hill villages sow again. Little by little he has won back most of Mewar.\nTRADITIONAL ACCOUNT, from the chronicles of Mewar"],
			[935.0, "THE HOUSE ON THE HILL", "A palace of stone goes up here, course by course. Its ruins still stand.\nINSPIRED BY HISTORY"],
			[960.0, "CHITTOR", "One fort he never won back. Chittor stayed in the emperor's hands to the end of his life.\nINSPIRED BY HISTORY"]]:
		trigger(t[0], func(): hud.caption(t[1], t[2], 4.6))
	trigger(AFTER.y - 6.5, _the_end)


## Who is about in the village on an afternoon like this.
func _at_home() -> void:
	for p in [["stri", 902.6, -3.6, 1.0, "idle", false], ["stri", 905.4, -3.4, -1.0, "idle", true], ["kisan", 909.8, -4.0, 1.0, "kneel", false], ["kisan", 917.4, -3.4, -1.0, "idle", false], ["stri", 921.4, -4.2, 1.0, "kneel", false],
			["kisan", 928.6, -3.6, -1.0, "idle", true], ["kisan", 944.0, -3.6, 1.0, "kneel", false], ["stri", 947.2, -3.8, -1.0, "kneel", false], ["mewar", 952.6, -2.6, -1.0, "idle", false],
			["amar", 977.6, -1.9, -1.0, "idle", false], ["bhama", 979.4, -2.5, -1.0, "idle", false], ["mewar", 975.4, -2.7, 1.0, "idle", false], ["stri", 990.4, -3.6, -1.0, "idle", false], ["kisan", 992.0, -3.0, -1.0, "idle", false]]:
		var w := Warrior.enlist(self, p[0], Vector2(p[1], p[2]), p[3], false)
		w.rest = p[4]
		w._anim.play(p[4])
		w._anim.seek(randf() * 1.5, true)
		w.burden(p[5])
		for tag in ["*_weapon_*", "*_shield_*"]:                     # nobody goes armed here
			for mi in w._model.find_children(tag, "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
		villagers.append(w)
	for p in [[958.0, -4.6, 890.0, true], [870.0, -5.0, 966.0, false]]:          # two on the road
		var w := Warrior.enlist(self, "stri" if p[3] else "kisan", Vector2(p[0], p[1]), 1.0, false)
		w.burden(true)
		w.go(Vector2(p[2], p[1]), 1.35)
		villagers.append(w)


## They turn to him as he comes by.
func _greet() -> void:
	var hx := hero.global_position.x
	for w in villagers:
		if is_instance_valid(w) and not w.moving() and w.rest == "idle" and absf(w.foot.x - hx) < 5.0:
			w.face(hx - w.foot.x)


func _the_end() -> void:
	if _phase != "after":
		return
	_phase = "end"
	cinematic(true)
	await _step_to(AFTER.y - 2.4)
	hero._play("idle", 0.6)
	hero.rotation.y = -PI * 0.5
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(hero, "rotation:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE)        # toward the temple
	_view = "far"
	hud.caption("MAHARANA PRATAP, 1540 - 1597", "He died here at Chavand in January 1597. After him Mewar fought on under Amar Singh.\nIn twenty-five years as Maharana he never bowed to the emperor.\nINSPIRED BY HISTORY", 7.0)
	await wait(9.4)
	hud.last_page = "epilogue"
	complete("HE NEVER BOWED", "Jagannath Kachhwaha's campaign of 1584-85 did not take him, and no great army came after it while he lived. Chavand was his capital until he died there in January 1597. Chittor was never won back.\n\nThe ride, the fight at the pass, the bow at the ford, the camp, its commander and the duel are invented.")


func kept() -> Array[String]:
	return ["lit", "burnt", "_wave_n"]


func act() -> String:
	match _phase:
		"ride":
			return "ride" if cp_pos.x > 50.0 else ""
		"hold":
			return "pass"
		"ford":
			return "ford"
		"camp":
			return "camp"
		"joust", "boss":
			return "duel"
		"after":
			return "after"
	return ""


## Each attack at the pass is a place of its own.
func _place() -> String:
	return super() + (" %d" % _wave_n if _phase == "hold" else "")


func deed_done() -> bool:
	return burnt == 0


# ------------------------------------------------------------------ running it

func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("wind")
	cam.distance = 11.5
	cam.lead = 5.0
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	_saddle()
	cam.target = bay
	cinematic(true)
	Audio.play_music("raat")
	cam.open_on(bay, Vector3(0.6, 1.9, 5.5), Vector3(0.7, 1.9, 0), 2.6, 2.2)
	hud.caption("CHAVAND", "December 1584.  Akbar has sent Jagannath Kachhwaha into the hills with a new army.\nThe villages must be warned before its vanguard finds them.", 4.0)
	await wait(2.4)
	bay.play_rear()
	Audio.sfx("neigh", 0.0, -2.0)
	await wait(2.4)
	cinematic(false)
	_phase = "ride"
	bay.target_speed = 9.6
	bay.can_rein = true


## Test shortcut (start_at, or SIDE_START=pass|camp|duel|after).
func _skip_to(to: String) -> void:
	var x: float = {"pass": HOLD.x + 4.0, "ford": HOLD.y + 8.0, "camp": HOLD.y + 8.0, "duel": ARENA.x - 5.0, "after": ARENA.x + 6.0}.get(to, 0.0)
	if to in ["ride", "camp"]:
		x = at(x)
	for t in _triggers:
		if t[0] < x:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 3.0 and to in ["ride", "pass", "ford", "camp"])
	for b in BEACONS:
		if b < x:
			_beacons[b] = true
	if to == "ride":
		cp_pos = Vector3(x, y(x) + 0.2, 0)
		_saddle()
		cam.target = bay
		cam._x = x
		Audio.play_music("raat")
		_phase = "ride"
		bay.target_speed = 9.6
		bay.can_rein = true
		return
	if back_in.is_empty():
		lit = 2
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	cp_pos = hero.global_position
	cam._x = x
	if to != "after":
		_garrison()
		band.following = true
		band.regroup(x)
	match to:
		"pass":
			Audio.play_music("raat")
			inside = _wave_n
			_villages(_wave_n)
			_begin_hold()
		"ford":
			inside = 3
			_daylight(0.18)
			hud.fade.color.a = 1.0
			cinematic(true)
			Audio.play_music("raat")
			await _above_the_ford()
			_to_the_vanguard()
		"camp", "duel":
			inside = 3
			Audio.play_music("dawn")
			band.may_help = true
			_phase = "camp"
			_daylight(_light_for(x))
		"after":
			inside = 3
			_come_home()


func tick(delta: float) -> void:
	if hero == null or _phase == "intro":
		return
	_by_firelight(delta)
	var hx := hero.global_position.x
	if _phase in ["after", "end"]:
		_greet()
		_dusk = lerpf(_dusk, smoothstep(AFTER.x + 14.0, AFTER.y - 4.0, hx), 0.02)
		_evening(_dusk)
		return
	var want := maxf(_light_for(hx), _day)
	if _phase in ["mounting", "joust", "falling", "boss", "won"]:
		want = 1.0
	if _phase == "hold":
		want = maxf(want, 0.06 * (_wave_n + 1))
	if absf(want - _day) > 0.002:
		_daylight(move_toward(_day, want, (0.05 if want < 1.0 else 0.016) * delta))
	match _phase:
		"ride":
			if hero.mount == bay:
				_ride_on()
		"hold":
			_near_rope()
			_palisade_bows(delta)
			if hx > HOLD.y:
				hero.global_position.x = HOLD.y
			for f in _foes():                # nobody is lost out of sight
				if _sent and f.global_position.x > HOLD.y + 15.0:
					f.global_position.x = HOLD.y + 6.0
		"clear", "camp":
			_prompt("")
	if bay and bay.walk_to != 0.0 and hx - bay.global_position.x > 30.0:
		bay.queue_free()
		bay = null


func on_respawn() -> void:
	_prompt("")
	match _phase:
		"ride", "intro":
			bay.reset()
			hud.set_riding(true)
			bay.global_position = cp_pos + Vector3(0, 0.3, 0)
			bay.speed = 0.0
			bay.mount(hero)
			bay.target_speed = 9.6
			return
		"hold":
			for f in _foes():
				f.queue_free()
			_put_out()
			band.regroup(cp_pos.x)
			_attack(_wave_n)
			return
		"joust":
			_joust_token += 1
			rider.x = ARENA.y + 9.0
			rider.speed = 0.0
			get_tree().create_timer(1.4, false).timeout.connect(func():
				if _phase == "joust":
					_joust())
	band.regroup(cp_pos.x)
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()


func _physics_process(d: float) -> void:
	_titled -= d
	if cam == null or hero == null:
		return
	var riding: bool = bay != null and is_instance_valid(bay) and hero.mount == bay
	if riding and cam.target != bay:
		cam.target = bay
	elif cam.target == bay and not riding:
		cam.target = hero
	var dist := 8.8
	var high := 1.5
	var up := 1.75
	var lead := 2.2
	cam.focus = null
	if riding:
		dist = 11.5
		high = 1.9
		up = 2.3
		lead = 5.5
		if hero.state == Hero3D.S.DEAD:
			bay.target_speed = 0.0
	elif _view == "gate":
		dist = 13.5
		high = 2.6
		up = 1.9
		lead = 0.0
	elif _view == "ford":
		dist = 21.4
		high = 4.6
		up = 2.4                     # the men, not the meadow in front of them
		lead = 0.0
	elif _view == "rider":
		dist = 11.0
		up = 2.0
		lead = 0.0
	elif _view == "joust":
		dist = 12.0
		high = 1.7
		up = 2.0
		lead = 0.0
	elif _view == "home":            # the house on the hill comes into the picture, all of it
		var near := 1.0 - smoothstep(10.0, 30.0, absf(hero.global_position.x + 2.0 - HILL.x))
		dist = 11.0 + 3.0 * near
		high = 2.0 + 0.8 * near
		up = 2.5 + 1.5 * near
		lead = 2.6
	elif _view == "far":
		dist = 23.0
		high = 4.6
		up = 5.4
		lead = 0.0
	elif hero.state != Hero3D.S.DEAD and cam.target == hero:
		cam.focus = hero._nearest_foe(4.5) if _titled <= 0.0 else null
		if cam.focus:
			dist = 7.2 if _phase == "hold" else 6.8
			up = 1.35
		elif _phase == "hold":
			dist = 10.0
			lead = 3.0
	cam.lead = lerpf(cam.lead, lead, 0.05)
	cam.distance = lerpf(cam.distance, dist, 0.05 if _view != "far" else 0.012)
	cam.height = lerpf(cam.height, high, 0.05 if _view != "far" else 0.012)
	cam.look_up = lerpf(cam.look_up, up, 0.05 if _view != "far" else 0.012)
