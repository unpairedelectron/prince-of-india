extends Node
## Udaipur's chase over the roofs (RoofChase). PART=good, slow or fall runs one part.
## Run: godot --headless --path . --fixed-fps 60 res://tests/chase_test.tscn

var _ok := 0
var _bad := 0
var lv: Udaipur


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
	Udaipur.start_at = "chase"
	lv = load("res://scenes/side/udaipur.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.chase.going, 1200)


static func let_go() -> void:
	for a in ["attack", "block", "jump", "move_left", "move_right", "dodge"]:
		Input.action_release(a)


## A player's thumbs. `good` does what the prompts say, otherwise he only runs and jumps.
static func run(level: Udaipur, good := true) -> void:
	let_go()
	var c := level.chase
	var hero := level.hero
	if not c.going or level._wet:
		return
	var hx := hero.global_position.x
	var fr := Engine.get_physics_frames()
	var f := hero._nearest_foe(2.4)
	if f and f.global_position.x > hx - 0.5:
		if fr % 8 == 0:
			Input.action_press("attack")
		return
	Input.action_press("move_right")
	if c._cornered > 0.0:
		if c.man.foot.x - hx < 2.3:
			Input.action_release("move_right")
			if fr % 9 == 0:
				Input.action_press("attack")
		return
	for g: Vector2 in Udaipur.FIRM:
		if g.y > hx and g.y - hx < 0.55 and fr % 3 == 0:
			Input.action_press("jump")
	if not good:
		return
	for w: float in RoofChase.WASHING:
		if not c._passed.has(w) and w - hx > 0.0 and w - hx < 2.7 and fr % 9 == 0:
			Input.action_press("attack")
	for a: float in RoofChase.LOW:
		var gap := a - RoofChase.HALF - hx
		if not c._passed.has(a) and gap > 0.0 and gap < 0.9 and fr % 3 == 0:
			Input.action_press("dodge")


func _ready() -> void:
	var part := OS.get_environment("PART")
	if part in ["", "good"]:
		await _good()
	if part in ["", "slow"]:
		await _slow()
	if part in ["", "fall"]:
		await _fall()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)


func _done_with() -> void:
	let_go()
	lv.queue_free()
	await frames(3)


func _good() -> void:
	await open()
	var c := lv.chase
	var hero := lv.hero
	check("he stands on the first roof, the man ahead of him", absf(hero.global_position.x - RoofChase.START) < 0.6 and c.man.foot.x > hero.global_position.x + 5.0)
	var t := 0
	var near := 99.0
	var far := 0.0
	var log_ := []
	while c.going and t < 9000:
		run(lv)
		await get_tree().physics_frame
		t += 1
		if c._cornered == 0.0 and is_instance_valid(c.man):
			var lead := c.man.foot.x - hero.global_position.x
			near = minf(near, lead)
			far = maxf(far, lead)
			if t % 180 == 0:
				log_.append("%.0f" % lead)
	let_go()
	print("  %.0f s, washing %s, awnings %s, fires %d, wet falls %d, hp %.0f, lead %.1f to %.1f %s" % [t / 60.0, [c.cleared.wash, c.hurts.wash], [c.cleared.low, c.hurts.low], c.burning, lv.falls, hero.hp, near, far, log_])
	check("he catches the man on the last roof", c.done and hero.global_position.x > 677.0)
	check("it is a chase and not a moment", t / 60.0 > 38.0 and t / 60.0 < 100.0, "%.0f s" % (t / 60.0))
	check("good hands let no more than one roof burn", c.burning <= 1, str(c.burning))
	check("the man is always in sight and never in reach", near > 1.5 and far < 18.0, "%.1f to %.1f m" % [near, far])
	check("he is back in the court, and the way to the lake is open", await until(func(): return lv._phase == "through" and hero.input_enabled, 900) and hero.global_position.x < Udaipur.COURT.y and hero.global_position.x > Udaipur.COURT.x)
	check("the shore stands where it stood", lv._shore.position.x == 0.0 and is_instance_valid(lv.boss) and lv.band.following)
	await _done_with()


## He runs and jumps, and heeds nothing else.
func _slow() -> void:
	await open()
	var c := lv.chase
	var t := 0
	while c.going and t < 12000:
		run(lv, false)
		await get_tree().physics_frame
		t += 1
	check("whoever only runs and jumps still gets there", c.done, "%.0f s, fires %d, falls %d, hurts %s" % [t / 60.0, c.burning, c.falls, c.hurts])
	check("and it costs roofs", c.burning >= 2, str(c.burning))
	await _done_with()


func _fall() -> void:
	await open()
	var c := lv.chase
	var hero := lv.hero
	await frames(60 * 12)
	check("if Pratap stands still the man waits for him", not c.man.moving() and c.man.foot.x - hero.global_position.x < 22.0, "%.1f m" % (c.man.foot.x - hero.global_position.x))
	hero.global_position = Vector3(532.0, lv.y(532.0) + 0.1, 0)
	c.man.foot.x = 541.0
	await frames(20)
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	await until(func(): return hero.state != Hero3D.S.DEAD and hero.hp > 0.0, 600)
	await frames(5)
	check("after a fall he goes on from a roof he has reached", absf(hero.global_position.x - 527.0) < 1.0 and hero.is_on_floor(), "%.1f" % hero.global_position.x)
	check("and the man is a little ahead, on firm ground", c.going and c.man.foot.x - hero.global_position.x > 5.0 and c.man.foot.x - hero.global_position.x < 12.0)
	check("the washing hangs there again", not c._passed.has(528.8))
	hero.global_position = Vector3(549.4, lv.y(549.4) + 0.1, 0)
	Input.action_press("move_right")
	check("if he misses a jump he drops between the houses", await until(func(): return lv._wet, 200))
	let_go()
	await until(func(): return not lv._wet, 300)
	check("and is helped up again on the same roof", hero.global_position.x > 541.0 and hero.global_position.x < 550.0 and hero.hp > 70.0, "%.1f" % hero.global_position.x)
	hero.global_position = Vector3(684.0, lv.y(684.0) + 0.1, 0)
	c.man.foot.x = 686.0
	await frames(5)
	check("a man with nowhere to run stands", await until(func(): return c._cornered > 0.0, 400))
	check("and whoever does not strike still gets the torch", await until(func(): return c.done, 1200))
	await _done_with()
