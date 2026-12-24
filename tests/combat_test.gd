extends "res://tests/bot_base.gd"
## New combat systems: minions, brutes, specials for all four heroes, takedowns,
## plunge attack, chakram, coins, weapons.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset_progress()
	Game.settings.touch_controls = "off"
	Game.settings.difficulty = "normal"
	for lvl in ["shivaji_1", "pratap_4", "lakshmibai_1", "lachit_1"]:
		await _hero_suite(lvl, lvl == "shivaji_1")
	await _weapon_suite()
	await _trap_suite()
	report()


func _open(lvl: String) -> void:
	if mission:
		mission.queue_free()
		await get_tree().process_frame
	Game.progress.current_mission = lvl
	mission = load(Game.MISSIONS[lvl]).instantiate()
	add_child(mission)
	p = mission.player
	await wait(2.6)
	for s in get_tree().get_nodes_in_group("imperial"):
		s.queue_free()
	await get_tree().process_frame
	p.global_position = Vector2(200, -2)
	p.facing = 1
	await wait(0.3)


func _spawn(type: String, dx: float) -> Soldier:
	var s := mission.spawn_soldier(Vector2(p.global_position.x + dx, p.global_position.y), type, "imperial", {"detect_range": 0.0})
	s.state = Soldier.S.IDLE
	return s


func _clear() -> void:
	for s in get_tree().get_nodes_in_group("imperial"):
		s.queue_free()
	await get_tree().process_frame
	p.health.restore_full()
	p.global_position = Vector2(200, -2)
	p.velocity = Vector2.ZERO
	p.facing = 1
	release_all()
	await wait(0.3)


func _hero_suite(lvl: String, full: bool) -> void:
	await _open(lvl)
	var kind: String = p.special_kind
	# special move: three swordsmen in reach
	var foes := [_spawn("sword", 70), _spawn("sword", 150), _spawn("sword", 230)]
	if kind == "whirl" or kind == "quake":
		foes[1].global_position.x = p.global_position.x + 110
		foes[2].global_position.x = p.global_position.x - 80
	var used := [false]
	p.special_used.connect(func(_k): used[0] = true)
	var hp0 := 0.0
	for f in foes:
		hp0 += f.health.current
	p.add_veer(100.0)
	await tap("special")
	await wait(1.4)
	var hp1 := 0.0
	var hit := 0
	for f in foes:
		hp1 += f.health.current
		if f.health.current < f.max_health:
			hit += 1
	check("%s special (%s) hits all three foes" % [lvl, kind], hit == 3, "%d hit, hp %.0f -> %.0f" % [hit, hp0, hp1])
	check("%s special fired and spent Veer" % lvl, used[0])
	if not full:
		return
	await _clear()
	# minion: one blow
	var m := _spawn("minion", 60)
	var c0 := int(Game.progress.coins)
	await tap("attack", 0.03)
	await wait(0.6)
	check("Minion falls to a single blow", m.state == Soldier.S.DEFEATED)
	check("Defeat earns Mohur coins", int(Game.progress.coins) > c0, "%d -> %d" % [c0, Game.progress.coins])
	check("Landing blows fills Veer", p.veer > 0.0, "%.0f" % p.veer)
	await _clear()
	# brute: unblockable, poise
	var b := _spawn("brute", 75)
	b.facing = -1
	await tap("attack", 0.03)
	await wait(0.4)
	check("Brute is not staggered by a light blow", b.state != Soldier.S.STAGGER and b.health.current < b.max_health, Soldier.S.keys()[b.state])
	press("block")
	await wait(0.2)
	b.target = p
	b._go(Soldier.S.TELEGRAPH)
	var hpp := p.health.current
	await wait(1.6)
	release("block")
	check("Brute's slam cannot be blocked", p.health.current < hpp, "%.0f -> %.0f" % [hpp, p.health.current])
	await _clear()
	# takedown
	var t := _spawn("sword", 60)
	t.facing = -1
	t.on_parried()
	await wait(0.05)
	check("Parried soldier can be finished", t.can_be_finished())
	await tap("attack", 0.03)
	await wait(0.3)
	check("Takedown defeats a staggered soldier at once", t.state == Soldier.S.DEFEATED)
	await _clear()
	# plunge
	var pl := _spawn("sword", 30)
	p.global_position.y -= 240.0
	p.velocity = Vector2.ZERO
	await wait(0.12)
	await tap("attack", 0.03)
	await wait(1.0)
	check("Plunge attack hits the foe below", pl.health.current < pl.max_health, "%.0f" % pl.health.current)
	await _clear()
	# chakram
	var ch := _spawn("archer", 300)
	var ammo: int = p.chakram_ammo
	await tap("throw")
	await wait(1.6)
	check("Chakram uses one ring", p.chakram_ammo == ammo - 1)
	check("Chakram hits a distant archer", ch.health.current < ch.max_health, "%.0f" % ch.health.current)
	check("Chakram comes back", p._chakram_out == null or not is_instance_valid(p._chakram_out))
	await _clear()
	# traps hurt enemies too
	var trap := SpikeTrap.new()
	trap.position = p.global_position + Vector2(400, 0)
	mission.add_child(trap)
	var vic := _spawn("sword", 400)
	await wait(3.0)
	check("Spear trap hurts soldiers too", vic.health.current < vic.max_health, "%.0f" % vic.health.current)
	trap.queue_free()


func _trap_suite() -> void:
	await _open("shivaji_1")
	var x := p.global_position.x
	# fire vent under the player
	var f := FireJet.new()
	f.position = Vector2(x, p.global_position.y)
	mission.add_child(f)
	var h := p.health.current
	await wait(f.period * 1.1)
	check("Fire vent burns a player standing on it", p.health.current < h, "%.0f -> %.0f" % [h, p.health.current])
	f.queue_free()
	await _clear()
	# pendulum
	var pb := PendulumBlade.new()
	pb.position = p.global_position
	mission.add_child(pb)
	h = p.health.current
	await wait(pb.period)
	check("Swinging blade hits a player standing under it", p.health.current < h)
	pb.queue_free()
	await _clear()
	# dart plate: step on it, darts fly from the launcher back across the plate
	var d := DartTrap.new()
	d.position = p.global_position + Vector2(120, 0)
	mission.add_child(d)
	h = p.health.current
	press("move_right")
	await wait(0.45)
	release("move_right")
	await wait(1.4)
	check("Dart plate fires and hits the player", p.health.current < h, "%.0f -> %.0f" % [h, p.health.current])
	d.queue_free()
	await _clear()
	# boulder: crushes a soldier in its path, then a player who stands still
	var b := BoulderChase.new()
	b.start_x = p.global_position.x - 20.0
	b.end_x = p.global_position.x + 3000.0
	b.floor_y = p.global_position.y
	mission.add_child(b)
	var victim := _spawn("sword", -300)
	var deaths := [0]
	p.defeated.connect(func(): deaths[0] += 1)
	await wait(3.5)
	check("Boulder crushes soldiers in its path", victim.state == Soldier.S.DEFEATED)
	check("Boulder crushes a player who does not run", p.health.is_dead() or deaths[0] > 0)
	b.queue_free()
	await wait(2.0)


func _weapon_suite() -> void:
	Game.progress.owned_weapons = ["talwar", "urumi", "agni_khanda"]
	Game.progress.weapon = "urumi"
	await _open("shivaji_1")
	var sz: Vector2 = (p.hitbox._cs.shape as RectangleShape2D).size
	check("Urumi lengthens reach", sz.x > 100.0, "%.0f" % sz.x)
	var far := _spawn("sword", 105)
	far.facing = 1   # back turned so it cannot block
	await tap("attack", 0.03)
	await wait(0.5)
	check("Urumi strikes a foe out of talwar reach", far.health.current < far.max_health, "%.0f" % far.health.current)
	Game.progress.weapon = "agni_khanda"
	await _open("shivaji_1")
	var burn := _spawn("armoured", 60)
	burn.facing = 1   # back turned: cannot block
	await tap("attack", 0.03)
	await wait(0.4)
	var h1 := burn.health.current
	await wait(1.2)
	check("Agni Khanda sets foes burning", burn.health.current < h1, "%.0f -> %.0f" % [h1, burn.health.current])
	Game.progress.weapon = "talwar"
