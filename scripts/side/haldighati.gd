class_name Haldighati
extends SideLevel
## HALDIGHATI, 18 June 1576. The first 2.5D chapter and the quality bar for the rest.
##   Act 1 "The Charge": Pratap rides Chetak through the yellow pass:
##          slash the Mughal infantry, jump the barricades, raise the shield
##          against arrow volleys.
##   Act 2 "The Ghati": the rocks are too narrow for horses; on foot through
##          two skirmishes to the commander Bahlol Khan.
##   Act 3 "Man Singh's Elephant" (ElephantDuel): the shield against the sword
##          in its trunk, Chetak's hooves on its brow, one throw of the spear.
##          Then the ring (LastStand): on foot under the royal umbrella, until
##          Jhala Man takes it over his own head.
##   Act 4 "Chetak's Leap": wounded, Chetak carries Pratap out of the battle;
##          one perfectly timed leap over the stream.
## Mewar's men fight all along the way (WarBand): beside the charge, behind
## Pratap through the ghati, and holding the pass as he rides out.

const DISMOUNT_X := 300.0
const ARENA := Vector2(400.0, 452.0)
const STREAM := Vector2(612.0, 622.0)

## Debug builds and tests can start at "duel", "elephant", "ring" or "escape".
static var start_at := ""

var profile := PackedVector2Array()
var chetak: Chetak
var boss: Foe3D
var _phase := "intro"
var band: WarBand
var _front: Scenery              ## what stands between us and them
var _cards: PhotoCards           ## the plants and crags of the pass
var khan_men: Array[Warrior] = []   ## Bahlol's own, watching the duel
var _khan_flags: Array[ShaderMaterial] = []
var _stakes: Array[float] = []   ## stakes still standing
var elephant: Elephant
var bout: ElephantDuel
var ring: LastStand
var _past_elephant := ""           ## tests: go on from Bahlol's fall to "ring" or "escape"
var close_up := 0.0                ## the camera this near, on what happens beside him
var _shown: Node3D                 ## what the camera looks at in place of Pratap
var _volley_src: Node3D
var _walls: Array = []
var _leap_window := false
var _leapt := false
var _leap_queued := false


func build() -> void:
	level_id = "haldighati"
	hero_id = "pratap"
	photo = true
	PaintedLook.live = Game.settings.get("effects", "high") == "high"      # weaker phones keep the plain cloth and steel
	Scenery.photo = true
	build_environment(Color("e3b98c"), load("res://assets/env/photo/sky.jpg"))
	env.fog_density = 0.0052
	near_shade = 0.52
	ground_tint = Color(0.94, 0.90, 0.78)          # the turmeric earth that gives the pass its name
	# a low sun does the work; the open sky fills the shade with a little blue
	sun.light_color = Color("ffdfb6")
	sun.light_energy = 2.15
	sun.shadow_opacity = 0.92
	env.ambient_light_color = Color("8f9ac0")
	env.ambient_light_energy = 0.52
	sky.set_shader_parameter("span", 0.46)
	sky.set_shader_parameter("top", 0.0)
	sky.set_shader_parameter("bottom", 1.0)
	profile = PackedVector2Array([
		Vector2(-40, 0), Vector2(0, 0), Vector2(30, 0.4), Vector2(70, 0.0), Vector2(110, 0.9), Vector2(150, 0.3),
		Vector2(190, 0.8), Vector2(230, 0.1), Vector2(270, 0.5), Vector2(300, 0.0),
		# the ghati: rock steps
		Vector2(340, 0.0), Vector2(343, 1.2), Vector2(372, 1.2), Vector2(375, 0.0),
		# Bahlol Khan's ground, then the way out
		Vector2(460, 0.0), Vector2(520, 0.6), Vector2(570, 0.0), Vector2(STREAM.x, 0.0),
		Vector2(STREAM.x + 0.7, -9.0), Vector2(STREAM.y - 0.7, -9.0), Vector2(STREAM.y, 0.3),
		Vector2(700, 0.6), Vector2(760, 0.0)])
	ground(profile)
	_water()
	_scenery()
	_army()
	_act1()
	_act2()
	cp_pos = Vector3(-6, 0.3, 0)


func y(x: float) -> float:
	return height_at(profile, x)


# ------------------------------------------------------------------ world

func _water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(STREAM.y - STREAM.x + 4.0, 140.0)
	w.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/river.gdshader")
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.022
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = n
	m.set_shader_parameter("ripple", tex)
	w.material_override = m
	w.position = Vector3((STREAM.x + STREAM.y) * 0.5, -6.6, -56)
	add_child(w)


func gy(x: float, z: float) -> float:
	return ground_y(profile, x, z)


func ground_at(x: float, z: float) -> float:
	return gy(x, z)


func _in_gorge(x: float, margin := 2.5) -> bool:
	return x > STREAM.x - margin and x < STREAM.y + margin


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.05) -> void:
	if (prop.begins_with("dhok") or prop.begins_with("thor")) and x > 455.0 and x < 535.0 and z > -12.5:
		return                             # the elephant runs off this way
	if _in_gorge(x):
		return
	if prop.begins_with("rock") and s.y > 0.5 and z < -4.0:
		_cards.add(["rock0", "rock1"].pick_random(), Vector3(x, gy(x, z) - 0.12 * s.y, z), s.y * 1.25)
	elif prop.begins_with("rock"):
		scenery.add(prop, Vector3(x, gy(x, z) - sink, z), s, randf() * TAU)
	else:
		_grow(_cards, prop, Vector3(x, gy(x, z) - sink, z), s.y)


## The photographs that stand for a plant: [kind, metres high, how often].
const GROWS := {
	"dhok": [["dhok0", 4.6, 3], ["dhok1", 4.4, 4], ["bush0", 2.7, 3], ["bush1", 2.5, 2], ["bare0", 4.6, 1]],
	"dhok3": [["bush0", 1.7, 3], ["bush1", 1.6, 3], ["bush2", 1.3, 3], ["thorn0", 1.3, 1]],
	"thor": [["thor0", 2.0, 3], ["thor1", 1.5, 2]],
	"grass": [["grass1", 0.62, 6], ["grass2", 0.55, 5], ["reed0", 1.15, 2], ["grass0", 0.60, 1], ["weed0", 0.36, 1]],
	"crag": [["crag0", 8.6, 3], ["crag1", 8.0, 1]],
}


func _grow(to: PhotoCards, prop: String, p: Vector3, size: float, light := 1.0) -> void:
	var of: Array = GROWS[prop if GROWS.has(prop) else prop.trim_suffix(prop.right(1))]
	var n := randi() % int(of.reduce(func(k, o): return k + o[2], 0))
	for o in of:
		n -= o[2]
		if n < 0:
			to.add(o[0], p, o[1] * size, Color.WHITE * (light * randf_range(0.86, 1.06)))
			return


func _range(tex: Texture2D, x: float, y: float, z: float, width: float, haze: float, mist: float, flip: bool, order: int, col: Color) -> void:
	(scenery.strip(tex, x, y, z, width, haze, mist, flip, order, col, 0.45).material_override as ShaderMaterial).set_shader_parameter("slope", 0.30)


## Composition, back to front: painted sky; the high Aravallis; ranks of bare
## ridges; the steep yellow walls of the pass; then real crags, dhok trees and
## clumps of thor around the lane, low in front so nothing hides a blade; and
## nearest of all, dark shapes along the foot of the picture.
func _scenery() -> void:
	seed(1576)
	_cards = PhotoCards.new()
	add_child(_cards)
	var hills := [preload("res://assets/env/photo/hills_b.webp"), preload("res://assets/env/photo/hills_a.webp")]
	for i in 4:
		_range(hills[i % 2], -330 + i * 420.0, -48, -520, 540, 0.66, 0.36, i % 4 > 1, -50 - i % 2, Color("e6c09c"))
	for i in 6:
		_range(hills[(i + 1) % 2], -160 + i * 186.0, -24, -190, 236, 0.38, 0.30, i % 4 > 1, -40 - i % 2, Color("e3b991"))
	for i in 13:                                       # the hills of the pass, each running into the next
		_range(hills[i % 2], -76 + i * 74.0, [-7.5, -9.5][i % 2], -66.0 - (i % 2) * 5.0, 96, 0.12, 0.20, i % 4 > 1, -30 - i % 2, Color("dfb283"))
	scenery.rock_tint = Color(0.98, 0.94, 0.82)
	_front = Scenery.new()
	add_child(_front)
	_front.rock_tint = Color(0.17, 0.125, 0.095)
	var moss := Scenery.moss
	Scenery.moss = Color("a8874a")                     # yellow earth on the ledges, not moss
	var x := -44.0
	while x < 772.0:                                   # crags of the pass, closest in the ghati
		var narrow := x > 300 and x < 392
		var wide := x > 398 and x < 535            # the open ground of the duel and the elephant
		var z := randf_range(-9.5, -7.5) if narrow else (randf_range(-24, -19) if wide else randf_range(-19, -12.5))
		var cs := randf_range(0.62, 0.9) if narrow else randf_range(0.5, 1.0)
		if not _in_gorge(x, 9.0) and randf() < (0.95 if narrow else 0.62):
			_grow(_cards, "crag", Vector3(x, gy(x, z) - 0.45 * cs, z), cs * randf_range(0.75, 1.1))
			if randf() < 0.6:                          # and another bed of it behind
				_grow(_cards, "crag", Vector3(x + randf_range(-7, 7), gy(x, z - 6.0) - 0.6, z - randf_range(4, 7)), cs * randf_range(1.1, 1.5), 0.9)
			for k in 3:                                # broken rock at its foot
				var h := randf_range(0.5, 1.5)
				_put("rock%d" % (randi() % 6), x + randf_range(-6, 6) * cs, z + randf_range(0.6, 2.2), Vector3(randf_range(0.9, 1.5), randf_range(0.6, 1.0), 1.0) * h, h * 0.15)
		else:
			for k in randi_range(1, 3):
				var h := randf_range(1.2, 2.8)
				_put("rock%d" % (randi() % 6), x + randf_range(-3, 3), z + randf_range(-2, 2), Vector3(randf_range(0.9, 1.6), randf_range(0.6, 1.0), randf_range(0.8, 1.2)) * h, h * 0.14)
		x += randf_range(7.0, 10.0) if narrow else randf_range(10.0, 19.0)
	x = -40.0
	while x < 772.0:                                   # dhok, and thor on the stony ground between
		var tz := randf_range(-11.0, -6.0) if x < 398.0 or x > 456.0 else randf_range(-16.0, -12.0)
		_put("dhok%d" % (randi() % 3), x, tz, Vector3.ONE * randf_range(0.7, 1.05))
		for k in randi_range(1, 3):
			_put("thor%d" % (randi() % 3), x + randf_range(3, 11), randf_range(-10.0, -4.4), Vector3.ONE * randf_range(0.6, 1.0))
		if randf() < 0.7:
			_put("dhok3", x + randf_range(4, 9), randf_range(-9.0, -4.6), Vector3.ONE * randf_range(0.7, 1.1))
		if randf() < 0.6:
			for k in randi_range(1, 3):
				_put("dhok%d" % (randi() % 3), x + randf_range(-8, 8), randf_range(-36, -17), Vector3.ONE * randf_range(0.8, 1.3))
		x += randf_range(11.0, 24.0)
	x = 396.0
	while x < 556.0:                                   # the ground of the two duels: thorn, boulders and dry grass, one behind the other
		for row in [[-5.6, -7.5, 0.55], [-13.0, -17.0, 0.9], [-19.0, -30.0, 1.3]]:
			var rz := randf_range(row[1], row[0])
			var rx := x + randf_range(-2.0, 2.0)
			if randf() < 0.30 and not (rx > 452.0 and rx < 538.0 and rz > -12.5):
				_cards.add(["rock0", "rock1"].pick_random(), Vector3(rx, gy(rx, rz) - 0.12, rz), randf_range(1.0, 1.9) * row[2])
			else:
				_put("dhok3" if row[0] > -9.0 else "dhok0", rx, rz, Vector3.ONE * randf_range(0.7, 1.1) * maxf(row[2] * 0.8, 0.6))
		x += randf_range(3.2, 5.4)
	for i in 1300:                                     # grass in drifts, thin on the trodden path
		var gx := randf_range(-44, 772)
		var gz := randf_range(-20, 4.4)
		if absf(gz) < 1.7 or _hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.12:
			continue
		var s := randf_range(0.55, 1.15) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.7, 1.2), s))
	x = -40.0
	while x < 772.0:                                   # low stones and tufts at the path's near edge
		var nz := randf_range(3.0, 4.2)
		if not _in_gorge(x):
			_cards.add(["rock0", "rock1"].pick_random(), Vector3(x, gy(x, nz) - 0.05, nz), randf_range(0.16, 0.38), Color.WHITE * 0.72)
		_put("grass%d" % (randi() % 4), x + randf_range(-1, 1), randf_range(3.2, 4.6), Vector3.ONE * randf_range(0.6, 0.95))
		x += randf_range(5.0, 13.0)
	x = -40.0
	while x < 772.0:                                   # dark shapes along the foot of the picture
		var on_foot := x > DISMOUNT_X - 14.0 and x < 480.0
		var fz := randf_range(5.6, 6.3)
		if not _in_gorge(x, 4.0):
			var what: String = ["thor0", "thor2", "dhok3", "grass0", "grass2", "rock1", "rock4", "grass3", "grass1"].pick_random()
			var fs := randf_range(0.42, 0.62) if what.begins_with("thor") or what.begins_with("dhok") else randf_range(0.7, 1.0)
			if on_foot:                                # nothing may reach up to the fighters' knees
				what = "grass%d" % (randi() % 4) if randf() < 0.6 else "rock%d" % (randi() % 6)
				fs = randf_range(0.45, 0.7)
				fz += 0.4
			if what.begins_with("rock"):
				fs *= 0.8
			if what.begins_with("rock"):
				_front.add(what, Vector3(x, ground_y(profile, x, fz) - 0.15, fz), Vector3.ONE * fs, randf() * TAU)
			else:
				_grow(_cards, what, Vector3(x, ground_y(profile, x, fz) - 0.12, fz), fs, 0.34)
		x += randf_range(2.6, 7.5)
	# what the fighting has left beside the road: carts, planted spears, shields, war drums
	for w in [["wreck1", 33.0, -5.6], ["wreck2", 46.0, -2.7], ["wreck0", 60.0, -5.8], ["wreck1", 98.0, -6.2], ["wreck2", 112.0, -3.0], ["wreck3", 131.0, -6.2],
			["wreck0", 153.0, -5.6], ["wreck2", 179.0, -2.6], ["wreck1", 199.0, -5.4], ["wreck1", 219.0, -6.4], ["wreck0", 237.0, -6.0], ["wreck2", 268.0, -2.9],
			["wreck3", 290.0, -6.0], ["wreck1", 311.0, -4.6], ["wreck2", 350.0, -2.8], ["wreck1", 372.0, -4.2], ["wreck2", 404.0, -3.4], ["wreck1", 416.0, -6.0],
			["wreck3", 436.0, -6.6], ["wreck0", 452.0, -7.4], ["wreck2", 463.0, -4.4], ["wreck1", 492.0, -6.0], ["wreck0", 514.0, -6.4], ["wreck2", 540.0, -3.0], ["wreck1", 560.0, -5.6], ["wreck3", 584.0, -6.0]]:
		scenery.add(w[0], Vector3(w[1], gy(w[1], w[2]), w[2]), Vector3.ONE * randf_range(0.95, 1.1), randf_range(-0.5, 0.5) + (PI if randf() < 0.4 else 0.0))
	for i in 60:                                       # pebbles
		var s := randf_range(0.08, 0.28)
		_put("rock%d" % (randi() % 6), randf_range(-40, 770), randf_range(-5, 3.5), Vector3(s, s * 0.7, s), 0.0)
	for rx in range(343, 373, 3):                      # the ghati's rock steps
		scenery.add("rock%d" % (randi() % 6), Vector3(rx, 0.2, randf_range(-4.5, -2.6)), Vector3(randf_range(1.6, 2.3), randf_range(1.4, 2.2), 1.6), randf() * TAU)
		scenery.add("rock%d" % (randi() % 6), Vector3(rx + 1.5, 0.0, randf_range(2.2, 3.2)), Vector3(1.4, 0.9, 1.0), randf() * TAU)
	for side in [STREAM.x, STREAM.y]:                  # broken lips of the gorge
		# the walls are built of rock from rim to water, not a smooth cutting
		var into := 1.0 if side == STREAM.x else -1.0
		var z := -56.0
		while z < 10.0:
			var rim := gy(side - into, z)
			for tier in 3:
				var s := randf_range(1.5, 2.3)
				var zz := z + randf_range(-0.8, 0.8)
				var rock := "rock%d" % (randi() % 6)
				var foot := rim - 1.5 - tier * 2.3
				if tier == 0 and zz > -5.5 and zz < 3.6:
					# the edge Chetak leaves and lands on stays clear: rock only below it
					var bb: AABB = (Scenery._load(rock)[0][0] as Mesh).get_aabb()
					foot = rim - 0.25 - bb.end.y * s * 1.25
				scenery.add(rock, Vector3(side + into * (0.1 + tier * 0.35), foot, zz),
					Vector3(s * 0.9, s * 1.25, s), randf() * TAU)
			z += 2.3
		for k in 9:                                    # close to the eye the bare earth would show
			var s := randf_range(1.7, 2.3)
			scenery.add("rock%d" % (randi() % 6), Vector3(side + into * 0.2, gy(side - into, 7.0) - 2.3 - (k % 3) * 1.0 - (k / 3) * 2.2, 3.6 + (k % 3) * 2.6), Vector3(s * 0.8, s * 1.2, s * 1.2), randf() * TAU)
	for k in 5:                                        # and it bends out of sight in the hills
		scenery.add("rock%d" % (randi() % 6), Vector3(lerpf(STREAM.x, STREAM.y, k / 4.0), -3.5, -53.0 - (k % 2) * 3.0), Vector3.ONE * randf_range(4.5, 6.0), randf() * TAU)
	scenery.flush()
	_front.flush()
	_cards.flush()
	Scenery.photo = false
	Scenery.moss = moss
	for i in 9:                                        # dust of the battle, hanging in the low places
		var m := FortKit.mist(Vector2(randf_range(40, 56), randf_range(3.0, 5.0)))
		var mx := -10.0 + i * 78.0
		m.position = Vector3(mx, gy(mx, -11.0) - 0.2, randf_range(-12.5, -9.5))
		(m.material_override as ShaderMaterial).set_shader_parameter("amount", 0.34)
		(m.material_override as ShaderMaterial).set_shader_parameter("color", Color("f0c792"))
		add_child(m)
	for k in [[70.0, 17.0, -52.0], [232.0, 15.0, -46.0], [433.0, 16.0, -50.0], [566.0, 18.0, -52.0], [690.0, 15.0, -46.0]]:
		Kites.over(self, Vector3(k[0], k[1], k[2]), 4 if k[0] < 400.0 else 6)
	# Mewar's banners behind Pratap, the Mughal line ahead
	for b in [[-15.0, -3.0], [-10.0, -5.5], [2.0, -7.5], [16.0, -6.0]]:
		banner(Vector3(b[0], gy(b[0], b[1]), b[1]), SideLevel.MEWAR, 5.6)
	for bx in [92.0, 176.0, 262.0, 330.0, 397.0, 425.0, 440.5, 520.0]:
		var flag := banner(Vector3(bx, gy(bx, -4.6), -4.6), SideLevel.MUGHAL, 5.2)
		if bx in [425.0, 440.5]:
			_khan_flags.append(flag)
	for tx in [136.0, 146.0, 296.0, 452.0, 495.0]:
		_tent(Vector3(tx, gy(tx, -13.0), -13.0))
	_battle()
	randomize()                      # the seed was for the scenery only: no two fights alike


## The rest of the battle, beyond the men beside the road: knots of fighting all
## over the field, as far as the open ground of the duel.
func _battle() -> void:
	var c := Crowd.over(self, Color(1.0, 0.93, 0.80))
	var x := 12.0
	while x < 545.0:
		if (x < 290.0 or x > 402.0) and not _in_gorge(x, 12.0):
			c.melee(x, randf_range(-13.2, -11.4), randi_range(4, 7), 7.5, 3.6)
			c.melee(x + randf_range(-7.0, 7.0), randf_range(-24.0, -19.5), randi_range(7, 11), 10.0, 7.0)
		x += randf_range(14.0, 21.0)
	c.flush()


## A campaign tent: ivory cotton with a red valance.
func _tent(p: Vector3) -> void:
	for part in [[0.04, 2.5, 1.5, 2.6, Color("a58f68")], [2.5, 2.7, 0.32, 1.69, Color("7a2a1c")], [2.45, 2.6, 1.5, 0.8, Color("957f5b")]]:
		var t := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = part[0]
		cm.bottom_radius = part[1]
		cm.height = part[2]
		cm.radial_segments = 20
		t.mesh = cm
		t.material_override = noise_mat(part[4], 0.35, 1.0, 0.035, 0.0)
		t.position = p + Vector3(0, part[3], 0)
		add_child(t)


## Mewar's men and the Mughals fighting in pairs beside the road; the battle
## beyond them is _battle(). Nobody stands about, swings at the air or runs on
## the spot.
func _army() -> void:
	band = WarBand.new()
	band.level = self
	band.narrow = Vector2(337.0, 378.0)
	add_child(band)
	# the men at the first banners go forward with the charge
	for p in [[-11.8, -3.0, "mewar"], [-9.4, -4.4, "mewar"], [-3.0, -3.4, "mewar"], [-1.2, -4.9, "bhil"], [1.7, -3.7, "mewar"], [4.2, -4.8, "mewar"]]:
		_line.append(Warrior.enlist(self, p[2], Vector2(p[0], p[1])))
	# beside the charge
	for p in [[27.0, -3.6, "paidal"], [40.0, -4.6, "sipahi"], [71.0, -3.7, "paidal"], [104.0, -4.3, "sipahi"], [137.0, -3.7, "paidal"],
			[168.0, -4.5, "paidal"], [186.0, -3.7, "sipahi"], [226.0, -4.2, "paidal"], [254.0, -3.7, "sipahi"], [276.0, -4.2, "paidal"]]:
		band.pair(p[0], p[1], p[2])
	# in the ghati, for the men who climb with him
	for p in [[322.0, -1.9, "paidal"], [330.5, -2.3, "sipahi"], [361.0, -1.3, "paidal"], [383.0, -2.0, "sipahi"], [390.0, -2.4, "paidal"]]:
		band.rival(p[0], p[1], p[2])
	# and along the way out
	for p in [[484.0, -3.8, "sipahi"], [503.0, -4.3, "paidal"], [527.0, -3.7, "paidal"], [549.0, -4.4, "sipahi"], [574.0, -3.8, "paidal"]]:
		band.pair(p[0], p[1], p[2])
	# Bahlol Khan's own men stand behind their commander
	for p in [[440.6, -3.6, "sipahi"], [442.7, -4.7, "paidal"], [444.6, -3.7, "sipahi"], [446.6, -4.9, "paidal"]]:
		_khan_posts.append(p)


var _line: Array[Warrior] = []
var _khan_posts: Array = []


## Those who marched under the banners cheer, then run in with the horse.
func _line_charges() -> void:
	for i in _line.size():
		var w := _line[i]
		if is_instance_valid(w):
			w.go(w.foot + Vector2(34.0 + i * 1.3, 0.0), 5.4 + (i % 3) * 0.3)


## Out of sight behind the horse, the line is dismissed.
func _line_clears(hx: float) -> void:
	for w in _line:
		if is_instance_valid(w) and w.foot.x < hx - 22.0:
			w.queue_free()
	_line = _line.filter(func(w): return is_instance_valid(w) and not w.is_queued_for_deletion())


## The Khan's men are made when Pratap comes near the field.
func _khan_men() -> void:
	for p in _khan_posts:
		var w := Warrior.enlist(self, p[2], Vector2(p[0], p[1]), -1.0)
		khan_men.append(w)
	_khan_posts.clear()


## Hakim Khan Sur, two swordsmen and a Bhil archer climb the ghati with him.
## That he led Pratap's vanguard is record; what he does here is the game's.
func _muster(x: float) -> void:
	if not band.men.is_empty():
		return
	band.command("hakim", Vector2(x + 1.0, WarBand.LEAD.y))
	for i in range(1, 4):
		band.recruit("mewar" if i < 3 else "bhil", Vector2(x - i * 1.5, WarBand.STATION[i].y))
	band.following = true


func _arrow_volley(n: int, spread_x: float, ahead: float) -> void:
	## Arrows arc in from the Mughal archers ahead and land around the hero.
	hud.prompt("RAISE SHIELD!")
	Audio.sfx("arrow_volley", 0.05, -2.0)
	var hx := hero.global_position.x
	var spd := chetak.speed if (chetak and hero.mount == chetak) else 0.0
	for i in n:
		var t := 1.0 + randf_range(0.0, 0.5)
		var target := Vector3(hx + spd * t + randf_range(-spread_x, spread_x), y(hx + spd * t) + 1.3, 0)
		var from := Vector3(target.x + ahead, target.y + 9.0, 0)
		if _volley_src == null:
			_volley_src = Node3D.new()
			add_child(_volley_src)
		_volley_src.global_position = from
		var v := Combat3D.ballistic(from, target, 18.0, 9.8)
		get_tree().create_timer(randf_range(0.0, 0.35), false).timeout.connect(func():
			if is_instance_valid(hero):
				Projectile3D.fire(self, "arrow", from, v, 9.0, _volley_src))
	get_tree().create_timer(1.8, false).timeout.connect(func(): hud.prompt(""))


func _barricade(x: float) -> void:
	## Sharpened stakes across the pass: Chetak must jump them.
	_stakes.append(x)
	StakeWall.across(self, x).broken.connect(func():
		_stakes.erase(x)
		if chetak:
			chetak.obstacles.erase(x)
		hud.toast("The way is open", 1.4))


# ------------------------------------------------------------------ act 1: the charge

func _act1() -> void:
	for bx in [62.0, 128.0, 196.0, 262.0]:
		_barricade(bx)
	for p in [[44.0, "minion"], [47.0, "minion"], [51.0, "minion"], [90.0, "minion"], [93.0, "soldier"],
			[97.0, "minion"], [146.0, "minion"], [150.0, "minion"], [154.0, "archer"], [175.0, "soldier"],
			[212.0, "minion"], [215.0, "minion"], [219.0, "minion"], [236.0, "archer"], [242.0, "soldier"], [282.0, "minion"], [286.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(5.0, func(): hud.objective("Ride! Tap ATTACK to cut them down. JUMP the stakes."))
	trigger(30.0, func(): _arrow_volley(7, 2.5, 26.0))
	trigger(55.0, func(): hud.toast("JUMP!", 0.8))
	trigger(118.0, func(): hud.toast("JUMP!", 0.8))
	trigger(140.0, func(): _arrow_volley(9, 3.0, 26.0))
	trigger(186.0, func(): hud.toast("JUMP!", 0.8))
	trigger(200.0, func(): _arrow_volley(10, 3.0, 26.0))
	trigger(252.0, func(): hud.toast("JUMP!", 0.8))
	checkpoint(100.0, y(100.0))
	checkpoint(205.0, y(205.0))
	trigger(DISMOUNT_X - 18.0, _dismount)


# ------------------------------------------------------------------ act 2: the ghati

func _act2() -> void:
	# many small men: Pratap has the nearest, his comrades the rest
	for p in [[313.0, "minion"], [315.5, "minion"], [317.0, "soldier"], [318.5, "minion"], [326.0, "minion"], [327.5, "minion"], [329.0, "soldier"], [330.5, "minion"],
			[352.0, "minion"], [354.0, "minion"], [360.0, "minion"], [362.0, "soldier"], [366.0, "archer"], [369.0, "brute"], [370.5, "minion"], [379.0, "minion"], [380.5, "minion"], [381.5, "soldier"]]:
		foe_later(p[1], p[0], y(p[0]))
	trigger(340.0, func(): hud.objective("Up the rocks. Archers hold the ledge."))
	GroundHold.at(self, 333.0, -2.5, [["minion", "minion", "minion"], ["minion", "soldier", "minion", "minion"]])
	GroundHold.at(self, 357.0, -2.5, [["minion", "archer", "minion"], ["minion", "soldier", "minion", "minion"]])
	trigger(308.0, func(): hud.toast("Their standard stands in the ghati. Hold the ground beside it.", 3.0))
	trigger(364.0, func(): hud.objective("A brute: he cannot be blocked. DODGE his blows, then strike."))
	checkpoint(335.0, 0.0)
	checkpoint(398.0, 0.0)
	boss = foe("captain", 438.0, 0.0, -1.0, "Bahlol Khan")
	_hold_back(boss, ARENA.x + 8.5)
	boss.max_hp = 380.0
	boss.hp = 380.0
	boss.damage = 12.0
	boss.defeated.connect(func(_f): _boss_down())
	boss.read_him.connect(func():
		var now := Time.get_ticks_msec()
		if now - _hint_ms > 12000:
			_hint_ms = now
			hud.toast("He has read that. Block or dodge first, then strike.", 2.8))
	trigger(ARENA.x - 14.0, _khan_men)
	trigger(ARENA.x + 6.0, _boss_start)


func _dismount() -> void:
	_phase = "dismount"
	cinematic(true)
	chetak.target_speed = 0.0
	chetak.can_rein = false
	chetak.halted = false
	hud.horse_button("")
	# men ridden past are out of this fight
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.global_position.x < DISMOUNT_X - 28.0:
			f.queue_free()
	await wait(1.6)
	Audio.sfx("snort", 0.05, -2.0)
	if hero.mount:
		chetak.dismount(Vector3(chetak.global_position.x + 1.2, chetak.global_position.y + 0.3, 0))
	hud.set_riding(false)
	hero.rotation.y = -PI * 0.5
	hud.caption("THE GHATI", "No horse can follow. Pratap goes on foot, and with him\nHakim Khan Sur, who leads the vanguard.", 2.6)
	_muster(hero.global_position.x - 11.0)
	await wait(2.8)
	cinematic(false)
	_phase = "foot"
	hud.objective("Fight through the ghati. Hakim Khan and his men are beside you.")
	# Chetak waits, grazing
	chetak.trample = false


func _boss_start() -> void:
	if Champion.bars(self, _boss_start):          # his guard stands before him
		return
	_phase = "boss"
	# both sides stand and watch: this is between the two of them
	band.may_help = false
	band.limit = 429.5
	band.back = 2.0
	for wx in [ARENA.x, ARENA.y]:
		var w := StaticBody3D.new()
		w.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.5, 12, 4)
		cs.shape = sh
		w.add_child(cs)
		w.position = Vector3(wx, 6, 0)
		add_child(w)
		w.add_to_group("unseen")
		_walls.append(w)
	# the 398 m checkpoint is outside the wall that has just closed
	checkpoint(ARENA.x + 4.0, 0.0)
	cp_pos = checkpoints[checkpoints.size() - 1]
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y - 6.0)
	hud.show_boss(boss)
	_let_loose(boss)
	hud.caption("BAHLOL KHAN", "Mughal commander. Watch his blade; parry and strike back.", 1.6)
	hud.objective("Defeat Bahlol Khan.")
	Audio.play_music("duel")
	# a duel: his men stand back and leave the two of them to it
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.alive() and f.global_position.x > ARENA.x - 12.0:
			f.queue_free()


func _boss_down() -> void:
	slowmo(0.25, 1.2)
	hud.toast("BAHLOL KHAN FALLS", 2.6)
	Audio.sfx("victory", 0.0, -4.0)
	Audio.play_music("farewell")          # it stays with them to the stream
	# anyone left behind on the road is out of this
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.global_position.x < ARENA.y + 4.0:
			f.queue_free()
	for w in band.men:
		if w.clash == null:
			w.hail(2.2)
	await wait(1.3)
	await claim("khan_tegha", boss)
	for w in _walls:
		w.queue_free()
	_walls.clear()
	cam.bounds = Vector2(-INF, INF)
	await wait(0.6)
	await _khan_men_come_over()
	match _past_elephant:
		"ring":
			_ring()
		"escape":
			_escape()
		_:
			_man_singh()


## GAMEPLAY - FICTIONAL. With their commander dead his men lay down their
## swords. Nobody harms them; they take them up again under Mewar's banner.
func _khan_men_come_over() -> void:
	if khan_men.is_empty():
		return
	cinematic(true)
	hero.rotation.y = -PI * 0.5
	band.limit = INF
	band.back = 0.0
	# they come to him, and stop out of reach
	var x := hero.global_position.x
	for i in khan_men.size():
		khan_men[i].foot.x = minf(khan_men[i].foot.x, x + 11.0 + i)      # from just out of the picture
		khan_men[i].go(Vector2(x + 2.3 + i * 1.35, -0.9 - (i % 2) * 1.1), 3.4)
	var t := 0.0
	while t < 3.0 and khan_men.any(func(w): return w.moving()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	for w in khan_men:
		w.face(-1.0)
	await wait(0.35)
	for w in khan_men:
		w.lay_down_sword()
		await wait(0.22)
	hud.caption("HIS MEN LAY DOWN THEIR SWORDS", "Pratap spares them. They will march with Mewar now.", 2.6)
	await wait(1.7)
	var tw := create_tween()         # the field changes hands
	tw.tween_method(func(k: float):
		for m in _khan_flags:
			SideLevel.turn_flag(m, k), 0.0, 1.0, 1.0)
	await wait(0.9)
	for w in khan_men:
		w.take_up_sword()
		w.face(1.0)
	await wait(0.7)
	band.men.append_array(khan_men)


## They hold the pass while he gets away.
func _hold_the_pass() -> void:
	band.following = false
	var x := hero.global_position.x
	var i := 0
	for w in band.men:
		if w.archer:
			w.go(Vector2(x + 30.0 + i, w.foot.y - 1.0), 4.4)
		elif w.clash == null and i < 4:
			var ax := x + 5.0 + i * 3.3
			var az := -1.9 - (i % 2) * 1.3
			var e := Warrior.enlist(self, "sipahi" if i % 2 else "paidal", Vector2(ax + 9.0 + i, az), -1.0)
			band._loose.append(e)
			w._holding = 0.0
			var c := Clash.between(w, e, Vector2(ax, az), 9)
			c.hold = true
		else:
			w.go(Vector2(x + 34.0 + i * 1.5, w.foot.y - 1.5), 4.8)
		band._loose.append(w)
		i += 1
	band.men.clear()


# ------------------------------------------------------------------ act 3: man singh's elephant

const STAND := 471.0             ## where the elephant bars the way

## TRADITIONAL ACCOUNT: Pratap rides Chetak at Man Singh himself.
func _man_singh() -> void:
	_phase = "elephant"
	cinematic(true)
	Audio.play_music("duel")
	stir = 0.45
	band.may_help = false             # they cheer him on from behind
	band.limit = 444.0
	band.back = 1.2
	elephant = Elephant.bring(self, 491.0)
	elephant.walk_to(STAND, 3.6)
	Audio.sfx("trumpet", 0.0, 0.0)
	hud.caption("MAN SINGH'S ELEPHANT", "Man Singh of Amber commands Akbar's army. The ballads of Mewar say that\nPratap rode Chetak straight at him.  TRADITIONAL ACCOUNT", 3.4)
	await _chetak_comes()
	bind_wounds()                     # the duel with Bahlol is over; this is another fight
	_shown = elephant                 # the picture goes to it, and back to him
	var t := 0.0
	while elephant.x > STAND + 0.8 and t < 6.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	elephant.act("trumpet")
	await wait(1.7)
	_shown = null
	await wait(0.7)
	checkpoints.append(Vector3(minf(hero.global_position.x, 447.0), 0.3, 0))
	cp_pos = checkpoints[checkpoints.size() - 1]
	cinematic(false)
	hud.objective("The trunk: RAISE THE SHIELD. When it trumpets: JUMP.")
	bout = ElephantDuel.begin(self, chetak, elephant)
	bout.won.connect(_man_singh_lives)


func _man_singh_lives() -> void:
	stir = 0.0
	hud.objective("")
	for w in band.men:
		if w.clash == null:
			w.hail(2.4)
	await wait(1.5)
	elephant.leave()
	bout.queue_free()
	_ring()


# ------------------------------------------------------------------ the ring

func _ring() -> void:
	_phase = "ring"
	ring = LastStand.begin(self, chetak)
	await ring.over
	_escape()


## Chetak gallops in from behind and Pratap swings up.
func _chetak_comes() -> void:
	Audio.sfx("neigh", 0.0, 0.0)
	chetak.trample = false
	chetak.global_position = Vector3(hero.global_position.x - 14.0, y(hero.global_position.x - 14.0) + 0.5, 0)
	chetak.set_dir(1.0)
	chetak.target_speed = 9.0
	var tries := 0
	while chetak.global_position.x < hero.global_position.x - 1.5 and tries < 300:
		await get_tree().physics_frame
		tries += 1
	chetak.target_speed = 0.0
	chetak.speed = 0.0
	Audio.sfx("mount", 0.0, -2.0)
	chetak.mount(hero)
	hud.set_riding(true)



# ------------------------------------------------------------------ act 4: chetak's leap

func _act4() -> void:
	for p in [[488.0, "minion"], [492.0, "minion"], [540.0, "soldier"], [560.0, "minion"], [564.0, "minion"]]:
		foe_later(p[1], p[0], y(p[0]))


func _escape() -> void:
	_phase = "escape"
	_act4()
	cinematic(true)
	Audio.play_music("farewell")
	band.limit = INF
	band.back = 0.0
	if hero.mount == null:
		hud.caption("CHETAK'S LEAP", "Cut in the leg, Chetak still comes for his master.\n%s hold the pass behind him." % ("Jhala Man and the men of Mewar" if ring else "The men of Mewar"), 2.6)
		chetak.wounded = true
		if ring == null:
			_hold_the_pass()
		await _chetak_comes()
	else:
		_hold_the_pass()
		await wait(1.9)                  # watch it go first
		hud.caption("CHETAK'S LEAP", "Man Singh lives. The elephant's tusk has torn Chetak's leg,\nand still he carries his master away.", 2.8)
		await wait(2.4)
	await wait(1.2)
	checkpoints.append(Vector3(hero.global_position.x, 0.3, 0))
	cp_pos = checkpoints[checkpoints.size() - 1]
	cinematic(false)
	hud.objective("Ride for the stream! Cut down anyone in the way.")
	chetak.trample = true
	chetak.target_speed = 9.6
	trigger(hero.global_position.x + 30.0, func(): _arrow_volley(10, 3.5, 24.0))
	trigger(575.0, func(): _arrow_volley(8, 3.0, 22.0))
	trigger(STREAM.x - 14.0, _leap_prompt)


func _leap_prompt() -> void:
	_leap_window = true
	slowmo(0.3, 1.6)
	hud.prompt("JUMP!  Chetak's leap")
	Audio.sfx("neigh", 0.0, 0.0)


func _on_refused(times: int) -> void:
	if _phase != "ride":
		return
	if chetak.knows_it():
		hud.toast("Chetak knows them now. Tap JUMP, or let him take them himself.", 3.0)
	elif times % 2 == 1:
		hud.toast("Chetak backs up for another run. Tap JUMP.", 2.6)
	else:
		hud.toast("JUMP the stakes, or GET DOWN and cut through them.", 3.0)


## During the charge Pratap may leave the saddle and come back to it.
func _saddle() -> void:
	if _phase != "ride" or not hero.input_enabled or hero.state == Hero3D.S.DEAD:
		return
	# after getting down or up, a leftover tap must not undo it at once
	_saddle_wait -= get_process_delta_time()
	var asked := Input.is_action_just_pressed("interact") and _saddle_wait <= 0.0
	var on := hero.mount == chetak
	var away := hero.global_position.x - chetak.global_position.x
	if on:
		hud.horse_button("GET DOWN")
		if asked:
			chetak.halted = true
		if chetak.halted and absf(chetak.speed) < 0.6 and chetak.is_on_floor():
			chetak.dismount(chetak.global_position + Vector3(0, 0.2, 0))
			hero.rotation.y = -PI * 0.5
			hud.set_riding(false)
			_saddle_wait = 0.7
			Audio.sfx("mount", 0.0, -4.0)
		return
	hud.horse_button("RIDE" if absf(away) < 2.6 else "CALL")
	if asked and hero.state == Hero3D.S.MOVE:
		if absf(away) < 2.6:
			chetak.reset()
			chetak.mount(hero)
			hud.set_riding(true)
			_saddle_wait = 0.7
			Audio.sfx("mount", 0.0, -2.0)
			return
		_called = true
		Audio.sfx("neigh", 0.05, -6.0)
	# he comes when called, and stops short of any stakes still standing
	var o := chetak._next_obstacle()
	var stop: bool = absf(away) < 1.8 or (not is_nan(o) and away > 0.0 and o - chetak.global_position.x < 2.6)
	if stop:
		_called = false
	chetak.halted = not _called
	chetak.walk_to = signf(away) if _called else 0.0


var _called := false
var _hint_ms := -20000
var _leap_shy := 0
var _saddle_wait := 0.0


func tick(_delta: float) -> void:
	if not _line.is_empty() and hero:
		_line_clears(hero.global_position.x)
	_saddle()
	if _phase == "intro" or chetak == null:
		return
	if _leap_window and not _leapt and hero.mount == chetak:
		var to_edge := STREAM.x - chetak.global_position.x
		# a tap anywhere in the window is kept; Chetak takes off at the edge
		if Input.is_action_just_pressed("jump") or Input.is_action_pressed("jump"):
			_leap_queued = true
			hud.prompt("")
		elif _leap_shy >= 2 and to_edge < 3.0:      # he will not leave his master here
			_leap_queued = true
		if _leap_queued and to_edge < 2.0:
			_great_leap()
		elif to_edge < 1.6 and not _leap_queued:
			# no jump: Chetak will not run off the edge. He backs up and comes again
			_leap_window = false
			hud.prompt("")
			Engine.time_scale = 1.0
			chetak.refuse(20.0)
			_leap_shy += 1
			for t in _triggers:
				if is_equal_approx(t[0], STREAM.x - 14.0):
					get_tree().create_timer(5.5, false).timeout.connect(func(): t[2] = false)
	if _leapt and chetak.is_on_floor() and chetak.global_position.x > STREAM.y and _phase == "leap":
		_phase = "landed"
		_ending()


func _great_leap() -> void:
	_leapt = true
	_leap_window = false
	_phase = "leap"
	hud.prompt("")
	cinematic(true)
	Engine.time_scale = 0.45
	var vy := 10.0
	var flight := 2.0 * vy / Chetak.GRAVITY
	var dist := STREAM.y + 4.0 - chetak.global_position.x
	chetak.speed = clampf(dist / flight, 9.0, 18.0)
	chetak.target_speed = chetak.speed
	chetak.velocity.y = vy
	chetak._air = true
	chetak._anim.play("gallop_jump", 0.05, 0.9)
	Audio.sfx("horse_jump", 0.0, 0.0)
	cam.shake(6.0)
	get_tree().create_timer(1.3, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func _ending() -> void:
	Audio.sfx("hoof_land", 0.0, 0.0)
	cam.shake(10.0)
	chetak.target_speed = 3.0
	await wait(2.0)
	chetak.collapse()
	chetak.dismount(chetak.global_position + Vector3(1.4, 0.3, 0))
	hud.set_riding(false)
	hero.input_enabled = false
	hero.rotation.y = PI * 0.5      # Pratap turns back to Chetak
	Audio.sfx("neigh", 0.0, -6.0)
	await wait(2.5)
	complete("HALDIGHATI", "Wounded, Chetak carried his master out of the battle and leapt the stream. He fell soon after, and Mewar never forgot him.\n\nJhala Man died in the pass, under his king's umbrella.\n\nPratap fought on from the hills for twenty years. He never bowed to Akbar.")


func on_respawn() -> void:
	band.regroup(cp_pos.x)
	if _phase == "boss" and is_instance_valid(boss):
		boss.rally()
	if _phase == "elephant":
		chetak.reset()
		chetak.global_position = cp_pos + Vector3(0, 0.1, 0)
		chetak.speed = 0.0
		chetak.mount(hero)
		bout.restart()
	elif _phase == "ring":
		ring.restart()
	elif _phase == "escape" or _phase == "leap":
		_leapt = false
		_leap_queued = false
		_leap_window = false
		_phase = "escape"
		for t in _triggers:
			if t[0] >= STREAM.x - 14.0:
				t[2] = false
		chetak.reset()
		chetak.global_position = cp_pos + Vector3(0, 0.3, 0)
		chetak.speed = 0.0
		chetak.mount(hero)
		chetak.target_speed = 10.0
	elif _phase == "intro" or _phase == "ride":
		chetak.reset()
		hud.set_riding(true)
		chetak.global_position = cp_pos + Vector3(0, 0.3, 0)
		chetak.speed = 0.0
		chetak.mount(hero)
		chetak.target_speed = 10.0


# ------------------------------------------------------------------ intro

## Test shortcut (start_at, or SIDE_START=duel|elephant|ring|escape): skip ahead to a later act.
func _debug_skip(to: String) -> void:
	for t in _triggers:
		if t[0] < ARENA.x + (5.0 if to == "duel" else 7.0):
			t[2] = true
	_pending.clear()                 # the ride's foes would otherwise spawn behind the arena wall
	hud.come_up(0.7, 0.9)            # nobody sees him set down elsewhere
	await wait(0.5)
	chetak.target_speed = 0.0
	chetak.dismount(Vector3(ARENA.x + 3.0, 0.3, 0))
	chetak.global_position = Vector3(ARENA.x - 30.0, 0.4, 0)
	hud.set_riding(false)
	cinematic(false)
	_phase = "foot"
	_muster(ARENA.x + 1.0)
	_khan_men()
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.global_position.x < ARENA.x:
			f.queue_free()
	if to != "duel":
		_past_elephant = to if to != "elephant" else ""
		await wait(0.3)
		boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})


## From the map, once the chapter is won: the ring for as long as he can stand.
func _long_stand() -> void:
	for t in _triggers:
		t[2] = true
	_pending.clear()
	boss.queue_free()
	boss = null
	chetak = Chetak.new()
	add_child(chetak)
	chetak.global_position = Vector3(LongStand.X - 27.0, y(LongStand.X - 27.0) + 0.3, 0)
	hero.global_position = Vector3(LongStand.X, y(LongStand.X) + 0.2, 0)
	hero.rotation.y = -PI * 0.5
	hud.set_riding(false)
	_muster(LongStand.X)
	_phase = "ring"
	ring = LongStand.open_at(self, chetak)


func on_death() -> void:
	if ring is LongStand:
		(ring as LongStand).ended()
	else:
		super()


func kept() -> Array[String]:
	return ["hero:guards_broken"]


func act() -> String:
	if ring is LongStand:
		return ""
	match _phase:
		"ride", "foot":
			return _phase if cp_pos.x > 50.0 else ""
		"boss":
			return "duel" if not _walls.is_empty() and is_instance_valid(boss) and boss.alive() else ""
		"elephant":
			return "elephant" if bout else ""
		"ring":
			return "ring" if ring and ring.fighting else ""
		"escape":
			return "escape" if chetak.target_speed > 9.0 else ""
	return ""


## He comes back to a chapter begun: to the charge, the ghati, or what follows the duel.
func _go_on(to: String) -> void:
	var x: float = back_in.x
	if to == "foot":
		x = maxf(x, DISMOUNT_X + 2.0)
	elif to != "ride":
		x = clampf(x, ARENA.x + 6.0, 560.0)
	for t in _triggers:
		if t[0] < x or (to not in ["ride", "foot"] and t[0] < STREAM.x - 20.0):
			t[2] = true
	_pending = _pending.filter(func(p): return p[0] > x + 6.0 and to in ["ride", "foot"])
	for w in _line:
		if is_instance_valid(w):
			w.queue_free()
	_line.clear()
	for r in band._rivals:
		if r[0] < x + 4.0:
			r[4] = true
	chetak.global_position = Vector3(x, y(x) + 0.3, 0)
	chetak.obstacles = _stakes.duplicate()
	chetak.refused.connect(_on_refused)
	cp_pos = Vector3(x, y(x) + 0.2, 0)
	if to == "ride":
		chetak.set_dir(1.0)
		chetak.mount(hero)
		hud.set_riding(true)
		cam.target = chetak
		cam._x = x
		Audio.play_music("ghati")
		_phase = "ride"
		chetak.target_speed = 10.0
		chetak.can_rein = true
		return
	hero.global_position = cp_pos
	hero.rotation.y = -PI * 0.5
	hud.set_riding(false)
	cam._x = x
	chetak.trample = false
	chetak.global_position.x = x - 26.0
	_muster(x - 1.0)
	if to == "foot":
		if x > ARENA.x - 14.0:
			_khan_men()
		_phase = "foot"
		Audio.play_music("ghati")
		hud.objective("Fight through the ghati. Hakim Khan and his men are beside you.")
		return
	boss.queue_free()
	boss = null
	_khan_men()
	for m in _khan_flags:
		SideLevel.turn_flag(m, 1.0)
	for i in khan_men.size():
		khan_men[i].foot.x = x - 3.0 - i
		khan_men[i].face(1.0)
	band.men.append_array(khan_men)
	match to:
		"elephant":
			_man_singh()
		"ring":
			_ring()
		_:
			_escape()


func deed_done() -> bool:
	return hero.guards_broken > 0


## The ring again pays no gold.
func pays() -> bool:
	return start_at != "stand"


## In the ring he may wear the Regalia of the Sun.
func robe() -> String:
	return "regalia" if start_at == "stand" and Gear.wears("regalia") else ""


func set_start(to: String) -> void:
	start_at = to


func start() -> void:
	Audio.play_ambience("pass_air")
	var skip := start_at if start_at != "" else OS.get_environment("SIDE_START")
	start_at = ""
	whole = skip == ""
	if skip == "stand":
		_long_stand()
		return
	if skip != "":
		chetak = Chetak.new()
		add_child(chetak)
		chetak.global_position = Vector3(-6, 0.4, 0)
		chetak.mount(hero)
		hud.set_riding(true)
		if back_in.is_empty() or skip == "duel":
			_debug_skip(skip)
		else:
			chetak.dismount(chetak.global_position)
			_go_on(skip)
		return
	chetak = Chetak.new()
	add_child(chetak)
	chetak.global_position = Vector3(-6, 0.4, 0)
	chetak.set_dir(1.0)
	chetak.mount(hero)
	cam.target = chetak
	cam.lead = 5.0
	cam.distance = 10.5
	cam.height = 1.9
	hud.set_riding(true)
	cinematic(true)
	Audio.play_music("ghati")
	cam.open_on(chetak, Vector3(0.9, 1.9, 5.5), Vector3(0.7, 1.9, 0), 1.6, 2.6)
	hud.caption("HALDIGHATI", "18 June 1576.  Akbar's army under Man Singh holds the pass.\nMaharana Pratap rides at the head of the Mewar charge, on Chetak.", 3.2)
	await wait(1.0)
	Audio.sfx("neigh", 0.0, 0.0)
	chetak.play_rear()
	for w in _line:
		w.hail(2.2 + randf() * 0.5)
	await wait(3.4)
	_line_charges()
	cinematic(false)
	_phase = "ride"
	chetak.target_speed = 10.0
	chetak.can_rein = true
	chetak.obstacles = _stakes.duplicate()
	chetak.refused.connect(_on_refused)


func _physics_process(_d: float) -> void:
	if cam == null or chetak == null:
		return
	Audio.near_river(clampf(1.0 - absf(cam.global_position.x - (STREAM.x + STREAM.y) * 0.5) / 60.0, 0.0, 1.0))
	var riding := hero.mount == chetak
	var want: Node3D = _shown if is_instance_valid(_shown) else (chetak if riding else hero)
	if cam.target != want:
		cam.target = want
	if _phase == "elephant" and riding and is_instance_valid(elephant):      # room for four metres of elephant
		var up := bout != null and is_instance_valid(bout) and bout.state == ElephantDuel.PERCH
		cam.focus = elephant if absf(elephant.x - chetak.global_position.x) < 18.5 and _shown == null else null
		cam.lead = lerpf(cam.lead, 6.5, 0.05)
		cam.distance = lerpf(cam.distance, 8.6 if up else 13.6, 0.07)
		cam.height = lerpf(cam.height, 2.2, 0.05)
		cam.look_up = lerpf(cam.look_up, 2.25 if up else 2.7, 0.07)
		return
	if close_up > 0.0:
		cam.focus = null
		cam.lead = lerpf(cam.lead, -1.1, 0.05)
		cam.distance = lerpf(cam.distance, close_up, 0.05)
		cam.look_up = lerpf(cam.look_up, 1.35, 0.05)
		return
	cam.lead = lerpf(cam.lead, 5.5 if riding else 2.2, 0.05)
	# close on the two fighters in an exchange, wider on the move
	cam.focus = null if riding or hero.state == Hero3D.S.DEAD else hero._nearest_foe(4.5)
	var duel := 6.6
	if cam.focus and _phase == "boss":                 # man against man: near enough to see the steel, never so near that one leaves the picture
		duel = clampf(3.9 + absf(cam.focus.global_position.x - hero.global_position.x) * 0.75, 5.3, 7.2)
	cam.distance = lerpf(cam.distance, 11.5 if riding else (duel if cam.focus else 8.6), 0.05)
	cam.height = lerpf(cam.height, 1.9 if riding else 1.5, 0.05)
	cam.look_up = lerpf(cam.look_up, 2.3 if riding else (1.35 if cam.focus else 1.75), 0.05)
	if riding and hero.state == Hero3D.S.DEAD:
		chetak.target_speed = 0.0
