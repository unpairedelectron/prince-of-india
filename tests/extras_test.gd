extends Node
## The later chapters over the network. Runs only on an exported pack that lacks
## them (tools/packs), with the parts served at EXTRAS_URL; STEP picks the part.

var bad := 0


func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	bad += 0 if ok else 1


func settle(limit: float) -> void:
	var t := Time.get_ticks_msec()
	while Extras.state == Extras.LOADING and Time.get_ticks_msec() - t < limit * 1000.0:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	get_tree().current_scene = null      # this node outlives the scenes it opens
	await get_tree().process_frame
	Extras.base_url = OS.get_environment("EXTRAS_URL")
	var hills := "res://scenes/side/hills.tscn"
	match OS.get_environment("STEP"):
		"first":
			check("the later chapters are not in the package", not Extras.ready() and not ResourceLoader.exists("res://assets/env/udai_far.webp"))
			check("Haldighati does not need them, the hills do", not Extras.lacks("res://scenes/side/haldighati.tscn") and Extras.lacks(hills))
			Game.goto(hills)
			await get_tree().create_timer(0.5).timeout
			check("a tap on the hills leads to the download", get_tree().current_scene.scene_file_path == Extras.SCENE and Extras.then == hills)
			Extras.start()
			check("it runs", Extras.state == Extras.LOADING)
			await settle(40)
			check("all parts arrive", Extras.ready() and is_equal_approx(Extras.share(), 1.0))
			await get_tree().create_timer(1.5).timeout
			check("and the hills open by themselves", get_tree().current_scene.scene_file_path == hills)
			for c in ["dewair", "kumbhalgarh", "udaipur", "chavand"]:
				Game.goto("res://scenes/side/%s.tscn" % c)
				await get_tree().create_timer(1.5).timeout
				check(c + " opens", get_tree().current_scene is SideLevel and get_tree().current_scene.scene_file_path.ends_with(c + ".tscn"))
		"again":
			check("on the next start all is there, without a network", Extras.ready())
		"trouble":
			Extras.start()
			await settle(40)
			check("it stops and says why: " + Extras.why, Extras.state == Extras.FAILED and Extras.why == OS.get_environment("WHY"))
			check("nothing unchecked is kept", DirAccess.get_files_at(Extras.DIR).size() == int(OS.get_environment("KEPT")))
			check("Haldighati still opens", not Extras.lacks("res://scenes/side/haldighati.tscn"))
			Extras.base_url = OS.get_environment("GOOD_URL")
			Extras.start()
			await settle(40)
			check("a second try fetches the rest", Extras.ready())
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad)
	get_tree().quit(bad)
