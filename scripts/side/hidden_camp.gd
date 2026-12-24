class_name HiddenCamp
extends Node3D
## The end of the hills chapter, some years on: a camp under the trees at night.
## Nobody fights here. The player walks Pratap past the hearth and his men to
## where Bhamashah waits with the fortune of his house; then fires are lit on
## one hill after another.
## HISTORICAL RECORD: Kumbhalgarh fell to Shahbaz Khan in April 1578.
## TRADITIONAL ACCOUNT, and labelled so: the bread of grass seed, the gift.
## GAMEPLAY - FICTIONAL: this camp, who is in it, the fires on the hills.

const WALK := Vector2(571.0, 614.6)       ## from where he starts to where he stands before Bhamashah
const GROUND: Array[Vector2] = [Vector2(540, 0.3), Vector2(562, 0.0), Vector2(584, 0.25), Vector2(600, 0.0), Vector2(622, 0.2), Vector2(660, 0.5)]
const SIGNAL_FIRES := 17

signal over

var lv: Hills
var profile := PackedVector2Array(GROUND)
var people: Array[Warrior] = []
var men: Array[Warrior] = []            ## those who gather behind him
var bhama: Warrior
var amar: Warrior
var lit := 0                            ## fires on the hills
var given := false
var _wood: Scenery
var _fires: Array[Vector3] = []
var _glows: Array[Sprite3D] = []
var _lantern: OmniLight3D
var _gold: Array[Vector3] = []
var _hills: Array[Sprite3D] = []
var _t := 0.0


static func plan(level: Hills) -> HiddenCamp:
	var c := HiddenCamp.new()
	c.name = "HiddenCamp"
	c.lv = level
	level.add_child(c)
	return c


func at(x: float, z: float) -> Vector3:
	return Vector3(x, lv.ground_y(profile, x, z), z)


# ------------------------------------------------------------------ the place (built with the level, out of sight)

func _ready() -> void:
	var tint := lv.ground_tint
	var wet := lv.ground_mat
	lv.ground_tint = Color(0.60, 0.66, 0.72)
	lv.ground(profile)
	lv.ground_mat.set_shader_parameter("turf", Color(0.20, 0.30, 0.11))
	lv.ground_mat = wet
	lv.ground_tint = tint
	_wood = Scenery.new()
	add_child(_wood)
	_wood.leaf_tint = Color(0.34, 0.50, 0.40)
	_wood.wood_tint = Color(0.40, 0.54, 0.46)
	_wood.grass_tint = Color(0.36, 0.50, 0.38)
	_wood.rock_tint = Color(0.52, 0.58, 0.68)
	_wood.culm_tint = Color(0.40, 0.52, 0.62)
	seed(1578)
	var x := 546.0
	while x < 656.0:
		if randf() < 0.75:
			_put("teak%d" % (randi() % 3), x, randf_range(-14.0, -10.0), Vector3.ONE * randf_range(0.9, 1.15))
		_put("teak%d" % (randi() % 3), x + randf_range(-3, 3), randf_range(-30.0, -16.0), Vector3.ONE * randf_range(1.0, 1.35))
		if randf() < 0.4 and absf(x - 617.0) > 6.0:
			_put("bamboo%d" % (randi() % 2), x + randf_range(-2, 2), randf_range(-13.0, -9.5), Vector3.ONE * randf_range(0.8, 1.1))
		x += randf_range(5.0, 8.5)
	x = 548.0
	while x < 654.0:
		_put("fern%d" % (randi() % 3), x, randf_range(-12.0, -8.4), Vector3.ONE * randf_range(0.9, 1.5))
		_put("shrub%d" % (randi() % 2), x + randf_range(-1, 1), randf_range(-14.0, -9.4), Vector3.ONE * randf_range(0.9, 1.4))
		if randf() < 0.55:
			_put("fern%d" % (randi() % 3), x, randf_range(3.0, 4.4), Vector3.ONE * randf_range(0.5, 0.8))
		if randf() < 0.6:
			_put("rock%d" % (randi() % 6), x + randf_range(-1, 1), randf_range(-10.5, -8.0), Vector3(1.0, 0.6, 0.9) * randf_range(0.6, 1.3))
		x += randf_range(1.8, 3.4)
	for i in 240:
		var gx := randf_range(548.0, 654.0)
		var gz: float = [randf_range(-8.5, -5.6), randf_range(2.4, 4.8)].pick_random()
		_put("grass%d" % (randi() % 4), gx, gz, Vector3.ONE * randf_range(0.6, 1.0))
	_wood.flush()
	lv._strip(preload("res://assets/env/nal_b.webp"), 628, -3.0, -66, 176, 0.30, 0.46, false, -30, Color("879a9c"), Color("c4cdb0"), 0.26)
	_things()
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.58, 0.26)
	_lantern.omni_range = 10.0
	_lantern.omni_attenuation = 1.2
	_lantern.light_energy = 0.0
	add_child(_lantern)
	visible = false


func _put(prop: String, x: float, z: float, s: Vector3) -> void:
	var sink := 0.30 if prop.begins_with("grass") and z > 1.5 else 0.08         # near the eye its cut foot would show
	_wood.add(prop, at(x, z) - Vector3(0, sink * s.y, 0), s, randf() * TAU)


func _things() -> void:
	var kit := FortKit.new()
	add_child(kit)
	for p in [["lean", 575.4, -6.6, 0.10], ["lean", 590.8, -7.2, -0.12], ["lean", 606.4, -7.0, 0.06], ["chakki", 577.4, -2.9, 0.3], ["hearth", 583.4, -2.7, 0.0], ["bedroll", 574.6, -5.9, 0.2],
			["bedroll", 591.4, -6.5, -0.2], ["bedroll", 605.6, -6.3, 0.1], ["pots", 580.2, -4.6, 0.4], ["sacks", 588.0, -5.0, 0.2], ["campfire", 596.4, -3.2, 0.0], ["rack", 600.4, -5.2, 0.3], ["cot", 586.6, -6.4, 0.1],
			["chest", 618.0, -1.35, 0.10], ["chest", 619.6, -2.15, -0.22], ["chest_shut", 621.3, -1.7, 0.16], ["chest_shut", 621.0, -2.9, -0.1], ["bags", 616.6, -1.75, 0.2], ["bags", 619.4, -0.95, 1.3],
			["torch", 615.0, -3.6, 0.0], ["torch", 623.2, -3.4, 0.0]]:
		kit.put(p[0], at(p[1], p[2]), p[3])
	kit.flush()
	for x in [574.2, 592.0, 606.0]:           # a lamp in each shelter
		kit.put("diya", at(x, -6.0) + Vector3(0, 0.02, 0))
		var lamp := Kumbhalgarh._glow(2.6, Color(1.0, 0.55, 0.20), 0.34)
		lamp.position = at(x, -5.9) + Vector3(0, 0.45, 0)
		add_child(lamp)
	kit.flush()
	for p in [at(618.0, -1.25), at(619.6, -2.05)]:              # what lies in the open chests shines of itself, a little
		var shine := Kumbhalgarh._glow(1.5, Color(1.0, 0.72, 0.26), 0.42)
		shine.position = p + Vector3(0, 0.66, 0.1)
		add_child(shine)
	_gold = [at(618.0, -1.2) + Vector3(0, 0.62, 0), at(619.6, -2.0) + Vector3(0, 0.62, 0), at(617.4, -1.6) + Vector3(0, 0.12, 0), at(620.2, -0.9) + Vector3(0, 0.12, 0)]
	for f in [[583.4, -2.7, 0.12, 0.42], [596.4, -3.2, 0.10, 0.85], [615.0, -3.6, 2.22, 0.5], [623.2, -3.4, 2.22, 0.5]]:       # hearth, watch fire, torches
		var p := at(f[0], f[1]) + Vector3(0, f[2], 0)
		var flame := FortKit.flame(f[3])
		flame.position = p
		add_child(flame)
		var g := Kumbhalgarh._glow(f[3] * 3.8, Color(1.0, 0.42, 0.12), 0.38)
		g.position = Vector3(0, 0.4, 0.05)
		g.scale = Vector3.ONE / f[3]
		flame.add_child(g)
		_fires.append(p + Vector3(0, 0.6, 1.0))
	_fires[2] = at(617.0, 0.9) + Vector3(0, 2.1, 0)              # his torch lights the chests and the two men
	seed(25)
	for i in SIGNAL_FIRES:                    # on the hills behind, one after another
		var s := Kumbhalgarh._glow(randf_range(4.0, 6.5), Color(1.0, 0.50, 0.15), 0.0)
		s.position = Vector3(586.0 + 60.0 * fposmod(i * 0.618, 1.0), randf_range(9.5, 17.5), -60.0)
		s.no_depth_test = true                   # far lights find their way between the leaves
		add_child(s)
		var core := Kumbhalgarh._glow(1.3, Color(1.0, 0.90, 0.62), 1.0)
		core.no_depth_test = true
		core.visible = false
		s.add_child(core)
		_hills.append(s)


# ------------------------------------------------------------------ who is there

func _people() -> void:
	for p in [["bhil", 566.6, -1.8, -1.0, "idle"], ["stri", 576.5, -2.7, 1.0, "kneel"], ["stri", 582.4, -2.5, 1.0, "kneel"], ["kisan", 584.7, -2.9, -1.0, "kneel"], ["stri", 587.4, -3.9, -1.0, "idle"],
			["mewar", 594.8, -3.0, 1.0, "kneel"], ["mewar", 597.9, -3.3, -1.0, "kneel"], ["punja", 596.0, -4.7, 1.0, "idle"], ["bhil", 598.6, -4.3, -1.0, "idle"], ["mewar", 604.6, -3.4, -1.0, "idle"], ["mewar", 608.6, -2.6, 1.0, "idle"]]:
		var w := Warrior.enlist(lv, p[0], Vector2(p[1], p[2]), p[3], p[2] > -3.5)
		w.rest = p[4]
		w.learn("kneel", "kisan")
		w._anim.play(p[4])
		w._anim.seek(randf() * 1.5, true)
		w.burden(false)
		people.append(w)
		if p[0] in ["mewar", "punja"]:
			men.append(w)
	amar = Warrior.enlist(lv, "amar", Vector2(612.6, -2.2), 1.0)
	bhama = Warrior.enlist(lv, "bhama", Vector2(616.35, -0.35), -1.0)
	bhama.learn("kneel", "kisan")
	for w in [amar, bhama]:
		w.rest = "idle"
		people.append(w)
	for w in people:                          # no swords at home, but the soldiers keep theirs
		if not (w in men or w == amar):
			for tag in ["*_weapon*", "*_shield*", "*_cloak*"]:
				for mi in w._model.find_children(tag, "MeshInstance3D", true, false):
					(mi as Node3D).visible = w.who == "bhil"
	for mi in bhama._model.find_children("*_metal", "MeshInstance3D", true, false):       # his shield
		(mi as Node3D).visible = false
	for p in [[602.6, -5.6, -1.0], [624.6, -3.4, -1.0], [626.4, -4.4, -1.0], [627.6, -2.8, -1.0]]:
		Pony.tether(lv, Vector2(p[0], p[1]), p[2])


func _night() -> void:
	var haze := Color("26395e")
	lv.env.background_color = haze
	lv.env.fog_light_color = haze
	lv.env.fog_density = 0.0066
	lv.env.ambient_light_color = Color("6a87c0")
	lv.env.ambient_light_energy = 1.12
	lv.sun.look_at_from_position(Vector3.ZERO, Vector3(0.66, -0.64, -0.16))
	lv.sun.light_color = Color("b0c9f8")
	lv.sun.light_energy = 1.1
	lv.sky.set_shader_parameter("tex", preload("res://assets/env/sky_night.jpg"))
	lv.sky.set_shader_parameter("tint", Color(0.86, 0.92, 1.0))
	for s in lv._strips:
		(s[0] as ShaderMaterial).set_shader_parameter("haze", Color("2c4470"))
		(s[0] as ShaderMaterial).set_shader_parameter("tint", Color(0.40, 0.52, 0.72))
		(s[0] as ShaderMaterial).set_shader_parameter("gain", 1.0)
	for m in lv._mists:
		(m as ShaderMaterial).set_shader_parameter("color", Color("4d679a"))
	for m in lv._shafts:
		(m as ShaderMaterial).set_shader_parameter("amount", 0.0)
	lv._rain_card.visible = false
	FortKit.material().set_shader_parameter("tint", Color(0.66, 0.74, 0.86))
	FortKit.material().set_shader_parameter("sat", 0.60)


func _exit_tree() -> void:
	FortKit.material().set_shader_parameter("tint", Color.WHITE)       # the other chapters share the stone
	FortKit.material().set_shader_parameter("sat", 0.72)


# ------------------------------------------------------------------ what happens

## The screen is black when this is called.
func open() -> void:
	visible = true
	_people()
	_night()
	var hero := lv.hero
	Audio.near_river(0.0)
	Audio.play_ambience("wind")
	Audio.play_music("raat")
	hero.global_position = at(WALK.x, 0) + Vector3(0, 0.1, 0)
	hero.rotation.y = -PI * 0.5
	hero.velocity = Vector3.ZERO
	hero.be_at_peace()
	lv.hud.set_peace(true)
	lv.cp_pos = hero.global_position
	lv.cam.bounds = Vector2(-INF, INF)
	lv.cam._x = WALK.x + 2.0
	lv._block(WALK.x - 2.5)
	lv._block(WALK.y + 1.2)
	lv.hud.caption("THE HIDDEN CAMP", "In April 1578 Kumbhalgarh fell to Shahbaz Khan. The Rana lives in the forest now, and moves from valley to valley.\nHISTORICAL RECORD", 4.6)
	lv.create_tween().tween_property(lv.hud.fade, "color:a", 0.0, 1.8)
	await lv.wait(5.4)
	lv.cinematic(false)
	lv.hud.objective("Walk through the camp.")
	lv.trigger(581.0, func(): lv.hud.caption("BREAD OF GRASS SEED", "The ballads say that his own children ate it here, and that a wild cat stole even that from them.\nTRADITIONAL ACCOUNT, doubted by historians", 4.4))
	lv.trigger(594.5, func(): lv.hud.caption("NOTHING LEFT TO PAY THEM WITH", "The men who stayed have stayed for him. But a war needs grain, and horses, and steel.", 3.8))
	lv.trigger(609.5, _gift)


func _gift() -> void:
	if given:
		return
	given = true
	var hero := lv.hero
	lv.cinematic(true)
	lv.hud.objective("")
	for i in men.size():                       # they come up behind him
		men[i].rest = "idle"
		men[i].go(Vector2(WALK.y - 2.2 - i * 0.95, [-1.0, -1.9, -2.7, -1.4, -2.3, -3.0][i % 6]), 2.6)
	bhama.face(-1.0)
	await lv._step_to(WALK.y)
	hero._play("idle", 0.6)
	hero.rotation.y = -PI * 0.5
	lv.close_up = 6.4
	bhama.rest = "kneel"
	bhama.play("kneel")
	lv.hud.caption("BHAMASHAH", "His minister has carried the fortune of his own house over the hills, and lays it at the Rana's feet.\nTRADITIONAL ACCOUNT", 4.6)
	await lv.wait(6.2)
	Audio.play_music("mewar")
	lv.hud.caption("ENOUGH FOR AN ARMY", "It was said that it would keep twenty-five thousand men for twelve years.\nTRADITIONAL ACCOUNT, as James Tod retold it", 4.2)
	await lv.wait(5.4)
	bhama.rest = "idle"                        # he does not let him kneel for long
	bhama.play("idle")
	await lv.wait(1.0)
	lv.close_up = 0.0
	lv._view = "hills"
	lv.hud.caption("THE HILLS WAKE", "Fire answers fire, from one valley to the next. The next march goes down to the pass of Dewair.\nGAMEPLAY - FICTIONAL", 5.0)
	for w in men + [amar]:
		w.hail(2.6)
	for i in _hills.size():
		lit += 1
		var tw := create_tween()
		tw.tween_property(_hills[i], "modulate:a", randf_range(0.6, 0.95), 0.5)
		(_hills[i].get_child(0) as Sprite3D).visible = true
		await lv.wait(lerpf(0.55, 0.16, i / float(_hills.size())))
	await lv.wait(2.2)
	over.emit()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var hx := lv.hero.global_position.x
	if not given:
		for w in people:                         # they look up as he comes by
			if is_instance_valid(w) and not w.moving() and w.rest == "idle" and w != bhama and absf(w.foot.x - hx) < 4.5:
				w.face(hx - w.foot.x)
	var flick := 0.2 * sin(_t * 11.0) + 0.12 * sin(_t * 27.0)
	var best := Vector3.INF
	for f in _fires:
		if absf(f.x - hx) < 9.0 and (best == Vector3.INF or absf(f.x - hx) < absf(best.x - hx)):
			best = f
	var want := 0.0
	if best != Vector3.INF:
		if best.distance_to(_lantern.global_position) > 0.1:
			_lantern.light_energy = move_toward(_lantern.light_energy, 0.0, 5.0 * delta)
			if _lantern.light_energy <= 0.02:
				_lantern.global_position = best
			return
		want = 2.0 + flick
	_lantern.light_energy = move_toward(_lantern.light_energy, want, 3.0 * delta)
	if hx > 604.0 and int(_t * 60.0) % 23 == 0:       # the gold answers the torches
		Combat3D.flash(_gold.pick_random() + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.1, 0.15)), Color(1.0, 0.82, 0.42), randf_range(0.16, 0.34), 0.0, 0.22)
