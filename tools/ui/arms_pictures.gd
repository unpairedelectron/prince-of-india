extends Node
## Draws the little pictures of swords and shields for the campaign map from
## the game's own model of Pratap. Run in a window, then convert to webp:
##   godot --path . --rendering-driver opengl3 res://tools/ui/arms_pictures.tscn -- <folder>

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var model: Node3D = (load("res://assets/3d/cast/pratap.glb") as PackedScene).instantiate()
	add_child(model)
	PaintedLook.apply(model)
	model.visible = false
	for id in WarPrizes.ARMS:
		var src: MeshInstance3D = Combat3D.arm_of(model, WarPrizes.ARMS[id].mesh).mesh
		var vp := SubViewport.new()
		vp.size = Vector2i(384, 384)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_8X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("cfd3e6")
		env.environment.ambient_light_energy = 1.1
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.light_color = Color("fff0d8")
		sun.light_energy = 0.95
		sun.rotation_degrees = Vector3(-58, -38, 0)
		vp.add_child(sun)
		var prize := WarPrize.new()                     # it knows the shape of a blade
		prize.id = id
		prize._mi = MeshInstance3D.new()
		prize._mi.mesh = src.mesh
		for i in src.mesh.get_surface_count():
			prize._mi.set_surface_override_material(i, src.get_surface_override_material(i))
		prize.set_process(false)
		prize.add_child(prize._mi)
		vp.add_child(prize)
		var box := src.mesh.get_aabb()
		var mid := box.get_center()
		var turn := Basis()
		var width := 0.0
		if WarPrizes.ARMS[id].slot == "shield":
			turn = WarPrize._frame(Vector3(0, 1, 0), Vector3(0.16, 0.10, 1).normalized()) * WarPrize._frame(Vector3.UP, Vector3.RIGHT).inverse()
			width = maxf(0.50, box.get_longest_axis_size() * 1.12)
		else:
			var line := prize._blade_line()
			mid = line[2]
			turn = WarPrize._frame(Vector3(1, 1, 0).normalized(), Vector3(0.1, -0.1, 1).normalized()) * WarPrize._frame(line[0], line[1]).inverse()
			width = 0.80
		prize._mi.transform = Transform3D(turn, -(turn * mid))
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = width
		cam.position = Vector3(0, 0, 3)
		vp.add_child(cam)
		cam.current = true
		for i in 5:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [out, id])
		vp.queue_free()
	get_tree().quit()
