class_name Dewair
extends SideLevel
## DEWAIR, autumn 1582. The second chapter: Mewar comes down from the hills and
## takes the Mughal post in the pass.
##   Act 1 "Down from the Hills": before dawn, on foot, with the band behind
##          him. A picket runs to light the beacon: stop him, or the road is
##          under arrows all the way down.
##   Act 2 "The Gate": he guards the men who roll a ram to the fort and beat on
##          its doors, under the archers on the wall.
##   Act 3 "The Courtyard": the garrison, then the Kiladar who commands it.
##   Act 4 "The Road": three riders are out with a call for help (Pursuit).
## The light goes from blue mist to full morning as he goes.

const GATE_X := 236.0
const GATE_Z := -9.0             ## the wall's outer face
const FORT := Vector2(186.0, 288.0)
const RAM_X := 176.0
const BEACON_X := 109.0
const YARD := Vector2(296.0, 420.0)
const ARENA := Vector2(354.0, 392.0)
const HALL_X := 373.0
const WALK := 6.2                ## height of the wall walk
const LOFT := 3.9                ## and of the courtyard gallery

## Debug builds and tests can start at "gate", "yard", "duel" or "road" (the pursuit).
static var start_at := ""

var profile := PackedVector2Array()
var band: WarBand
var ram: Ram
var kit: FortKit
var boss: Foe3D
var chase: Pursuit               ## the ride after the messengers
var runner: Foe3D
var alarm := false               ## the beacon was lit
var garrison: Array[Warrior] = []
var wall_men: Array[Warrior] = []    ## archers on the wall, then in the gallery
var _phase := "intro"
var _wave := 0
var _wave_t := 0.0
var _wave_foes: Array = []
var _volley_t := 6.0
var _said_ms := -20000
var _doors: Array = []
var _inner_walls: Array = []
var _walls: Array = []
var _flags: Array[ShaderMaterial] = []
var _front: Scenery              ## what stands between us and them
var _strips: Array = []          ## [material, colour at dawn, colour by day]
var _mists: Array = []
var _beacon_fire: Array = []
var _torch: Node3D
var _day := 0.0


func build() -> void:
	level_id = "dewair"
	hero_id = "pratap"
	captain_model = "kiladar"
	photographed(Scenery.AUTUMN)
	build_environment(Color("8ea2b6"), load("res://assets/env/photo2/sky_dawn.jpg"))
	sky.set_shader_parameter("span", 0.46)
	# the sun comes up ahead of him, on the right
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.72, -0.46, -0.55))
	ground_tint = Color(0.90, 0.92, 0.86)
	meadow = 0.85
	near_shade = 0.42
	scenery.leaf_tint = Color(0.62, 0.92, 0.50)
	scenery.grass_tint = Color(0.60, 0.92, 0.48)
	scenery.rock_tint = Color(0.86, 0.87, 0.84)
	profile = PackedVector2Array([
		Vector2(-44, 10.0), Vector2(0, 9.6), Vector2(26, 8.6), Vector2(44, 8.4), Vector2(47, 7.2), Vector2(66, 6.6),
		Vector2(86, 5.0), Vector2(BEACON_X - 6, 4.6), Vector2(BEACON_X + 6, 4.6), Vector2(118, 3.4), Vector2(121, 2.2),
		Vector2(146, 0.9), Vector2(166, 0.1), Vector2(182, 0), Vector2(430, 0),
		Vector2(500, 0.2), Vector2(552, 1.5), Vector2(600, 0.9), Vector2(648, 2.3), Vector2(696, 1.5), Vector2(742, 1.6), Vector2(788, 2.8),
		Vector2(836, 1.9), Vector2(884, 3.0), Vector2(940, 2.4), Vector2(1040, 3.2)])
	ground(profile)
	ground_mat.set_shader_parameter("turf", Color(1.12, 1.0, 0.72))
	_fort()
	_yard()
	Pursuit.land(self)
	_country()
	_people()
	_road()
	_gate()
	_court()
	cp_pos = Vector3(-6, 10.0, 0)
	_daylight(0.0)


func y(x: float) -> float:
	return height_at(profile, x)


## The land lies flat where the fort was built.
func ground_y(p: PackedVector2Array, x: float, z: float) -> float:
	var h := super(p, x, z)
	var flat := smoothstep(172.0, 184.0, x) * (1.0 - smoothstep(446.0, 486.0, x))
	return lerpf(h, height_at(p, x), flat * smoothstep(-40.0, -22.0, z))


func ground_at(x: float, z: float) -> float:
	if x > FORT.x and x < FORT.y and z < GATE_Z - 0.4 and absf(x - GATE_X) > 3.4:
		return WALK
	if x > YARD.x and x < YARD.y + 12.0 and z < -10.3:
		return LOFT
	return ground_y(profile, x, z)


# ------------------------------------------------------------------ light

## 0 = first light, 1 = the sun well up.
func _daylight(k: float) -> void:
	_day = k
	var haze := Color("8a9fb8").lerp(Color("e8d3b2"), smoothstep(0.15, 0.9, k))
	env.background_color = haze
	env.fog_light_color = haze
	env.fog_density = lerpf(0.0080, 0.0042, k)
	env.ambient_light_color = Color("7d93ba").lerp(Color("a9b2c8"), k)
	env.ambient_light_energy = lerpf(0.66, 0.72, k)
	sun.light_color = Color("ffcfa8").lerp(Color("ffe6c0"), k)
	sun.light_energy = lerpf(0.62, 1.36, smoothstep(0.0, 0.85, k))
	var tint := Color(0.60, 0.71, 0.88).lerp(Color.WHITE, smoothstep(0.0, 0.8, k))
	sky.set_shader_parameter("tint", tint)
	Scenery.light(Color(0.50, 0.60, 0.76).lerp(Color(1.10, 1.02, 0.90), smoothstep(0.0, 0.85, k)))
	for s in _strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", (s[1] as Color).lerp(s[2], k))
		(s[0] as ShaderMaterial).set_shader_parameter("gain", lerpf(0.72, 1.12, k))
	for m in _mists:
		(m as ShaderMaterial).set_shader_parameter("amount", lerpf(0.62, 0.10, smoothstep(0.0, 0.7, k)))
		(m as ShaderMaterial).set_shader_parameter("color", Color("a9bbcf").lerp(Color("efe0c6"), k))


func _light_for(x: float) -> float:
	if x > YARD.x:
		return 1.0
	return smoothstep(-10.0, 175.0, x) * 0.55 + smoothstep(175.0, GATE_X, x) * 0.2


# ------------------------------------------------------------------ the fort

func _fort() -> void:
	kit = FortKit.new()
	add_child(kit)
	kit.put("gatehouse", Vector3(GATE_X, 0, GATE_Z))
	for k in 3:                                        # the court seen through the broken gate
		var wall := FortKit.single("gallery")          # (hidden until it breaks: it costs triangles)
		wall.position = Vector3(GATE_X + (k - 1) * 8.0, 0, GATE_Z - 17.0)
		wall.visible = false
		add_child(wall)
		_inner_walls.append(wall)
	for side in [-1.0, 1.0]:
		for k in 5:
			kit.put("wall", Vector3(GATE_X + side * (10.2 + k * 8.0), 0, GATE_Z))
		for k in [0, 1]:
			kit.put("bastion", Vector3(GATE_X + side * (24.0 + k * 24.0), 0, GATE_Z - 0.9))
	for side in [-1.0, 1.0]:
		var leaf := FortKit.single("door_l" if side < 0.0 else "door_r")
		leaf.position = Vector3(GATE_X + side * 1.75, 0, GATE_Z + 0.08)
		add_child(leaf)
		_doors.append(leaf)
	kit.put("chhatri", Vector3(GATE_X - 24.0, 7.3, GATE_Z - 0.9), 0.0, Vector3.ONE * 1.35)
	kit.put("chhatri", Vector3(GATE_X + 24.0, 7.3, GATE_Z - 0.9), 0.0, Vector3.ONE * 1.35)
	for bx in [-13.0, 13.0, -33.0, 33.0]:
		_flags.append(banner(Vector3(GATE_X + bx, WALK - 0.2, GATE_Z - 1.2), SideLevel.MUGHAL, 5.0))
	for bx in [-7.6, 7.6]:
		_fire_basket(Vector3(GATE_X + bx, 0, GATE_Z + 2.2))


func _yard() -> void:
	# stone flags from wall to wall
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(YARD.y - YARD.x + 12.0, 24.0)
	pm.subdivide_width = 40
	pm.subdivide_depth = 7
	mi.mesh = pm
	var m := flags_mat(pm.size, Color(0.55, 0.57, 0.56))
	var inner := MeshInstance3D.new()                  # and its paving
	var im := PlaneMesh.new()
	im.size = Vector2(24.0, 16.0)
	inner.mesh = im
	inner.material_override = flags_mat(im.size, m.albedo_color)
	inner.position = Vector3(GATE_X, 0.1, GATE_Z - 9.6)
	add_child(inner)
	mi.material_override = m
	mi.position = Vector3((YARD.x + YARD.y) * 0.5, 0.012, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# galleries run out from both sides of the hall, which stands forward of them
	for k in 11:
		kit.put("gallery", Vector3(HALL_X - 11.4 - k * 8.0, 0, -10.7))
		if k < 6:
			kit.put("gallery", Vector3(HALL_X + 11.4 + k * 8.0, 0, -10.7))
	kit.put("hall", Vector3(HALL_X, 0, -10.2))
	for bx in [HALL_X - 9.6, HALL_X + 9.6]:
		_flags.append(banner(Vector3(bx, 0, -8.9), SideLevel.MUGHAL, 6.4))
	for bx in [318.0, 342.0]:
		_flags.append(banner(Vector3(bx, 0, -8.8), SideLevel.MUGHAL, 5.8))
	for p in [[307.0, -7.2, "stores"], [326.0, -8.6, "stores"], [346.5, -8.4, "stores"], [402.0, -8.0, "stores"]]:
		kit.put(p[2], Vector3(p[0], 0, p[1]), randf_range(-0.15, 0.15))
	kit.put("gun", Vector3(313.5, 0, -6.2), 0.25)
	kit.put("gun", Vector3(334.0, 0, -6.4), 0.12)
	kit.put("chhatri", Vector3(329.5, 0, -6.9), 0.0, Vector3.ONE * 1.15)
	for bx in [303.0, 322.0, 339.0, HALL_X - 6.0, HALL_X + 6.0]:
		_fire_basket(Vector3(bx, 0, -7.0 if bx < 350.0 else -8.2))


func _fire_basket(p: Vector3) -> void:
	kit.put("brazier", p)
	var f := FortKit.flame(0.85)
	f.position = p + Vector3(0, 1.0, 0)
	add_child(f)


# ------------------------------------------------------------------ the country

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, cold: Color, warm: Color, mh := 0.3) -> void:
	var s := scenery.rise(tex, x, sy, z, w, haze, mist, flip, order, cold, mh)
	_strips.append([s.material_override, cold, warm])


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if prop.begins_with("grass"):         # its roots must not show where the ground falls away
		sink = (0.24 if z > 1.5 else 0.12) * s.y
	if x > FORT.x - 6.0 and x < YARD.y + 20.0 and z < -4.5 and z > -24.0:
		return                           # the fort stands here
	if x > YARD.x - 4.0 and x < YARD.y + 20.0:
		return
	scenery.add(prop, Vector3(x, ground_y(profile, x, z) - sink, z), s, randf() * TAU)


func _country() -> void:
	seed(1582)
	var hills: Texture2D = load("res://assets/env/photo2/hills_wet.webp")
	for i in 7:
		_strip(hills, -330 + i * 400.0, -48, -520, 540, 0.58, 0.45, i % 2 == 1, -50 - i % 2, Color("93a9c4"), Color("dcd2c2"), 0.4)
	for i in 7:
		_strip(hills, -120 + i * 190.0, -24.0, -190, 250, 0.36, 0.40, i % 2 == 0, -40 - i % 2, Color("8fa5be"), Color("d9cbb4"), 0.32)
	for i in 6:                                        # steep hills on both sides of the pass
		_strip(hills, -60 + i * 92.0, [2.0, 0.0, -4.0, -6.0, -7.0, -7.0][i], -68.0 - (i % 2) * 5.0, 126, 0.26, 0.46, i % 3 == 1, -30 - i % 2, Color("8ba0b5"), Color("d5c3a4"), 0.4)
	_front = Scenery.new()
	_front.shade = 0.16
	add_child(_front)
	_front.leaf_tint = Color(0.12, 0.17, 0.15)
	_front.wood_tint = Color(0.12, 0.16, 0.14)
	_front.grass_tint = Color(0.18, 0.24, 0.17)
	_front.rock_tint = Color(0.13, 0.14, 0.15)
	_front.thor_tint = Color(0.09, 0.11, 0.10)
	var moss := Scenery.moss
	Scenery.moss = Color("6c7048")
	var x := -44.0
	while x < 290.0:                                   # rock shoulders of the pass
		var h := randf_range(1.8, 4.2)
		var z := randf_range(-26, -13)
		if randf() < 0.55 and x < FORT.x - 12.0:
			var cs := randf_range(0.55, 1.05)
			scenery.add("crag%d" % (randi() % 3), Vector3(x, ground_y(profile, x, z) - 0.6, z), Vector3(cs, cs * randf_range(0.8, 1.15), cs), randf_range(-0.4, 0.4))
		for k in randi_range(1, 3):
			_put("rock%d" % (randi() % 6), x + randf_range(-3, 3), z + randf_range(-2, 2), Vector3(randf_range(0.9, 1.6), randf_range(0.6, 1.0), randf_range(0.8, 1.2)) * h * (1.0 if k == 1 else 0.5), h * 0.12)
		x += randf_range(7.0, 16.0)
	x = -42.0
	while x < 186.0:                                   # woods: thick on the hill, thinning to the valley
		var thick := 1.0 - smoothstep(110.0, 180.0, x)
		if randf() < 0.45 + 0.55 * thick:
			if randf() < 0.62:
				_put("dhok%d" % (randi() % 3), x, randf_range(-11, -5.6), Vector3.ONE * randf_range(0.85, 1.2))
			else:
				_put("teak%d" % (randi() % 3), x, randf_range(-11, -6.4), Vector3.ONE * randf_range(0.72, 0.95))
		if randf() < 0.6:
			_put(["dhok3", "thor0", "thor1", "shrub0", "thor2"].pick_random(), x + randf_range(3, 8), randf_range(-8, -4.4), Vector3.ONE * randf_range(0.7, 1.05))
		for k in int(round(thick * randf_range(1.0, 2.8))):
			_put("dhok%d" % (randi() % 3) if randf() < 0.55 else "teak%d" % (randi() % 3), x + randf_range(-6, 6), randf_range(-40, -12), Vector3.ONE * randf_range(0.9, 1.3))
		x += lerpf(18.0, 8.0, thick) * randf_range(0.7, 1.3)
	for i in 1500:
		var gx := randf_range(-44, 290)
		var gz := randf_range(-22, 4.6)
		if absf(gz) < 1.6 or _hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.22 or (gx > FORT.x and absf(gz) < 3.0):
			continue
		var s := randf_range(0.6, 1.25) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.3), s))
	x = -40.0
	while x < 290.0:                                   # low stones and tufts at the frame's edge
		_put("rock%d" % (randi() % 6), x, randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.35), 0.5), 0.1)
		_put("grass%d" % (randi() % 4), x + randf_range(-1, 1), randf_range(3.2, 4.6), Vector3.ONE * randf_range(0.7, 1.05))
		x += randf_range(4.0, 11.0)
	for t in [[199.0, -7.3, "dhok1", 0.62], [205.5, -7.6, "thor2", 0.8], [217.0, -7.5, "dhok3", 0.9], [223.6, -7.7, "thor0", 0.7], [249.0, -7.6, "thor2", 0.9], [255.0, -7.4, "dhok0", 0.6], [268.0, -7.4, "dhok3", 1.0], [278.0, -7.5, "thor1", 0.7]]:
		scenery.add(t[2], Vector3(t[0], -0.05, t[1]), Vector3.ONE * t[3], randf() * TAU)      # what has grown under the wall
	# the wall is dressed with long cloths, and what the last attack left lies at its foot
	for dx in [-30.5, -18.3, 18.3, 30.5]:
		scenery.add("drape0", Vector3(GATE_X + dx, WALK - 0.75, GATE_Z + 0.34), Vector3.ONE, 0.0)
		add_child(sewn_sun(Vector3(GATE_X + dx, WALK - 2.30, GATE_Z + 0.58), 1.35))
	for w in [["ladder9", 209.0, -6.6, 0.25], ["mantlet0", 192.5, -5.6, 0.5], ["wreck2", 202.0, -4.6, 0.3], ["mantlet0", 221.5, -6.0, -0.3], ["wreck1", 214.0, -6.8, 0.4], ["wreck0", 262.0, -6.4, 2.9], ["ladder9", 273.0, -6.9, 3.0],
			["wreck2", 250.0, -5.2, 1.4], ["wreck1", 283.0, -6.2, -0.4], ["wreck1", 63.0, -5.0, 0.2], ["wreck2", 98.0, -3.4, 0.6], ["wreck0", 139.0, -6.6, 0.2], ["wreck3", 114.0, -4.4, 0.3], ["mantlet0", 168.0, -5.0, 0.4]]:
		scenery.add(w[0], Vector3(w[1], ground_y(profile, w[1], w[2]) + 0.02, w[2]), Vector3.ONE, w[3])
	x = -40.0
	while x < 176.0:                                   # dark shapes along the foot of the picture
		var what: String = ["fern0", "fern2", "grass0", "grass2", "rock1", "rock4", "grass3", "grass1", "thor2", "shrub1"].pick_random()
		var fz := randf_range(5.6, 6.3)
		var fs := randf_range(0.45, 0.65) if what.begins_with("thor") or what.begins_with("shrub") else randf_range(0.6, 0.9)
		_front.add(what, Vector3(x, ground_y(profile, x, fz) - 0.15, fz), Vector3.ONE * fs, randf() * TAU)
		x += randf_range(2.6, 7.5)
	for step in [45.5, 119.5]:                         # the two rock steps on the way down
		for k in 5:
			scenery.add("rock%d" % (randi() % 6), Vector3(step + randf_range(-1.6, 1.6), y(step) - 0.6, -2.4 - k * 1.5), Vector3.ONE * randf_range(1.2, 2.0), randf() * TAU)
		scenery.add("rock%d" % (randi() % 6), Vector3(step, y(step) - 0.9, 2.7), Vector3(1.3, 0.8, 0.9), randf() * TAU)
	scenery.flush()
	for b in [[8.0, -4.6, true], [10.6, -5.6, false], [24.5, -5.0, true]]:
		Peafowl.by(self, Vector3(b[0], ground_y(profile, b[0], b[1]), b[1]), b[2])
	_front.flush()
	Scenery.moss = moss
	Kites.over(self, Vector3(70, 26, -50), 4, 1.7, Color("4a4f58"))
	Kites.over(self, Vector3(236, 19, -36), 5, 1.7, Color("5a4c44"))
	# the beacon, on its hearth beside the road
	kit.put("beacon", Vector3(BEACON_X, ground_y(profile, BEACON_X, -2.7) - 0.1, -2.7))
	kit.flush()
	for b in [[-15.0, -3.0], [-10.5, -5.5], [2.0, -6.6]]:
		banner(Vector3(b[0], ground_y(profile, b[0], b[1]), b[1]), SideLevel.MEWAR, 5.4)
	x = -30.0
	while x < 190.0:
		var mz := randf_range(-9.0, -4.8)
		var card := FortKit.mist(Vector2(randf_range(38, 56), randf_range(2.6, 4.2)))
		card.position = Vector3(x, ground_y(profile, x, mz) - 0.7, mz)
		add_child(card)
		_mists.append(card.material_override)
		x += randf_range(24.0, 34.0)
	randomize()


# ------------------------------------------------------------------ the men

func _people() -> void:
	band = WarBand.new()
	band.level = self
	add_child(band)
	# his son Amar Singh leads them (TRADITIONAL ACCOUNT); more fight along the road
	band.command("amar", Vector2(-4.0, WarBand.LEAD.y))
	var swords := 2 if MewarCampaign.won("hills") else 3      # Rana Punja's men come with him
	for i in range(1, 4):
		band.recruit("mewar" if i < swords else "bhil", Vector2(-6.0, 0) + WarBand.STATION[i])
	for p in [[36.0, -2.6, "paidal"], [72.0, -2.4, "sipahi"], [127.0, -2.2, "paidal"], [149.0, -2.6, "sipahi"], [157.0, -2.0, "paidal"]]:
		band.rival(p[0], p[1], p[2])
	for p in [[133.0, -5.2, "paidal"], [153.0, -5.6, "sipahi"], [166.0, -5.0, "paidal"], [312.0, -3.8, "paidal"], [327.0, -4.2, "sipahi"], [341.0, -3.7, "paidal"]]:
		band.pair(p[0], p[1], p[2])


func _wall_archer(x: float, z: float) -> void:
	wall_men.append(Warrior.enlist(self, "paidal", Vector2(x, z), 0.0, false, true))
	wall_men[-1].yaw = 2.0               # looks down at the road
	wall_men[-1].rest = "idle"


## Every archer above bends his bow, then the arrows come down round the hero.
func _volley(damage := 8.0) -> bool:
	wall_men = wall_men.filter(func(w): return is_instance_valid(w) and not w.fallen)
	var near := wall_men.filter(func(w): return absf(w.foot.x - hero.global_position.x) < 24.0)
	if near.is_empty():
		return false
	hud.prompt("RAISE SHIELD!")
	for w: Warrior in near:
		w.bend(hero.global_position + Vector3(0, 1.2, 0))
		w._holding = 1.5
	Audio.sfx("bow", 0.1, -6.0)
	await wait(0.95)
	Audio.sfx("arrow_volley", 0.05, -2.0)
	for w: Warrior in near:
		if is_instance_valid(w) and not w.fallen:
			w._hold.loose()
			for k in 2:
				_drop_arrow(w.bow_at(), 1.0 + k * 0.6, damage, w)
	await wait(0.9)
	hud.prompt("")
	return true


func _drop_arrow(from: Vector3, spread: float, damage: float, by: Node3D) -> void:
	var at := hero.global_position + Vector3(randf_range(-spread, spread), randf_range(0.9, 1.4), 0)
	var p := Projectile3D.fire(self, "arrow", from, Combat3D.ballistic(from, at, 22.0, 9.8), damage, by)
	p.overhead = true


## Arrows out of the grey ahead, when the beacon has called the archers out.
func _road_volley(n: int) -> void:
	if not alarm:
		return
	hud.prompt("RAISE SHIELD!")
	Audio.sfx("arrow_volley", 0.05, -2.0)
	for i in n:
		get_tree().create_timer(randf_range(0.3, 0.7), false).timeout.connect(func():
			if is_instance_valid(hero) and hero.state != Hero3D.S.DEAD:
				_drop_arrow(hero.global_position + Vector3(15.0, 9.0, -1.5), 2.4, 8.0, self))
	await wait(1.9)
	hud.prompt("")


## The Bhils answer: one arrow, one man off the wall.
func _answer() -> void:
	wall_men = wall_men.filter(func(w): return is_instance_valid(w) and not w.fallen)
	var bows := band.men.filter(func(w): return w.archer and w._holding <= 0.0)
	if bows.is_empty() or wall_men.is_empty():
		return
	var b: Warrior = bows.pick_random()
	var t: Warrior = wall_men[0]
	for w in wall_men:
		if absf(w.foot.x - b.foot.x) < absf(t.foot.x - b.foot.x):
			t = w
	b.halt()
	b.yaw = clampf((t.foot.x - b.foot.x) / 14.0, -0.6, 0.6)
	b.bend(t.global_position + Vector3(0, 1.2, 0), 0.6)
	b._holding = 1.2
	await wait(0.8)
	if is_instance_valid(b):
		b._hold.loose()
	if not is_instance_valid(b) or not is_instance_valid(t):
		return
	var from := b.bow_at()
	var to := t.global_position + Vector3(0, 1.2, 0)
	var p := Projectile3D.fire(self, "arrow", from, Combat3D.ballistic(from, to, 26.0, 9.8), 0.0, b)
	p.friendly = true
	Audio.sfx("bow", 0.1, -7.0)
	await wait(from.distance_to(to) / 26.0)
	if is_instance_valid(p):
		p.queue_free()
	if is_instance_valid(t) and not t.fallen:
		Combat3D.impact(to, Vector3(0, 0, 1))
		Audio.sfx("hit", 0.1, -8.0)
		t.fall(false, 0.0)


# ------------------------------------------------------------------ act 1: down from the hills

func _road() -> void:
	for p in [[21.0, "minion"], [23.0, "minion"], [25.0, "minion"], [38.0, "minion"], [40.0, "soldier"], [42.0, "minion"],
			[53.0, "minion"], [55.0, "minion"], [57.0, "spear"], [59.0, "minion"], [64.0, "archer"], [90.0, "minion"], [92.0, "minion"],
			[124.0, "minion"], [126.0, "spear"], [128.0, "minion"], [130.0, "minion"], [140.0, "archer"], [142.0, "minion"],
			[153.0, "minion"], [155.0, "alam"], [157.0, "minion"], [159.0, "minion"], [162.0, "minion"], [164.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(8.0, func(): hud.objective("Down to the pass. The pickets must not raise the alarm."))
	trigger(68.0, _beacon_run)
	trigger(124.0, func(): _road_volley(6))
	trigger(144.0, func(): _road_volley(7))
	trigger(163.0, func(): _road_volley(8))
	checkpoint(48.0, y(48.0))
	checkpoint(114.0, y(114.0))
	checkpoint(168.0, 0.0)


## One of the pickets makes for the beacon.
func _beacon_run() -> void:
	runner = foe("minion", 83.0, y(83.0), 1.0)
	runner.hp = 6.0
	runner.max_hp = 6.0
	runner.speed = 3.3
	runner.errand = BEACON_X - 0.9
	runner.errand_time = 3.2
	runner.remove_from_group("foe3d")      # the band leaves him to Pratap
	runner.add_to_group("runner3d")
	_torch = FortKit.flame(0.5)
	runner.add_child(_torch)
	_torch.position = Vector3(0.32, 1.35, -0.3)
	runner.errand_done.connect(_beacon_lit)
	runner.defeated.connect(func(_f):
		if is_instance_valid(_torch):
			_torch.queue_free()
		if not alarm:
			hud.toast("The beacon stays dark. The fort sleeps on.", 2.8)
			hud.objective("On to the fort, before the sun is up."))
	runner.add_to_group("foe3d")
	hud.toast("HE WILL LIGHT THE BEACON!", 2.4)
	hud.objective("Stop the runner before he lights the beacon.")
	Audio.sfx("warn", 0.02, -3.0)


func _beacon_lit() -> void:
	if alarm:
		return
	alarm = true
	var at := Vector3(BEACON_X, ground_y(profile, BEACON_X, -2.7) + 0.9, -2.7)
	for k in 3:
		var f := FortKit.flame(2.6 - k * 0.5)
		f.position = at + Vector3((k - 1) * 0.42, 0, k * 0.15)
		add_child(f)
		_beacon_fire.append(f)
	var s := CPUParticles3D.new()
	s.amount = 14
	s.lifetime = 5.0
	s.direction = Vector3(0.25, 1, 0)
	s.spread = 9.0
	s.gravity = Vector3.ZERO
	s.initial_velocity_min = 1.6
	s.initial_velocity_max = 2.4
	s.scale_amount_min = 1.2
	s.scale_amount_max = 2.6
	var q := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.5))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	sm.albedo_texture = g
	q.material = sm
	s.mesh = q
	s.color = Color(0.22, 0.22, 0.25)
	s.position = at + Vector3(0, 1.6, -0.2)
	add_child(s)
	_beacon_fire.append(s)
	Audio.sfx("warn", 0.0, 0.0)
	hud.toast("THE BEACON IS LIT. The fort is awake.", 3.0)
	hud.objective("Archers are on the road now. Raise your shield when they loose.")
	if is_instance_valid(_torch):
		_torch.queue_free()


# ------------------------------------------------------------------ act 2: the gate

func _gate() -> void:
	for p in [[189.0, "minion"], [191.0, "minion"], [193.0, "minion"], [204.0, "minion"], [206.0, "spear"], [208.0, "minion"], [210.0, "minion"],
			[219.0, "minion"], [221.0, "soldier"], [223.0, "minion"], [225.0, "minion"]]:
		foe_later(p[1], p[0], 0.0)
	trigger(150.0, func(): ram = Ram.build(self, Vector2(RAM_X, -4.4)))
	trigger(170.0, _ram_start)
	checkpoint(188.0, 0.0)
	checkpoint(212.0, 0.0)


func _ram_start() -> void:
	_phase = "ram"
	hud.caption("THE GATE", "Pratap's men have felled a tree for a ram.\nKeep the Mughals off them until they reach the doors.", 2.6)
	hud.objective("Guard the ram on its way to the gate.")
	for dx in [-36.0, -28.5, -18.0, -11.5, 11.5, 18.0]:
		_wall_archer(GATE_X + dx, GATE_Z - 0.95)


func _block(x: float) -> void:
	var w := StaticBody3D.new()
	w.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 12, 4)
	cs.shape = sh
	w.add_child(cs)
	w.position = Vector3(x, 6, 0)
	add_child(w)
	w.add_to_group("unseen")
	_walls.append(w)


## Living men on the hero's lane near x.
func _foes_near(x: float, d: float) -> int:
	var n := 0
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - x) < d:
			n += 1
	return n


const WAVES := [
	[["minion", 1], ["minion", 1], ["minion", -1], ["minion", 1], ["minion", -1]],
	[["soldier", 1], ["minion", -1], ["archer", 1], ["minion", 1], ["minion", -1], ["minion", 1]],
	[["brute", 1], ["minion", -1], ["minion", 1], ["soldier", -1], ["minion", 1], ["minion", -1]],
]


func _gate_fight(delta: float) -> void:
	_volley_t -= delta
	if _volley_t <= 0.0 and hero.state != Hero3D.S.DEAD:
		_volley_t = 10.5
		_volley()
		get_tree().create_timer(4.0, false).timeout.connect(_answer)
	_wave_foes = _wave_foes.filter(func(f): return is_instance_valid(f) and f.alive())
	if not _wave_foes.is_empty() or band.in_fight() > 1 or hero.state == Hero3D.S.DEAD:
		return
	_wave_t -= delta
	if _wave_t > 0.0:
		return
	if _wave >= WAVES.size():
		_phase = "break"
		_last_blow()
		return
	var i := 0
	for m in WAVES[_wave]:
		var x := clampf(hero.global_position.x + m[1] * (15.0 + i * 1.6), FORT.x + 6.0, FORT.y - 16.0)
		if absf(x - hero.global_position.x) < 11.0:
			x = hero.global_position.x - m[1] * (15.0 + i * 1.6)
		var f := foe(m[0], x, 0.0, -signf(x - hero.global_position.x))
		f.state = Foe3D.S.CHASE
		_wave_foes.append(f)
		i += 1
	if alarm and _wave == 0:         # they had time to arm
		var late := foe("soldier", hero.global_position.x + 20.0, 0.0)
		late.state = Foe3D.S.CHASE   # else he waits out of sight, and the fight never ends
		_wave_foes.append(late)
	_wave += 1
	_wave_t = 1.4
	if _wave > 1:
		_doors_give(_wave - 1)
		hud.toast(["", "The doors crack!", "One more push!"][_wave - 1], 1.8)


## Each wave beaten back, the doors hang a little worse.
func _doors_give(k: int) -> void:
	for i in 2:
		var s := -1.0 if i == 1 else 1.0
		var tw := create_tween()
		tw.tween_property(_doors[i], "rotation:y", s * 0.05 * k, 0.12)
		tw.parallel().tween_property(_doors[i], "rotation:z", (-0.012 if i == 0 else 0.02) * k, 0.12)


func _on_struck() -> void:
	var at := Vector3(GATE_X, 1.4, GATE_Z + 0.5)
	Audio.sfx("gate", 0.06, -4.0)
	Audio.sfx("heavy", 0.05, -8.0)
	cam.shake(3.5)
	Combat3D.dust(at, 1.4)
	Combat3D.splinters(at, Vector3(0, 0.3, 1))
	for d in _doors:
		var r: float = d.rotation.y
		var tw := create_tween()
		tw.tween_property(d, "position:z", GATE_Z - 0.02, 0.05)
		tw.parallel().tween_property(d, "rotation:y", r * 1.5, 0.05)
		tw.tween_property(d, "position:z", GATE_Z + 0.08, 0.22)
		tw.parallel().tween_property(d, "rotation:y", r, 0.22)


func _last_blow() -> void:
	cinematic(true)
	hud.prompt("")
	hud.toast("NOW, TOGETHER!", 1.6)
	band.limit = GATE_X - 5.5
	hero.rotation.y = -PI * 0.5 * signf(GATE_X - hero.global_position.x + 0.01)
	ram.every = 2.6
	ram._t = 0.4
	await ram.struck
	await ram.struck
	# the doors go down
	for w in _inner_walls:
		w.visible = true
	ram.burst_through(8.5)
	slowmo(0.35, 1.1)
	cam.shake(12.0)
	Audio.sfx("gate", 0.0, 2.0)
	Audio.sfx("crumble", 0.0, 0.0)
	Audio.sfx("guard_break", 0.0, -2.0)
	var at := Vector3(GATE_X, 1.6, GATE_Z + 0.3)
	for k in 4:
		Combat3D.dust(at + Vector3(randf_range(-1.6, 1.6), randf_range(-1.2, 1.4), 0.4), 2.4)
		Combat3D.splinters(at + Vector3(randf_range(-1, 1), randf_range(-0.8, 1), 0.3), Vector3(randf_range(-0.6, 0.6), 0.6, 1))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_doors[0], "rotation:y", 1.75, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_doors[1], "rotation", Vector3(-1.45, -0.25, 0.1), 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for w in wall_men:
		if is_instance_valid(w):
			w.queue_free()               # they run down to the court
	wall_men.clear()
	await wait(1.5)
	hud.caption("THE GATE IS DOWN", "", 1.6)
	band.following = false
	var i := 0
	for w in band.men:
		if w.clash == null:
			w.hail(0.7)
	await wait(1.0)
	for w in band.men:
		if is_instance_valid(w) and w.clash == null:
			_run_in(w, i * 0.25)
			i += 1
	await _walk_in()
	_enter_court()


func _run_in(w: Warrior, after: float) -> void:
	await wait(after)
	if not is_instance_valid(w):
		return
	w.go(Vector2(GATE_X + randf_range(-0.7, 0.7), GATE_Z + 3.2), 5.0)
	await w.arrived
	if is_instance_valid(w):
		w.go(Vector2(w.foot.x, GATE_Z - 4.6), 5.0)


## Pratap goes in through the gate himself: into the picture, under the arch.
func _walk_in() -> void:
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero._go(Hero3D.S.MOVE)
	var from := hero.global_position
	var via := Vector3(GATE_X, 0, GATE_Z + 3.4)
	var into := Vector3(GATE_X, 0, GATE_Z - 3.6)
	var pts := [from, via, into]
	for k in 2:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		a.y = 0.0
		var secs := maxf(0.2, a.distance_to(b) / 4.6)
		var dir := (b - a).normalized()
		var t := 0.0
		if k == 1:
			var fw := create_tween()
			fw.tween_interval(secs * 0.25)
			fw.tween_property(hud.fade, "color:a", 1.0, secs * 0.7)
		while t < secs:
			var d := get_physics_process_delta_time()
			t += d
			hero.global_position = a.lerp(b, minf(1.0, t / secs))
			hero.rotation.y = lerp_angle(hero.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 9.0 * d))
			hero._play("jog", 0.2, 1.3)
			await get_tree().physics_frame


# ------------------------------------------------------------------ act 3: the courtyard

func _court() -> void:
	for p in [[317.0, "minion"], [319.0, "minion"], [321.0, "spear"], [323.0, "minion"], [325.0, "minion"], [332.0, "minion"], [334.0, "archer"],
			[336.0, "alam"], [337.5, "minion"], [339.0, "minion"], [345.0, "brute"], [347.0, "minion"], [349.0, "minion"], [351.0, "minion"]]:
		foe_later(p[1], p[0], 0.0)
	trigger(338.0, func(): hud.objective("A brute: he cannot be blocked. DODGE his blows, then strike."))
	checkpoint(332.0, 0.0)
	checkpoint(352.0, 0.0)
	trigger(ARENA.x - 18.0, _meet_garrison)
	trigger(ARENA.x + 5.0, _boss_start)


func _enter_court() -> void:
	_phase = "yard"
	for w in _walls:
		w.queue_free()
	_walls.clear()
	if ram:
		ram.dismiss()
		ram = null
	_block(YARD.x + 2.0)
	var at := Vector3(YARD.x + 7.0, 0.1, 0)
	cp_pos = at
	checkpoints.append(at)
	hero.global_position = at
	hero.rotation.y = -PI * 0.5
	hero.set_physics_process(true)
	bind_wounds()
	cam._x = at.x + 4.0
	cam.bounds = Vector2(YARD.x + 13.0, ARENA.y + 4.0)
	band.limit = INF
	band.following = true
	for i in band.men.size():
		var w := band.men[i]
		w.halt()
		w.foot = band._spot(i, at.x)
		w.yaw = 1.0
	_daylight(1.0)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 0.0, 0.7)
	hud.caption("THE COURTYARD", "The sun is up. The garrison makes its stand.", 1.8)
	await wait(1.6)
	cinematic(false)
	if _phase == "yard":
		hud.objective("Clear the court. Find the commander.")


func _meet_garrison() -> void:
	if boss:
		return
	boss = foe("captain", 371.0, 0.0, -1.0, "The Kiladar")
	_hold_back(boss, ARENA.x + 7.5)
	boss.max_hp = 480.0
	boss.hp = 480.0
	boss.poise = 0.75
	boss.turning = 240.0
	boss.turned.connect(_call_the_bows)
	boss.damage = 12.5
	boss.speed = 3.0
	boss.strings = [
		[["slash", "slash~"], ["cleave"], ["backcut~"], ["backcut", "slash"]],
		[["slash", "backcut", "slash~"], ["cleave", "backcut"], ["backcut~", "cleave"], ["slash~", "slash"]]]
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))
	for p in [[381.6, -3.5, "sipahi"], [383.4, -4.7, "paidal"], [385.2, -3.6, "sipahi"], [387.0, -4.8, "paidal"], [388.6, -3.7, "sipahi"]]:
		garrison.append(Warrior.enlist(self, p[2], Vector2(p[0], p[1]), -1.0))


func _boss_start() -> void:
	_phase = "boss"
	band.may_help = false            # both sides stand and watch
	band.limit = 371.0
	band.back = 2.0
	_block(ARENA.x)
	_block(ARENA.y)
	checkpoint(ARENA.x + 3.0, 0.0)
	cp_pos = checkpoints[checkpoints.size() - 1]
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y - 6.0)
	hud.show_boss(boss)
	_let_loose(boss)
	boss.state = Foe3D.S.CHASE
	hud.caption("THE KILADAR", "Commander of the post. He holds his blade back to make you flinch:\nwait for the glint, then parry.", 2.2)
	hud.objective("Defeat the Kiladar.")
	Audio.play_music("duel")
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.alive():
			f.queue_free()


## At half strength he stands back and calls his archers to the gallery.
func _call_the_bows() -> void:
	boss.hold_off = 60.0
	for x in [HALL_X - 11.6, HALL_X - 9.2, HALL_X + 9.4, HALL_X + 11.8]:
		_wall_archer(x, -11.1)
	hud.toast("HE CALLS HIS ARCHERS", 2.0)
	Audio.sfx("warn", 0.0, -2.0)
	await wait(1.4)
	for k in 2:
		await _volley(7.0)
		await wait(0.5)
	for k in 4:                      # and the Bhils bring them down
		_answer()
		await wait(1.25 if k % 2 else 0.5)
	for w in wall_men:
		if is_instance_valid(w) and not w.fallen:
			w.fall(false, 0.0)
	if is_instance_valid(boss):
		boss.hold_off = 0.0
	hud.toast("The Bhils clear the gallery. He is alone now.", 2.4)


func _boss_down() -> void:
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("THE KILADAR FALLS", 2.6)
	hud.prompt("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("mewar")
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y + 4.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	await wait(1.3)
	await claim("kiladar_dhal", boss)
	await wait(0.6)
	await _surrender()
	won()
	await wait(1.4)
	await _ride_out()
	complete("DEWAIR", "In 1582 Mewar's men came down from the hills and took the Mughal post at Dewair.\n\nOther posts in Mewar were given up after it. Chittor was not, and Pratap never won it back.\n\nThe commander, his duel, the ride after the messengers and the look of the fort are invented.")


## GAMEPLAY - FICTIONAL. While the garrison lays down its swords, three men
## ride for the next post. Father and son go after them (Pursuit).
func _ride_out() -> void:
	cinematic(true)
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.5)
	await tw.finished
	_phase = "road_east"
	if hero.state == Hero3D.S.DEAD:
		hero.revive(cp_pos)
	chase = Pursuit.begin(self)
	cam.bounds = Vector2(Pursuit.START + 3.0, Pursuit.ROAD.y - 10.0)
	cam.target = chase.horse
	cam.distance = 12.4
	cam._x = Pursuit.START + 5.5
	Audio.play_music("ghati")
	create_tween().tween_property(hud.fade, "color:a", 0.0, 0.7)
	hud.caption("THREE RIDERS ARE OUT", "They carry a call for help to the next post.\nAmar Singh has two horses ready.", 2.4)
	await wait(1.3)
	chase.horse.play_rear()
	Audio.sfx("neigh", 0.0, -2.0)
	await wait(1.6)
	cinematic(false)
	hud.objective("Ride them down. JUMP what lies on the road, and ATTACK when you are beside a man.")
	chase.go()
	await chase.over
	await wait(1.6)
	cinematic(true)
	await wait(0.8)
	Audio.play_music("mewar")
	hud.caption("NO CALL FOR HELP GETS THROUGH", "Amar Singh takes the letter from the saddlebag.\nThe next post will hear of Dewair from Mewar itself.", 3.0)
	await wait(1.2)
	chase.horse.play_rear()
	chase.amar.rear()
	await wait(3.0)


## GAMEPLAY - FICTIONAL. The garrison lays down its swords and is spared.
func _surrender() -> void:
	cinematic(true)
	hero.rotation.y = -PI * 0.5
	band.limit = INF
	band.back = 0.0
	var x := minf(hero.global_position.x, ARENA.y - 9.0)
	for i in garrison.size():
		garrison[i].foot.x = minf(garrison[i].foot.x, x + 11.0 + i)
		garrison[i].go(Vector2(hero.global_position.x + 2.3 + i * 1.3, -0.9 - (i % 2) * 1.1), 3.4)
	var t := 0.0
	while t < 3.5 and garrison.any(func(w): return w.moving()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	for w in garrison:
		w.face(-1.0)
	await wait(0.35)
	for w in garrison:
		w.lay_down_sword()
		await wait(0.2)
	hud.caption("THE GARRISON LAYS DOWN ITS SWORDS", "Pratap spares every man. Those who wish to may march with Mewar.", 2.6)
	await wait(1.7)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		for m in _flags:
			SideLevel.turn_flag(m, k), 0.0, 1.0, 1.0)
	for w in band.men:
		if w.clash == null:
			w.hail(2.4)
	hero._act("cleave", 0.25, 0.7)
	await wait(1.6)


func kept() -> Array[String]:
	return ["hero:parries", "alarm"]


func act() -> String:
	match _phase:
		"road", "ram", "gate", "break":
			return "gate" if cp_pos.x > 40.0 else ""
		"yard":
			return "yard"
		"boss":
			return "duel"
		"road_east":
			return "road"
	return ""


func deed_done() -> bool:
	return hero.parries >= 8


# ------------------------------------------------------------------ running it

func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("pass_air")
	cam.distance = 8.6
	cam.lead = 2.2
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	cinematic(true)
	Audio.play_music("dawn")
	hud.caption("DEWAIR", "Autumn, 1582.  Six years after Haldighati.\nBefore first light Pratap comes down from the hills to the Mughal post in the pass.\nHis son, Kunwar Amar Singh, leads the men beside him.", 3.8)
	await wait(1.0)
	for w in band.men:
		w.hail(1.6 + randf() * 0.5)
	await wait(3.2)
	cinematic(false)
	band.following = true
	_phase = "road"


## Test shortcut (start_at, or SIDE_START=gate|yard|duel).
func _skip_to(to: String) -> void:
	Audio.play_music("dawn")
	var x: float = {"gate": 168.0, "yard": YARD.x + 7.0, "duel": ARENA.x + 1.0}.get(to, 0.0)
	if to == "gate" and not back_in.is_empty():          # the ram and the waves begin at its first yard
		x = minf(back_in.x, 168.0)
	elif to == "yard":
		x = at(x)
	for t in _triggers:
		if t[0] < x and t[0] != 150.0:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 6.0 and to != "duel")
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	cp_pos = hero.global_position
	cam._x = x
	band.following = true
	band.regroup(x)
	_daylight(_light_for(x))
	_phase = "road"
	if to == "road":
		band.following = false
		_pending.clear()
		for t in _triggers:
			t[2] = true
		for r in band._rivals:
			r[4] = true
		_daylight(1.0)
		await _ride_out()
		complete("DEWAIR", "The road is quiet.")
		return
	if to != "gate":
		for r in band._rivals:
			r[4] = true
		_enter_court()
		if to == "duel":
			hero.global_position.x = x
			cam.bounds.x = ARENA.x
			_meet_garrison()
		elif x > YARD.x + 8.0:
			hero.global_position.x = x
			cp_pos.x = x
			cam._x = x
			band.regroup(x)
			if x >= ARENA.x - 18.0:
				_meet_garrison()


func tick(delta: float) -> void:
	if hero == null or _phase == "intro":
		return
	# the work is at the gate: he does not leave his men to it
	if _phase == "ram":
		hero.global_position.x = minf(hero.global_position.x, minf(GATE_X + 9.0, (ram.position.x if ram else GATE_X) + 24.0))
	elif _phase == "gate":
		hero.global_position.x = clampf(hero.global_position.x, GATE_X - 9.0, GATE_X + 9.0)
	var want := _light_for(hero.global_position.x)
	if _phase in ["road", "ram", "gate"] and absf(want - _day) > 0.002:
		_daylight(move_toward(_day, maxf(want, _day), 0.05 * delta))
	match _phase:
		"ram":
			if ram and hero.global_position.x > ram.position.x - 7.0 and _foes_near(ram.position.x, 7.0) == 0:
				if not ram.roll(GATE_X, delta):
					_phase = "gate"
					_wave_t = 3.4
					_volley_t = 7.0
					cam.bounds = Vector2(GATE_X - 6.0, GATE_X + 6.0)
					hud.objective("Hold them off while the ram does its work.")
					ram.struck.connect(_on_struck)
					ram.turn_to(Vector2(GATE_X, GATE_Z + 4.25))
			elif ram:
				ram.rolling = false
			_volley_t -= delta
			if _volley_t <= 0.0 and hero.global_position.x > FORT.x:
				_volley_t = 9.0
				_volley()
				get_tree().create_timer(3.6, false).timeout.connect(_answer)
		"gate":
			_gate_fight(delta)


func on_respawn() -> void:
	if chase:
		chase.losses += 1
		chase.again()
		return
	band.regroup(cp_pos.x)
	hud.prompt("")
	if _phase == "gate":
		for f in _wave_foes:
			if is_instance_valid(f):
				f.queue_free()
		_wave_foes.clear()
		_wave = maxi(0, _wave - 1)       # that wave comes again
		_wave_t = 2.5
		_volley_t = 8.0
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()


func _physics_process(_d: float) -> void:
	if cam == null or hero == null:
		return
	if chase:
		cam.target = chase.horse
		cam.focus = null
		cam.lead = lerpf(cam.lead, 5.5 if chase.going else 1.5, 0.05)
		cam.distance = lerpf(cam.distance, 12.4 if chase.going else 9.6, 0.05)
		cam.height = lerpf(cam.height, 1.9, 0.05)
		cam.look_up = lerpf(cam.look_up, 2.3, 0.05)
		return
	var at_fort := _phase in ["ram", "gate", "break"] and hero.global_position.x > FORT.x - 6.0
	cam.lead = lerpf(cam.lead, 1.0 if _phase in ["gate", "break"] else 2.2, 0.05)
	cam.focus = null if hero.state == Hero3D.S.DEAD or _phase == "break" else hero._nearest_foe(4.5)
	var close := cam.focus != null
	cam.distance = lerpf(cam.distance, (9.6 if close else 11.6) if at_fort else (6.6 if close else 8.6), 0.05)
	cam.height = lerpf(cam.height, 1.9 if at_fort else 1.5, 0.05)
	cam.look_up = lerpf(cam.look_up, (2.1 if close else 2.7) if at_fort else (1.35 if close else 1.75), 0.05)
