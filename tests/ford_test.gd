extends Node
## Chavand's bow above the ford (FordBow). PART=good, poor or idle runs one part.
## Run: godot --headless --path . --fixed-fps 60 res://tests/ford_test.tscn

var _ok := 0
var _bad := 0
var lv: Chavand


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func open() -> void:
	Chavand.start_at = "ford"
	Game.progress["hand"] = "bhala"
	lv = load("res://scenes/side/chavand.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.ford.going, 1200)


static func let_go() -> void:
	for a in ["attack", "block", "jump", "move_left", "move_right", "dodge"]:
		Input.action_release(a)


## A player's thumb: down when somebody comes, up a little after the mark turns
## gold (a hand needs a fifth of a second for that). A poor one lets go anywhere.
static func shoot(level: Chavand, good := true) -> void:
	var f := level.ford
	if not f.going:
		let_go()
		return
	if f.held < 0.0:
		f.set_meta("gold", 0)
		if f._rest <= 0.0 and not f._was_down and f._men.any(func(m): return m[0].foot.x < FordBow.STAND + FordBow.FAR and m[6] > 0):
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		return
	if not good:
		if f.held > 0.4 + float(f.shot % 5) * 0.2:
			Input.action_release("attack")
		return
	if not f.aim_at(FordBow.STAND + f.reach + 1.0 * (1.0 if fmod(f.held / FordBow.BEND, 2.0) < 1.0 else -1.0)).is_empty() or f.get_meta("gold", 0) > 0:
		f.set_meta("gold", int(f.get_meta("gold", 0)) + 1)
	if f.get_meta("gold", 0) > 5:
		Input.action_release("attack")


func _ready() -> void:
	var part := OS.get_environment("PART")
	if part in ["", "good"]:
		await _good()
	if part in ["", "poor"]:
		await _poor()
	if part in ["", "idle"]:
		await _idle()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)


func _done_with() -> void:
	let_go()
	lv.queue_free()
	await frames(3)


func _good() -> void:
	await open()
	var f := lv.ford
	var hero := lv.hero
	check("Pratap stands on the rock with a bow, his sword put away", absf(hero.global_position.y - FordBow.LEDGE) < 0.2 and is_instance_valid(f._bow) and not (hero._blade.mesh as Node3D).visible)
	var t := 0
	var far := 0.0
	while f.going and t < 9000:
		shoot(lv)
		await get_tree().physics_frame
		t += 1
		far = maxf(far, f.reach)
	let_go()
	print("  %.0f s, shots %d, struck %d, heaps %d, burning %d, hp %.0f, reach %.1f" % [t / 60.0, f.shot, f.struck, f.lit, f.burning, hero.hp, far])
	check("it lasts, and ends", not f.going and t / 60.0 > 40.0 and t / 60.0 < 110.0, "%.0f s" % (t / 60.0))
	check("a good hand keeps nearly every house", f.burning <= 1, str(f.burning))
	check("and most arrows find a man", f.struck >= 11 and f.struck * 2 > f.shot, "%d of %d" % [f.struck, f.shot])
	check("then the road to the camp, in the morning light", await until(func(): return lv._phase == "camp" and hero.input_enabled, 900) and absf(hero.global_position.x - 501.0) < 2.0, "%.1f" % hero.global_position.x)
	check("with his spear in his hands again, and rested", hero.with_bhala() and hero.spear.spear.visible and hero.hp == hero.MAX_HP and lv.hud.only.is_empty())
	var x := hero.global_position.x
	Input.action_press("move_right")
	await frames(40)
	let_go()
	check("he can walk, and his men come along", hero.global_position.x > x + 1.5 and lv.band.following)
	await frames(60)
	check("nobody and no arrow is left at the ford", lv.find_children("*", "", false, false).filter(func(n): return (n is Warrior or n is Projectile3D) and n.global_position.x > 1050.0 and not n.is_queued_for_deletion()).is_empty())
	check("the camp waits as before", lv._foes().size() + lv._pending.size() == 17, str(lv._foes().size() + lv._pending.size()))
	await _done_with()


## Lets go of the string anywhere.
func _poor() -> void:
	await open()
	var f := lv.ford
	f._light(1)
	check("a heap can burn once", f.lit == 1)
	f._light(1)
	check("and only once", f.lit == 1)
	var t := 0
	while f.going and t < 9000:
		shoot(lv, false)
		await get_tree().physics_frame
		t += 1
	check("whoever cannot aim still gets on", not f.going, "%.0f s, burning %d, struck %d of %d" % [t / 60.0, f.burning, f.struck, f.shot])
	await _done_with()


func _idle() -> void:
	await open()
	var f := lv.ford
	var t := 0
	while f.going and t < 9000:
		await get_tree().physics_frame
		t += 1
	check("whoever does nothing gets on too", not f.going and lv.hero.hp > 0.0, "%.0f s, hp %.0f" % [t / 60.0, lv.hero.hp])
	check("and it costs houses, but not the last", f.burning >= 3 and f.burning < FordBow.HOUSES.size(), str(f.burning))
	await _done_with()
