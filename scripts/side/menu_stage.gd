class_name MenuStage
extends SideLevel
## The picture behind the main menu: Pratap on Chetak above the pass at dusk,
## built from the same models, props and light as the chapter itself.

const PROFILE := [Vector2(-60, 0.2), Vector2(-20, 0.0), Vector2(0, 0.4), Vector2(12, 0.4), Vector2(40, -0.6), Vector2(90, 0.0)]

var _profile := PackedVector2Array(PROFILE)
var _horse: Chetak
var _t := 0.0


func _ready() -> void:
	Hero3D.lane = 0.0
	Engine.time_scale = 1.0
	ground_tint = Color(0.98, 0.93, 0.62)
	near_shade = 0.3
	build_environment()
	ground(_profile)
	_dress()
	_horse = Chetak.new()
	add_child(_horse)
	_horse.global_position = Vector3(0, 0.7, 0)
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
	var c := Camera3D.new()
	c.fov = 34.0
	c.far = 900.0
	add_child(c)
	c.current = true
	_lens = c
	Game.apply_smoothing()
	_process(0.0)


var _lens: Camera3D


func _exit_tree() -> void:
	Hero3D.lane = NAN


func _set_prop(prop: String, x: float, z: float, s: Vector3) -> void:
	scenery.add(prop, Vector3(x, ground_y(_profile, x, z) - 0.06, z), s, randf() * TAU)


func _dress() -> void:
	seed(1540)
	scenery.strip(preload("res://assets/env/far.webp"), 40, -26, -610, 1780, 0.34, 0.62, false, -50, Color("e9b98f"), 0.42)
	scenery.strip(preload("res://assets/env/ghati_mid.webp"), 60, -9, -190, 760, 0.30, 0.6, false, -40, Color("e6b384"), 0.5)
	for i in 2:
		scenery.strip(preload("res://assets/env/ghati_a.webp") if i == 0 else preload("res://assets/env/ghati_b.webp"), -78 + i * 150.0, -2.2, -74, 200, 0.10, 0.36, i == 1, -30, Color("e2b27c"), 0.36)
	scenery.leaf_tint = Color(0.92, 0.96, 0.62)
	for p in [["crag0", 14.5, -15.0, 0.8], ["crag2", -17.0, -21.0, 0.9], ["dhok1", -9.0, -9.0, 0.95], ["dhok0", 11.5, -10.0, 1.0], ["dhok2", -18.0, -22.0, 1.2], ["dhok0", 21.0, -26.0, 1.2], ["dhok2", 4.0, -34.0, 1.2],
			["thor1", 6.6, -5.4, 0.8], ["thor0", -7.4, -4.6, 0.8], ["thor2", 9.4, -3.8, 0.9], ["wreck1", 5.2, -6.4, 1.0]]:
		_set_prop(p[0], p[1], p[2], Vector3.ONE * p[3])
	for p in [["rock2", -6.5, -5.0, 1.3], ["rock4", 7.5, -6.5, 1.9], ["rock1", 13.0, -9.0, 2.6], ["rock0", -14.0, -14.0, 2.8], ["rock3", 3.4, 2.6, 0.45], ["rock5", -4.2, 2.9, 0.6]]:
		_set_prop(p[0], p[1], p[2], Vector3(p[3] * 1.2, p[3] * 0.8, p[3]))
	for i in 130:
		var x := randf_range(-16, 18)
		var z := randf_range(-20, 3.6)
		if absf(z) > 1.0:
			var s := randf_range(0.55, 1.05)
			_set_prop("grass%d" % (randi() % 4), x, z, Vector3.ONE * s)
	scenery.flush()
	Peafowl.by(self, Vector3(5.0, ground_y(_profile, 5.0, -4.4), -4.4)).shy = 0.0
	Peafowl.by(self, Vector3(-3.9, ground_y(_profile, -3.9, -5.0), -5.0), false).shy = 0.0
	for b in [[-4.5, -19.0], [3.4, -15.0]]:
		banner(Vector3(b[0], ground_y(_profile, b[0], b[1]), b[1]), SideLevel.MEWAR, 5.0)
	randomize()


func _process(delta: float) -> void:
	if _lens == null:
		return
	_t += delta
	# horse and rider stand left of centre, whatever the screen's shape; the lens drifts like breath
	var vp := get_viewport().get_visible_rect().size
	var wide := vp.x / maxf(1.0, vp.y)
	var x := 1.05 * wide / 2.1 + sin(_t * 0.11) * 0.18
	_lens.global_position = Vector3(x, 1.75 + sin(_t * 0.17) * 0.05, 8.2)
	_lens.look_at(Vector3(x, 2.05, 0), Vector3.UP)
	_sky_card.global_position = _lens.global_position + Vector3(0, 265.0, -850.0)
	sky.set_shader_parameter("scroll", 0.06)
