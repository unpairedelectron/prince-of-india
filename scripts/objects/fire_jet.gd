class_name FireJet
extends Node2D
## Floor vent: smoulders (safe), sputters (warning), then blasts a column of
## flame that burns everything above it. Position = floor point.

var period := 3.0
var phase := 0.0
var damage := 16.0
var warn_frac := 0.25
var burn_frac := 0.3
var height := 170.0
var _t := 0.0
var _cool := {}


var _light: PointLight2D


func _ready() -> void:
	add_to_group("firejet")
	_t = phase * period
	z_index = 3
	_light = Fx.make_light(self, Vector2(0, -90), 320.0, Color(1.0, 0.55, 0.2), 0.0)


func cycle() -> float:
	return fposmod(_t, period) / period


func is_burning() -> bool:
	var c := cycle()
	return c >= warn_frac and c < warn_frac + burn_frac


func time_until_burn() -> float:
	var c := cycle()
	if is_burning():
		return 0.0
	return (warn_frac - c if c < warn_frac else 1.0 - c + warn_frac) * period


func _physics_process(delta: float) -> void:
	var was := is_burning()
	_t += delta
	TrapUtil.tick(_cool, delta)
	if _light:
		_light.energy = move_toward(_light.energy, 1.3 if is_burning() else (0.35 if cycle() < warn_frac and cycle() > warn_frac * 0.3 else 0.0), delta * 6.0)
	if is_burning():
		if not was:
			Audio.sfx("crumble", 0.2, -6.0)
		TrapUtil.hurt_area(self, global_position + Vector2(0, -height * 0.5), 34.0, height * 0.5, damage, 160.0, _cool, 1.5, 0.6)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-26, -6, 52, 10), Color("2a2220"))
	draw_rect(Rect2(-20, -4, 40, 4), Color("ff7a2a", 0.35 + 0.3 * sin(_t * 9.0)))
	var c := cycle()
	if c < warn_frac and c > warn_frac * 0.3:
		for i in 4:
			var y := -fmod(_t * 120.0 + i * 13.0, 40.0)
			draw_circle(Vector2(sin(_t * 13.0 + i) * 8.0, y), 4.0, Color(1, 0.6, 0.2, 0.6))
	elif is_burning():
		var k := 1.0 - absf((c - warn_frac) / burn_frac - 0.5) * 0.4
		for i in 9:
			var f := i / 8.0
			var w := 30.0 * (1.0 - f * 0.6) + sin(_t * 25.0 + i) * 4.0
			var y := -height * f * k
			draw_circle(Vector2(sin(_t * 17.0 + i * 1.7) * 6.0, y), w * 0.6, Color(1.0, 0.85 - f * 0.6, 0.2, 0.85 - f * 0.5))
