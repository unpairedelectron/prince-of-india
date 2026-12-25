extends Node
## Takes the pictures of the men who fight in the distance, from our own models:
## sixteen moments of a fight a row (a cut, then a guard), a row a man.
## The last row: men who have fallen, seen a little from above. Run with a screen (xvfb is enough):
## godot --path . --rendering-driver opengl3 res://tools/crowd/crowd_atlas.tscn   -> OUT=/path/crowd.png

const CELL := Vector2i(160, 128)
const ROWS := ["mewar", "paidal", "sipahi"]
const POSES := [["slash", 0.03], ["slash", 0.09], ["slash", 0.15], ["slash", 0.20], ["slash", 0.25], ["slash", 0.32], ["slash", 0.45], ["slash", 0.60],
	["guard", 0.2], ["guard", 0.5], ["block", 0.12], ["block", 0.24], ["block", 0.36], ["block", 0.62], ["guard", 0.9], ["guard", 1.3]]


func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = CELL * 4                       # drawn four times as large, then made small: soft edges
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.4
	cam.position = Vector3(0, 1.1, 8)
	vp.add_child(cam)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8b7a0")
	env.ambient_light_energy = 0.75
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.6, -0.55, -0.55))
	sun.light_color = Color("ffd9a6")
	sun.light_energy = 1.5
	vp.add_child(sun)
	var sheet := Image.create(CELL.x * 16, CELL.y * 4, false, Image.FORMAT_RGBA8)
	for r in 4:
		if r == 3:
			cam.position = Vector3(0, 2.95, 7.4)
			cam.rotation.x = -0.3
		for c in 16:
			var who: String = ROWS[r] if r < 3 else ROWS[c % 3]
			var m: Node3D = load("res://assets/3d/cast/%s.glb" % who).instantiate()
			vp.add_child(m)
			PaintedLook.apply(m)
			for mi in m.find_children("*_rideskirt*", "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
			m.rotation.y = PI * 0.5 - 0.28
			var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			var p: Array = POSES[c] if r < 3 else ["death", 2.0]
			if r == 3:
				m.rotation.y = 0.3 + c * 1.17
			ap.play(p[0])
			ap.seek(p[1], true)
			ap.pause()
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, r * CELL.y))
			m.free()
	sheet.fix_alpha_edges()
	var out := OS.get_environment("OUT")
	sheet.save_png(out if out != "" else "user://crowd.png")
	print("CROWD ", sheet.get_size())
	get_tree().quit()
