extends Node
## An archer holds his bow: in his fist whatever he is doing, the string in his
## other hand when he draws, and nothing left hanging when he is struck or falls.
## Run: godot --headless --path . --fixed-fps 60 res://tests/bow_test.tscn

var _ok := 0
var _bad := 0


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## The hand as it is drawn, after the bow has moved the arms.
func hand(model: Node, bone: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.bone_name = bone
	model.find_child("Skeleton3D", true, false).add_child(b)
	return b


func _ready() -> void:
	Haldighati.start_at = "duel"
	var lv: Haldighati = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await frames(60)
	var hero := lv.hero
	hero.input_enabled = false

	var w := Warrior.enlist(lv, "bhil", Vector2(hero.global_position.x + 2.0, -3.0))
	for v in w.find_children("*", "VisibleOnScreenEnabler3D", true, false):
		v.free()                                     # without a screen he would never move
	w._model.process_mode = Node.PROCESS_MODE_INHERIT
	var l := hand(w._model, "LeftFingerBase")
	var r := hand(w._model, "RightFingerBase")
	var far := 0.0
	for clip in ["idle", "walk", "run", "jog"]:
		w.play(clip)
		w.rest = clip
		for i in 40:
			await get_tree().physics_frame
			if i > 10:
				far = maxf(far, w._hold.bow.global_position.distance_to(l.global_position))
	check("standing, walking or running, the bow is in his fist", far < 0.09, "%.3f m at most" % far)
	w.rest = "idle"
	w.bend(w.global_position + Vector3(10, 1.4, 0), 0.5)
	w._holding = 3.0
	await frames(50)
	var bow := w._hold.bow
	var nock := w._hold._arrow.global_transform * Vector3(0, 0, 0.40)
	check("drawn: the bow arm holds it out toward the mark", bow.global_position.x - w.global_position.x > 0.5 and bow.global_position.distance_to(l.global_position) < 0.09, "%.2f m out" % (bow.global_position.x - w.global_position.x))
	check("the string is back at his cheek, in the other hand", nock.distance_to(r.global_position) < 0.14 and bow.global_position.distance_to(nock) > 0.4, "hand %.2f m off, drawn %.2f m" % [nock.distance_to(r.global_position), bow.global_position.distance_to(nock)])
	check("the arrow on it points at the mark", w._hold._arrow.visible and (-w._hold._arrow.global_transform.basis.z.normalized()).x > 0.97, "%.1f degrees off" % rad_to_deg(acos((-w._hold._arrow.global_transform.basis.z.normalized()).x)))
	check("the arrow will leave from where the bow is", w.bow_at().distance_to(bow.global_position) < 0.2, "%.2f m" % w.bow_at().distance_to(bow.global_position))
	w._hold.loose()
	await frames(2)
	check("loosed: no second arrow on the string", not w._hold._arrow.visible)
	await frames(60)
	check("and his arms come down", w._hold.draw == 0.0)

	# --- an enemy archer, struck while he aims
	lv.boss.set_physics_process(false)
	var f := Foe3D.new()
	f.archetype = "archer"
	f.quiet = true
	f.model_path = "res://assets/3d/cast/paidal.glb"
	lv.add_child(f)
	f.global_position = Vector3(hero.global_position.x + 8.0, 0.2, 0)
	var aimed := false
	for i in 400:
		await get_tree().physics_frame
		if f.state == Foe3D.S.TELEGRAPH and f._hold.draw > 0.9:
			aimed = true
			break
	check("he draws before he shoots", aimed)
	var shots: int = f.shots
	f.take_hit({"damage": 5.0, "dir": Vector3(1, 0, 0), "source": hero})
	await frames(3)
	check("struck while he aims, the arrow is off the string", not f._hold._arrow.visible and f.shots == shots)
	f._cool = 0.0
	for i in 500:
		await get_tree().physics_frame
		if f.shots > shots:
			break
	check("and he can shoot again", f.shots > shots)
	var prop := f._prop
	f.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "source": hero})
	await frames(50)
	check("killed, his bow falls to the ground", is_instance_valid(prop) and prop.global_position.y - f.global_position.y < 0.3, "%.2f m up" % (prop.global_position.y - f.global_position.y))
	await frames(400)
	check("and is cleared away", not is_instance_valid(prop))
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
