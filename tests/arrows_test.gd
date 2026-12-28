extends Node
## Arrows do not travel with a man who goes on fighting.
## Run: godot --headless --path . --fixed-fps 60 res://tests/arrows_test.tscn

var passed := 0
var total := 0
var lv: Dewair
const X := 69.0


func check(what: String, ok: bool, note := "") -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func in_him(who: Node) -> int:
	return who.find_children("*", "", true, false).filter(func(n): return n is Projectile3D).size()


func man(arch: String, dx: float, life := 500.0) -> Foe3D:
	var f := lv.foe(arch, X + dx, lv.y(X + dx), -1.0)
	f.hp = life
	f.max_hp = life
	f._cool = 99.0
	return f


func shoot(at: Node3D, dmg := 9.0) -> void:
	Projectile3D.fire(lv, "arrow", at.global_position + Vector3(-5, 1.3, 0), Vector3(26, 0, 0), dmg, null).friendly = true


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Dewair.start_at = "duel"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await frames(5)
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	lv.set_process(false)
	lv.hero.set_physics_process(false)
	lv.hero.global_position = Vector3(X - 12, lv.y(X - 12), 0)
	await frames(5)
	for arch in ["soldier", "captain"]:
		var f := man(arch, 0.0)
		await frames(10)
		shoot(f)
		var with_it := 0
		var after := 0
		for i in 150:
			await get_tree().physics_frame
			if in_him(f) > 0:
				with_it += 1
				after = i
		check("%s: an arrow that does not fell him is seen, and is out of him within a second" % arch, with_it > 6 and with_it < 60, "%.1f s" % (with_it / 60.0))
		# our bowmen keep on shooting
		with_it = 0
		var most := 0
		for i in 600:
			if i % 90 == 0:
				shoot(f)
			await get_tree().physics_frame
			var n := in_him(f)
			with_it += int(n > 0)
			most = maxi(most, n)
		check("%s: under steady fire he does not go about with arrows in him" % arch, with_it < 360 and most <= 1, "%.0f%% of the time, %d at once" % [with_it / 6.0, most])
		f.queue_free()
		await frames(3)
	var low := man("soldier", 0.0, 5.0)
	await frames(10)
	shoot(low)
	await frames(45)
	check("a man it fells goes down with it", low.state == Foe3D.S.DEAD and in_him(low) == 1)
	await frames(240)
	check("and it is gone afterwards", not is_instance_valid(low) or in_him(low) == 0)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit(0 if passed == total else 1)
