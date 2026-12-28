extends Node
## A leap that falls a hand's breadth short: he has the edge, and pulls himself up.
## Whoever runs off without a leap still falls.

var _ok := 0
var _bad := 0
var lv: Udaipur
var h: Hero3D


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func let_go() -> void:
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)


## Runs at the gap [a, b] and jumps `early` before its near edge (nothing: no jump).
## Returns what became of him.
func leap(a: float, b: float, early: float) -> Dictionary:
	let_go()
	var to := signf(b - a)
	var x := a - to * 6.0
	h.global_position = Vector3(x, lv.y(x) + 0.05, 0)
	h.velocity = Vector3.ZERO
	h._go(Hero3D.S.MOVE)
	h.rotation.y = -PI * 0.5 * to
	lv._safe = x
	var was := {"caught": lv.caught, "falls": lv.falls, "hp": h.hp}
	await ticks(20)
	Input.action_press("move_right" if to > 0.0 else "move_left")
	var hung := 0.0
	var lowest := 0.0
	var jumped := early < 0.0
	for i in 260:
		if not jumped and (a - h.global_position.x) * to < early:
			jumped = true
			Input.action_press("jump")
		await ticks(1)
		if jumped and i % 4 == 0:
			Input.action_release("jump")
		if is_instance_valid(lv._grip):
			hung += 1.0 / 60.0
			lowest = minf(lowest, h.global_position.y - lv.y(b))
		if (h.global_position.x - b) * to > 1.2 and h.is_on_floor():
			break
		if lv.falls > was.falls:
			break
	let_go()
	var r := {"caught": lv.caught - was.caught, "falls": lv.falls - was.falls, "over": (h.global_position.x - b) * to > 0.3 and h.is_on_floor(), "hung": hung, "low": lowest, "hurt": was.hp - h.hp}
	if lv._wet:
		while lv._wet:
			await ticks(1)
	return r


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Udaipur.start_at = "roofs"
	lv = load("res://scenes/side/udaipur.tscn").instantiate()
	add_child(lv)
	h = lv.hero
	await ticks(200)
	lv.cinematic(false)
	lv._pending.clear()
	lv._triggers.clear()
	lv.band.following = false
	lv._phase = "photo"
	h.input_enabled = true
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	h.hp = h.MAX_HP

	var r := await leap(510.7, 513.1, 0.6)
	check("a good leap needs no hands", r.over and r.caught == 0 and r.falls == 0, str(r))
	r = await leap(510.7, 513.1, 1.9)
	check("too early: he catches the far edge", r.caught == 1 and r.falls == 0, str(r))
	check("hangs there with all his length", r.low < -1.8 and r.hung > 0.5 and r.hung < 1.2, str(r))
	check("and stands on the other roof, unhurt, and runs on", r.over and r.hurt == 0.0 and h.is_physics_processing(), str(r))
	print("early leap: ", r)
	check("nothing is left of it", h.find_child("LedgeCatch", true, false) == null and h._iframes < 1.0)
	await ticks(30)
	r = await leap(542.0, 539.6, 1.9)
	check("the same the other way", r.caught == 1 and r.falls == 0 and r.over, str(r))
	r = await leap(510.7, 513.1, -1.0)
	check("without a leap he falls", r.caught == 0 and r.falls == 1, str(r))
	r = await leap(23.77, 26.33, 1.95)
	check("from boat to boat as well, and not so deep: there is water", r.caught == 1 and r.falls == 0 and r.over and r.low > -1.4, str(r))
	Udaipur.start_at = ""
	print("%s ledge: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)
