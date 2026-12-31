class_name SwordTrail3D
extends MeshInstance3D
## The stroke a blade leaves behind it, as a brush would paint it: broad at the
## steel, running out to a point where the cut began. It is drawn after the
## body has moved in the same frame, so its front edge always lies on the blade.
## Drawn in world space (top_level): it stays where the steel passed.

const LIFE := 0.15               ## seconds a plain stroke stands
const LIFE_LIT := 0.30           ## ... and one with an element in it
const STEPS := 6
const SLOW := 5.0                ## a point of the blade slower than this (m/s) paints nothing
const FAST := 13.0
const LEAP := 1.3                ## moved further than this at once: a new stroke
const CORNER := 0.1              ## (cosine) a sharper turn than this between two frames ends the stroke

var source := Callable()         ## gives [hilt, tip] in the world
var on := false                  ## the blade is cutting
var plain := "steel"             ## the stroke of a blade with nothing in it (Element.PLAIN)
var outer := 0.0                 ## a spear cuts with its head: only what lies beyond this part of the line is drawn
var carried := false             ## in the saddle: how fast the horse goes says nothing about the blade
var _was := Vector3.INF
var element := ""                ## "" = plain; else one of Element.KINDS
var _samples: Array = []         ## [hilt, along the blade, its length, age, weight, the tip's step], newest last
var _im := ImmediateMesh.new()
var _made := {}
var _light: ImmediateMesh        ## the light round it (not with low effects)
var _shine: ShaderMaterial


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process_priority = 100               # after the animation of this frame
	if Game.picture.rich():
		_light = ImmediateMesh.new()
		_shine = ShaderMaterial.new()
		_shine.shader = preload("res://shaders/stroke_light.gdshader")
		var halo := MeshInstance3D.new()
		halo.mesh = _light
		halo.material_override = _shine
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo)
	_wear()


func take_up(id: String) -> void:
	if id == element:
		return
	element = id
	_wear()


func _wear() -> void:
	var id := element if element != "" else plain
	if not _made.has(id):
		_made[id] = Element.material(id, true)
	material_override = _made[id]
	if _shine:
		var g: Variant = (_made[id] as ShaderMaterial).get_shader_parameter("glow")
		_shine.set_shader_parameter("glow", Color(1.0, 0.80, 0.52) if element == "" or g == null else g)
		_shine.set_shader_parameter("power", 0.42 if element == "" else 0.62)


func _process(delta: float) -> void:
	if not on and _samples.is_empty():
		return
	var life := LIFE if element == "" else LIFE_LIT
	for s in _samples:
		s[3] += delta
	if on and source.is_valid() and delta > 0.0:
		var b: Array = source.call()
		var along: Vector3 = b[1] - b[0]
		var w := 1.0
		var push := Vector3.ZERO
		if not _samples.is_empty():
			var last: Array = _samples[-1]
			var step: Vector3 = b[1] - (last[0] + last[1] * last[2])
			if carried and _was.is_finite():
				step -= (get_parent() as Node3D).global_position - _was
			var way := step.length()
			if (b[0] as Vector3).distance_to(last[0]) > LEAP:
				_samples.clear()
			w = smoothstep(SLOW, FAST, way / delta)
			# back the way it came, or round a corner: that is another stroke, not a bend in this one
			var before: Vector3 = last[5]
			if w > 0.02 and before.length() > SLOW * delta and before.normalized().dot(step.normalized()) < CORNER:
				last[4] = 0.0
			push = step
		else:
			w = 0.0
		if element == "" and _wears_other():
			_wear()
		_samples.append([b[0], along.normalized(), along.length(), 0.0, w, push])
		_was = (get_parent() as Node3D).global_position
	while not _samples.is_empty() and _samples[0][3] > life:
		_samples.pop_front()
	_rebuild(life)


func _wears_other() -> bool:
	return material_override != _made.get(plain)


## Between two frames a fast blade turns by as much as forty degrees: the points
## between are taken along the turn, not along a straight line.
func _rebuild(life: float) -> void:
	_im.clear_surfaces()
	if _light:
		_light.clear_surfaces()
	var n := _samples.size()
	if n < 3:
		return
	var any := false
	for s in _samples:
		any = any or s[4] > 0.02
	if not any:
		return
	var out := 0.62 if element != "" else 0.05
	var low := 0.22 if element != "" else 0.5
	if outer > 0.0:
		out = 0.20 if element != "" else 0.02
		low = outer
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	if _light:
		_light.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n - 1:
		var p: Array = _samples[maxi(i - 1, 0)]
		var a: Array = _samples[i]
		var b: Array = _samples[i + 1]
		var q: Array = _samples[mini(i + 2, n - 1)]
		for k in STEPS + (1 if i == n - 2 else 0):
			var u := float(k) / STEPS
			var hilt := (a[0] as Vector3).cubic_interpolate(b[0], p[0], q[0], u)
			var dir := (a[1] as Vector3).cubic_interpolate(b[1], p[1], q[1], u).normalized()
			var long := lerpf(a[2], b[2], u)
			var age := clampf(lerpf(a[3], b[3], u) / life, 0.0, 1.0)
			var w := Color(1, 1, 1, lerpf(a[4], b[4], u))
			_im.surface_set_color(w)
			_im.surface_set_uv(Vector2(age, 0.0))
			_im.surface_add_vertex(hilt + dir * long * lerpf(low, maxf(0.85, lerpf(low, 1.0, 0.7)), age))      # runs out to a point
			_im.surface_set_color(w)
			_im.surface_set_uv(Vector2(age, 1.0))
			_im.surface_add_vertex(hilt + dir * long * (1.0 + out * (1.0 - 0.5 * age)))
			if _light:
				var wide := 0.42 * (1.0 - 0.4 * age)
				_light.surface_set_color(w)
				_light.surface_set_uv(Vector2(age, 0.0))
				_light.surface_add_vertex(hilt + dir * (long * lerpf(low, 0.8, age) - wide))
				_light.surface_set_color(w)
				_light.surface_set_uv(Vector2(age, 1.0))
				_light.surface_add_vertex(hilt + dir * (long * (1.0 + out * (1.0 - 0.5 * age)) + wide))
	_im.surface_end()
	if _light:
		_light.surface_end()
