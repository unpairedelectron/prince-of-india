class_name Heir
extends SideLevel
## THE SON'S BATTLE, Dewair, 1606. The second legend begins: Pratap is dead nine years,
## and Amar Singh is Maharana. Jahangir's army comes into the same pass.
##   Act 1 "Three Standards": three pieces of ground, each under an enemy
##          standard (GroundHold); take one, his men move up, on to the next.
##          Before the last lies open ground under their bowmen (ArrowStorm).
##   Act 2 "The Charge": to horse at dusk, Mewar's riders beside him.
##   Act 3 "The Spear": the commander of the van rides at him (SpearRide).
##   Act 4 the duel, on foot, with horsemen tearing through it.
## INSPIRED BY HISTORY (no source opened yet): the battle, and that both armies claimed it. The name of
## Sultan Khan and the spear: TRADITIONAL ACCOUNT. The rest is the game's.

const GROUNDS := [62.0, 156.0, 250.0]
const GATE_X := 164.0            ## the old post, whose gate his father broke
const OPEN := Vector2(174.0, 231.0)   ## the slope below the rise: nothing to hide behind
const MOUNT_X := 292.0
const RIDE_X := 306.0
const SPEAR_X := 452.0
const STAKES := [350.0, 404.0]
const HALF := 17.0               ## of the ground the two of them fight on
const END := 860.0

## What the commander wears: the Salar's clothes in other colours.
const DYE := {"brocade": Color(0.62, 0.95, 1.10), "cloth": Color(1.45, 1.35, 1.15), "cloak": Color(0.35, 0.50, 0.75)}

## Debug builds and tests can start at "second", "storm", "third", "charge", "spear" or "duel".
static var start_at := ""

var profile := PackedVector2Array()
var band: WarBand
var kit: FortKit
var horse: Chetak
var holds: Array[GroundHold] = []
var storm: ArrowStorm
var mates: Array[Rider] = []
var ride: SpearRide
var boss: Foe3D
var _fell_at := 0.0
var arena := Vector2.ZERO
var rides_taken := 99            ## how often they rode at each other until he fell
var _phase := "intro"
var _on_foot: Array[Warrior] = []
var _strips: Array = []
var _said_ms := -20000
var _dusk := 0.0
var _front: Scenery
var _walls: Array = []
var _eye_at: Node3D
var _view := ""


func build() -> void:
	level_id = "heir"
	hero_id = "amar"
	captain_model = "salar"
	captain_style = "sultan"
	photographed(Scenery.AUTUMN)
	build_environment(Color("e6b184"), load("res://assets/env/photo/sky.jpg"))
	sky.set_shader_parameter("span", 0.46)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.74, -0.36, -0.52))
	ground_tint = Color(0.96, 0.88, 0.76)
	meadow = 0.45
	near_shade = 0.50
	scenery.leaf_tint = Color(0.80, 0.82, 0.46)
	scenery.grass_tint = Color(1.10, 0.66, 0.36)
	scenery.rock_tint = Color(0.92, 0.84, 0.74)
	profile = PackedVector2Array([
		Vector2(-44, 0.4), Vector2(0, 0.2), Vector2(28, 0.9), Vector2(52, 1.8), Vector2(74, 1.8), Vector2(96, 0.8), Vector2(116, 0.4),
		Vector2(138, 1.0), Vector2(150, 1.2), Vector2(178, 1.2), Vector2(204, 2.2), Vector2(222, 3.4), Vector2(240, 4.2), Vector2(262, 4.2),
		Vector2(296, 3.6), Vector2(330, 2.6), Vector2(372, 1.9), Vector2(410, 2.3), Vector2(450, 1.6), Vector2(500, 1.4), Vector2(END, 1.4)])
	ground(profile)
	ground_mat.set_shader_parameter("turf", Color(1.10, 0.92, 0.62))
	_country()
	_battle()
	_people()
	_grounds()
	_ride_ahead()
	cp_pos = Vector3(-6, 0.6, 0)
	_evening(0.0)


func y(x: float) -> float:
	return height_at(profile, x)


## The old post stands on level ground.
func ground_y(p: PackedVector2Array, x: float, z: float) -> float:
	var flat := smoothstep(118.0, 136.0, x) * (1.0 - smoothstep(192.0, 210.0, x))
	return lerpf(super(p, x, z), height_at(p, x), flat * smoothstep(-40.0, -22.0, z))


func ground_at(x: float, z: float) -> float:
	return ground_y(profile, x, z)


## His father's shield and the arms won in his battles are the son's now. They
## are parts of the father's model; both have the same bones.
func dress_hero() -> void:
	var father: Node = (load("res://assets/3d/cast/pratap.glb") as PackedScene).instantiate()
	var bones: Skeleton3D = hero._model.find_child("Skeleton3D", true, false)
	for id in WarPrizes.ARMS:
		if id == "talwar":
			continue
		for mi: MeshInstance3D in father.find_children("*" + WarPrizes.ARMS[id].mesh + "*", "MeshInstance3D", true, false):
			var copy := MeshInstance3D.new()
			copy.name = mi.name
			copy.mesh = mi.mesh
			copy.skin = mi.skin
			bones.add_child(copy)
			copy.skeleton = NodePath("..")
	if not hero._anim.has_animation("kneel"):
		var clip := (father.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation("kneel").duplicate(true) as Animation
		var own := hero._anim.get_animation("idle")
		var root := str(own.track_get_path(0)).get_slice("/", 0)      # the same bones under another name
		for t in clip.get_track_count():
			var path := str(clip.track_get_path(t))
			clip.track_set_path(t, NodePath(root + path.substr(path.find("/"))))
		hero._anim.get_animation_library("").add_animation("kneel", clip)
	father.free()
	hero.arm()


# ------------------------------------------------------------------ light

## 0 = the sun is low, 1 = it is gone behind the hills.
func _evening(k: float) -> void:
	_dusk = k
	var haze := Color("e9b98a").lerp(Color("a5705a"), k)          # dust in the last light, not a purple mist: the trees stay trees
	env.background_color = haze
	env.fog_light_color = haze
	env.fog_density = lerpf(0.0046, 0.0064, k)
	env.ambient_light_color = Color("98a0c2").lerp(Color("7f7db4"), k)
	env.ambient_light_energy = lerpf(0.58, 0.72, k)
	sun.light_color = Color("ffd9a8").lerp(Color("ff9a66"), k)
	sun.light_energy = lerpf(1.95, 1.25, k)
	sky.set_shader_parameter("tint", Color(1.0, 0.97, 0.92).lerp(Color(0.86, 0.60, 0.66), k))
	Scenery.light(Color(1.06, 0.98, 0.86).lerp(Color(0.80, 0.60, 0.62), k))
	for s in _strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", (s[1] as Color).lerp(s[2], k))
		(s[0] as ShaderMaterial).set_shader_parameter("gain", lerpf(1.05, 0.72, k))


# ------------------------------------------------------------------ the country

func _strip(tex: Texture2D, x: float, sy: float, z: float, w: float, haze: float, mist: float, flip: bool, order: int, day: Color, eve: Color, mh := 0.3) -> void:
	_strips.append([scenery.rise(tex, x, sy, z, w, haze, mist, flip, order, day, mh).material_override, day, eve])


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if prop.begins_with("grass"):
		sink = (0.24 if z > 1.5 else 0.12) * s.y
	if x > GATE_X - 40.0 and x < GATE_X + 36.0 and z < -9.0 and z > -24.0:
		return
	scenery.add(prop, Vector3(x, ground_y(profile, x, z) - sink, z), s, randf() * TAU)


func _country() -> void:
	seed(1606)
	var hills: Texture2D = load("res://assets/env/photo2/hills_wet.webp")
	var bare: Array[Texture2D] = [load("res://assets/env/photo/hills_b.webp"), load("res://assets/env/photo/hills_a.webp")]
	for i in 5:
		_strip(bare[i % 2], -330 + i * 420.0, -48, -520, 540, 0.62, 0.38, i % 4 > 1, -50 - i % 2, Color("e2b694"), Color("b7788e"), 0.4)
	for i in 7:
		_strip(bare[(i + 1) % 2], -160 + i * 186.0, -24.0, -190, 246, 0.38, 0.34, i % 4 > 1, -40 - i % 2, Color("dcab88"), Color("a96d86"), 0.36)
	for i in 11:
		_strip(hills, -66 + i * 92.0, [-1.0, -3.0, -5.0][i % 3], -70.0 - (i % 2) * 5.0, 126, 0.24, 0.40, i % 3 == 1, -30 - i % 2, Color("cfa384"), Color("8f5f7c"), 0.42)
	_front = Scenery.new()
	_front.shade = 0.16
	add_child(_front)
	for t in ["leaf_tint", "wood_tint", "grass_tint", "rock_tint", "thor_tint"]:
		_front.set(t, Color(0.17, 0.13, 0.12))
	# what is left of the Mughal post: his father took it four and twenty years ago
	kit = FortKit.new()
	add_child(kit)
	kit.put("gatehouse", Vector3(GATE_X, y(GATE_X), -13.0))
	for side in [-1.0, 1.0]:
		for k in 2:
			kit.put("wall", Vector3(GATE_X + side * (10.2 + k * 8.0), y(GATE_X), -13.0))
	kit.put("bastion", Vector3(GATE_X - 24.0, y(GATE_X), -13.9))
	for h in [["stores", 138.0, -9.6, 0.2], ["stores", 186.0, -9.4, -0.1], ["cart", 132.0, -5.6, 0.4], ["cart", 226.0, -6.0, 2.6]]:
		kit.put(h[0], Vector3(h[1], ground_y(profile, h[1], h[2]), h[2]), h[3])
	for k in 5:                                        # heaps of its fallen wall
		var rx := GATE_X + 21.0 + k * 2.2
		scenery.add("rock%d" % (k % 6), Vector3(rx, y(rx) - 0.3, -13.0 + randf_range(-1.0, 1.0)), Vector3(1.6, 1.0 + randf(), 1.4), randf() * TAU)
	var x := -44.0
	while x < END:                                     # trees and thorn: thick at first, then open ground for the horses
		var open := smoothstep(280.0, 330.0, x)
		var post := x > GATE_X - 42.0 and x < GATE_X + 38.0
		for k in randi_range(1, 3):
			_put(["dhok0", "dhok1", "dhok2", "teak0", "teak2"].pick_random(), x + randf_range(-7, 7), randf_range(-44, -19), Vector3.ONE * randf_range(0.9, 1.35))
		if not post and randf() < 1.0 - 0.45 * open:
			_put(["dhok0", "dhok1", "dhok3", "teak1"].pick_random(), x, randf_range(-13.5, -8.0), Vector3.ONE * randf_range(0.75, 1.1))
		if randf() < 0.7:
			_put(["dhok3", "thor0", "thor1", "thor2", "shrub0", "shrub1"].pick_random(), x + randf_range(3, 8), randf_range(-8.4, -5.2), Vector3.ONE * randf_range(0.6, 1.0))
		if randf() < 0.6:
			var h := randf_range(0.8, 2.4)
			_put("rock%d" % (randi() % 6), x + randf_range(-4, 4), randf_range(-16, -7), Vector3(1.4, 0.8, 1.1) * h, 0.14 * h)
		x += randf_range(8.0, 14.0)
	for i in 1900:
		var gx := randf_range(-44, END)
		var gz := randf_range(-20, 4.6)
		if absf(gz) < 1.7 or _hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.16:
			continue
		var s := randf_range(0.6, 1.2) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.25), s))
	x = -40.0
	while x < END:
		_put("rock%d" % (randi() % 6), x, randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.35), 0.5), 0.1)
		x += randf_range(5.0, 12.0)
	x = -40.0
	while x < END:                                     # dark shapes along the foot of the picture
		var fz := randf_range(5.7, 6.4)
		_front.add(["fern0", "grass0", "grass2", "rock1", "rock4", "grass3", "grass1"].pick_random(), Vector3(x, ground_y(profile, x, fz) - 0.15, fz), Vector3.ONE * randf_range(0.45, 0.8), randf() * TAU)
		x += randf_range(3.5, 9.0)
	x = 24.0
	while x < 520.0:                                   # what the fighting has left beside the road
		var wz := randf_range(-6.8, -4.8)
		scenery.add(["wreck0", "wreck1", "wreck2", "wreck3", "mantlet0"].pick_random(), Vector3(x, ground_y(profile, x, wz), wz), Vector3.ONE, randf_range(-0.6, 0.6))
		x += randf_range(20.0, 38.0)
	scenery.flush()
	_front.flush()
	kit.flush()
	Scenery.photo = false
	for i in 10:                                       # dust in the low sun
		var m := FortKit.mist(Vector2(randf_range(40, 56), randf_range(2.6, 4.4)))
		var mx := 10.0 + i * 84.0
		m.position = Vector3(mx, ground_y(profile, mx, -12.0) - 0.2, randf_range(-13.0, -10.0))
		(m.material_override as ShaderMaterial).set_shader_parameter("amount", 0.32)
		(m.material_override as ShaderMaterial).set_shader_parameter("color", Color("f0bb8c"))
		add_child(m)
	Kites.over(self, Vector3(90, 18, -46), 5)
	Kites.over(self, Vector3(330, 17, -46), 6)
	Kites.over(self, Vector3(560, 18, -50), 5)
	for b in [[-15.0, -3.2], [-10.0, -5.0], [4.0, -6.4]]:
		banner(Vector3(b[0], ground_y(profile, b[0], b[1]), b[1]), SideLevel.MEWAR, 5.4)
	for bx in [112.0, 206.0, 318.0, 386.0, 440.0]:
		banner(Vector3(bx, ground_y(profile, bx, -6.4), -6.4), SideLevel.MUGHAL, 5.2)
	randomize()


## Both armies, far into the dusk. Everybody there is fighting.
func _battle() -> void:
	var c := Crowd.over(self, Color(0.98, 0.82, 0.70))
	var x := 30.0
	while x < 760.0:
		if x < GATE_X - 44.0 or x > GATE_X + 40.0:
			c.melee(x, randf_range(-14.6, -12.4), randi_range(4, 6), 7.5, 3.4)
			c.melee(x + randf_range(-7.0, 7.0), randf_range(-26.0, -20.0), randi_range(6, 10), 10.0, 7.0)
		x += randf_range(16.0, 24.0)
	c.flush()


# ------------------------------------------------------------------ the men

func _people() -> void:
	band = WarBand.new()
	band.level = self
	add_child(band)
	band.command("jhala", Vector2(-4.0, WarBand.LEAD.y))        # one of the great chiefs; no name is claimed for him
	for i in range(1, 5):
		band.recruit("mewar" if i % 2 else "bhil", Vector2(-6.0, 0) + WarBand.STATION[i])
	for p in [[34.0, -2.4, "paidal"], [92.0, -2.2, "sipahi"], [124.0, -2.5, "paidal"], [274.0, -2.2, "paidal"]]:
		band.rival(p[0], p[1], p[2])
	for p in [[24.0, -4.6, "paidal"], [46.0, -5.0, "sipahi"], [84.0, -4.4, "paidal"], [108.0, -4.8, "paidal"], [136.0, -4.4, "sipahi"],
			[266.0, -4.4, "paidal"], [326.0, -4.6, "sipahi"], [362.0, -5.0, "paidal"], [394.0, -4.6, "sipahi"], [424.0, -4.8, "paidal"]]:
		band.pair(p[0], p[1], p[2])


# ------------------------------------------------------------------ act 1: three standards

func _grounds() -> void:
	for p in [[20.0, "minion"], [22.0, "minion"], [24.0, "minion"], [38.0, "minion"], [40.0, "spear"], [42.0, "minion"], [56.0, "minion"], [58.0, "soldier"], [60.0, "minion"], [63.0, "minion"],
			[118.0, "minion"], [120.0, "soldier"], [122.0, "minion"], [124.0, "minion"], [146.0, "minion"], [149.0, "minion"], [152.0, "alam"], [155.0, "minion"], [158.0, "minion"],
			[199.0, "minion"], [201.0, "spear"], [202.5, "minion"], [218.0, "minion"], [220.0, "minion"], [236.0, "archer"], [238.0, "minion"], [239.5, "archer"], [240.0, "minion"], [241.0, "spear"], [242.0, "archer"], [243.0, "soldier"], [246.0, "minion"], [249.0, "brute"], [252.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	for i in GROUNDS.size():
		var g := GroundHold.at(self, GROUNDS[i], -2.5, [
			[["minion", "minion", "minion"], ["soldier", "minion", "minion", "minion"]],
			[["minion", "archer", "minion", "minion"], ["minion", "soldier", "minion", "minion", "minion"]],
			[["minion", "minion", "musket", "minion"], ["brute", "minion", "minion", "minion"]]][i])
		g.taken.connect(_taken)
		holds.append(g)
		checkpoint(GROUNDS[i] - 9.0, y(GROUNDS[i] - 9.0))
	trigger(GROUNDS[0] - 14.0, func(): hud.objective("Their standard. Stand beside it until it comes down and Mewar's goes up."))
	trigger(GROUNDS[1] - 16.0, func(): hud.toast("The old post. His father broke this gate.", 3.0))
	trigger(OPEN.x - 6.0, func():
		hud.objective("The last standard is on the rise. Their bowmen see every step of the way."))
	checkpoint(OPEN.x - 3.0, y(OPEN.x - 3.0))
	checkpoint(OPEN.y + 0.5, y(OPEN.y + 0.5))


func _taken() -> void:
	var n := holds.filter(func(g): return g.done).size()
	if n < holds.size():
		hud.objective("%d of 3 standards. On to the next." % n)
	else:
		hud.objective("The rise is his. The horses are up ahead.")


# ------------------------------------------------------------------ act 2: the charge

func _ride_ahead() -> void:
	trigger(MOUNT_X - 24.0, _horses)
	trigger(MOUNT_X, _to_horse)
	for p in [[330.0, "minion"], [333.0, "minion"], [336.0, "minion"], [362.0, "minion"], [365.0, "soldier"], [368.0, "minion"], [384.0, "minion"], [387.0, "minion"], [391.0, "minion"],
			[418.0, "minion"], [421.0, "soldier"], [424.0, "minion"], [432.0, "minion"], [435.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	for x in STAKES:
		StakeWall.across(self, x)
		trigger(x - 11.0, func(): hud.toast("JUMP!", 0.9))
	trigger(SPEAR_X, _the_commander)


## They are held for him behind the rise.
func _horses() -> void:
	if horse:
		return
	horse = Chetak.new()
	horse.coat = "dun"
	add_child(horse)
	horse.global_position = Vector3(RIDE_X, y(RIDE_X) + 0.1, 0)
	horse.obstacles.assign(STAKES)
	horse.refused.connect(func(_n): hud.toast("Tap JUMP as he comes up to it.", 2.2))
	for i in 3:
		var r := Rider.saddle(self, "mewar", RIDE_X - 5.0 - i * 2.6, 1.0, ["brown", "black", "bay"][i])
		r.row = -2.4 - (i % 2) * 1.3
		r.hurdles.assign(STAKES)
		mates.append(r)


func _to_horse() -> void:
	if _phase != "march":
		return
	_phase = "mounting"
	cinematic(true)
	_send_off(6.0)
	await _step_to(RIDE_X - 0.6)
	hero.set_physics_process(true)
	_mount_up()
	band.following = false
	band.may_help = false
	for w in band.men:
		if w.clash == null:
			w.hail(2.4)
	Audio.play_music("ghati")
	hud.caption("TO HORSE", "The line in front of him gives way. Behind it rides the commander of the van.\nMewar's horsemen close up beside their Rana.", 2.8)
	await wait(1.2)
	horse.play_rear()
	Audio.sfx("neigh", 0.0, -2.0)
	mates[0].rear()
	await wait(1.9)
	cinematic(false)
	_phase = "charge"
	hud.objective("Ride! ATTACK as you pass them. JUMP the stakes.")
	_off()


## Whoever is still about on this part of the field is out of it.
func _send_off(d := 0.0) -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f != boss and (d <= 0.0 or absf(f.global_position.x - hero.global_position.x) > d):
			f.queue_free()


func _mount_up() -> void:
	horse.reset()
	horse.mount(hero)
	horse.trample = true
	hud.set_riding(true)
	cp_pos = horse.global_position + Vector3(0, 0.2, 0)


func _off() -> void:
	horse.target_speed = 10.0
	horse.can_rein = true
	for r in mates:
		r.charge(1.0, 9.0)


func _keep_up() -> void:
	for i in mates.size():
		var r := mates[i]
		if not is_instance_valid(r):
			continue
		var gap := horse.global_position.x - 3.2 - i * 2.4 - r.x
		r.dir = 1.0
		r.want = clampf(horse.speed + gap * 1.1, 0.0, 13.0)
		if absf(gap) > 30.0:
			r.x = horse.global_position.x - 12.0


# ------------------------------------------------------------------ act 3: the spear

func _the_commander() -> void:
	if _phase != "charge":
		return
	_phase = "meeting"
	cinematic(true)
	horse.can_rein = false
	horse.target_speed = 0.0
	horse.trample = false
	_pending.clear()
	_send_off()
	while horse.speed > 0.3:
		await get_tree().physics_frame
	cp_pos = horse.global_position + Vector3(0, 0.2, 0)
	ride = SpearRide.begin(self, horse, captain_model, _dye)
	ride.down.connect(_thrown)
	ride.foe.x = horse.global_position.x + 34.0
	_look_from(horse.global_position + Vector3(4.0, 0, 0))
	_view = "rider"
	var tw := create_tween()
	tw.tween_property(_eye_at, "global_position:x", ride.foe.x - 3.5, 1.7).set_trans(Tween.TRANS_SINE)
	await wait(1.5)
	ride.foe.rear()
	Audio.play_music("duel")
	hud.caption("SULTAN KHAN", "Commander of the van. Mewar's tradition names him, and the spear that met him.\nATTACK to throw as he comes. BLOCK, if you have not thrown.", 3.4)
	await wait(3.3)
	tw = create_tween()
	tw.tween_property(_eye_at, "global_position:x", horse.global_position.x + 5.0, 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_view = "spear"
	cinematic(false)
	_phase = "spear"
	hud.objective("Two spears: one for his shield, one for him.")
	ride.go()


func _dye(man: Node3D) -> void:
	for mi: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("_shield_") or String(mi.name).contains("_weapon_"):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			var kind := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if m and DYE.has(kind):
				m = m.duplicate()
				m.set_shader_parameter("albedo", DYE[kind])
				mi.set_surface_override_material(i, m)


func _thrown(at: float) -> void:
	_phase = "falling"
	rides_taken = ride.passes
	cinematic(true)
	slowmo(0.35, 0.9)
	hud.toast("HE IS OUT OF THE SADDLE", 2.6)
	Audio.sfx("horse_hurt", 0.0, -2.0)
	var gone := ride.foe
	gone.throw_off()
	gone.charge(1.0 if at > horse.global_position.x + 14.0 else gone.dir, 11.0)
	get_tree().create_timer(6.0, false).timeout.connect(gone.queue_free)
	var x := maxf(at, horse.global_position.x + 7.5)
	_meet(x)
	boss.global_position.y += 0.9
	boss.set_physics_process(false)
	boss.velocity = Vector3.ZERO
	boss._act("knock", 0.02, 1.0)
	var tw := create_tween()
	tw.tween_property(boss, "global_position", Vector3(x + 1.4, y(x) + 0.05, 0), 0.55).set_ease(Tween.EASE_IN)
	await tw.finished
	Combat3D.dust(boss.global_position + Vector3(0, 0.1, 0.4), 2.2)
	Audio.sfx("fall", 0.0, 0.0)
	while horse.speed > 0.3:
		await get_tree().physics_frame
	# he does not ride down a man on foot
	horse.dismount(Vector3(horse.global_position.x + 1.2, y(horse.global_position.x) + 0.2, 0))
	hud.set_riding(false)
	hero.rotation.y = -PI * 0.5
	horse.halted = true
	for i in mates.size():
		if is_instance_valid(mates[i]):
			mates[i].charge(1.0, 11.0)                 # they ride on after the rest of them
			var r := mates[i]
			get_tree().create_timer(7.0, false).timeout.connect(r.queue_free)
	mates.clear()
	hud.caption("ON FOOT", "Amar Singh gets down. It will be settled man to man.", 1.7)
	boss._act("getup", 0.1, 1.1)
	await wait(1.5)
	boss.set_physics_process(true)
	cinematic(false)
	_begin_duel()


func _meet(x: float) -> void:
	boss = foe("captain", x, y(x), -1.0, "Sultan Khan")
	_dye(boss._model)
	for m in boss._model.find_children("*_shield_*", "MeshInstance3D", true, false):
		(m as Node3D).visible = false                      # the first spear broke it
	boss.max_hp = 725.0              # by now he fights with what the others left him (Gear, WarPrizes)
	boss.hp = 725.0
	boss.damage = 13.5
	boss.speed = 3.2
	boss.poise = 0.80
	boss.turning = 364.5
	boss.strings = [
		[["slash", "backcut"], ["cleave"], ["slash~", "slash"], ["backcut", "cleave~"]],
		[["slash", "backcut", "slash~"], ["cleave~", "backcut"], ["backcut", "slash", "cleave"], ["slash", "slash", "backcut~"]]]
	boss.turned.connect(func():
		hud.toast("HE CALLS FOR HIS HORSEMEN", 2.2)
		boss.hold_off = 1.0
		boss.speed = 3.8
		boss.telegraph = maxf(0.38, boss.telegraph * 0.88))
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _said_ms > 12000:
			_said_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))


# ------------------------------------------------------------------ act 4: the duel

func entrance() -> bool:                    # he has ridden in, and been thrown
	return false


func _begin_duel() -> void:
	bind_wounds(0.7)
	_phase = "boss"
	_view = ""
	var mid := (hero.global_position.x + boss.global_position.x) * 0.5
	arena = Vector2(mid - HALF, mid + HALF)
	_block(arena.x)
	_block(arena.y)
	cp_pos = Vector3(arena.x + 6.0, y(mid) + 0.2, 0)
	cam.bounds = Vector2(arena.x + 7.0, arena.y - 7.0)
	for w in band.men:                                    # those on foot come up, and stand and watch
		w.halt()
	band.back = 1.6
	band.limit = arena.x + 1.0
	band.following = true
	band.regroup(arena.x - 3.0)
	hud.show_boss(boss)
	boss.state = Foe3D.S.CHASE
	boss.hold_off = 1.0
	hud.last_page = "next"
	hud.objective("Defeat Sultan Khan. When his horsemen come, DODGE.")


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
	_walls.append(w)


func _boss_down() -> void:
	_fell_at = boss.global_position.x
	_phase = "won"
	slowmo(0.25, 1.2)
	hud.toast("SULTAN KHAN YIELDS", 2.6)
	hud.prompt("")
	hud.objective("")
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("farewell")
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	if duel:                                              # only the duel: the story ends elsewhere
		await wait(1.3)
		await duel.over(true)
		return
	await wait(2.4)
	won()
	cinematic(true)
	hud.caption("BOTH ARMIES CLAIMED THE DAY", "Jahangir's own book calls it his. Mewar's chronicles call it theirs. Later writers mostly call it undecided.\nWhat is certain: the war went on for nine more years.\nINSPIRED BY HISTORY", 6.0)
	await wait(3.4)
	await _at_the_standard()
	complete("THE SON'S BATTLE", "In 1606 Amar Singh met the army of Jahangir's son Parviz in the pass of Dewair. Both sides said they had won.\n\nHe fought until 1615. Then he made a peace that left the Maharana free of ever going to court himself.\n\nThe three standards, the walk under the arrows, the charge and the duel are invented. Sultan Khan and the spear are told in Mewar's tradition.")


## GAMEPLAY - FICTIONAL. The standard goes up in the last light, and the son
## kneels before it as his father did.
func _at_the_standard() -> void:
	var x := clampf(hero.global_position.x + (3.2 if hero.global_position.x < _fell_at - 5.0 or _fell_at < hero.global_position.x else -3.2), arena.x + 3.0, arena.y - 3.0)
	var bearer: Warrior = null
	for w in band.men:
		if w != band.leader and w.free_to_fight():
			bearer = w
	GroundTaken.plant(self, Vector3(x, ground_at(x, -1.3) - 0.02, -1.3), bearer)
	_view = "end"
	await wait(2.6)
	await _step_to(x)
	hero._act("kneel", 0.5, 0.7)
	await wait(2.2)
	hud.caption("HE NEVER BOWED. NOR DID HIS SON.", "", 3.0)
	await wait(3.6)


func ground_ours(g: GroundTaken) -> void:
	if _phase != "won" and _phase != "intro":
		super(g)


## On foot the standards themselves are the ground to take.
func _may_advance() -> bool:
	return false


# ------------------------------------------------------------------ running it

func kept() -> Array[String]:
	return ["rides_taken"]


func act() -> String:
	match _phase:
		"march":
			return "march" if cp_pos.x > 20.0 else ""
		"charge":
			return "charge"
		"spear":
			return "spear"
		"boss":
			return "duel"
	return ""


func deed_done() -> bool:
	return rides_taken <= 2


func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("pass_air")
	cam.distance = 8.6
	cam.lead = 2.2
	storm = ArrowStorm.over(self, OPEN.x, OPEN.y)
	storm.through.connect(func(_n):
		hud.objective("Up the rise! Take the last standard.")
		band.press_on(5.0))
	hero.collision_mask |= 1 << 9                         # the ground he will not leave (GroundHold)
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip != "":
		_skip_to(skip)
		return
	Audio.play_music("virasat")
	cinematic(true)
	_view = "end"
	var g := GroundTaken.plant(self, Vector3(-4.2, ground_at(-4.2, -1.3) - 0.02, -1.3), null)
	g.set_meta("first", true)
	hero.set_physics_process(false)
	hero._act("kneel", 0.0, 0.0)
	hero._anim.seek(hero._anim.current_animation_length * 0.55, true)
	cam.open_on(hero, Vector3(0.70, 0.95, 2.7), Vector3(0.25, 0.85, 0), 2.6, 2.6)
	hud.caption("DEWAIR, 1606", "Nine years after Pratap's death. Amar Singh is Maharana, and an emperor's army is in the pass again.\nHe takes up his father's shield.", 4.0)
	await wait(3.0)
	hero._act("guard", 0.6)
	await wait(0.7)
	hero._act("cleave", 0.3, 0.6)
	Audio.sfx("war_cry", 0.0, -6.0)
	for w in band.men:
		w.hail(1.8 + randf() * 0.5)
	await wait(1.9)
	hero.set_physics_process(true)
	cinematic(false)
	_view = ""
	band.following = true
	_phase = "march"
	hud.objective("Three standards stand in the pass. Take the ground under each.")


## Test shortcut (start_at, or SIDE_START=second|storm|third|charge|spear|duel).
func _skip_to(to: String) -> void:
	Audio.play_music("virasat")
	var x: float = {"second": GROUNDS[1] - 22.0, "storm": OPEN.x - 8.0, "third": OPEN.y + 2.0, "charge": MOUNT_X - 2.0, "march": 0.0}.get(to, SPEAR_X + 6.0)
	if to == "march":
		x = at(x)
	for t in _triggers:
		if t[0] < x:
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 6.0)
	for r in band._rivals:
		if r[0] < x:
			r[4] = true
	for g in holds:
		if g.x < x:
			g.done = true
			g._wall.queue_free()
			SideLevel.turn_flag(g._mat, 1.0)
	hero.global_position = Vector3(x, y(x) + 0.1, 0)
	cp_pos = hero.global_position
	cam._x = x
	band.following = true
	band.regroup(x)
	_evening(_light_for(x))
	_phase = "march"
	if to == "charge":
		_horses()
	elif to in ["spear", "duel"]:
		_horses()
		_pending.clear()
		horse.global_position = Vector3(x, y(x) + 0.1, 0)
		_mount_up()
		horse.trample = false
		band.following = false
		for i in mates.size():
			mates[i].x = x - 3.0 - i * 2.4
		_phase = "charge"
		if to == "spear":
			_the_commander()
			return
		horse.dismount(Vector3(x, y(x) + 0.2, 0))
		horse.halted = true
		horse.global_position.x = x - 3.0
		hud.set_riding(false)
		for r in mates:
			r.queue_free()
		mates.clear()
		_evening(1.0)
		_meet(x + 8.0)
		Audio.play_music("duel")
		if duel == null:
			rides_taken = 99
		_begin_duel()


func _light_for(x: float) -> float:
	return smoothstep(60.0, 520.0, x)


func tick(delta: float) -> void:
	if hero == null or _phase == "intro":
		return
	var on := horse != null and hero.mount == horse
	var hx := horse.global_position.x if on else hero.global_position.x
	var want := _light_for(hx)
	if want > _dusk + 0.002:
		_evening(move_toward(_dusk, want, 0.06 * delta))
	if _phase in ["charge", "meeting", "spear", "falling"] and on:
		_keep_up()


func on_respawn() -> void:
	hud.prompt("")
	if _phase == "charge" or _phase == "spear":
		horse.global_position = cp_pos
		horse.speed = 0.0
		_mount_up()
		for i in mates.size():
			mates[i].x = horse.global_position.x - 3.0 - i * 2.4
			mates[i].speed = 0.0
		if _phase == "spear":
			horse.trample = false
			ride.restart()
		else:
			_off()
		return
	band.regroup(cp_pos.x)
	for g in holds:
		g.again()
	storm.again()
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()


func _look_from(p: Vector3) -> void:
	if _eye_at == null:
		_eye_at = Node3D.new()
		add_child(_eye_at)
	_eye_at.global_position = p


func _physics_process(_d: float) -> void:
	if cam == null or hero == null:
		return
	var on := horse != null and hero.mount == horse
	cam.target = _eye_at if _view == "rider" else (horse if on else hero)
	cam.focus = null
	var dist := 8.6
	var high := 1.5
	var up := 1.75
	var lead := 2.2
	if _view == "rider":
		dist = 11.0
		up = 2.1
		lead = 0.0
	elif _phase == "spear" and on:
		dist = 12.6
		high = 1.9
		up = 2.3
		lead = 6.6
	elif on:
		dist = 11.8
		high = 1.9
		up = 2.3
		lead = 5.0
		if hero.state == Hero3D.S.DEAD:
			horse.target_speed = 0.0
	elif _view == "end":
		dist = 6.4
		lead = 0.8
		up = 1.45
	elif hero.state != Hero3D.S.DEAD:
		var holding := holds.any(func(g): return g.by_it)
		cam.focus = hero._nearest_foe(4.5)
		if cam.focus:
			dist = 7.6 if holding else 6.6
			up = 1.5 if holding else 1.35
		elif holding:
			dist = 9.4
			up = 1.9
		elif storm and storm.on:               # the sky belongs in the picture
			dist = 9.8
			up = 2.3
	cam.lead = lerpf(cam.lead, lead, 0.05)
	cam.distance = lerpf(cam.distance, dist, 0.05)
	cam.height = lerpf(cam.height, high, 0.05)
	cam.look_up = lerpf(cam.look_up, up, 0.05)
