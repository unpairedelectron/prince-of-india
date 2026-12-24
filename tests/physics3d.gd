extends Node
## 3D combat physics checks. usage: godot --path . res://tests/physics3d.tscn -- <out folder>
var out := "user://"
var results := []
var ar: Arena3D
var h: Hero3D


func check(n: String, ok: bool, d := "") -> void:
	results.append(ok)
	print(("PASS  " if ok else "FAIL  ") + n + ("  (" + d + ")" if d != "" else ""))


func wait(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)


func _clear_foes() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	await wait(0.1)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	Game.settings.touch_controls = "off"
	ar = load("res://scenes/3d/arena3d.tscn").instantiate()
	add_child(ar)
	ar._between = 9999.0          # no waves: we stage everything by hand
	h = ar.hero
	await wait(1.0)
	h.input_enabled = false
	h.global_position = Vector3(0, 0.1, 0)

	# 1. ballistic arrow lands where it was aimed
	var from := Vector3(0, 1.4, -14)
	var target := Vector3(6, 1.4, 6)
	var arr := Projectile3D.fire(ar, "arrow", from, Combat3D.ballistic(from, target, 24.0, 9.8), 10.0, null)
	var peak := from.y
	for i in 120:
		await get_tree().physics_frame
		if is_instance_valid(arr):
			peak = maxf(peak, arr.global_position.y)
	check("Arrow flies an arc (rises, then falls)", peak > from.y + 0.2, "peak %.2f" % peak)
	check("Arrow reaches its aim point (~21 m)", is_instance_valid(arr) and arr.global_position.distance_to(target) < 1.0 or (is_instance_valid(arr) and arr._done),
		str(arr.global_position) if is_instance_valid(arr) else "freed")

	# 2. a 140 m/s musket ball cannot pass through a body
	var hp0 := h.hp
	from = h.global_position + Vector3(0, 1.1, -25)
	Projectile3D.fire(ar, "ball", from, (h.global_position + Vector3(0, 1.1, 0) - from).normalized() * 140.0, 24.0, null)
	await wait(0.5)
	check("Musket ball hits (no tunnelling at 140 m/s)", h.hp < hp0, "%.0f -> %.0f" % [hp0, h.hp])
	await wait(0.8)

	# 3. shield up: an arrow glances off
	h.revive(Vector3(0, 0.1, 0))
	await wait(1.6)                 # let revive i-frames run out
	h.rotation.y = 0.0               # face -Z
	h.input_enabled = true
	Input.action_press("block")
	await wait(0.4)                  # held guard (past the parry window)
	hp0 = h.hp
	from = h.global_position + Vector3(0, 1.3, -10)
	var a2 := Projectile3D.fire(ar, "arrow", from, (h.global_position + Vector3(0, 1.3, 0) - from).normalized() * 30.0, 10.0, null)
	a2.gravity = 0.0
	await wait(0.5)
	check("Blocked arrow does no damage and glances off", h.hp == hp0 and is_instance_valid(a2) and a2.has_meta("spent"), "hp %.0f" % h.hp)
	Input.action_release("block")
	h.input_enabled = false
	await wait(0.2)

	# 4. archer foe aims and shoots arrows at the hero
	h.revive(Vector3(0, 0.1, 0))
	var archer: Foe3D = ar._foe("archer", Vector3(0, 0.1, -10))
	await wait(3.5)
	check("Archer keeps range and looses arrows", archer.shots >= 1 and archer.global_position.distance_to(h.global_position) > 5.0,
		"%d shots, dist %.1f, hero hp %.0f" % [archer.shots, archer.global_position.distance_to(h.global_position), h.hp])
	shot("phys_01_archer")
	await _clear_foes()

	# 5. musketeer: aim line tracks, locks, fires
	h.revive(Vector3(0, 0.1, 0))
	var mk: Foe3D = ar._foe("musket", Vector3(4, 0.1, -12))
	var saw_line := false
	var saw_lock := false
	for i in 300:
		await get_tree().physics_frame
		if mk._aim_line and mk._aim_line.visible:
			saw_line = true
			if (mk._aim_line.material_override as StandardMaterial3D).albedo_color.g > 0.9:
				saw_lock = true
				if i % 10 == 0:
					shot("phys_02_musket_aim")
	check("Musketeer shows an aim line that locks before the shot", saw_line and saw_lock and mk.shots >= 1, "%d shots" % mk.shots)
	await _clear_foes()

	# 6. heavy blow launches a minion
	h.revive(Vector3(0, 0.1, 0))
	var mn: Foe3D = ar._foe("minion", Vector3(0, 0.1, -1.5))
	await wait(0.3)
	mn.take_hit({"damage": 50.0, "heavy": true, "dir": Vector3(0, 0, -1), "source": h})
	await wait(0.15)
	check("Heavy blow throws a light foe into the air", mn.global_position.y > 0.3 or mn.velocity.y > 0.5, "y %.2f vy %.2f" % [mn.global_position.y, mn.velocity.y])
	await _clear_foes()

	# 7. captain catches light blows on his blade
	var cap: Foe3D = ar._foe("captain", Vector3(0, 0.1, -1.5))
	await wait(0.2)
	var guarded := 0
	for i in 30:
		cap.state = Foe3D.S.CHASE
		if cap.take_hit({"damage": 1.0, "heavy": false, "dir": Vector3.FORWARD, "source": h}) == "guarded":
			guarded += 1
	check("Captain on guard catches light strikes on his shield", guarded == 30, "%d / 30" % guarded)
	cap.on_parried()
	var opened: String = cap.take_hit({"damage": 1.0, "heavy": false, "dir": Vector3.FORWARD, "source": h})
	check("After a parry a light strike gets through and staggers him", opened == "hit" and cap.state == Foe3D.S.STAGGER, opened)
	await _clear_foes()

	# 8. chakram cuts a foe and returns
	h.revive(Vector3(0, 0.1, 0))
	await wait(0.2)
	var sol: Foe3D = ar._foe("soldier", Vector3(0, 0.1, -8))
	await wait(0.2)
	var shp := sol.hp
	h.throw_chakram()
	check("Chakram leaves the hand", not h.chakram_ready)
	await wait(1.6)
	check("Chakram cuts the foe", sol.hp < shp, "%.0f -> %.0f" % [shp, sol.hp])
	check("Chakram returns to the hand", h.chakram_ready)
	await _clear_foes()

	# 9. blade trail follows a swing
	h.revive(Vector3(0, 0.1, 0))
	await wait(0.2)
	h._start_attack(0)
	await wait(0.3)
	check("Sword leaves a motion trail", h._trail != null and h._trail._samples.size() >= 5, str(h._trail._samples.size() if h._trail else -1))
	shot("phys_03_trail")
	var passed := results.count(true)
	print("RESULT %d/%d passed" % [passed, results.size()])
	get_tree().quit(0 if passed == results.size() else 1)
