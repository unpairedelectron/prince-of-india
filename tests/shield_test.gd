extends Node
## The dhal does the shielding: it is between him and the enemy, he can walk
## behind it, lifts it over his head under falling arrows, and arrows that stick
## in it do not stay. Without a shield the sword still has to do it.
## Run: godot --headless --path . --fixed-fps 60 res://tests/shield_test.tscn

var _ok := 0
var _bad := 0
var lv: SideLevel
var h: Hero3D


func check(what: String, good: bool, note := "") -> void:
	_ok += int(good)
	_bad += int(not good)
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Where the middle of his left forearm is, as seen from his feet. Read while
## the pose is being made: afterwards the skeleton gives back the clip's own.
var _arm := Vector3.ZERO

func arm() -> Vector3:
	return _arm


func _look() -> void:
	var sk := h.dhal.get_skeleton()
	var a := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftForeArm"))).origin
	var b := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand"))).origin
	_arm = (a + b) * 0.5 - h.global_position


func _ready() -> void:
	Game.progress["side_done"] = {}
	Game.settings["difficulty"] = "normal"
	Haldighati.start_at = "duel"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	h = lv.hero
	for i in 2400:
		await get_tree().physics_frame
		h.hp = 100.0
		if i % 40 < 20:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		if lv.get("_phase") == "boss" and h.input_enabled:
			break
	Input.action_release("move_right")
	var boss: Foe3D = lv.get("boss")
	check("the duel is there", is_instance_valid(boss))
	await frames(120)
	boss.set_physics_process(false)
	boss.global_position.x = h.global_position.x + 1.9
	await frames(5)

	check("he carries a dhal", h._shielded())
	h.dhal.modification_processed.connect(_look)
	check("at rest it hangs at his side", not h.dhal.raised)
	Input.action_press("block")
	await frames(30)
	var d := signf(h.forward().x)
	check("BLOCK raises it", h.state == Hero3D.S.BLOCK and h.dhal.raised and h.dhal.k > 0.9)
	check("in front of his chest, toward the enemy", arm().x * d > 0.2 and arm().y > 1.0 and arm().y < 1.65, str(arm()))
	check("it is not the sword that blocks", h._anim.current_animation != "block")
	h.stamina = h.MAX_ST
	var hp := h.hp
	var r := h.take_hit({"damage": 8.0, "dir": Vector3(-d, 0, 0), "source": boss})
	check("a blow is stopped by it", r == "blocked" and h.hp >= hp - 2.0, "%s %.1f" % [r, hp - h.hp])
	check("and the sword still waits behind", h._anim.current_animation != "block")

	boss.global_position.x = h.global_position.x + 9.0
	await frames(30)
	var x := h.global_position.x
	Input.action_press("move_right")
	await frames(60)
	var way := h.global_position.x - x
	check("he walks on behind it, slowly", h.state == Hero3D.S.BLOCK and way > 0.8 and way < 2.2, "%.2f m" % way)
	Input.action_release("move_right")
	await frames(10)

	h.stamina = h.MAX_ST
	Projectile3D.fire(lv, "arrow", h.global_position + Vector3(4, 1.35, 0), Vector3(-20, 0.6, 0), 4.0, boss)
	await frames(20)
	check("an arrow sticks in it", Projectile3D._lodged.size() == 1, str(Projectile3D._lodged.size()))
	await frames(130)
	check("and does not stay there", not Projectile3D._lodged.any(func(p): return is_instance_valid(p)))

	h.stamina = h.MAX_ST
	hp = h.hp
	ArrowRain.on(lv, h.global_position, boss, 8.0)
	var high := 0.0
	for i in 110:
		await get_tree().physics_frame
		high = maxf(high, arm().y)
	check("under falling arrows it goes over his head", high > 1.6, "%.2f" % high)
	check("and nothing gets through", h.hp >= hp - 3.0, "%.1f" % (hp - h.hp))

	Input.action_release("block")
	await frames(40)
	check("let go, it comes down", not h.dhal.raised and h.dhal.k < 0.1)

	# the commander: behind his own shield too, unless he has thrown it away
	check("the commander has one", boss.dhal != null and boss.dhal.there())
	boss.ward()
	check("and wards with it", boss._anim.current_animation == "guard")
	boss.dhal.queue_free()
	boss.dhal = null
	boss.ward()
	check("without it, his sword has to do", boss._anim.current_animation == "block")
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)
