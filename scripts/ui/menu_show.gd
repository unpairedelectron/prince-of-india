class_name MenuShow
extends Control
## What stands behind the menu: Pratap on Chetak above the pass, live, and then
## one moment after another from the chapters. A row of banners says which one it
## is; a tap on a banner shows it.

const STAGE_FOR := 11.0
const HOLD := 8.0
const FADE := 1.5
## Which picture, and the stop that it belongs to.
const SLIDES := [["", ""], ["elephant", "haldighati"], ["hills", "hills"], ["gift", "hills"], ["dewair", "dewair"], ["ring", "haldighati"], ["kumbhalgarh", "kumbhalgarh"], ["udaipur", "udaipur"], ["chavand", "chavand"],
	["haldighati", "haldighati"], ["ride", "dewair"], ["climb", "kumbhalgarh"], ["duel", "kumbhalgarh"], ["faujdar", "udaipur"], ["joust", "chavand"]]

var at := 0
var left := 48.0                 ## space kept free at the left edge (camera hole)
var _stage: Node3D
var _now: Poster
var _hold := STAGE_FOR
var _pics: Control
var _caption: VBoxContainer
var _head: Label
var _sub: Label
var _flags: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_stage = MenuStage.new()
	add_child(_stage)
	_pics = Control.new()
	_pics.set_anchors_preset(PRESET_FULL_RECT)
	_pics.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_pics)
	var veil := _Veil.new()
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)
	_caption = VBoxContainer.new()
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.add_theme_constant_override("separation", -5)
	add_child(_caption)
	_head = UiKit.label("", 34, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT)
	_sub = UiKit.label("", 19, Color("f0dcb4"), HORIZONTAL_ALIGNMENT_LEFT)
	for l in [_head, _sub]:
		l.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.05, 0.8))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		_caption.add_child(l)
	_flags = HBoxContainer.new()
	_flags.add_theme_constant_override("separation", 0)
	add_child(_flags)
	for i in MewarCampaign.STOPS.size():
		if MewarCampaign.STOPS[i].scene == "":
			continue
		var f := _Flag.new()
		f.stop = i
		f.show = self
		f.pressed.connect(func():
			Audio.sfx("ui", 0.02, -6.0)
			for k in SLIDES.size():
				if SLIDES[k][1] == MewarCampaign.STOPS[i].id:
					turn(k)
					return)
		_flags.add_child(f)
	if _met:
		_words()
		Poster.fetch(SLIDES[1][0])
		return
	# the first thing of all that anybody sees of the game: him, close; then the live scene
	_met = true
	at = FIRST
	_hold = HOLD
	_now = Poster.new(SLIDES[FIRST][0])
	_now.stand = 0.46
	_pics.add_child(_now)
	_words()
	_live.call_deferred(false)


const FIRST := 9
static var _met := false


func _process(delta: float) -> void:
	_flags.position = Vector2(left - 8.0, size.y - 78.0)
	_caption.position = Vector2(left, size.y - 158.0)
	_hold -= delta
	if _hold <= 0.0:
		var next := _after(at) if _seen else 0
		if SLIDES[next][0] == "" or Poster.fetched(SLIDES[next][0]):
			turn(next)


## The next picture that is on this device.
func _after(k: int) -> int:
	k = (k + 1) % SLIDES.size()
	while not Poster.here(SLIDES[k][0]):
		k = (k + 1) % SLIDES.size()
	return k


var _seen := _met                 ## the live scene has had its turn

func turn(k: int) -> void:
	_seen = true
	if k == at:
		_hold = HOLD
		return
	at = k
	_hold = HOLD if k > 0 else STAGE_FOR
	var old := _now
	_now = null
	if k > 0:
		_now = Poster.new(SLIDES[k][0])
		_now.stand = 0.46       # clear of the title
		_now.modulate.a = 0.0
		_pics.add_child(_now)
		var tw := _now.create_tween()
		tw.tween_property(_now, "modulate:a", 1.0, FADE)
		tw.tween_callback(func():
			_live(at == 0)
			if is_instance_valid(old):
				old.queue_free())
	else:
		_live(true)
		if old:
			var tw := old.create_tween()
			tw.tween_property(old, "modulate:a", 0.0, FADE)
			tw.tween_callback(old.queue_free)
	Poster.fetch(SLIDES[_after(k) if _after(k) > 0 else 1][0])
	var tc := _caption.create_tween()
	tc.tween_property(_caption, "modulate:a", 0.0, 0.4)
	tc.tween_callback(_words)
	tc.tween_property(_caption, "modulate:a", 1.0, 0.8)


## The live scene rests while a picture covers it.
func _live(on: bool) -> void:
	_stage.visible = on
	_stage.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED


func _words() -> void:
	var i := MewarCampaign.index_of(SLIDES[at][1])
	if i < 0:
		_head.text = "Winning Back Mewar"
		_sub.text = "Maharana Pratap, 1576 to 1597"
		return
	var s: Dictionary = MewarCampaign.STOPS[i]
	_head.text = "%d.  %s" % [i + 1, s.name]
	_sub.text = "%s.  %s" % [s.when, s.line]


## Which stop is on show, for the banners.
func stop() -> int:
	return MewarCampaign.index_of(SLIDES[at][1])


## Dusk gathers at the edges, so the words on both sides can be read.
class _Veil extends Control:
	func _draw() -> void:
		var c := Color(0.07, 0.03, 0.08)
		var w := size.x
		var h := size.y
		var a := w - 440.0                 # the words are as wide on every screen; on a narrow one they stand over the picture
		var b := maxf(w * 0.80, a + 60.0)
		draw_polygon([Vector2(minf(w * 0.46, a - 190.0), 0), Vector2(a, 0), Vector2(a, h), Vector2(minf(w * 0.46, a - 190.0), h)], [Color(c, 0.0), Color(c, 0.70), Color(c, 0.70), Color(c, 0.0)])
		draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, h), Vector2(a, h)], [Color(c, 0.70), Color(c, 0.80), Color(c, 0.80), Color(c, 0.70)])
		draw_rect(Rect2(b, 0, w - b, h), Color(c, 0.80))
		draw_polygon([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.36), Vector2(0, h * 0.36)], [Color(c, 0.55), Color(c, 0.2), Color(c, 0.0), Color(c, 0.0)])
		draw_polygon([Vector2(0, h * 0.60), Vector2(w, h * 0.60), Vector2(w, h), Vector2(0, h)], [Color(c, 0.0), Color(c, 0.0), Color(c, 0.5), Color(c, 0.85)])


## One stop: its banner flies red once it is won.
class _Flag extends Button:
	var stop := 0
	var show: MenuShow
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(62, 62)
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var mine := MewarCampaign.won(MewarCampaign.STOPS[stop].id)
		var on := show.stop() == stop
		var foot := Vector2(14, 56)
		var top := Vector2(14, 10)
		draw_line(foot, top, Color("e9c98a") if on else Color(0.85, 0.72, 0.5, 0.55), 2.0, true)
		draw_circle(top, 2.6, Color(Game.C_GOLD, 1.0 if on else 0.6))
		var c := Color("c0301c") if mine else Color(0.93, 0.85, 0.68, 0.22)
		if on:
			c = c.lightened(0.18)
			c.a = maxf(c.a, 0.38)
		const N := 6
		for k in N:
			var a := top + Vector2(k / float(N) * 34.0, 2.0 + sin(_t * 3.4 - k * 0.8 + stop) * 2.2 * k / N)
			var b := top + Vector2((k + 1) / float(N) * 34.0, 2.0 + sin(_t * 3.4 - (k + 1) * 0.8 + stop) * 2.2 * (k + 1) / N)
			draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, 21), a + Vector2(0, 21)]), c)
			if mine:
				draw_colored_polygon(PackedVector2Array([a + Vector2(0, 18), b + Vector2(0, 18), b + Vector2(0, 21), a + Vector2(0, 21)]), Color("e9a93a"))
		var f := UiKit.HEAD
		draw_string(f, top + Vector2(11, 18), str(stop + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff0cc") if on or mine else Color(1.0, 0.94, 0.8, 0.75))
		if on:
			draw_line(foot + Vector2(-6, 3), foot + Vector2(36, 3), Game.C_GOLD, 2.0, true)
