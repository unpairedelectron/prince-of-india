extends Node
## 3D preview checks + screenshots. usage: godot --path . res://tests/screens3d.tscn -- <out folder>
var out := "user://"
var results := []


func check(n: String, ok: bool, d := "") -> void:
	results.append(ok)
	print(("PASS  " if ok else "FAIL  ") + n + ("  (" + d + ")" if d != "" else ""))


func wait(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	Game.settings.touch_controls = "off"
	var lvl: Node = load("res://scenes/3d/fort3d.tscn").instantiate()
	add_child(lvl)
	await wait(1.5)
	var h: Hero3D = lvl.hero
	check("Hero spawned on the ground", h.is_on_floor(), str(h.global_position))
	check("Hero has 10 mocap animations", h._anim.get_animation_list().size() >= 10)
	shot("3d_01_start")
	# walk forward
	Input.action_press("move_up")
	await wait(1.5)
	Input.action_release("move_up")
	check("Hero walks/runs forward", h.global_position.z < 3.0, str(h.global_position))
	shot("3d_02_run")
	# fight a minion placed in front
	var f := Foe3D.new()
	f.archetype = "minion"
	lvl.add_child(f)
	f.global_position = h.global_position + h.forward() * 1.3
	await wait(0.3)
	Input.action_press("attack")
	await wait(0.05)
	Input.action_release("attack")
	await wait(1.0)
	check("Minion falls to a single blow", not f.alive())
	# soldier telegraph + hit
	var s := Foe3D.new()
	s.archetype = "soldier"
	lvl.add_child(s)
	s.global_position = h.global_position + h.forward() * 1.5
	await wait(2.5)
	shot("3d_03_fight")
	check("Soldier attacks and hurts the hero", h.hp < h.MAX_HP, "%.0f" % h.hp)
	# traps: put the hero in the corridor on the fire vent
	h.global_position = Vector3(-1.4, 0.2, -46)
	var hp0 := h.hp
	await wait(3.0)
	check("Fire vent hurts the hero", h.hp < hp0, "%.0f -> %.0f" % [hp0, h.hp])
	h.global_position = Vector3(0, 0.2, -58)
	lvl.cam.yaw = 0.0
	await wait(1.0)
	shot("3d_04_corridor")
	# rampart and boss
	h.revive(Vector3(0, 4.2, -95))
	await wait(1.5)
	check("Ramp/rampart walkable (hero stands at y~4)", absf(h.global_position.y - 4.0) < 0.6, str(h.global_position))
	shot("3d_05_rampart")
	h.revive(Vector3(0, 4.2, -128))
	await wait(2.0)
	shot("3d_06_boss")
	lvl.boss.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3.FORWARD, "source": h})
	await wait(5.0)
	check("Beating the captain completes the level", lvl._done)
	# --- 3D Arena
	lvl.queue_free()
	await wait(0.5)
	var ar: Arena3D = load("res://scenes/3d/arena3d.tscn").instantiate()
	add_child(ar)
	await wait(4.5)
	check("Arena: wave 1 spawns", ar.wave == 1 and ar.alive.size() >= 3, "wave %d, %d foes" % [ar.wave, ar.alive.size()])
	await wait(2.0)
	shot("3d_07_arena")
	for af in ar.alive.duplicate():
		af.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3.FORWARD, "source": ar.hero})
	await wait(5.0)
	check("Arena: clearing a wave brings the next", ar.wave == 2 and ar.defeats >= 3, "wave %d, defeats %d" % [ar.wave, ar.defeats])
	var c0 := int(Game.progress.coins)
	ar.hero.take_hit({"damage": 9999.0, "dir": Vector3.FORWARD, "source": null, "unblockable": true})
	await wait(3.0)
	check("Arena: defeat ends the run and pays Mohur", ar._over and int(Game.progress.coins) > c0, "%d -> %d" % [c0, int(Game.progress.coins)])
	shot("3d_08_arena_over")
	var passed := results.count(true)
	print("RESULT %d/%d passed" % [passed, results.size()])
	get_tree().quit(0 if passed == results.size() else 1)
