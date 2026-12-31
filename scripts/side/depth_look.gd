class_name DepthLook
extends CanvasLayer
## What lifts the men out of the land: the haze of the place begins just behind the
## lane, so that they stand crisp and dark in front and everything else recedes; and
## the corners of the picture fall into shade. Both cost next to nothing on a phone:
## the haze is worked out for every point anyway, the shade is one still picture.

const BEHIND := 2.2              ## metres behind the lane where the haze begins
const FAR := 300.0

var lv: SideLevel
var shade: TextureRect


static func over(level: SideLevel) -> DepthLook:
	var d := DepthLook.new()
	d.lv = level
	d.layer = -1                 # over the land, under every word and button
	level.add_child(d)
	return d


func _ready() -> void:
	process_priority = 100       # after the camera has gone where it goes
	lv.env.fog_mode = Environment.FOG_MODE_DEPTH
	lv.env.fog_depth_end = FAR
	lv.env.fog_depth_curve = 0.42
	shade = TextureRect.new()
	shade.texture = _corners()
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	if Game.picture.rich() and lv.motes.a > 0.0:
		_motes()
	_process(0.0)


var _air: CPUParticles3D

## What hangs in the air of the place and catches its light: dust by day, by night
## fireflies. A handful, near the lens; they stay where they are as he goes by.
func _motes() -> void:
	_air = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.05
	_air.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.albedo_texture = _dot()
	q.material = m
	_air.amount = 34
	_air.lifetime = 7.0
	_air.preprocess = 7.0
	_air.local_coords = false
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(8.0, 2.2, 3.0)
	_air.gravity = Vector3.ZERO
	_air.direction = Vector3(1, 0.25, 0)
	_air.spread = 60.0
	_air.initial_velocity_min = 0.08
	_air.initial_velocity_max = 0.45
	_air.scale_amount_min = 0.5
	_air.scale_amount_max = 1.7
	var g := Gradient.new()
	g.offsets = [0.0, 0.25, 0.5, 0.72, 1.0]
	var c := lv.motes
	g.colors = [Color(c, 0.0), c, Color(c, c.a * 0.35), c, Color(c, 0.0)]
	_air.color_ramp = g
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_child(_air)


static var _spot: Texture2D

static func _dot() -> Texture2D:
	if _spot == null:
		var g := Gradient.new()
		g.offsets = [0.0, 0.35, 1.0]
		g.colors = [Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]
		var t := GradientTexture2D.new()
		t.width = 32
		t.height = 32
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_spot = t
	return _spot


## How thick it stands far away, from the number the chapters are lit with.
static func thick(fog: float) -> float:
	return clampf(0.56 + fog * 46.0, 0.0, 0.97)


func _process(_delta: float) -> void:
	if lv.cam == null:
		return
	if _air:
		_air.global_position = lv.cam.global_position + Vector3(0, 0.2, -lv.cam.global_position.z + 0.6)
	var z := lv.cam.global_position.z
	if lv.cam.target and is_instance_valid(lv.cam.target):
		z -= lv.cam.target.global_position.z
	lv.env.fog_depth_begin = maxf(3.0, z + BEHIND)
	lv.env.fog_depth_end = lv.env.fog_depth_begin + FAR
	lv.env.fog_density = thick(lv.fog)


static var _made: Texture2D


## Clear in the middle, a warm dark towards the corners and a little along the foot.
static func _corners() -> Texture2D:
	if _made:
		return _made
	var im := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 128:
			var u := (x + 0.5) / 64.0 - 1.0
			var v := (y + 0.5) / 32.0 - 1.0
			var r := sqrt(u * u * 0.80 + v * v * 0.62)
			var a := smoothstep(0.72, 1.22, r) * 0.50 + smoothstep(0.55, 1.0, v) * 0.16
			im.set_pixel(x, y, Color(0.07, 0.035, 0.05, a + (randf() - 0.5) * 0.008))
	_made = ImageTexture.create_from_image(im)
	return _made
