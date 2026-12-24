class_name CampaignMap
extends Control
## The map of Mewar: whose banner flies where, and where to ride next.
## The land is real (elevation data, painted); the colour of the ground around a
## place shows who holds it, and is a game device, not a record of borders.

const LAND := preload("res://assets/map/mewar.jpg")
const REACH := 0.105            ## how far a hold spreads, in picture heights
const ZOOM := 1.15
const PANEL_W := 420.0

## Set by a chapter as it is won: the map opens by raising your banner there.
static var just_won := ""

var _land: TextureRect
var _mat: ShaderMaterial
var _over: _Marks
var _panel: PanelContainer
var _box: VBoxContainer
var _title: VBoxContainer
var _pins: Array[Button] = []
var _back: Button
var places: Array = []          ## the stops, then Chittor
var chosen := 0
var raise := 1.0                ## 0..1 while a new banner goes up
var road := 1.0                 ## 0..1 while the road to the next stop is drawn
var _fresh := -1


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	places = MewarCampaign.STOPS.duplicate()
	places.append(MewarCampaign.CHITTOR)
	_land = TextureRect.new()
	_land.texture = LAND
	_land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/campaign_map.gdshader")
	_mat.set_shader_parameter("aspect", Vector2(LAND.get_width() / float(LAND.get_height()), 1.0))
	_land.material = _mat
	add_child(_land)
	_over = _Marks.new()
	_over.map = self
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	for i in places.size():
		var b := Button.new()
		b.size = Vector2(92, 92)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.tooltip_text = places[i].name
		b.pressed.connect(func():
			Audio.sfx("ui", 0.02, -6.0)
			choose(i))
		add_child(b)
		_pins.append(b)
	_title = VBoxContainer.new()
	_title.add_theme_constant_override("separation", -4)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(UiKit.label("Mewar", 60, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_title.add_child(UiKit.label(_standing(), 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	for l in _title.get_children():
		l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.08, 0.75))
		l.add_theme_constant_override("outline_size", 8)
	add_child(_title)
	_panel = PanelContainer.new()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	add_child(_panel)
	_back = UiKit.button("Main menu", func(): Game.goto(Game.SCENE_MENU), 200)
	add_child(_back)
	resized.connect(_layout)
	_layout()
	for i in MewarCampaign.STOPS.size():
		if just_won == MewarCampaign.STOPS[i].id and MewarCampaign.won(just_won):
			_fresh = i
	just_won = ""
	var next := MewarCampaign.next_index()
	choose(_fresh if _fresh >= 0 else maxi(next, 0))
	if _fresh >= 0:
		_raise_banner()
	_wash()
	Audio.play_music("gogunda_theme")


func _standing() -> String:
	var n := 0
	for s in MewarCampaign.STOPS:
		n += int(MewarCampaign.won(s.id))
	if n == 0:
		return "The Rana has bowed to no one. Ride out."
	return "Your banner flies at %d of %d places" % [n, MewarCampaign.STOPS.size()]


## Where a longitude and latitude fall on the screen.
func spot(at: Vector2) -> Vector2:
	return _land.position + MewarCampaign.uv(at) * _land.size


func _layout() -> void:
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0, "top": 0.0, "bottom": 0.0}
	var tex := Vector2(LAND.get_size())
	var k := maxf(size.y * ZOOM / tex.y, size.x / tex.x)
	_land.size = tex * k
	# the heart of Mewar sits in the middle of what the card leaves free
	var heart := MewarCampaign.uv(Vector2(73.86, 24.83)) * _land.size
	var want := Vector2((size.x - PANEL_W - edge.right) * 0.5, size.y * 0.52) - heart
	_land.position = want.clamp(size - _land.size, Vector2.ZERO)
	for i in places.size():
		_pins[i].position = spot(places[i].at) - _pins[i].size * 0.5 + Vector2(0, -14)
	_title.position = Vector2(48 + edge.left, 24)
	_panel.custom_minimum_size = Vector2(PANEL_W, 0)
	_panel.size = Vector2(PANEL_W, 0)
	_back.position = Vector2(48 + edge.left, size.y - 88)
	_place_panel.call_deferred()


func _place_panel() -> void:
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"right": 0.0}
	_panel.reset_size()
	_panel.position = Vector2(size.x - PANEL_W - 40 - edge.right, (size.y - _panel.size.y) * 0.5)


func choose(i: int) -> void:
	chosen = i
	var s: Dictionary = places[i]
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var is_won := MewarCampaign.won(s.id)
	_box.add_child(UiKit.label(s.name, 38, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(UiKit.label(s.when, 20, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(_para(s.won if is_won and s.has("won") else s.text, 21, Color("f3e3c0")))
	if is_won and s.has("army"):
		_box.add_child(_para(s.army, 18, Game.C_SAFFRON))
	_box.add_child(UiKit.label(s.tag + ("\nMen coming over to Pratap: GAMEPLAY - FICTIONAL" if is_won and s.has("army") else ""), 14, Color(Game.C_GOLD, 0.85), HORIZONTAL_ALIGNMENT_LEFT))
	var go: Button = null
	if s.scene != "":
		go = UiKit.button("Ride again" if is_won else "Ride out", func():
			Audio.stop_all_loops()
			Game.goto(s.scene), 0)
		_box.add_child(go)
	elif s.id != "chittor":
		_box.add_child(_para("This chapter is still being made.", 18, Color(0.9, 0.85, 0.75, 0.75)))
	if go:
		go.grab_focus.call_deferred()
	else:
		_pins[i].grab_focus.call_deferred()
	_place_panel.call_deferred()


func _para(t: String, px: int, c: Color) -> Label:
	var l := UiKit.label(t, px, c, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = PANEL_W - 46
	return l


## Hand the shader who holds what.
func _wash() -> void:
	var a := LAND.get_width() / float(LAND.get_height())
	var at := PackedVector2Array()
	var side := PackedFloat32Array()
	var reach := PackedFloat32Array()
	for i in places.size():
		var u := MewarCampaign.uv(places[i].at)
		var mine := MewarCampaign.won(places[i].id)
		at.append(Vector2(u.x * a, u.y))
		if mine and i == _fresh and raise < 0.5:
			side.append(-1.0 if places[i].holder != "" else 0.0)      # the old hold shrinks first
			reach.append(REACH * (1.0 - raise * 2.0) - 0.02)
		elif mine:
			side.append(1.0)
			reach.append(REACH * 1.12 * (ease((raise - 0.5) * 2.0, 0.4) if i == _fresh else 1.0) - (0.03 * (1.0 - raise) if i == _fresh else 0.0))
		else:
			side.append(-1.0 if places[i].holder != "" else 0.0)
			reach.append(REACH)
	while at.size() < 8:
		at.append(Vector2(-9, -9))
		side.append(0.0)
		reach.append(0.0)
	_mat.set_shader_parameter("count", places.size())
	_mat.set_shader_parameter("at", at)
	_mat.set_shader_parameter("side", side)
	_mat.set_shader_parameter("size", reach)


func _raise_banner() -> void:
	raise = 0.0
	road = 0.0
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func(): Audio.sfx("victory", 0.0, -8.0))
	tw.tween_method(func(v: float):
		raise = v
		_wash(), 0.0, 1.0, 2.6)
	tw.tween_property(self, "road", 1.0, 1.4)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		Game.goto(Game.SCENE_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Game.goto(Game.SCENE_MENU)


## Roads, banners and names, drawn over the land.
class _Marks extends Control:
	const INK := Color(0.17, 0.07, 0.09)
	var map: CampaignMap
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var next := MewarCampaign.next_index()
		var last := next if next >= 0 else MewarCampaign.STOPS.size() - 1
		for i in range(1, last + 1):
			_road(map.spot(map.places[i - 1].at), map.spot(map.places[i].at), map.road if i == last else 1.0)
		var order := range(map.places.size())
		order.sort_custom(func(a, b): return map.places[a].at.y > map.places[b].at.y)      # nearer ones over farther
		for i in order:
			_place(i, i == next)

	## A dotted trail with a bend in it.
	func _road(a: Vector2, b: Vector2, part: float) -> void:
		var bend := (a + b) * 0.5 + (b - a).orthogonal() * 0.16
		var n := maxi(2, int(a.distance_to(b) / 11.0))
		for k in range(1, n):
			var f := k / float(n)
			if f > part:
				return
			var p := a.lerp(bend, f).lerp(bend.lerp(b, f), f)
			if p.distance_to(a) < 16.0 or p.distance_to(b) < 16.0:
				continue
			draw_circle(p + Vector2(1, 1.5), 3.6, Color(INK, 0.6))
			draw_circle(p, 2.8, Color("ffe2a6"))

	func _place(i: int, is_next: bool) -> void:
		var s: Dictionary = map.places[i]
		var p := map.spot(s.at)
		var mine := MewarCampaign.won(s.id)
		var up := map.raise if i == map._fresh else 1.0
		var on := i == map.chosen
		if is_next and map.road >= 1.0:
			var beat := fmod(_t * 0.7, 1.0)
			draw_arc(p, 14.0 + beat * 26.0, 0, TAU, 48, Color(1.0, 0.86, 0.5, 0.9 * (1.0 - beat)), 3.0, true)
		if on:
			draw_arc(p, 19.0, 0, TAU, 40, Color("ffe9bd"), 2.5, true)
		draw_circle(p + Vector2(1, 2), 11.0, Color(INK, 0.55))
		draw_circle(p, 10.0, INK)
		draw_arc(p, 9.0, 0, TAU, 32, Game.C_GOLD, 2.0, true)
		draw_circle(p, 3.6, Color("ffe2a6"))
		if mine and up >= 0.5:
			_banner(p, true, (up - 0.5) * 2.0, i)
		elif s.holder != "":
			_banner(p, false, 1.0 - up * 2.0 if mine else 1.0, i)
		var f := UiKit.HEAD
		var fs := 25 if on or is_next else 22
		var w := f.get_string_size(s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var q := p + (Vector2(-w - 27, 9) if s.get("side", 1) < 0 else Vector2(27, 9))
		draw_string_outline(f, q, s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(INK, 0.85))
		draw_string(f, q, s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff4d8") if on or is_next or mine else Color("ead9b8"))

	## The same banners that fly in the pass: red with a gold sun, or green.
	func _banner(p: Vector2, mewar: bool, height: float, seed_: int) -> void:
		if height <= 0.02:
			return
		var top := p + Vector2(0, -58)
		draw_line(p + Vector2(2, 0), top + Vector2(2, 1), Color(INK, 0.5), 4.0)
		draw_line(p, top, Color("5a3a22"), 3.0, true)
		draw_circle(top, 3.0, Game.C_GOLD)
		var c := Color("c0301c") if mewar else Color("2f5a40")
		var hem := Color("e9a93a") if mewar else Color("d8cfa0")
		var o := p + Vector2(1, -58.0 * height + (1.0 - height) * -4.0 + 3.0)
		var wide := 44.0
		var tall := 26.0
		const N := 9
		var up_ := PackedVector2Array()
		for k in N + 1:
			var f := k / float(N)
			up_.append(o + Vector2(f * wide, sin(_t * 4.2 - f * 5.0 + seed_) * 3.6 * f + f * 1.5))
		for k in N:
			var slope := (up_[k + 1].y - up_[k].y) * 0.09
			var a := up_[k]
			var b := up_[k + 1]
			var d := Vector2(0, tall)
			draw_colored_polygon(PackedVector2Array([a, b, b + d, a + d]), c.lightened(clampf(-slope, 0.0, 0.35)).darkened(clampf(slope, 0.0, 0.35)))
			draw_colored_polygon(PackedVector2Array([a + d * 0.86, b + d * 0.86, b + d, a + d]), hem)
		var mid := (up_[4] + up_[5]) * 0.5 + Vector2(-3, tall * 0.43)
		if mewar:
			for r in 12:
				draw_line(mid, mid + Vector2.from_angle(r * TAU / 12.0) * 8.4, Color("f0b84a"), 2.0, true)
			draw_circle(mid, 5.2, Color("f6c65c"))
		else:
			draw_arc(mid, 5.6, 0, TAU, 24, Color("d8cfa0"), 2.4, true)
