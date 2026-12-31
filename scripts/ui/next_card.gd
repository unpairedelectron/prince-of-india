class_name NextCard
extends Button
## At the end of a chapter: a window on the next one, and a touch rides there.

var stop: Dictionary
var number := 0
var _pic: Texture2D
var _t := 0.0


## The one after `level_id`, or null: the story is told, or its last page comes first.
static func after(level_id: String) -> NextCard:
	var i := MewarCampaign.index_of(level_id)
	var on := MewarCampaign.after(i) if i >= 0 else -1
	if on < 0 or MewarCampaign.STOPS[on].scene == "":
		return null
	var c := NextCard.new()
	c.name = "NextCard"
	c.stop = MewarCampaign.STOPS[on]
	c.number = on + 1
	c._pic = load(Poster.files(c.stop.get("poster", c.stop.id))[0])
	c.pressed.connect(func():
		CrashGuard.crumb("next chapter " + c.stop.id)
		Audio.sfx("ui", 0.02, -6.0)
		Audio.stop_all_loops()
		Chronicle.open(c.stop.id))
	return c


func _init() -> void:
	custom_minimum_size = Vector2(640, 142)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# a band of the picture that passes slowly
	var show := Vector2(Poster.SIZE.x * 0.62, Poster.SIZE.x * 0.62 * size.y / size.x)
	var hero: float = Poster.ALL[stop.get("poster", stop.id)].hero * Poster.SIZE.x
	var x := clampf(hero - show.x * 0.70 + sin(_t * 0.22) * 50.0, 0.0, Poster.SIZE.x - show.x)
	draw_texture_rect_region(_pic, Rect2(Vector2.ZERO, size), Rect2(Vector2(x, Poster.SIZE.y * 0.13), show))
	var c := Color(0.07, 0.03, 0.08)
	draw_polygon([Vector2.ZERO, Vector2(size.x * 0.74, 0), Vector2(size.x * 0.74, size.y), Vector2(0, size.y)], [Color(c, 0.92), Color(c, 0), Color(c, 0), Color(c, 0.92)])
	draw_string(UiKit.BODY, Vector2(22, 38), tr("Next"), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffc27a"))
	draw_string(UiKit.HEAD, Vector2(22, 76), "%d.  %s" % [number, tr(stop.name)], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("fff0cc"))
	draw_string(UiKit.BODY, Vector2(22, 108), tr(stop.line), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f3e3c0"))
	var lit := has_focus() or is_hovered() or button_pressed
	var beat := 0.5 + 0.5 * sin(_t * 2.6)
	for k in 2:                         # onward
		var p := Vector2(size.x - 52 + k * 15, size.y * 0.5)
		draw_polyline([p + Vector2(-7, -14), p + Vector2(7, 0), p + Vector2(-7, 14)], Color(1.0, 0.86, 0.5, 0.55 + 0.45 * beat), 4.0, true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Game.C_GOLD, 1.0 if lit else 0.7), false, 3.0 if lit else 1.5)
