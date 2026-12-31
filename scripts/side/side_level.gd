class_name SideLevel
extends Node3D
## Base for the 2.5D levels: real 3D characters fight along one line (the
## lane, z = 0) while the world is built in depth around them: foreground
## rocks, the fighting ground, mid-ground armies and far painted ridges.
## Subclasses override build() and script the level with the helpers here
## (terrain profiles, props, foes, triggers, captions, cinematics).

signal finished(won: bool)

const MEWAR := Color("8e1c12")      ## the field of his banner
const MUGHAL := Color("22402c")     ## and of theirs
var hero: Hero3D
var cam: SideCamera
var hud: SideHud
var checkpoints: Array = []      ## Array of [x, Callable or null]
var cp_pos := Vector3.ZERO
var _triggers: Array = []        ## [x, Callable, fired]
var _done := false
var _won := false
var _letterbox: Array = []
var _mats := {}
var level_id := ""
var title := ""
var subtitle := ""
var hero_id := "pratap"
var sun: DirectionalLight3D
var env: Environment
var fog := 0.0055                ## how hazy the place is (DepthLook makes the picture of it)
var motes := Color(1.0, 0.82, 0.50, 0.55)      ## what hangs in the air; alpha 0: nothing
var _spear_told := false
var _won_before := false
var new_robes: Array = []        ## what the suns of this chapter have opened
var fell := 0                    ## how often the hero was struck down
const LIVES := 3                 ## so often he may fight a commander; on the road nobody counts
var lives := LIVES
var duel: DuelAgain              ## set when only the duel is fought again
var whole := true                ## played from its beginning, not from a test shortcut
var back_in := {}                ## the record he goes on from (Halfway), if he does


func _ready() -> void:
	Hero3D.lane = 0.0
	Engine.time_scale = 1.0
	PaintedLook.want(false)
	Scenery.reset()
	FortKit.photo = false
	hud = SideHud.new()
	hud.boss_shown.connect(_watch_duel)
	add_child(hud)
	build()
	duel = DuelAgain.take(self)
	_pays = duel == null and pays()
	back_in = Halfway.take(self) if duel == null else {}
	if env == null:
		build_environment()
	hero = Hero3D.new()
	var path := "res://assets/3d/cast/%s.glb" % hero_id
	hero.model_path = path if ResourceLoader.exists(path) else "res://assets/3d/characters/shivaji.glb"
	hero.robe = robe()
	add_child(hero)
	hero._model.scale = Vector3.ONE * 0.93
	dress_hero()
	PaintedLook.apply(hero._model)
	ClearFigures.mark(hero._model, ClearFigures.HERO)
	hero.cloak = PaintedLook.cloak_of(hero._model)
	hero.global_position = cp_pos
	hero.rotation.y = -PI * 0.5
	hero.died.connect(_on_hero_died)
	hero.cried.connect(func():
		for b in get_tree().get_nodes_in_group("war_band"):
			b.charge()
			_his_bowmen(b))
	hero.slipped.connect(func(): slowmo(0.35, 0.4))
	if StormForms.bhala_open(level_id):
		hero.give_bhala(StormForms.open(level_id))
		if StarForms.bow_open(level_id):
			hero.give_bow(StarForms.open(level_id))
	if hero.bow:
		hero.bow.changed.connect(_watch_quiver)
	hero.formed.connect(func(which: String):
		if which in ["sunset", "ruin", "pole"]:
			hud.great(StormForms.of(which).name, hud.tint(which), 48.0)    # above their heads: the camera is close
		else:
			hud.form(which))
	hero.drawn.connect(func(at: Vector3, secs: float, whole: bool): hud.drawn(at, secs, whole))
	hero.sunset_began.connect(func(f: Foe3D):
		if hero.with_bow():                  # the two of them, with the flight of the arrow between
			cam.close_in(f.global_position.x + signf(hero.global_position.x - f.global_position.x) * 2.0, 3.0, 7.0)
		else:
			cam.close_in(f.global_position.x, 2.8, 5.2)
		hud.quiet_words()
		hud.clear_view(3.4))
	hud.bind(hero)
	Game.apply_smoothing()
	cam = SideCamera.new()
	cam.target = hero
	add_child(cam)
	DepthLook.over(self)
	if not back_in.is_empty():
		set_start(back_in.act)
		_bring_back()
	Champion.post(self)
	start()
	if not back_in.is_empty():       # a level opened at an act counts its own things anew
		_bring_back()
		whole = true
		_noted = _place()


func _exit_tree() -> void:
	Audio.near_river(0.0)
	Hero3D.lane = NAN
	PaintedLook.want(false)
	Scenery.reset()
	Engine.time_scale = 1.0


## Override: build the level (terrain, props, foes, triggers).
func build() -> void:
	pass


## Override: what this hero carries that his model lacks (before he is painted).
func dress_hero() -> void:
	pass


## Override: what he wears here, if not the robe chosen on the map.
func robe() -> String:
	return ""


## Override: open somewhere else than at the beginning (the level's start_at).
func set_start(_to: String) -> void:
	pass


## Override: where in the chapter he is, in the words set_start() knows. "" while
## there is no place to come back to: what was noted before stands.
func act() -> String:
	return ""


## Override: what has to be the same when he comes back, as property paths.
func kept() -> Array[String]:
	return []


## Where an act begins, or his checkpoint in it if he comes back to that.
func at(x: float) -> float:
	return maxf(x, float(back_in.get("x", x)))


var _noted := ""


func _place() -> String:
	var a := act()
	return "" if a == "" else "%s %.1f" % [a, cp_pos.x]


# ------------------------------------------------------------------ gold

var _pays := true
var _found := 0                  ## of the purse, what small men brought: a chapter holds only so much of that
var _purse := 0                  ## from men beaten since he was last put on record
var _spoils := 0                 ## from their commander: he does not come back
var _brings := 0                 ## what this march has brought, for the last page
var _banked_x := -INF
var _first_gold := 0             ## for the chapter and its suns


## Override: a fight that can be had over and over pays nothing.
func pays() -> bool:
	return true


func _earn(n: int) -> void:
	if hero.state == Hero3D.S.DEAD or _done:
		return
	_purse += n
	hud.gold(Gear.gold() + _purse + _spoils)


## A small man has fallen. Each chapter holds a fixed sum of such gold, whether it
## is found in one march or in ten; once it is found, only officers and the
## commander still carry any.
func _find(arch: String) -> void:
	if hero.state == Hero3D.S.DEAD or _done:
		return
	var n := mini(int(Gear.PAY.get(arch, 0)), Gear.left_in(level_id) - _found)
	if n > 0:
		_found += n
		_earn(n)


## What is in the purse becomes his where he is put on record, in the same
## writing to disk: men beaten after that are there again if he falls or the app
## is closed, and so is their gold. Never lost, never had twice.
func _bank(now := false) -> void:
	if not now and (cp_pos.x <= _banked_x or hero.state == Hero3D.S.DEAD):
		return
	_banked_x = cp_pos.x
	var n := _purse + _spoils
	if n == 0 or duel:
		return
	_purse = 0
	_spoils = 0
	_brings += n
	Gear.note_found(level_id, _found)
	_found = 0
	Game.progress["gold"] = Gear.gold() + n
	Game.save_game()


## For the last page.
func _brought() -> String:
	if not _pays:
		return ""
	return "\n\nGold:  +%d.  He has %d." % [_brings + _first_gold, Gear.gold()]


# ------------------------------------------------------------------ help against a commander

const AID := 40.0                ## what the free help gives, once in each try
const BADLY := 0.3               ## when he takes it: this much of his strength is left
var _rival: Foe3D
var _help := false               ## the player has taken the help for this commander
var _drunk := false
var _aided := false


## The flask he has bought, and the help the player has accepted. Only against a
## commander, once each in a try, and only when he is badly hurt.
func _sip() -> void:
	if duel or not is_instance_valid(_rival) or not _rival.alive() or not _rival.is_physics_processing() or hero.state == Hero3D.S.DEAD or not hero.input_enabled or hero.hp > hero.MAX_HP * BADLY:
		return
	var flask := Gear.sum("drink") if Gear.worn("flask") != "" else 0.0
	if _help and not _aided:
		_aided = true
		_mend(AID, "HELP:  his wound is bound")
	elif flask > 0.0 and not _drunk:
		_drunk = true
		_mend(flask, "He drinks from the flask")


func _mend(by: float, words: String) -> void:
	hero.hp = minf(hero.MAX_HP, hero.hp + by)
	hero.health_changed.emit(hero.hp, hero.MAX_HP)
	hud.toast("%s.  +%d" % [words, roundi(by)], 2.0)
	Audio.sfx("checkpoint", 0.05, -8.0)


func take_help() -> void:
	_help = true
	_remember_help()


## Falls against a commander and the help outlast the app too.
func _remember_help() -> void:
	var r := Halfway.of(level_id)
	if duel or _noted == "" or r.is_empty():
		return
	r["lost"] = _lost
	r["help"] = _help
	Game.save_game()


var _down := false
var _calm := 0.0


## The bhala, and later the form that this chapter opens: said once, when he is
## on his feet and nobody is near.
func _tell_forms(delta: float) -> void:
	if hero.spear == null or duel != null:
		return
	var quiet := hero.mount == null and hero.input_enabled and hero.is_physics_processing() and hero.state == Hero3D.S.MOVE \
			and not hero.at_peace and hud.free_to_speak() and hero._nearest_foe(9.0) == null \
			and not str(get("_phase")) in ["won", "raft", "flight", "bridge"] and hud._prompt.text == ""
	_calm = _calm + delta if quiet else 0.0
	if _calm < 2.5:
		return
	_calm = -INF
	var what := StormForms.news(level_id)
	if what != "":
		StormForms.mark(what)
		hud.toast(StormForms.say(what), 5.5)
		hud.point_at_swap(5.5)
		if what == "bow":
			var tw := create_tween()
			tw.tween_interval(6.2)
			tw.tween_callback(func(): hud.toast("HOLD ATTACK for a full bow.  %s up or down to aim." % ("Slide your thumb" if Game.touch_controls_enabled() and not Game.with_pad else "Press"), 4.5))
			tw.tween_interval(5.2)
			tw.tween_callback(func(): hud.toast("TEN ARROWS for a fight.  Keep them for when his guard is down.", 5.0))

## A checkpoint is on disk as soon as he reaches it; a fall as soon as he falls:
## closing the game does not undo it. He begins again whole, as after any fall.
func _note() -> void:
	var fallen := hero.state == Hero3D.S.DEAD
	_show_lives(fallen)
	if fallen and not _down and not duel and not _done and _noted != "" and not Halfway.of(level_id).is_empty():
		var r := Halfway.of(level_id)
		if counts_lives() and lives <= 1:              # the third fight is lost: back before him
			r = r.get("before", {})
			r["lives"] = LIVES
			r["lost"] = _lost
			r["help"] = _help
		elif counts_lives():
			r.lives = lives - 1
		if r.has("act"):
			r.fell = fell + 1
			r.hp = hero.MAX_HP
			Halfway.put(level_id, r)
		else:
			Halfway.clear(level_id)
		Game.save_game()
	_down = fallen
	if duel or _done or level_id == "" or hero.state == Hero3D.S.DEAD:
		return
	var here := _place()
	if here == "" or here == _noted or not (whole or not back_in.is_empty()) or Halfway.behind(level_id, act(), back_in):
		return
	_noted = here
	_bank(true)
	var also := {}
	for k in kept():
		also[k] = get_indexed(k)
	var now := {"act": act(), "x": cp_pos.x, "hp": hero.hp, "fell": fell, "lives": lives, "kept": also, "lost": _lost, "help": _help}
	if act() == "duel":              # where he goes back to if the commander beats him three times
		var was := Halfway.of(level_id)
		var before: Variant = was.get("before", {}) if was.get("act", "") == "duel" else was
		if before is Dictionary and before.has("act"):
			now["before"] = before
	Halfway.put(level_id, now)
	Game.save_game()


func _bring_back() -> void:
	fell = int(back_in.get("fell", 0))
	lives = clampi(int(back_in.get("lives", LIVES)), 1, LIVES) if back_in.act == "duel" else LIVES
	_lost = int(back_in.get("lost", 0))
	_help = back_in.get("help", false) == true
	for k in kept():
		if (back_in.kept as Dictionary).has(k):
			var v: Variant = back_in.kept[k]
			var now: Variant = get_indexed(k)
			set_indexed(k, bool(v) if now is bool else int(v) if now is int else v)
	hero.hp = clampf(float(back_in.get("hp", hero.MAX_HP)), 1.0, hero.MAX_HP)
	hero.health_changed.emit(hero.hp, hero.MAX_HP)


## His men stand down.
func band_quiet() -> void:
	for b in get_tree().get_nodes_in_group("war_band"):
		b.may_help = false


## Override: what happens once the hero is in place (intro, music).
func start() -> void:
	pass


# ------------------------------------------------------------------ look

var scenery: Scenery
var sky: ShaderMaterial
var _sky_card: MeshInstance3D
var _pending: Array = []         ## foes not spawned yet: [x, archetype, y, facing]

## Golden hour. The sky is a painted card, distance is painted strips, so the
## only live lighting is one sun with one shadow map.
func build_environment(haze := Color("e2ad80"), painting: Texture2D = preload("res://assets/env/sky_dusk.jpg")) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = haze
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9a9cb8")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = haze
	fog = 0.0055
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffdcb4")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.82
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 34.0
	sun.shadow_bias = 0.04
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.80, -0.50, -0.42))
	add_child(sun)
	scenery = Scenery.new()
	add_child(scenery)
	_sky_card = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1500, 640)
	_sky_card.mesh = q
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/sky_card.gdshader")
	sky.set_shader_parameter("tex", painting)
	sky.render_priority = -100
	_sky_card.material_override = sky
	_sky_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky_card)


## A later chapter in photographs: call first in build(). `plants` = Scenery.FOREST or Scenery.AUTUMN.
func photographed(plants: Dictionary, earth := "res://assets/env/photo/ground") -> void:
	photo = true
	soil = earth
	Scenery.photo = true
	Scenery.grows = plants
	FortKit.photo = true
	PaintedLook.want(true)


## Stone flags from the photograph, `size` metres of them.
func flags_mat(size: Vector2, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/env/photo2/paving.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/env/photo2/paving_n.jpg")
	m.albedo_color = c
	m.uv1_scale = Vector3(size.x / 4.2, size.y / 4.2, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC      # seen flat along the ground
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func noise_mat(base: Color, scale: float, rough := 0.9, freq := 0.035, bump := 5.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [base.to_html(), scale, freq]
	if _mats.has(key):
		return _mats[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = n
	var g := Gradient.new()
	g.set_color(0, base.darkened(0.22))
	g.set_color(1, base.lightened(0.10))
	tex.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	if bump > 0.0:
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = bump
		nt.noise = n
		m.normal_enabled = true
		m.normal_texture = nt
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	_mats[key] = m
	return m


func flat_mat(c: Color, rough := 0.9, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


# ------------------------------------------------------------------ terrain

static var _hills: FastNoiseLite


var ground_tint := Color.WHITE   ## set before ground()
var near_shade := 0.0            ## how far the ground sinks into shadow toward the foot of the picture (0..1)
var meadow := 0.0                ## how much of it is under grass
var ground_mat: ShaderMaterial
var soil := "res://assets/env/photo/ground"      ## which photographed soil
var photo := false               ## photographed soil and rock (assets/env/photo); set before ground()


## Terrain height anywhere: the profile on the lane, rolling land behind it.
func ground_y(profile: PackedVector2Array, x: float, z: float) -> float:
	if _hills == null:
		_hills = FastNoiseLite.new()
		_hills.seed = 1576
		_hills.frequency = 0.035
	var h := height_at(profile, x)
	var back := smoothstep(3.0, 26.0, absf(z))
	return h + back * (_hills.get_noise_2d(x, z) * 2.6 + (0.9 if z < 0.0 else -0.8))


## Where a man stands who is not on the lane. Levels with hills override it.
## Override where the path is broken (boats, roofs): is there nothing underfoot here?
func over_gap(_x: float) -> bool:
	return false


## And where the nearest firm footing is, `margin` in from its edge.
func firm(x: float, _margin := 0.8) -> float:
	return x


func ground_at(_x: float, _z: float) -> float:
	return 0.0


## Fighting ground along a height profile [(x, y), ...]: a wide textured
## terrain, and a narrow collision strip under the lane itself.
func ground(profile: PackedVector2Array, z_back := -56.0, z_front := 11.0) -> void:
	var xs := PackedFloat32Array()
	for i in profile.size() - 1:
		var a := profile[i].x
		var b := profile[i + 1].x
		var n := maxi(1, int(ceilf((b - a) / 3.0)))
		for k in n:
			xs.append(lerpf(a, b, k / float(n)))
	xs.append(profile[profile.size() - 1].x)
	var zs := PackedFloat32Array([z_front, 7.0, 4.0, 2.0, 0.0, -2.0, -4.0, -7.0, -11.0, -16.0, -23.0, -32.0, -43.0, z_back])
	var patches := FastNoiseLite.new()
	patches.seed = 5
	patches.frequency = 0.07
	patches.fractal_octaves = 4
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("soil", preload("res://assets/env/ground.jpg"))
	mat.set_shader_parameter("soil_n", preload("res://assets/env/ground_n.jpg"))
	mat.set_shader_parameter("rock", preload("res://assets/env/cliff.jpg"))
	mat.set_shader_parameter("tint", ground_tint)
	if photo:
		mat.shader = load("res://shaders/photo_ground.gdshader")
		mat.set_shader_parameter("soil", load(soil + ".jpg"))
		mat.set_shader_parameter("soil_n", load(soil + "_n.jpg"))
		mat.set_shader_parameter("rock", load("res://assets/env/photo/rock.jpg"))
		if meadow > 0.0:
			mat.set_shader_parameter("grass", load("res://assets/env/photo2/turf.jpg"))
	mat.set_shader_parameter("meadow", meadow)
	ground_mat = mat
	# steep faces are broken up; whoever shares such a corner moves with it, so nothing gapes
	var cut_at := func(i: int, z: float) -> bool:
		return i >= 0 and i < xs.size() - 1 and absf(ground_y(profile, xs[i + 1], z) - ground_y(profile, xs[i], z)) > absf(xs[i + 1] - xs[i]) * 1.2
	var push := {}
	for i in xs.size():
		for j in zs.size():
			if absf(zs[j]) >= 3.0 and (cut_at.call(i - 1, zs[j]) or cut_at.call(i, zs[j])):
				push[Vector2i(i, j)] = _hills.get_noise_2d(zs[j] * 9.0, ground_y(profile, xs[i], zs[j]) * 3.0) * 1.6
	# built in pieces so the parts off-screen are culled
	var step := 24
	for c0 in range(0, xs.size() - 1, step):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c1 := mini(c0 + step, xs.size() - 1)
		for i in range(c0, c1):
			for j in zs.size() - 1:
				var q: Array = []
				for e in [[xs[i], zs[j]], [xs[i + 1], zs[j]], [xs[i + 1], zs[j + 1]], [xs[i], zs[j + 1]]]:
					q.append(Vector3(e[0], ground_y(profile, e[0], e[1]), e[1]))
				var steep := absf(q[1].y - q[0].y) > absf(q[1].x - q[0].x) * 1.2
				var shift := [push.get(Vector2i(i, j), 0.0), push.get(Vector2i(i + 1, j), 0.0), push.get(Vector2i(i + 1, j + 1), 0.0), push.get(Vector2i(i, j + 1), 0.0)]
				for idx in [0, 2, 1, 0, 3, 2]:
					var v: Vector3 = q[idx]
					var tone := 0.80 + 0.30 * patches.get_noise_2d(v.x, v.z)
					# the trodden path is paler
					tone += 0.10 * smoothstep(3.6, 0.6, absf(v.z + 0.2))
					tone *= 1.0 - near_shade * smoothstep(1.0, 4.6, v.z)
					st.set_color(Color(tone * (0.72 if steep else 1.0), 1.0 if steep else clampf(patches.get_noise_2d(v.x * 1.7 + 90.0, v.z * 1.7) * 2.2 - 0.75, 0.0, 0.7),
						0.0 if steep else clampf(smoothstep(1.1, 3.4, absf(v.z + 0.2)) * (0.75 + patches.get_noise_2d(v.x * 0.8 - 40.0, v.z * 1.3) * 1.6), 0.0, 1.0)))
					st.set_uv(Vector2(v.x, v.z) * 0.21)
					st.set_uv2(Vector2(v.z, -v.y) * 0.2 if steep else Vector2(v.x, v.z) * 0.13)
					v.x += shift[idx]
					st.add_vertex(v)
		st.generate_normals()
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	footing(profile)


## Something to stand on along a profile, without the land around it.
func footing(profile: PackedVector2Array) -> void:
	var faces := PackedVector3Array()
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var q := [Vector3(a.x, a.y, 2.5), Vector3(b.x, b.y, 2.5), Vector3(b.x, b.y, -2.5), Vector3(a.x, a.y, -2.5)]
		for idx in [0, 2, 1, 0, 3, 2]:
			faces.append(q[idx])
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)


## Height of a profile at x (for placing props and actors).
static func height_at(profile: PackedVector2Array, x: float) -> float:
	for i in profile.size() - 1:
		if x >= profile[i].x and x <= profile[i + 1].x:
			var t := (x - profile[i].x) / maxf(0.001, profile[i + 1].x - profile[i].x)
			return lerpf(profile[i].y, profile[i + 1].y, t)
	return profile[profile.size() - 1].y if x > profile[0].x else profile[0].y


func box(p: Vector3, size: Vector3, mat: Material, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = p
	if collide:
		(root as StaticBody3D).collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	root.add_child(mi)
	add_child(root)
	return root


## A banner on a pole, cloth waving in the wind.
func banner(p: Vector3, color: Color, h := 4.5) -> ShaderMaterial:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.05
	cm.height = h
	pole.mesh = cm
	pole.material_override = flat_mat(Color("4a3322"), 0.7)
	pole.position = p + Vector3(0, h * 0.5, 0)
	add_child(pole)
	var cloth := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.19)
	pm.subdivide_width = 16
	pm.subdivide_depth = 4
	pm.orientation = PlaneMesh.FACE_Z
	cloth.mesh = pm
	cloth.custom_aabb = AABB(Vector3(-1.0, -1.1, -0.5), Vector3(3.0, 1.9, 1.0))
	var sm := standard(color, pm.size)
	cloth.material_override = sm
	cloth.position = p + Vector3(0.95, h - 0.65, 0)
	add_child(cloth)
	return sm


## The cloth of a standard: MEWAR's golden sun on crimson, or MUGHAL, the
## emperor's long pointed flag with a shining sun.
static func standard(color: Color, size: Vector2) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/flag.gdshader")
	sm.set_shader_parameter("cloth", preload("res://assets/env/photo/flags.webp"))
	sm.set_shader_parameter("size", size)
	sm.set_shader_parameter("phase", randf() * 10.0)
	turn_flag(sm, 1.0 if color == MEWAR else 0.0)
	if color != MEWAR and color != MUGHAL:       # over a temple: the plain pointed cloth
		sm.set_shader_parameter("color", color)
		sm.set_shader_parameter("plain", 1.0)
	return sm


## The shining sun of the emperor's flag by itself, sewn on a hanging cloth.
static func sewn_sun(at: Vector3, across: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(across, across)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/env/photo/flag_thread.webp")
	m.albedo_color = Color(0.72, 0.50, 0.19)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.uv1_scale = Vector3(0.1256, 0.562, 1.0)          # just the sun, out of the sheet with both flags
	m.uv1_offset = Vector3(0.62 - 0.0628, 0.5 - 0.281, 0.0)
	m.roughness = 0.8
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 0 = the emperor's flag, 1 = Mewar's; on the way the one is furled and the other let out.
static func turn_flag(sm: ShaderMaterial, k: float) -> void:
	sm.set_shader_parameter("ours", k)
	sm.set_shader_parameter("color", MEWAR if k >= 0.5 else MUGHAL)


# ------------------------------------------------------------------ actors

const CAST := {"spear": "paidal", "minion": "paidal", "archer": "paidal", "musket": "paidal", "soldier": "sipahi", "brute": "sipahi", "captain": "bahlol"}


var captain_model := "bahlol"
var captain_style := ""          ## how he fights (BossTricks.OF), if not as his model does


func foe(arch: String, x: float, y: float, facing := -1.0, name := "") -> Foe3D:
	var f := Foe3D.new()
	var bearer := arch == "alam"             # a soldier with the standard on his back
	if bearer:
		arch = "soldier"
	f.archetype = arch
	f.display_name = name
	f.model_path = "res://assets/3d/cast/%s.glb" % (captain_model if arch == "captain" else CAST.get(arch, "sipahi"))
	f.quiet = true
	add_child(f)
	f.global_position = Vector3(x, y + 0.1, 0)
	f.rotation.y = -PI * 0.5 * facing
	if arch == "minion":           # two honest cuts, not one
		f.hp = 24.0
		f.max_hp = 24.0
	if arch == "soldier":
		f.hp = 42.0
		f.max_hp = 42.0
	if arch == "captain":
		_give_tricks(f)
		f.reach = 2.1
	elif _pays:
		f.defeated.connect(func(_f): _find(arch))
	if arch == "spear" and not _spear_told:
		f.levels_spear.connect(func():
			if not _spear_told and f.alive():
				_spear_told = true
				hud.toast("A spear outreaches the sword.  HOLD ATTACK: cut the shaft.", 3.2))
	PaintedLook.apply(f._model)
	ClearFigures.mark(f._model, ClearFigures.FOE)
	for mi in f._model.find_children("*_rideskirt*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = false
	if arch != "captain":            # several at once: only Bahlol gets every fold of his coat
		for mi in f._model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).lod_bias = 0.6 if arch == "brute" else 0.42
			if not String(mi.name).contains("cloth"):          # the coat throws the shadow
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bearer:
		WarStandard.give(f, self)
	return f


## What this commander does that nobody expects, and the words for it the first
## time it catches the hero.
func _give_tricks(f: Foe3D) -> void:
	var style := captain_style if captain_style != "" else captain_model
	var own: Array = BossTricks.OF.get(style, [])
	if own.is_empty():
		return
	var tr := BossTricks.give(f, own)
	tr.great = BossTricks.GREAT.get(style, "")
	f.element = Element.OF.get(style, "")
	f.set_meta("style", style)
	tr.began.connect(func(kind: String):
		if kind == tr.great:
			hud.great(BossTricks.NAMES[kind]))
	tr.caught.connect(func(kind: String):
		var told: Array = Game.progress.get("tricks_told", [])
		if kind in told:
			return
		told.append(kind)
		Game.progress["tricks_told"] = told
		hud.toast(BossTricks.SAID[kind], 3.4))
	var mind := FoeMind.give(f, style)
	mind.said.connect(func(words: String, kind: String):
		hud.speak(f, words)
		var told: Array = Game.progress.get("tricks_told", [])
		if FoeMind.HOW.has(kind) and not ("read_" + kind) in told:      # the way out, said once for each
			told.append("read_" + kind)
			Game.progress["tricks_told"] = told
			mind.get_tree().create_timer(hud._speech_t + 0.1, false).timeout.connect(_way_out.bind(mind, kind)))
	mind.surprised.connect(func():
		hud.toast("YOU SURPRISED HIM", 1.6)
		Audio.sfx("guard_break", 0.05, -9.0, 1.3))


## What helps against what he has read, unless that is over by now.
func _way_out(mind: FoeMind, kind: String) -> void:
	if is_instance_valid(mind) and kind in [mind.knows, mind.expects] and mind.foe.alive() and hero.state != Hero3D.S.DEAD and not mind.foe.at_end():
		hud.toast(FoeMind.HOW[kind], 3.2)


var standards := 0               ## of theirs, brought down
var _standard_told := false


## Seen for the first time in a chapter: what the flag means.
func _watch_standard(hx: float) -> void:
	if _standard_told or hero.mount != null:
		return
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.has_meta("standard") and f.alive() and absf(f.global_position.x - hx) < 9.0:
			_standard_told = true
			hud.toast("THEIR STANDARD! Fell its bearer, and they waver.", 3.4)
			return


func standard_down() -> void:
	standards += 1
	hud.toast("THEIR STANDARD IS DOWN!", 2.2)
	hero.veer = minf(Hero3D.MAX_VEER, hero.veer + 30.0)
	hero.veer_changed.emit(hero.veer, Hero3D.MAX_VEER)
	Audio.sfx("nagara", 0.0, -8.0)
	var b: Variant = get("band")
	if is_instance_valid(b) and b.has_method("charge"):
		b.charge(5.0)


## A foe that is only created when the hero gets near: a phone should never
## animate soldiers nobody can see.
func foe_later(arch: String, x: float, y: float, facing := -1.0) -> void:
	_pending.append([x, arch, y, facing])


func _spawn_near(hx: float) -> void:
	for i in _pending.size():
		if _pending[i][0] - hx < 34.0:
			var p: Array = _pending[i]
			_pending.remove_at(i)
			var f := foe(p[1], p[0], p[2], p[3])
			f.defeated.connect(func(_f): _felled.append(p))
			spawned(f)
			return                       # at most one a frame: no hitch


var _felled: Array = []          ## who has gone down since the last checkpoint, as in _pending


## He fell: the fight since the checkpoint begins again as it was. Whoever was
## struck down in it stands there again, and nobody is wounded any more.
func _as_it_was() -> void:
	for p in _felled:
		var x: float = p[0]
		if absf(x - cp_pos.x) < 5.0:
			x = cp_pos.x + 5.0
		_pending.append([x, p[1], ground_at(x, 0.0) if absf(x - p[0]) > 0.1 else p[2], p[3]])
	_felled.clear()
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.alive():
			f.rally()


## Override: a foe asked for with foe_later() has just been made.
func spawned(_f: Foe3D) -> void:
	pass


## An extra in the background battle: animated, not interactive.
func extra(p: Vector3, clip := "idle", model := "res://assets/3d/cast/paidal.glb", yaw := 0.0) -> Node3D:
	var n: Node3D = (load(model) as PackedScene).instantiate()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	PaintedLook.apply(n)
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip, 0.0, randf_range(0.8, 1.15))
		ap.seek(randf() * ap.current_animation_length, true)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).lod_bias = 0.3
	# nobody animates off-screen
	var vis := VisibleOnScreenEnabler3D.new()
	vis.aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 2.6, 3))
	n.add_child(vis)
	return n


## The commander waits on his own ground until the duel is called. If a stray arrow
## or a long step woke him earlier he used to come out, and the duel never began.
func _hold_back(who: Foe3D, from: float) -> void:
	who.ground = Vector2(from, INF)


func _let_loose(who: Foe3D) -> void:
	who.ground = Vector2(-INF, INF)


func trigger(x: float, f: Callable) -> void:
	_triggers.append([x, f, false])


func checkpoint(x: float, y: float) -> void:
	checkpoints.append(Vector3(x, y + 0.2, 0))


func _process(delta: float) -> void:
	if hero == null:
		return
	var hx := hero.global_position.x
	if hero.mount != null and is_instance_valid(hero.mount):
		hx = hero.mount.global_position.x
	for t in _triggers:
		if not t[2] and hx >= t[0]:
			t[2] = true
			(t[1] as Callable).call()
	for c in checkpoints:
		if hx >= c.x and c.x > cp_pos.x and Champion.fighting(self) == null:
			cp_pos = c
			_felled.clear()
			_fill_quiver()
			if _may_advance():
				_ground_due = c.x
			else:
				hud.toast("Checkpoint", 1.2)
	if hero.global_position.y < -12.0 and hero.state != Hero3D.S.DEAD:
		_on_hero_died()
	_note()
	_bank()
	_sip()
	_tell_forms(delta)
	_spawn_near(hx)
	_fetch(hx, delta)
	_watch_standard(hx)
	_score(hx, delta)
	_advance(hx)
	if sky and cam:
		_hang_sky()
		sky.set_shader_parameter("scroll", 0.06 + cam.global_position.x * 0.00022)
	tick(delta)


## Horizon at the picture's foot. It turns with the lens: in a close look from the side
## the sky would otherwise end in the middle of the picture.
func _hang_sky() -> void:
	var back := cam.global_transform.basis.z
	var yaw := atan2(back.x, back.z)
	_sky_card.global_transform = Transform3D(Basis(Vector3.UP, yaw), cam.global_position + Vector3(-sin(yaw) * 850.0, 265.0, -cos(yaw) * 850.0))


# ------------------------------------------------------------------ the army takes ground

var _ground_due := NAN           ## a standard is to be planted here, as soon as it is quiet
var _planted: Array[float] = []
var standard_z := -2.3           ## how far behind the lane they stand
var ground_free := true          ## false where there is no earth to plant one in (boats, ladders)


func _may_advance() -> bool:
	var b: Variant = get("band")
	return ground_free and get("_phase") != "boss" and hero.mount == null and is_instance_valid(b) and b.following and b.may_help and not b.men.is_empty()


func _advance(hx: float) -> void:
	if is_nan(_ground_due) or not hero.is_on_floor() or not hero.input_enabled:
		return
	if not _may_advance() or hx - _ground_due > 30.0:
		_ground_due = NAN
		return
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.state != Foe3D.S.IDLE and absf(f.global_position.x - hx) < 9.0:
			return
	_ground_due = NAN
	var b: WarBand = get("band")
	var x := firm(hx + 2.6)
	var z := b._room(x, standard_z)
	if _planted.any(func(p): return absf(p - x) < 28.0):
		return
	_planted.append(x)
	var best: Warrior = null
	for w in b.men:
		if w != b.leader and w.free_to_fight() and (best == null or absf(w.foot.x - x) < absf(best.foot.x - x)):
			best = w
	GroundTaken.plant(self, Vector3(x, ground_at(x, z), z), best)


## The pole stands: his men cheer and go on ahead of him, and while they hold the
## ground a cloth is wound round the worst of his wounds.
func ground_ours(_g: GroundTaken) -> void:
	var quiet: bool = get("_phase") != "boss"        # a duel has begun meanwhile: nobody comes near him
	if quiet:                                        # before a duel the words belong to the commander
		hud.toast("THE GROUND IS OURS.  His men bind a wound.", 2.4)
	if hero.state != Hero3D.S.DEAD and quiet:
		hero.hp = minf(hero.MAX_HP, hero.hp + 12.0)
		hero.health_changed.emit(hero.hp, hero.MAX_HP)
		hero.veer = minf(Hero3D.MAX_VEER, hero.veer + 15.0)
		hero.veer_changed.emit(hero.veer, Hero3D.MAX_VEER)
	var b: Variant = get("band")
	if is_instance_valid(b):
		b.press_on(6.0)


## The cry has been heard behind him: arrows go over his head into their line.
func _his_bowmen(b: WarBand) -> void:
	if not b.following or not b.may_help or hero.mount != null:
		return
	var far: Array = get_tree().get_nodes_in_group("foe3d").filter(func(f):
		var d: float = (f.global_position.x - hero.global_position.x)
		return f.alive() and f.is_physics_processing() and not f.watching and f.archetype != "captain" and absf(d) > 2.4 and absf(d) < 14.0)
	far.sort_custom(func(p, q): return absf(p.global_position.x - hero.global_position.x) < absf(q.global_position.x - hero.global_position.x))
	var at: Array[float] = []
	for f in far:
		var x: float = f.global_position.x
		if at.size() < 3 and not at.any(func(o): return absf(o - x) < 1.6):
			at.append(x)
			ArrowRain.on(self, Vector3(x, f.global_position.y, 0), hero, 11.0, true, 1.0 + 0.25 * at.size())


var _held_x := 0.0
var _held_t := 0.0


## He pushes on and gets no further, and there is nobody near to fight: then
## whoever still stands about out of sight comes to him.
func _fetch(hx: float, delta: float) -> void:
	if hero.mount != null or not hero.input_enabled or hero.state == Hero3D.S.DEAD or absf(Input.get_axis("move_left", "move_right")) < 0.3:
		return
	if absf(hx - _held_x) > 3.0:
		_held_x = hx
		_held_t = 0.0
		return
	_held_t += delta
	if _held_t < 5.0:
		return
	_held_t = 0.0
	var next: Foe3D = null
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or not f.is_physics_processing() or f.watching or f.ranged or not is_nan(f.errand):
			continue
		var d := absf(f.global_position.x - hx)
		if d < 9.0 and f.state != Foe3D.S.IDLE:
			return
		if f.state == Foe3D.S.IDLE and d < 45.0 and (next == null or d < absf(next.global_position.x - hx)):
			next = f
	if next:
		next.state = Foe3D.S.CHASE


## The music follows the fighting: a man or two brings the drums in softly, a
## crowd brings them in full. In a duel they grow as his opponent weakens.
var _score_t := 0.0
var stir := 0.0                 ## the least the drums do, whoever is near (a scene without foes)

func _score(hx: float, delta: float) -> void:
	_score_t -= delta
	if _score_t > 0.0:
		return
	_score_t = 0.25
	var k := 0.0
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive():
			continue
		if f.archetype == "captain":           # wherever he stands: the arena is theirs
			if Audio.piece == "duel":
				k = maxf(k, clampf(1.15 - f.hp / f.max_hp, 0.15, 1.0))
		elif absf(f.global_position.x - hx) < 11.0 and f.state != Foe3D.S.IDLE:
			k += 0.4
	for b in get_tree().get_nodes_in_group("war_band"):
		if b.may_help:
			k += 0.25 * b.in_fight()
	Audio.tension(maxf(k, stir))


## Override for per-frame level logic.
func tick(_delta: float) -> void:
	pass


func _on_hero_died() -> void:
	if _done:
		return
	fell += 1
	if duel:
		duel.over(false)
		return
	on_death()


## Between two fights, when it is quiet, his men see to his wounds. This is the
## only way he is made whole, short of beginning again at a checkpoint: never
## while a fight lasts.
func bind_wounds(most := 1.0) -> void:
	if hero.hp < hero.MAX_HP * most - 0.5:
		hud.toast("His men bind his wounds.", 2.0)
	hero.hp = maxf(hero.hp, hero.MAX_HP * most)
	hero.stamina = hero.MAX_ST
	hero.health_changed.emit(hero.hp, hero.MAX_HP)
	hero.stamina_changed.emit(hero.stamina, hero.MAX_ST)


## Three lives for the fight with the commander, on Normal and Hard. On the road
## he comes back to his checkpoint as often as he falls. Not in the ring, not in a
## duel fought again, and not on Easy: that is there for the story.
func counts_lives() -> bool:
	if not _pays or duel or act() != "duel" or Game.settings.get("difficulty", "normal") == "easy":
		return false
	var b: Variant = get("boss")
	return not is_instance_valid(b) or b.alive()


var _hearts := -1
var _tell_lives := false

## The hearts are there for as long as they count, and once it is said.
func _show_lives(fallen: bool) -> void:
	if _done:
		return
	var n := lives if counts_lives() else -1
	if n != _hearts:
		_tell_lives = _hearts < 0 and n == LIVES
		_hearts = n
		hud.show_lives(n)
	if _tell_lives and not _entering and not fallen and hero.input_enabled and hero.state == Hero3D.S.MOVE and hud.free_to_speak():
		_tell_lives = false
		hud.toast("THREE LIVES for this fight", 2.0)


## Beaten three times. Back to the last checkpoint before the commander, or to the
## first step of the chapter: the player's choice. Either way with three new lives.
func _spent() -> void:
	_done = true
	Audio.stop_all_loops()
	hud.quiet_words()
	hud.last_page = ""
	hud.show_lives(0)
	var who := "Pratap" if level_id != "heir" else "Amar Singh"
	var b: Variant = get("boss")
	var him: String = b.display_name if is_instance_valid(b) else "The commander"
	var stays := "\n\nWhat he has won stays his: gold, arms and robes. On Easy (Settings) there is no limit to his lives."
	if Halfway.of(level_id).is_empty():
		hud.end_card("The fight is lost", "%s has beaten %s three times. The chapter begins again from its first step, with three new lives for this fight." % [him, who] + stays, [], "To the map", Callable(), "Begin the chapter again", true)
		return
	hud.end_card("The fight is lost", "%s has beaten %s three times. Go back to the last checkpoint before him, or begin the chapter again. Either way three new lives wait for this fight." % [him, who] + stays,
		[], "To the map", func(): Halfway.open(MewarCampaign.stop_of(level_id)), "Last checkpoint", true, "Begin the chapter again")


## Ten arrows for a fight: a full quiver at a checkpoint, before a duel, and for every try.
func _fill_quiver() -> void:
	_dry_told = false
	if hero and hero.bow:
		hero.bow.refill()


var _dry_told := false

func _watch_quiver() -> void:
	if hero.bow.left <= 0 and not _dry_told and hero.with_bow():
		_dry_told = true
		hud.toast("The quiver is empty.  %s to change weapon" % Game.how("swap", "Touch the SWORD"), 2.6)
		hud.point_at_swap(2.6)


## His guard is down. With arrows left that is the moment for them.
func _say_open() -> void:
	if hero.bow == null or hero.bow.left <= 0:
		hud.toast("His guard is broken!", 1.5)
	elif hero.with_bow():
		hud.toast("His guard is down:  SHOOT NOW", 1.7)
	else:
		var told := int(Game.progress.get("open_told", 0))
		if told < 4:                         # until he knows it
			Game.progress["open_told"] = told + 1
			hud.toast("His guard is down!  An ARROW bites deepest now", 2.2)
			hud.point_at_swap(2.1)
		else:
			hud.toast("His guard is broken!", 1.5)


## Override to change what a death does (default: back to the last checkpoint).
func on_death() -> void:
	if counts_lives():
		lives -= 1
		if lives <= 0:
			_spent()
			return
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func():
		if hero.mount:
			hero.dismount(cp_pos)
		hero.revive(cp_pos)
		hero.rotation.y = -PI * 0.5
		_as_it_was()
		for c in get_tree().get_nodes_in_group("champion"):
			c.again()
		for g in get_tree().get_nodes_in_group("ground_hold"):
			g.again()
		_fill_quiver()
		_found = 0
		_purse = 0                       # they are all back, and their gold with them
		_drunk = false
		_aided = false
		on_respawn()
		_say_lives()
		_say_what_works())
	tw.tween_property(hud.fade, "color:a", 0.0, 0.5)


## How many are left, where nobody can miss it: under it the line that helps.
func _say_lives() -> void:
	if not counts_lives():
		return
	_hearts = lives
	hud.show_lives(lives)
	if lives > 1:
		hud.caption("%s LIVES LEFT" % ("TWO" if lives == 2 else str(lives)), "", 1.6)
	else:
		hud.caption("THE LAST LIFE", "Fall again, and this fight is lost.", 2.6)


const WORKS := ["BLOCK just as his blow falls. Then strike.", "His great blow cannot be blocked. DODGE it, then strike.",
	"HOLD ATTACK: a heavy cut goes through a guard, once.", "He is whole again, and so are you. The third cut opens him.",
	"JUMP and ATTACK: the sun wheel goes over his guard.", "Settings has an easier difficulty, if he is too much."]
var _lost := 0


## Struck down in a duel: one line that helps, a new one each time.
func _say_what_works() -> void:
	var b: Variant = get("boss")
	if not is_instance_valid(b) or not b.alive() or not b.is_physics_processing() or hud._boss != b:
		return
	hud.toast(WORKS[_lost % WORKS.size()], 3.4)
	_lost += 1
	_remember_help()
	if not _help and (_lost % 3 == 0 or (counts_lives() and lives == 1)):
		HelpCard.ask(self, b)


## Override: reset level state after a respawn.
func on_respawn() -> void:
	pass


# ------------------------------------------------------------------ cinematics

func cinematic(on: bool) -> void:
	if _entering and not on:             # the scene before it ends late: the commander still has the picture
		return
	hero.input_enabled = not on
	hud.cinematic(on)


## GAMEPLAY - FICTIONAL. The beaten commander's sword or shield lies on the
## ground. The player walks Pratap to it (or, after a while, he goes himself);
## he kneels, takes it up, and carries it from then on. Once only.
func claim(id: String, from: Foe3D, lying: WarPrize = null) -> void:
	if duel:                                 # the story ends elsewhere
		await duel.over(true)
		await duel.never
	if WarPrizes.owned(id) or not is_instance_valid(from):
		return
	while hero.state == Hero3D.S.DEAD:
		await get_tree().physics_frame
	var side := signf(from.global_position.x - hero.global_position.x + 0.01)
	var x := from.global_position.x - side * 0.9                 # clear of the man himself
	if absf(x - hero.global_position.x) < 1.0:                  # leave him a step to take
		x = hero.global_position.x + side * 1.0
	if lying:                                                   # he threw it down before the end
		x = lying.global_position.x
	var prize := lying if lying else WarPrize.drop(self, from, id, Vector3(x, from.global_position.y, 0.35))
	await wait(0.7)
	var arm: Dictionary = WarPrizes.ARMS[id]
	hud.toast(WarPrizes.full_name(id).to_upper(), 3.0)
	hud.prompt(arm.ask)
	var t := 0.0
	while t < 7.0 and absf(hero.global_position.x - x) > 0.7:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	hud.prompt("")
	cinematic(true)
	var before := hero.held
	hero.take("talwar")                      # what he takes up is a sword or a shield
	await _step_to(x)
	hero._act("kneel" if hero._anim.has_animation("kneel") else "idle", 0.3)
	await wait(0.65)
	prize.take()
	WarPrizes.win(id)
	hero.arm()
	await wait(0.35)
	hero._act("guard", 0.35)
	await wait(0.4)
	hud.caption(String(arm.name).to_upper(), "%s, \u201c%s\u201d.   " % [arm.kind, arm.means] + WarPrizes.in_short(id) + "\nAnd %d steps of practice, to be placed on the map.   GAMEPLAY - FICTIONAL" % WarPrizes.STEPS_EACH, 2.6)
	if arm.slot == "sword" or not hero._shielded():
		hero._act("cleave" if arm.slot == "sword" else "block", 0.3, 0.6)
	else:
		hero.dhal.raise()                    # he tries it: up, and once against the air
		get_tree().create_timer(0.6, false).timeout.connect(hero.dhal.shove)
	await wait(1.5)
	if hero.dhal:
		hero.dhal.raise(false)
	hero._play("guard", 0.4)
	await wait(1.6)
	hero.take(before)
	hero.set_physics_process(true)
	cinematic(false)


## Walks him along the lane until `x` is a short reach in front of him. Leaves
## his own movement switched off.
func _step_to(x: float) -> void:
	while not hero.is_on_floor():
		await get_tree().physics_frame
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero._go(Hero3D.S.MOVE)
	var side := signf(x - hero.global_position.x + 0.01)
	var stop := x - side * 0.55
	var dir := signf(stop - hero.global_position.x + 0.001)
	var t := 0.0
	while absf(stop - hero.global_position.x) > 0.05 and t < 6.0:
		var d := get_physics_process_delta_time()
		t += d
		hero.global_position.x = move_toward(hero.global_position.x, stop, 2.4 * d)
		hero.rotation.y = lerp_angle(hero.rotation.y, -PI * 0.5 * dir, minf(1.0, 12.0 * d))
		hero._play("walk", 0.2, 1.3)
		await get_tree().physics_frame
	hero.rotation.y = -PI * 0.5 * side


## What decides a duel is seen from close by: the guard that breaks, the last blow.
func _watch_duel(f: Foe3D) -> void:
	if f.has_meta("filmed"):
		return
	f.set_meta("filmed", true)
	_rival = f
	f.max_hp *= float(Game.difficulty().foe_health)
	f.hp = f.max_hp
	_fill_quiver()
	if duel:
		duel.begin(f)
	if f.archetype == "captain" and not f.second and entrance():
		_entrance(f)
	f.guard_broken.connect(func():
		if hero.state == Hero3D.S.DEAD:
			return
		slowmo(0.4, 0.4)
		cam.close_in((hero.global_position.x + f.global_position.x) * 0.5, 0.6, 5.4)
		_say_open())
	f.nearly_done.connect(func(): slowmo(0.35, 0.5))
	f.defeated.connect(func(_f):
		_spoils += (Gear.PAY.second if f.second else Gear.PAY.boss) if _pays else 0
		cam.close_in(lerpf(hero.global_position.x, f.global_position.x, 0.55), 1.75, 4.0)
		hud.clear_view(1.9))


## Override: false where the chapter itself brings the commander on.
func entrance() -> bool:
	return true


const ENTRANCE := 1.5                ## seconds with the commander's face, and ...
const ENTRANCE_BACK := 0.9          ## ... back to the two of them

## The commander's entrance: the picture goes to his face while his name stands over
## him, then back to the two of them. Neither can strike or be struck so long. Once: who
## comes back for another life has seen him.
var _entering := false

func _entrance(f: Foe3D) -> void:
	if hero.state == Hero3D.S.DEAD or hero.mount or lives < LIVES or _lost > 0 or not back_in.is_empty():
		return
	await get_tree().physics_frame          # his chapter has yet to say where he stands
	if not is_instance_valid(f) or not f.alive():
		return
	var to := signf(hero.global_position.x - f.global_position.x)
	# near by, the lens goes back to the two of them; from afar it cuts, not to fly over empty land
	var far := absf(hero.global_position.x - f.global_position.x) > 9.0
	var back := 0.02 if far else ENTRANCE_BACK
	_entering = true
	if hud._toast.text.begins_with("THREE LIVES") and hud._toast.modulate.a > 0.05:
		_tell_lives = true                 # it was only just begun: afterwards, then
	hud.quiet_toast()
	cam.open_on(f, Vector3(to * (1.3 if level_id == "hills" else 1.6), 1.60, 1.85), Vector3(to * 0.12, 1.50, 0), ENTRANCE + (0.4 if far else 0.0), back)
	hud.cinematic(true)                     # his name goes to the foot of the picture, off his face
	hero.input_enabled = false
	hero._iframes = maxf(hero._iframes, ENTRANCE + ENTRANCE_BACK)
	f.set_physics_process(false)
	f.velocity = Vector3.ZERO
	f.rotation.y = PI * 0.5 if to < 0.0 else -PI * 0.5
	f._play("guard", 0.8)
	await wait(ENTRANCE + 0.5)
	_entering = false
	if is_instance_valid(f):
		f.set_physics_process(true)
	if is_instance_valid(hero) and hero.state != Hero3D.S.DEAD:
		cinematic(false)


func slowmo(scale: float, real_seconds: float) -> void:
	Engine.time_scale = scale
	get_tree().create_timer(real_seconds, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func complete(caption: String, body: String) -> void:
	if _done:
		return
	_done = true
	var suns := []
	Game.save_together(func():
		Halfway.clear(level_id)
		_bank(true)
		var was := Gear.gold()
		won()
		if level_id != "":
			suns.append_array(_suns())
		_first_gold += Gear.gold() - was)
	hud.end_card(caption, body + _brought(), suns)
	RewardCard.show_on(hud._root, Gear.unseen().filter(func(id): return id == Gear.reward_of(level_id)))
	finished.emit(true)


## The deed that earns the third sun (MewarCampaign says it in words).
func deed_done() -> bool:
	return false


## Three suns for a chapter: it is won, he never fell, the deed is done. Earned
## once, they stay earned. Returns [[words, earned now or before, new], ...].
func _suns() -> Array:
	var s: Dictionary = MewarCampaign.stop_of(level_id)
	if not s.has("deed"):
		return []
	var before := MewarCampaign.suns_in_all() - (0 if _won_before else 1)      # won() has counted this one already
	var had: Array = (Game.progress.get("suns", {}) as Dictionary).get(level_id, [false, false, false])
	var now := [true, whole and fell == 0, whole and deed_done()]
	var out := []
	var kept := []
	for i in 3:
		kept.append(had[i] or now[i])
		out.append([MewarCampaign.sun_words(s)[i], kept[i], kept[i] and not had[i]])
	var all: Dictionary = Game.progress.get("suns", {})
	all[level_id] = kept
	Game.progress["suns"] = all
	Gear.settle()
	Game.save_game()
	new_robes = Robes.opened(before, MewarCampaign.suns_in_all())
	return out


## The chapter counts from here on, even if he puts the phone away during what
## is only to be looked at.
func won() -> void:
	if _won or level_id == "":
		return
	_won = true
	var done: Dictionary = Game.progress.get("side_done", {})
	_won_before = done.has(level_id)
	done[level_id] = true
	Game.progress["side_done"] = done
	CampaignMap.just_won = level_id
	Gear.settle()
	Game.save_game()
	Meta.add_stat("level")
	Meta.gain_xp(300)
