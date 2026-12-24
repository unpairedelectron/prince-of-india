extends Node
## Plays Haldighati with a simple bot and saves screenshots at set times.
## Env: SHOTS_DIR (default user://side_shots), SHOT_TIMES "2,6,12" (seconds).

var level: Haldighati
var t := 0.0
var times: Array = []
var dir := ""
var log_lines: PackedStringArray = []


func _ready() -> void:
	dir = OS.get_environment("SHOTS_DIR") if OS.has_environment("SHOTS_DIR") else "user://side_shots"
	DirAccess.make_dir_recursive_absolute(dir)
	for s in (OS.get_environment("SHOT_TIMES") if OS.has_environment("SHOT_TIMES") else "3,8,14,20").split(","):
		times.append(float(s))
	if OS.has_environment("SHOT_TOUCH"):
		Game.settings.touch_controls = "on"
	level = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(level)


func _physics_process(delta: float) -> void:
	t += delta
	if level.hero == null:
		return
	_bot()
	if not times.is_empty() and t >= times[0]:
		times.pop_front()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var p := "%s/shot_%05.1f.png" % [dir, t]
		img.save_png(p)
		print("SHOT ", p, " x=", level.hero.global_position.x, " phase=", level._phase, " hp=", level.hero.hp)
		if times.is_empty():
			get_tree().quit()


func _bot() -> void:
	var h := level.hero
	for a in ["attack", "jump", "block", "move_right", "move_left", "dodge"]:
		Input.action_release(a)
	if h.mount != null:
		# jump barricades, slash foes ahead
		var hx: float = h.mount.global_position.x
		for bx in [62.0, 128.0, 196.0, 262.0]:
			if bx - hx > 3.0 and bx - hx < 6.0:
				Input.action_press("jump")
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f.alive() and f.global_position.x - hx > 0.0 and f.global_position.x - hx < 3.5:
				Input.action_press("attack")
		if level._leap_window:
			Input.action_press("jump")
		return
	var near: Foe3D = null
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - h.global_position.x) < 10.0:
			if near == null or absf(f.global_position.x - h.global_position.x) < absf(near.global_position.x - h.global_position.x):
				near = f
	if near and absf(near.global_position.x - h.global_position.x) < 2.0:
		if int(t * 4.0) % 3 != 0:
			Input.action_press("attack")
	else:
		Input.action_press("move_right" if (near == null or near.global_position.x > h.global_position.x) else "move_left")
