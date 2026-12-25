extends Node
## Their standard: while it flies the men around it guard better; when its
## bearer falls it comes down, they waver, and Pratap takes heart.
## Run: godot --headless --fixed-fps 60 res://tests/standard_test.tscn

var passed := 0
var total := 0
var lv: Dewair


func check(what: String, ok: bool, more := "") -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what + ("  (%s)" % more if more != "" else ""))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	Dewair.start_at = "yard"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 500:
		await get_tree().physics_frame
		if lv.hero and lv.hero.input_enabled:
			break
	lv._pending.clear()
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	await frames(3)
	var h := lv.hero
	var x := h.global_position.x + 7.0
	var man := lv.foe("alam", x, lv.y(x))
	var near := lv.foe("minion", x + 3.0, lv.y(x + 3.0))
	var spear := lv.foe("spear", x + 5.0, lv.y(x + 5.0))
	var far := lv.foe("minion", x + 24.0, lv.y(x + 24.0))
	for f: Foe3D in [man, near, spear, far]:
		f._cool = 99.0
		f.set_physics_process(false)
	var flag: WarStandard = man.get_meta("standard")
	check("the bearer is a soldier with the standard on his back", man.archetype == "soldier" and is_instance_valid(flag))
	await frames(40)
	check("it stands upright over him", absf(flag.global_position.x - man.global_position.x) < 0.6 and absf(flag.rotation.z) < 0.4, "%.2f" % flag.rotation.z)
	check("the men around it guard once more", near._guards() == 2 and spear._guards() == 2, "%d %d" % [near._guards(), spear._guards()])
	check("the one far off does not", far._guards() == 1)
	check("the player is told what it means", lv._standard_told and "STANDARD" in lv.hud._toast.text)
	h.veer = 10.0
	var hp := near.hp
	man.set_physics_process(true)
	near.set_physics_process(true)
	man.take_hit({"damage": 400.0, "dir": Vector3(1, 0, 0), "heavy": true})
	await frames(50)
	check("when he falls, the men near it waver", near.state == Foe3D.S.STAGGER, str(near.state))
	check("and guard as before", near._guards() == 1 and spear._guards() == 1)
	check("nobody is hurt by it", near.hp == hp)
	check("Pratap takes heart", h.veer >= 40.0, "%.0f" % h.veer)
	await frames(60)
	check("the standard lies on the ground", absf(absf(flag.rotation.z) - PI * 0.5) < 0.1 and absf(flag.global_position.y - lv.ground_at(flag.global_position.x + 1.5, flag.global_position.z)) < 0.25, "%.2f over the ground" % (flag.global_position.y - lv.ground_at(flag.global_position.x + 1.5, flag.global_position.z)))
	check("it is counted", lv.standards == 1)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
