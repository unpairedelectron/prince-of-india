extends Node
## The spearman: he keeps his distance, outreaches the sword, and loses the
## shaft to a heavy cut or a parry. Run: godot --headless --fixed-fps 60 res://tests/spear_test.tscn

var passed := 0
var total := 0
var lv: Dewair


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func clear() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.remove_from_group("foe3d")
		f.queue_free()
	await frames(4)


func fresh(dx: float) -> Foe3D:
	await clear()
	lv.hero.hp = 100.0
	lv.hero.stamina = 100.0
	lv.hero._iframes = 0.0
	lv.hero.state = Hero3D.S.MOVE
	lv.hero.global_position = Vector3(69.0, lv.y(69.0) + 0.1, 0)
	lv.hero.rotation.y = -PI * 0.5
	var f := lv.foe("spear", 69.0 + dx, lv.y(69.0 + dx))
	await frames(2)
	f._cool = 99.0
	return f


func gap(f: Foe3D) -> float:
	return f.global_position.x - lv.hero.global_position.x


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 500:
		await get_tree().physics_frame
		if lv.hero.input_enabled and lv._phase == "road":
			break
	lv._pending.clear()
	lv.band.may_help = false
	var h := lv.hero
	h.input_enabled = false

	var f := await fresh(7.0)
	check("he comes with a spear, his sword out of sight", f.lance != null and not (f._blade.mesh as MeshInstance3D).visible)
	await frames(200)
	check("he stops where the point reaches, not nearer (%.2f m)" % gap(f), gap(f) > 1.9 and gap(f) < 2.75)
	check("and the hint is given once", lv._spear_told)
	h.global_position.x = f.global_position.x - 1.2
	await frames(60)
	check("he gives ground to a man who gets past it (%.2f m)" % gap(f), gap(f) > 1.8)

	f = await fresh(2.4)
	f._cool = 0.0
	f._choose_attack()
	var steps := 0
	while f.state == Foe3D.S.TELEGRAPH and steps < 200:
		steps += 1
		await get_tree().physics_frame
	check("the thrust shows itself long enough (%.2f s)" % (steps / 60.0), steps > 36)
	await frames(20)
	check("and lands from where no sword reaches (%.0f left, %.2f m)" % [h.hp, gap(f)], h.hp < 100.0 and h.hp > 80.0)

	f = await fresh(1.9)
	f._go(Foe3D.S.CHASE)
	var said := f.take_hit({"damage": 20.0, "heavy": true, "source": h, "dir": Vector3.RIGHT})
	check("a heavy cut goes through the shaft (%s)" % said, f.lance == null and f.archetype == "soldier" and (f._blade.mesh as MeshInstance3D).visible)
	f._cool = 0.0
	await frames(5)
	for i in 400:
		await get_tree().physics_frame
		if f.state == Foe3D.S.TELEGRAPH:
			break
	check("then he fights on with his sword", f.state == Foe3D.S.TELEGRAPH and f._cut != "thrust")

	f = await fresh(2.2)
	f._cool = 0.0
	f._choose_attack()
	await frames(10)
	var hp := f.hp
	said = f.take_hit({"damage": 12.0, "source": h, "dir": Vector3.RIGHT})
	check("a light cut does not stop a thrust on its way (%s)" % said, said == "guarded" and f.hp == hp and f.lance != null)
	f.on_parried()
	check("a parry does, and breaks the spear", f.state == Foe3D.S.STAGGER and f.lance == null)

	f = await fresh(1.8)
	f.take_hit({"damage": 12.0, "source": h, "dir": Vector3.RIGHT})
	f._go(Foe3D.S.RECOVER)
	hp = f.hp
	f._pressure = 5
	f.take_hit({"damage": 12.0, "source": h, "dir": Vector3.RIGHT})
	check("between thrusts he can be cut", f.hp < hp)

	f = await fresh(2.0)
	f._pressure = 5
	f.take_hit({"damage": 999.0, "source": h, "dir": Vector3.RIGHT})
	await frames(40)
	check("he falls, and the spear out of his hands with him", f.state == Foe3D.S.DEAD and f.lance == null)
	await frames(420)
	var left := lv.get_children().filter(func(n): return n is Node3D and n.get_child_count() == 1 and n.get_child(0) is MeshInstance3D and (n.get_child(0) as MeshInstance3D).mesh == Bhala.model())
	check("nothing of it stays behind (%d)" % left.size(), left.is_empty())
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
