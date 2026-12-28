extends Node3D
## A hoof that is down stays where it is; and a gate's leaf moves with its weight.

class Flat extends SideLevel:
	func _ready() -> void:
		pass

	func ground_at(_x: float, _z: float) -> float:
		return 0.0

var _ok := 0
var _bad := 0


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


## The farthest a hoof slid while it carried him, and how many times one came down.
func walk(m: Node3D, g: HorseGait, v: float, secs: float) -> Dictionary:
	var sk := g.get_skeleton()
	var from := {}
	var worst := 0.0
	var beats := [0]
	var order: Array[String] = []
	var count := func(_at, _front): beats[0] += 1
	g.trod.connect(count)
	var high := 0.0
	for i in int(secs * 60.0):
		m.position.x += v / 60.0
		g.step(1.0 / 60.0, v)
		await sk.skeleton_updated
		if i < 60:
			continue
		for l: String in HorseGait.LEGS:
			var at := sk.global_transform * sk.get_bone_global_pose(g._b[l][3]).origin
			var turn := g._turn(l)
			var d := HorseGait.duty(v)
			high = maxf(high, at.y)
			if turn > 0.04 and turn < d * 0.72 - 0.02:
				if not from.has(l):
					from[l] = at
				worst = maxf(worst, absf(at.x - (from[l] as Vector3).x))
			else:
				if from.has(l):
					order.append(l)
				from.erase(l)
	g.trod.disconnect(count)
	return {"slid": worst, "beats": beats[0], "high": high, "order": order}


func _ready() -> void:
	var m: Node3D = (load("res://assets/3d/chetak/chetak.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * Chetak.SCALE
	m.rotation.y = PI * 0.5
	add_child(m)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for a in ["walk", "gallop", "idle"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var g := HorseGait.onto(m)
	(m.find_child("Skeleton3D", true, false) as Skeleton3D).modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	await get_tree().physics_frame
	for t in [[1.2, "walk"], [2.1, "walk"], [4.0, "trot"], [6.4, "gallop"], [10.0, "gallop"]]:
		var r: Dictionary = await walk(m, g, t[0], 4.0)
		check("at %.1f m/s he goes at a %s" % t, g.gait_now() == t[1], g.gait_now())
		check("  and his hooves hold the ground", r.slid < 0.06, "slid %.3f m" % r.slid)
		check("  four beats to a stride", absf(r.beats - 4.0 * 4.0 * t[0] / HorseGait.stride(t[0])) <= 6.0, "%d" % r.beats)
		check("  and they are lifted, not dragged", r.high > 0.13, "%.2f" % r.high)
		if t[1] == "walk":
			var o: Array = r.order.slice(-4)
			check("  hind, fore, hind, fore", o.size() == 4 and o[0][0] != o[1][0] and o[1][0] != o[2][0], str(o))
	g.step(1.0 / 60.0, 0.0)
	for i in 40:
		g.step(1.0 / 60.0, 0.0)
	check("he stands: the clip has him again", g.weight == 0.0 and ap.current_animation == "idle")
	m.queue_free()
	await _doors()
	print("GAIT ok=%d bad=%d" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)


func _doors() -> void:
	var leaf := Node3D.new()
	add_child(leaf)
	var d := HeavyDoor.hang(leaf)
	d.jolt(-3.6)
	var far := 0.0
	for i in 60:
		await get_tree().physics_frame
		far = maxf(far, absf(leaf.position.z))
	check("struck, a barred leaf shakes and comes to rest", far > 0.03 and far < 0.2 and absf(leaf.position.z) < 0.004, "%.3f %.4f" % [far, leaf.position.z])
	d.swing(1.7, 5.0)
	var over := 0.0
	var back := false
	for i in 400:
		await get_tree().physics_frame
		over = maxf(over, leaf.rotation.y)
		back = back or over >= 1.7 and leaf.rotation.y < 1.69
		if d.mode == HeavyDoor.M.STILL:
			break
	check("free, it swings to its stop, and never through it", d.mode == HeavyDoor.M.STILL and over > 1.69 and over < 1.7001 and leaf.rotation.y > 1.4, "%.2f %.2f" % [over, leaf.rotation.y])
	check("  and comes back a little from the wall", back)
	var weak := Node3D.new()
	add_child(weak)
	var w := HeavyDoor.hang(weak, true)
	w.swing(-1.7, 0.5)
	for i in 900:
		await get_tree().physics_frame
		if w.mode == HeavyDoor.M.STILL:
			break
	check("one pushed too softly is still opened", weak.rotation.y < -1.6, "%.2f" % weak.rotation.y)
	var torn := Node3D.new()
	add_child(torn)
	var t := HeavyDoor.hang(torn)
	t.topple(1.0)
	var half := 0
	var n := 0
	while t.mode != HeavyDoor.M.STILL and n < 400:
		await get_tree().physics_frame
		n += 1
		if half == 0 and torn.rotation.x < -PI * 0.25:
			half = n
	check("off its hinge it goes over, slowly at first", torn.rotation.x < -1.4 and n > 30 and half > n * 0.35, "%d of %d" % [half, n])
