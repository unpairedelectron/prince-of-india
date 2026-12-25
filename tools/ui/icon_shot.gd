extends MenuStage
## Pratap on Chetak with nothing behind them, for the icon and the store's wide
## picture (tools/ui/make_store_art.py puts them before the sun):
##   godot --path . --rendering-driver opengl3 --resolution 1400x1400 res://tools/ui/icon_shot.tscn -- <folder>

func _process(_d: float) -> void:
	pass


func _ready() -> void:
	Hero3D.lane = 0.0
	get_viewport().transparent_bg = true
	get_viewport().msaa_3d = Viewport.MSAA_8X
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.62, 0.72)
	e.ambient_light_energy = 0.8
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	for l in [[Vector3(-34, 34, 0), Color(1, 0.90, 0.74), 1.25], [Vector3(-20, -165, 0), Color(1, 0.60, 0.28), 1.3]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		add_child(d)
	_horse = Chetak.new()
	add_child(_horse)
	_horse.set_dir(1.0)
	_horse.halted = true
	hero = Hero3D.new()
	hero.model_path = "res://assets/3d/cast/pratap.glb"
	add_child(hero)
	hero._model.scale = Vector3.ONE * 0.93
	hero.input_enabled = false
	PaintedLook.apply(hero._model)
	hero.cloak = PaintedLook.cloak_of(hero._model)
	_horse.mount(hero)
	await get_tree().create_timer(1.2).timeout
	_horse.set_physics_process(false)
	print("ANIMS ", _horse._anim.get_animation_list())
	var c := Camera3D.new()
	c.fov = 26.0
	add_child(c)
	c.current = true
	var k := 0
	for s in [["rear", 0.38], ["gallop_jump", 0.42], ["gallop", 0.3]]:
		if not _horse._anim.has_animation(s[0]):
			continue
		_horse._anim.play(s[0])
		_horse._anim.seek(_horse._anim.current_animation_length * s[1], true)
		_horse._anim.pause()
		var mid := _horse.global_position + Vector3(0.15, 1.55, 0)
		c.position = mid + Vector3(2.6, -0.2, 8.2)
		c.look_at(mid)
		for i in 5:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/rider_%d.png" % [OS.get_cmdline_user_args()[0], k])
		k += 1
	get_tree().quit()
