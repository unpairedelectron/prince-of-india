class_name Haldighati
extends SideLevel
## HALDIGHATI, 18 June 1576. The first 2.5D chapter and the quality bar for the rest.
##   Act 1 "The Charge": Pratap rides Chetak through the yellow pass:
##          slash the Mughal infantry, jump the barricades, raise the shield
##          against arrow volleys.
##   Act 2 "The Ghati": the rocks are too narrow for horses; on foot through
##          two skirmishes to the commander Bahlol Khan.
##   Act 3 "Chetak's Leap": Chetak returns, wounded, and carries Pratap out
##          of the battle; one perfectly timed leap over the stream.

const SOIL := Color("c99a45")        # haldi: the turmeric-yellow earth that named the pass
const DISMOUNT_X := 300.0
const ARENA := Vector2(400.0, 452.0)
const STREAM := Vector2(612.0, 622.0)

var profile := PackedVector2Array()
var chetak: Chetak
var boss: Foe3D
var _phase := "intro"
var _volley_src: Node3D
var _walls: Array = []
var _leap_window := false
var _leapt := false
var _leap_queued := false


func build() -> void:
	level_id = "haldighati"
	hero_id = "pratap"
	build_environment(Color("5d8fd0"), Color("e8c48c"), Color("d9bb8c"), 0.0045)
	profile = PackedVector2Array([
		Vector2(-40, 0), Vector2(0, 0), Vector2(30, 0.4), Vector2(70, 0.0), Vector2(110, 0.9), Vector2(150, 0.3),
		Vector2(190, 0.8), Vector2(230, 0.1), Vector2(270, 0.5), Vector2(300, 0.0),
		# the ghati: rock steps
		Vector2(340, 0.0), Vector2(343, 1.2), Vector2(372, 1.2), Vector2(375, 0.0),
		# Bahlol Khan's ground, then the way out
		Vector2(460, 0.0), Vector2(520, 0.6), Vector2(570, 0.0), Vector2(STREAM.x, 0.0),
		Vector2(STREAM.x + 0.5, -6.0), Vector2(STREAM.y - 0.5, -6.0), Vector2(STREAM.y, 0.3),
		Vector2(700, 0.6), Vector2(760, 0.0)])
	ground(profile, noise_mat(SOIL, 0.25, 0.95, 0.04, 4.0))
	_water()
	_scenery()
	_army()
	_act1()
	_act2()
	_act3()
	cp_pos = Vector3(-6, 0.3, 0)


func y(x: float) -> float:
	return height_at(profile, x)


# ------------------------------------------------------------------ world

func _water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(STREAM.y - STREAM.x + 2.0, 40.0)
	w.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.42, 0.45, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	w.material_override = m
	w.position = Vector3((STREAM.x + STREAM.y) * 0.5, -3.8, -5)
	add_child(w)
	# the stream runs in from the hills
	var bed := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(STREAM.y - STREAM.x + 8.0, 120.0)
	bed.mesh = bm
	bed.material_override = m
	bed.position = Vector3((STREAM.x + STREAM.y) * 0.5, -0.4, -75)
	add_child(bed)


func _scenery() -> void:
	seed(1576)
	# far Aravalli ridges, each layer paler (aerial perspective)
	ridge(-260, -300, 1100, -2, 70, Color("b8a98f"), 3, 0.012)
	ridge(-150, -250, 1000, -2, 42, Color("9c8a68"), 7, 0.02)
	ridge(-80, -200, 950, -1, 24, Color("8c7448"), 11, 0.03)
	ridge(-42, -150, 900, -1, 11, Color("a17f43"), 17, 0.05)
	var stone := noise_mat(Color("8f7a5e"), 0.5, 0.9, 0.06, 6.0)
	var dark := noise_mat(Color("6e5a44"), 0.5, 0.9, 0.06, 6.0)
	# rocky walls of the pass behind the lane
	var x := -40.0
	while x < 760.0:
		var h := randf_range(2.0, 6.5)
		if x > 300 and x < 380:
			h += 5.0     # the ghati narrows
		rock(Vector3(x, y(x) + h * 0.25, randf_range(-22, -14)), Vector3(randf_range(5, 10), h, randf_range(3, 6)), stone if randf() < 0.6 else dark)
		x += randf_range(5.0, 10.0)
	# foreground: low rocks and scrub between camera and lane (never tall enough to hide the fight)
	x = -30.0
	while x < 760.0:
		if not (x > STREAM.x - 3 and x < STREAM.y + 3):
			if randf() < 0.45:
				rock(Vector3(x, y(x) - 0.1, randf_range(3.5, 5.5)), Vector3(randf_range(0.8, 1.8), randf_range(0.4, 0.8), 1.0), stone)
			scrub(Vector3(x + randf_range(-2, 2), y(x), randf_range(1.8, 4.0)), 4)
		x += randf_range(4.0, 9.0)
	# trees in the mid-ground
	x = -30.0
	while x < 760.0:
		tree(Vector3(x, y(x) - 0.1, randf_range(-8, -4)), randf_range(3.5, 5.5), randf_range(-0.25, 0.25))
		x += randf_range(14.0, 30.0)
	for i in 30:
		var sx := randf_range(-40, 760)
		scrub(Vector3(sx, y(sx), randf_range(-6, -1.5)), 3, Color("8e8040"))
	# the ghati's rock steps (visible stone over the raised ground)
	for rx in range(343, 373, 3):
		rock(Vector3(rx, 0.15, randf_range(-4.5, -2.5)), Vector3(randf_range(2.5, 3.5), randf_range(2.2, 3.0), 2.5), stone)
		rock(Vector3(rx + 1.5, 0.0, randf_range(2.0, 3.0)), Vector3(randf_range(2.0, 3.0), 1.5, 1.5), dark)
	# Mewar's camp at the start, Mughal banners ahead
	banner(Vector3(-14, 0, -3), Color("e07b16"))
	banner(Vector3(-9, 0, -5), Color("e07b16"))
	for bx in [90.0, 175.0, 260.0, 395.0, 455.0]:
		banner(Vector3(bx, y(bx), -6), Color("2f6b3a"), 4.5, Color(0.95, 0.9, 0.75))
	# tents of the Mughal line
	for tx in [140.0, 300.0, 470.0]:
		var t := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 2.6
		cm.height = 2.8
		cm.radial_segments = 8
		t.mesh = cm
		t.material_override = noise_mat(Color("e6dcc0"), 0.6, 0.95, 0.1, 0.0)
		t.position = Vector3(tx, y(tx) + 1.4, -11)
		add_child(t)


## The battle in depth: Mughal ranks and skirmishes behind the lane.
func _army() -> void:
	var clips := ["idle", "walk", "attack1", "attack2", "heavy", "run"]
	var spots := [20.0, 55.0, 85.0, 120.0, 160.0, 205.0, 245.0, 330.0, 410.0, 480.0, 530.0]
	for i in spots.size():
		var sx: float = spots[i]
		extra(Vector3(sx, y(sx), randf_range(-7.5, -5.5)), clips[i % clips.size()], "res://assets/3d/characters/soldier.glb", randf_range(-1.8, -1.2) if i % 2 else randf_range(1.2, 1.8))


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
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.position = Vector3(x, y(x), 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.8, 1.1, 2.0)
	cs.shape = sh
	cs.position.y = 0.55
	root.add_child(cs)
	var wood := noise_mat(Color("6b4a2b"), 1.2, 0.8, 0.09, 3.0)
	for k in 7:
		var st := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.07
		cm.height = 1.6
		cm.radial_segments = 5
		st.mesh = cm
		st.material_override = wood
		st.position = Vector3(0, 0.6, -1.5 + k * 0.5)
		st.rotation.z = 0.7 if k % 2 == 0 else -0.7
		root.add_child(st)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.15, 3.6)
	beam.mesh = bm
	beam.material_override = wood
	beam.position.y = 0.6
	root.add_child(beam)
	add_child(root)


# ------------------------------------------------------------------ act 1: the charge

func _act1() -> void:
	for bx in [62.0, 128.0, 196.0, 262.0]:
		_barricade(bx)
	for p in [[44.0, "minion"], [47.0, "minion"], [51.0, "minion"], [90.0, "minion"], [93.0, "soldier"],
			[97.0, "minion"], [146.0, "minion"], [150.0, "minion"], [154.0, "archer"], [175.0, "soldier"],
			[212.0, "minion"], [215.0, "minion"], [219.0, "minion"], [236.0, "archer"], [242.0, "soldier"], [282.0, "minion"], [286.0, "minion"]]:
		foe(p[1], p[0], y(p[0]))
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
	for p in [[318.0, "minion"], [321.0, "minion"], [324.0, "soldier"], [327.0, "minion"]]:
		foe(p[1], p[0], y(p[0]))
	foe("archer", 366.0, 1.2)
	foe("soldier", 362.0, 1.2)
	foe("soldier", 386.0, 0.0)
	foe("brute", 392.0, 0.0)
	trigger(340.0, func(): hud.objective("Up the rocks. Archers hold the ledge."))
	trigger(380.0, func(): hud.objective("A brute: he cannot be blocked. DODGE his blows, then strike."))
	checkpoint(335.0, 0.0)
	checkpoint(398.0, 0.0)
	boss = foe("captain", 438.0, 0.0, -1.0, "Bahlol Khan")
	boss.max_hp = 480.0
	boss.hp = 480.0
	boss.defeated.connect(func(_f): _boss_down())
	trigger(ARENA.x + 6.0, _boss_start)


func _dismount() -> void:
	_phase = "dismount"
	cinematic(true)
	chetak.target_speed = 0.0
	await wait(1.6)
	Audio.sfx("snort", 0.05, -2.0)
	chetak.dismount(Vector3(chetak.global_position.x + 1.2, chetak.global_position.y + 0.3, 0))
	hud.set_riding(false)
	hero.rotation.y = -PI * 0.5
	hud.caption("THE GHATI", "The pass narrows into rock. No horse can follow. Pratap goes on foot.", 2.2)
	await wait(2.8)
	cinematic(false)
	_phase = "foot"
	hud.objective("Fight through the ghati to the Mughal commander.")
	# Chetak waits, grazing
	chetak.trample = false


func _boss_start() -> void:
	_phase = "boss"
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
		_walls.append(w)
	cam.bounds = Vector2(ARENA.x + 6.0, ARENA.y - 6.0)
	hud.show_boss(boss)
	hud.caption("BAHLOL KHAN", "Mughal commander. Watch his blade; parry and strike back.", 1.6)
	hud.objective("Defeat Bahlol Khan.")
	Audio.play_music("boss_theme")
	foe("minion", ARENA.y - 4.0, 0.0)
	foe("minion", ARENA.y - 2.5, 0.0)
	get_tree().create_timer(14.0, false).timeout.connect(func():
		if boss.alive():
			foe("soldier", ARENA.y - 3.0, 0.0)
			foe("minion", ARENA.x + 2.0, 0.0, 1.0))


func _boss_down() -> void:
	slowmo(0.25, 1.2)
	hud.toast("BAHLOL KHAN FALLS", 3.0)
	Audio.sfx("victory", 0.0, -4.0)
	for w in _walls:
		w.queue_free()
	_walls.clear()
	cam.bounds = Vector2(-INF, INF)
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.global_position.x < ARENA.y + 4.0:
			f.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
	await wait(2.2)
	_escape()


# ------------------------------------------------------------------ act 3: chetak's leap

func _act3() -> void:
	for p in [[488.0, "minion"], [492.0, "minion"], [540.0, "soldier"], [560.0, "minion"], [564.0, "minion"]]:
		foe(p[1], p[0], y(p[0]))


func _escape() -> void:
	_phase = "escape"
	cinematic(true)
	hud.caption("CHETAK'S LEAP", "Man Singh's elephants press in. Chetak, already wounded, comes for his master.", 2.6)
	Audio.sfx("neigh", 0.0, 0.0)
	# Chetak gallops in from behind and Pratap swings up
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
	await wait(1.2)
	checkpoints.append(Vector3(hero.global_position.x, 0.3, 0))
	cp_pos = checkpoints[checkpoints.size() - 1]
	cinematic(false)
	hud.objective("Ride for the stream! Cut down anyone in the way.")
	chetak.trample = true
	chetak.target_speed = 10.5
	Audio.play_music("ride_theme")
	trigger(hero.global_position.x + 30.0, func(): _arrow_volley(10, 3.5, 24.0))
	trigger(530.0, func():
		chetak.wounded = true
		chetak.hurt(8.0)
		hud.toast("CHETAK IS WOUNDED", 2.0)
		Audio.sfx("neigh", 0.0, 0.0)
		chetak.target_speed = 9.0)
	trigger(575.0, func(): _arrow_volley(8, 3.0, 22.0))
	trigger(STREAM.x - 14.0, _leap_prompt)


func _leap_prompt() -> void:
	_leap_window = true
	slowmo(0.3, 1.6)
	hud.prompt("JUMP!  Chetak's leap")
	Audio.sfx("neigh", 0.0, 0.0)


func tick(_delta: float) -> void:
	if _phase == "intro" or chetak == null:
		return
	if _leap_window and not _leapt and hero.mount == chetak:
		var to_edge := STREAM.x - chetak.global_position.x
		# a tap anywhere in the window is kept; Chetak takes off at the edge
		if Input.is_action_just_pressed("jump") or Input.is_action_pressed("jump"):
			_leap_queued = true
			hud.prompt("")
		if _leap_queued and to_edge < 2.0:
			_great_leap()
		elif to_edge < -0.5:
			_leap_window = false
			hud.prompt("")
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
	complete("HALDIGHATI", "Wounded, Chetak carried his master out of the battle and leapt the stream. He fell soon after, and Mewar never forgot him.\n\nPratap fought on from the hills for twenty years. He never bowed to Akbar.")


func on_respawn() -> void:
	if _phase == "escape" or _phase == "leap":
		_leapt = false
		_leap_queued = false
		_leap_window = false
		_phase = "escape"
		for t in _triggers:
			if t[0] >= STREAM.x - 14.0:
				t[2] = false
		chetak.global_position = cp_pos + Vector3(0, 0.3, 0)
		chetak.speed = 0.0
		chetak.mount(hero)
		chetak.target_speed = 10.0
	elif _phase == "intro" or _phase == "ride":
		chetak.global_position = cp_pos + Vector3(0, 0.3, 0)
		chetak.speed = 0.0
		chetak.mount(hero)
		chetak.target_speed = 10.0


# ------------------------------------------------------------------ intro

## Test shortcut (SIDE_START=boss|escape): skip ahead to a later act.
func _debug_skip(to: String) -> void:
	for t in _triggers:
		if t[0] < ARENA.x + 7.0:
			t[2] = true
	await wait(0.5)
	chetak.target_speed = 0.0
	chetak.dismount(Vector3(ARENA.x + 8.0, 0.3, 0))
	chetak.global_position = Vector3(ARENA.x - 30.0, 0.4, 0)
	hud.set_riding(false)
	cinematic(false)
	_phase = "foot"
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != boss and f.global_position.x < ARENA.x:
			f.queue_free()
	if to == "escape":
		await wait(0.3)
		boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})


func start() -> void:
	if OS.has_environment("SIDE_START"):
		chetak = Chetak.new()
		add_child(chetak)
		chetak.global_position = Vector3(-6, 0.4, 0)
		chetak.mount(hero)
		hud.set_riding(true)
		_debug_skip(OS.get_environment("SIDE_START"))
		return
	chetak = Chetak.new()
	add_child(chetak)
	chetak.global_position = Vector3(-6, 0.4, 0)
	chetak.set_dir(1.0)
	chetak.mount(hero)
	cam.target = chetak
	cam.lead = 5.0
	cam.distance = 10.5
	cam.height = 2.8
	hud.set_riding(true)
	cinematic(true)
	Audio.play_music("ride_theme")
	hud.caption("HALDIGHATI", "18 June 1576.  Akbar's army under Man Singh holds the pass.\nMaharana Pratap rides at the head of the Mewar charge, on Chetak.", 3.2)
	await wait(1.0)
	Audio.sfx("neigh", 0.0, 0.0)
	chetak.play_rear()
	await wait(3.4)
	cinematic(false)
	_phase = "ride"
	chetak.target_speed = 10.0


func _physics_process(_d: float) -> void:
	if cam == null or chetak == null:
		return
	var riding := hero.mount == chetak
	var want: Node3D = chetak if riding else hero
	if cam.target != want:
		cam.target = want
	cam.lead = lerpf(cam.lead, 5.5 if riding else 2.2, 0.05)
	cam.distance = lerpf(cam.distance, 13.0 if riding else 10.5, 0.05)
	cam.height = lerpf(cam.height, 3.0 if riding else 2.5, 0.05)
	if riding and hero.state == Hero3D.S.DEAD:
		chetak.target_speed = 0.0
