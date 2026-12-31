extends Node
## Pratap's robes: which suns open them, what is dyed and what is not, and the
## pages that show them. Run: godot --headless --fixed-fps 60 res://tests/robes_test.tscn

var passed := 0
var total := 0


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func earn(n: int) -> void:
	var won := {}
	var suns := {}
	for s in MewarCampaign.STOPS:
		var three := [n > 0, n > 1, n > 2]
		n -= 3
		won[s.id] = three[0]
		suns[s.id] = three
	Game.progress["side_done"] = won
	Game.progress["suns"] = suns


func man() -> Node:
	var m := (load("res://assets/3d/cast/pratap.glb") as PackedScene).instantiate()
	add_child(m)
	return m


func mean(m: Node, part: String, hue: Callable) -> Color:
	var mesh := (m.find_child(part, true, false) as MeshInstance3D).mesh as ArrayMesh
	var sum := Color(0, 0, 0)
	var n := 0
	for c in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if hue.call(c):
			sum += c
			n += 1
	return sum / maxf(1.0, n)



## Every corner that was trousers is still painted as it was.
func same_legs(m: Node, plain: Node, pants: Callable) -> bool:
	var c := [m, plain].map(func(n): return (n.find_child("pratap_brocade", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	for k in c[1].size():
		if pants.call(c[1][k]) and not c[0][k].is_equal_approx(c[1][k]):
			return false
	return true


func _ready() -> void:
	get_window().size = Vector2i(1280, 592)
	for f in ["arms_won", "robe", "sword", "shield"]:
		Game.progress.erase(f)
	Game.progress["arms_won"] = []
	earn(0)
	Game.progress["day_wins"] = 0
	check("without suns only the blue coat is his", Robes.ROBES.keys().filter(func(id): return Robes.open(id)) == ["blue"])
	Robes.wear("sun")
	check("a closed robe cannot be put on", Robes.worn() == "blue")
	earn(6)
	check("the whole story without any other deed opens the second", Robes.open("kesariya") and not Robes.open("peacock") and MewarCampaign.suns_in_all() == 6)
	earn(18)
	check("eighteen suns open all of them", Robes.ROBES.keys().all(func(id): return Robes.open(id) or Robes.ROBES[id].has("days")))
	check("but not the one for seven duels of the day", not Robes.open("ivory"))
	Game.progress["day_wins"] = 7
	check("which those open, and only those", Robes.open("ivory"))
	check("passing 5 and 9 at once names both", Robes.opened(4, 9) == ["kesariya", "peacock"] and Robes.opened(9, 9).is_empty())
	check("every robe has its picture", Robes.ROBES.keys().all(func(id): return ResourceLoader.exists("res://assets/ui/robes/%s.webp" % id)))

	var plain := man()
	var blue := func(c: Color): return c.b > c.r * 1.5
	var pants := func(c: Color): return c.b > 0.3 and c.r > c.b
	var was := mean(plain, "pratap_skirt_brocade", blue)
	for id in ["kesariya", "peacock", "anar", "sun", "ivory"]:
		var m := man()
		Robes.dress(m, id)
		var a := (plain.find_child("pratap_skirt_brocade", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)      # above the belt he is in steel
		var mi := m.find_child("pratap_skirt_brocade", true, false) as MeshInstance3D
		var b := mi.mesh.surface_get_arrays(0)
		var changed := 0
		for k in a[Mesh.ARRAY_COLOR].size():
			changed += int(not a[Mesh.ARRAY_COLOR][k].is_equal_approx(b[Mesh.ARRAY_COLOR][k]))
		check("%s: the coat is dyed, the trousers and gold are not (%d of %d corners)" % [id, changed, a[Mesh.ARRAY_COLOR].size()],
			changed > 300 and changed < a[Mesh.ARRAY_COLOR].size() - 40 and same_legs(m, plain, pants))
		check("%s: it hangs on the same bones" % id, a[Mesh.ARRAY_BONES] == b[Mesh.ARRAY_BONES] and a[Mesh.ARRAY_VERTEX].size() == b[Mesh.ARRAY_VERTEX].size() and mi.skin != null and mi.mesh.surface_get_material(0) != null)
		m.queue_free()
	check("and the coat was blue before (%.3f)" % was.b, was.b > was.r * 2.0)

	Robes.wear("peacock")
	var h := Hero3D.new()
	h.model_path = "res://assets/3d/cast/pratap.glb"
	add_child(h)
	await frames(3)
	var c := mean(h._model, "pratap_skirt_brocade", func(q: Color): return q.g > q.r * 3.0)
	check("he wears it in the field", c.g > 0.05)
	h.queue_free()
	Robes.wear("blue")

	var map: Control = load(Game.SCENE_MAP).instantiate()
	add_child(map)
	await frames(4)
	Game.progress["arms_won"] = ["khan_tegha", "salar_shamshir", "khan_gurz", "sardar_tabar", "kiladar_dhal", "faujdar_dhal"]
	map._arms()
	await frames(4)
	check("the arms page fits, whichever part is open (%.0f of %.0f)" % [_tall(map), map.size.y], _tall(map) < map.size.y - 8.0)
	(map.find_child("Robe", true, false) as Button).pressed.emit()
	await frames(4)
	check("the page of robes fits (%.0f)" % map._panel.size.y, map._panel.size.y < map.size.y - 8.0 and map.find_child("Robe_sun", true, false) != null)
	(map.find_child("Robe_anar", true, false) as Button).pressed.emit()
	await frames(3)
	check("a touch puts it on", Robes.worn() == "anar")
	earn(6)
	check("with fewer suns he is back in what is his", Robes.worn() == "blue")
	map._robes()
	await frames(3)
	check("a closed one cannot be touched", (map.find_child("Robe_anar", true, false) as Button).disabled)
	map.queue_free()

	# at the end of a chapter
	earn(3)
	Game.progress["side_done"] = {"haldighati": true}
	var lv: Dewair = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 300:
		await get_tree().physics_frame
	Game.progress["suns"] = {"haldighati": [true, true, true], "hills": [false, true, true]}      # as if two were earned and only the win missing
	Game.progress["side_done"] = {"haldighati": true, "hills": true}
	lv.complete("DEWAIR", "")
	await frames(10)
	check("the end page of a chapter names what its suns opened: %s" % str(lv.new_robes), lv.new_robes == [] and lv.hud.find_child("NewRobe", true, false) == null)
	lv.queue_free()
	await frames(3)
	Game.progress["suns"] = {"haldighati": [true, true, true], "hills": [true, false, false]}
	Game.progress["side_done"] = {"haldighati": true, "hills": true}
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 300:
		await get_tree().physics_frame
	lv.complete("DEWAIR", "The end.")
	await frames(10)
	var b := lv.hud.find_child("NewRobe", true, false) as Button
	check("the end page offers the robe: %s" % str(lv.new_robes), lv.new_robes == ["kesariya"] and b != null)
	if b:
		b.pressed.emit()
	check("and one touch puts it on", Robes.worn() == "kesariya")
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()


## The arms page at its tallest, whichever piece it tells of.
func _tall(map: Control) -> float:
	var p: ArmsPage = map.find_child("ArmsPage", true, false)
	var most := 0.0
	for id in WarPrizes.ARMS.keys() + WarPrizes.LONG.keys() + ["practice"]:
		if id == "practice":
			p._turn_to(id)
		else:
			p._turn_to(WarPrizes.about(id).slot)
			p._tell(id)
		var need := (p.find_child("Page", true, false) as Control).get_combined_minimum_size()
		most = maxf(most, need.y)
		if need.x > map.size.x - 8.0:
			return 9999.0
	return most
