extends Node
## Kumbhalgarh: the ladders under the stones, the logs on the stairs, the gate
## opened from inside, the fort's guns, and the duel with the mace.
## Run: godot --headless --path . --fixed-fps 60 res://tests/kumbhalgarh_test.tscn
## (PART=climb|wall|gate|guns|duel runs one part.)

var _ok := 0
var _bad := 0
var lv: Kumbhalgarh


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open(at: String) -> void:
	for a in ["attack", "jump", "move_right", "move_up", "move_down", "block", "dodge"]:
		Input.action_release(a)
	if lv:
		lv.queue_free()
		await frames(3)
	Kumbhalgarh.start_at = at
	lv = load("res://scenes/side/kumbhalgarh.tscn").instantiate()
	add_child(lv)
	await frames(20)


func foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func put(x: float) -> void:
	lv.hero.global_position = Vector3(x, lv.y(x) + 0.05, 0)
	lv.hero.velocity = Vector3.ZERO


func ready_part(p: String) -> bool:
	return OS.get_environment("PART") in ["", p]


func _ready() -> void:
	if ready_part("climb"):
		await _climb()
	if ready_part("wall"):
		await _wall()
	if ready_part("gate"):
		await _gate()
	if ready_part("guns"):
		await _guns()
	if ready_part("duel"):
		await _duel()
	print("RESULT %d/%d passed" % [_ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)


## Follows a bone as it is drawn, after the hands and feet are placed.
func bone(model: Node, n: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.bone_name = n
	model.find_child("Skeleton3D", true, false).add_child(b)
	return b


var _lay := false
var _hands := false
var _first := true

func to_the_ladder() -> void:
	await open("climb")
	Input.action_press("move_right")
	_lay = lv._ropes.all(func(r): return absf(r[4].global_basis.y.normalized().y) < 0.1)
	await until(func(): return lv._phase == "ladders", 300)
	# each ladder must have a man's hands on it for as long as it is on its way up
	var alone := 0
	for i in 420:
		if lv._phase != "ladders" or lv._ladders_up():
			break
		for k in 3:
			var tip: float = lv._ropes[k][4].global_basis.y.normalized().y
			if tip > 0.35 and tip < 0.97:
				var man: Node3D = lv.hero if k == 1 else lv._ropes[k][1]
				if absf(man.global_position.x - lv._ropes[k][0].origin.x) > 5.4 or absf(man.global_position.z - lv._ropes[k][0].origin.z) > 1.6:
					alone += 1
		await get_tree().physics_frame
	_hands = alone == 0
	Input.action_release("move_right")
	await until(func(): return lv._phase == "climb", 500)


func _climb() -> void:
	await open("")
	await until(func(): return lv._phase == "foot", 500)
	check("Bhamashah leads, and they are fewer than the enemy", lv.band.leader != null and lv.band.leader.who == "bhama" and lv.band.men.size() <= 3 and lv._pending.size() + foes().size() > 40, "%d of ours" % lv.band.men.size())
	await until(func(): return foes().size() >= 1, 200)
	check("the first men stand watch", foes().size() >= 1 and foes()[0].watching)

	await to_the_ladder()
	var hero := lv.hero
	if _first:
		_first = false
		check("the ladders lay in the grass, and men raised them", _lay and _hands)
	check("three ladders stand against the wall", lv._ropes.all(func(r): return r[4].visible))
	check("he is on the ladder, with empty sword hand", lv.climbed < 0.6 and hero._model.find_children("*_weapon_*", "MeshInstance3D", true, false).all(func(m): return not m.visible))
	check("only the shield and the dodge are offered", lv.hud.climbing)
	lv._stone_t = 60.0
	Input.action_press("move_up")
	await frames(90)
	Input.action_release("move_up")
	check("pushing up climbs", lv.climbed > 1.8, "%.1f m" % lv.climbed)
	var was := lv.climbed
	await frames(40)
	check("letting go, he holds on", absf(lv.climbed - was) < 0.01)
	# the picture: hands and feet at the ladder, not in the air or in the stone
	var worst := -1.0
	var held := ["LeftHand", "RightHand", "LeftFoot", "RightFoot"].map(func(n): return bone(hero._model, n))
	await frames(6)
	for b: BoneAttachment3D in held:
		var p: Vector3 = lv.hold.ladder.affine_inverse() * b.global_position
		worst = maxf(worst, maxf(absf(p.x) - 0.28, absf(p.z - 0.10) - 0.16))
		b.queue_free()
	check("his hands and feet are on it", worst < 0.0, "%.2f m to spare" % -worst)
	check("two of his men climb beside him", [0, 2].all(func(k): return is_instance_valid(lv._ropes[k][1]) and lv._ropes[k][1].global_position.y > lv.y(Kumbhalgarh.LADDER_X) + 0.6))

	# a stone on the shield, then one on his head, then one that he swings away from
	var drop := func() -> void:
		lv._stones.clear()
		while lv._stones.is_empty() or absf(lv._stones[0][0].position.x - Kumbhalgarh.LADDER_X) > 0.8:
			for s in lv._stones:
				s[0].queue_free()
			lv._stones.clear()
			await lv._throw_stone()
	hero.hp = 100.0
	hero.stamina = 100.0
	Input.action_press("block")
	await frames(20)
	await drop.call()
	await until(func(): return lv._stones.is_empty() or lv._stones[0][3], 200)
	check("the shield catches a stone", hero.hp == 100.0 and hero.stamina < 100.0 and lv._slip <= 0.0)
	Input.action_release("block")
	await frames(60)
	hero._iframes = 0.0
	was = lv.climbed
	await drop.call()
	await until(func(): return hero.hp < 100.0, 200)
	await frames(20)
	check("without it the stone hurts, and he slips", hero.hp < 100.0 and hero.hp > 70.0 and lv.climbed < was, "%.0f left" % hero.hp)
	await frames(60)
	hero.hp = 100.0
	hero._iframes = 0.0
	await drop.call()
	await until(func(): return lv._stones[0][0].position.y < hero.global_position.y + 3.6, 200)
	Input.action_press("dodge")
	await frames(2)
	Input.action_release("dodge")
	await frames(45)
	check("swinging aside, it goes past him", hero.hp == 100.0)

	# he falls, and may try again
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(0, 0, 1), "unblockable": true})
	await until(func(): return hero.hp > 0.0 and hero.state != Hero3D.S.DEAD, 600)
	check("if he falls he starts again at the foot", hero.global_position.y < lv.y(Kumbhalgarh.LADDER_X) + 1.0 and lv._phase in ["foot", "ladders"] and lv.slips == 1, lv._phase)
	Input.action_press("move_right")
	await until(func(): return lv._phase == "climb", 700)
	Input.action_release("move_right")
	lv._stone_t = 60.0
	Input.action_press("move_up")
	var up := await until(func(): return lv._phase == "wall", 1200)
	Input.action_release("move_up")
	check("then up and over, onto the wall", up and hero.global_position.x > Kumbhalgarh.WALK.x and absf(hero.global_position.y - 16.0) < 0.3, "%.1f, %.1f" % [hero.global_position.x, hero.global_position.y])
	# the sword he wears, or one he has won
	var arms := ["_weapon_", "_tegha_", "_shamshir_", "_gurz_", "_tabar_"]
	var armed := arms.any(func(t): return hero._model.find_children("*" + t + "*", "MeshInstance3D", true, false).any(func(m): return m.visible))
	check("his sword is in his hand again, and his men are with him", (hero.with_bhala() or armed) and lv.band.men.all(func(w): return not w.carried and w.foot.x > Kumbhalgarh.WALK.x and absf(w.global_position.y - 16.0) < 0.4))
	check("nothing hangs on after the climb", not lv.hold.active and lv._stones.is_empty() and lv.stoners.is_empty() and not lv.hud.climbing)


func _wall() -> void:
	await open("wall")
	var hero := lv.hero
	lv.cinematic(false)
	var high := true
	for x in range(120, 268, 4):              # the floor is where the picture says it is
		put(float(x))
		await frames(4)
		high = high and hero.is_on_floor() and absf(hero.global_position.y - lv.y(float(x))) < 0.12
	check("firm footing all along the wall and its stairs", high)
	await open("wall")
	hero = lv.hero
	lv.cinematic(false)
	lv._pending.clear()
	for f in foes():
		f.queue_free()
	put(170.0)
	await until(func(): return lv.rollers.size() == 2, 100)
	check("two men at the head of the stairs roll burning logs", lv.rollers.size() == 2 and await until(func(): return lv._logs.size() > 0, 200))
	hero.hp = 100.0
	hero._iframes = 0.0
	await until(func(): hero.velocity.x = 0.0; return hero.hp < 100.0, 900)
	check("a log knocks a man who stands in its way", hero.hp < 100.0 and hero.hp > 70.0, "%.0f left" % hero.hp)
	for l in lv._logs:
		l[0].queue_free()
	lv._logs.clear()
	hero.hp = 100.0
	put(182.0)
	hero._iframes = 0.0
	await until(func(): return lv._logs.size() > 0, 300)
	await until(func(): return lv._logs.is_empty() or lv._logs[0][1] - hero.global_position.x < 2.3, 900)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await until(func(): return lv._logs.is_empty() or lv._logs[0][1] < hero.global_position.x - 1.5, 200)
	check("jumped, it rolls under him", hero.hp == 100.0)
	put(Kumbhalgarh.LOG_RUN.y - 5.0)
	await frames(5)
	check("reached, the two men draw their swords", lv.rollers.is_empty() and foes().size() + lv.band.in_fight() >= 2, "%d for him, %d for his men" % [foes().size(), lv.band.in_fight()])
	for f in foes():
		f.queue_free()
	Champion.dismiss(lv)
	put(250.0)
	await frames(10)
	Input.action_press("move_right")
	check("the tower door takes him down to the gate", await until(func(): return lv._phase == "yard", 900))
	Input.action_release("move_right")
	check("no log and no man of the wall is left over", lv._logs.is_empty() and foes().all(func(f): return f.global_position.x > 320.0))


func _gate() -> void:
	await open("gate")
	var hero := lv.hero
	await until(func(): return hero.input_enabled, 300)
	check("a guard holds the gate", lv._foes(Kumbhalgarh.YARD.x, Kumbhalgarh.YARD.y) >= 7)
	put(Kumbhalgarh.GATE_X)
	await frames(30)
	check("the gate cannot be opened while they stand", lv._phase == "yard")
	lv._pending = lv._pending.filter(func(p): return p[0] > Kumbhalgarh.YARD.y)
	for f in foes():
		f.queue_free()
	await until(func(): put(Kumbhalgarh.GATE_X); return lv._phase == "beam", 900)
	check("with the guard beaten he goes to the beam", lv._phase == "beam")
	await until(func(): return lv._phase == "elephant" and lv.mount_road.going, 1800)
	check("the garrison's elephant waits behind the gate", hero.mount == lv.mount_road.ele)
	await until(func(): preload("res://tests/elephant_road_test.gd").ride(lv); return lv._phase == "road", 7000)
	preload("res://tests/elephant_road_test.gd").let_go()
	check("the beam is off and the doors stand open", lv._beam.position.y < Kumbhalgarh.YARD_Y + 0.4 and absf(lv._leaves[0].rotation.y) > 1.5 and absf(lv._leaves[1].rotation.y) > 1.5)
	check("Amar Singh and his men are in", lv.band.men.any(func(w): return w.who == "amar") and lv.band.men.size() >= 6, str(lv.band.men.size()))
	await frames(200)
	check("nobody is left standing in the doorway or in a wall", lv.band.men.all(func(w): return w.foot.y > Kumbhalgarh.GATE_Z + 1.0))
	check("he can move again", hero.input_enabled and hero.is_physics_processing())


func _guns() -> void:
	await open("guns")
	var hero := lv.hero
	lv.cinematic(false)
	lv._pending.clear()
	hero.hp = 100.0
	put(420.0)
	lv._shot_t = 0.0
	hero._iframes = 0.0
	await until(func(): return hero.hp < 100.0, 200)
	check("standing still under the guns is a mistake", hero.hp < 100.0 and hero.hp > 70.0, "%.0f left" % hero.hp)
	await frames(120)
	hero.hp = 100.0
	put(420.0)
	lv._shot_t = 0.0
	await frames(30)
	Input.action_press("move_right")
	await frames(75)
	Input.action_release("move_right")
	check("walking out of the glow is enough", hero.hp == 100.0)
	lv._shot_t = 99.0
	put(Kumbhalgarh.GUN_X - 3.0)
	check("with nobody left at the guns, they take one", await until(func(): return lv._phase == "gun", 900))
	check("one button, and nothing else", lv.hud.only == ["attack"])
	lv._reload = 0.0
	lv._aim_t = 1.16                       # far too high
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(200)
	check("too high, it flies over", lv.shots == 1 and lv.struck == 0)
	for i in 3:
		await until(func(): return lv._reload <= 0.0 and lv._on_mark(lv._aim), 900)
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		await frames(120)
	check("three good shots bring the gate down", lv.struck == 3 and lv.shots == 4)
	await until(func(): return lv._phase == "charge", 400)
	check("the buttons come back, and the garrison comes out", lv.hud.only.is_empty() and lv._foes(Kumbhalgarh.PALACE_GATE - 6.0, Kumbhalgarh.ARENA.x) >= 5 and hero.is_physics_processing())
	check("the line of shot is gone", lv._dots.is_empty())


func _duel() -> void:
	WarPrizes.carry("talwar")
	Game.progress.arms_won = []
	Game.progress.side_done = {}
	await open("duel")
	var hero := lv.hero
	Input.action_press("move_right")
	check("Abdullah Khan comes out to fight", await until(func(): return lv._phase == "boss", 600))
	Input.action_release("move_right")
	hero.input_enabled = false
	var boss := lv.boss
	check("the duel is his alone", not lv.band.may_help and foes().size() == 1)
	check("he carries a mace", boss._model.find_children("*_gurz_*", "MeshInstance3D", true, false).any(func(m): return m.visible) or not Combat3D.arm_of(boss._model, "_weapon_").is_empty())
	# a caught blow costs more than a sword's
	boss.set_physics_process(false)
	var cost := func(w: float) -> float:
		hero.stamina = 100.0
		hero.state = Hero3D.S.BLOCK
		hero._block_t = 1.0
		hero.rotation.y = -PI * 0.5
		hero.global_position.x = boss.global_position.x - 1.5
		hero._iframes = 0.0
		hero.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "weight": w, "source": boss})
		return 100.0 - hero.stamina
	var sword: float = cost.call(1.0)
	var mace: float = cost.call(boss.weight)
	check("blocking the mace tires him more", mace > sword * 1.5 and mace < 40.0, "%.0f, a sword %.0f" % [mace, sword])
	hero.state = Hero3D.S.MOVE
	hero.hp = 100.0
	boss.set_physics_process(true)
	# his great blow finds only air
	var stuck := [false]
	boss.held_fast.connect(func(): stuck[0] = true)
	for i in 3600:
		hero.hp = 100.0
		hero.stamina = 100.0
		if boss.state == Foe3D.S.TELEGRAPH and boss._unblockable():
			hero._iframes = 0.6
			hero.global_position.x = boss.global_position.x - signf(boss.global_position.x - hero.global_position.x) * 4.6
		if stuck[0]:
			break
		await get_tree().physics_frame
	check("dodged, his great blow sticks in the stones", stuck[0] and boss.has_meta("held"))
	var hp := boss.hp
	await frames(50)
	check("and for a moment he is open", boss.has_meta("held") and boss._open)
	hero.global_position.x = boss.global_position.x - 1.5
	boss.take_hit({"damage": 30.0, "dir": Vector3(1, 0, 0), "source": hero})
	check("a cut lands", boss.hp <= hp - 25.0, "%.0f" % (hp - boss.hp))
	await until(func(): hero.hp = 100.0; return not boss.has_meta("held"), 200)
	check("then he pulls it free", not boss.has_meta("held") and absf(boss._model.position.x) < 0.001)
	boss.take_hit({"damage": boss.hp - 230.0, "heavy": true, "dir": Vector3(1, 0, 0)})
	await until(func(): hero.hp = 100.0; return lv._day > 0.8, 900)
	check("half beaten, the sun comes up on them", lv._day > 0.8)
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "unblockable": true})
	await until(func(): return hero.hp > 0.0 and hero.state != Hero3D.S.DEAD, 600)
	check("if Pratap falls the duel begins again, against all his strength", lv._phase == "boss" and boss.alive() and boss.hp >= boss.max_hp - 0.1 and hero.global_position.x > Kumbhalgarh.ARENA.x)
	await until(func(): hero.hp = 100.0; return boss.hold_off <= 0.0, 900)
	boss.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3(1, 0, 0)})
	await until(func(): return lv._done, 3600)
	check("the garrison is spared, to a man", lv.garrison.size() == 6 and lv.garrison.all(func(w): return is_instance_valid(w) and not w.fallen))
	check("the great lamp burns", lv._lamp_fire.size() == 2 and lv._lamp_fire[0].scale.x > 2.0)
	check("the fort is won, and the mace is his", lv._done and MewarCampaign.won("kumbhalgarh") and WarPrizes.owned("khan_gurz"))
	check("Attack +8, Force +16, Stamina +8, and nothing else", is_equal_approx(lv.hero._cut_k, 1.08) and is_equal_approx(lv.hero._force_k, 1.16) and is_equal_approx(lv.hero._tire_k, 0.92) and lv.hero._block_k == 1.0)
	check("then the road goes on", CampaignMap.just_won == "kumbhalgarh")
	lv.queue_free()
	await frames(3)
	check("the stone has its own colour again for the other chapters", FortKit.material().get_shader_parameter("tint") == Color.WHITE)
