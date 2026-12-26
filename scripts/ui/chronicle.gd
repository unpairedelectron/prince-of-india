class_name Chronicle
extends Control
## The page before a chapter: what happened since the last one, and why he
## rides now. Every passage says what it rests on. The chapter loads behind it.

## The stop whose page is shown ("epilogue" after the last one, then "next").
static var stop := ""
const EVERY := 2.6              ## seconds from one passage to the next

var _words: VBoxContainer
var _parts: Array[Control] = []
var _tale: Array = []
var _pics: Control
var _pic: Poster
var _shown := 0
var _wait := 0.6
var _go: Button
var _scene := ""
var _then := ""                 ## the page after this one, where no chapter follows
var _asked := false
var _film: Film


## Open the page of a stop, and the chapter after it.
static func open(id: String) -> void:
	stop = id
	Game.goto(Game.SCENE_CHRONICLE)


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var i := MewarCampaign.index_of(stop)
	var s: Dictionary = MewarCampaign.STOPS[i] if i >= 0 else (MewarCampaign.NEXT if stop == "next" else MewarCampaign.EPILOGUE)
	_then = s.get("then", "")
	_scene = s.get("scene", "")
	var back := ColorRect.new()
	back.color = Color(0.05, 0.03, 0.07)
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	_pics = Control.new()
	_pics.mouse_filter = MOUSE_FILTER_IGNORE
	_pics.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_pics)
	_tale = s.tale
	_show(_picture(0, s.get("poster", s.id)), 0.0)
	for k in _tale.size():
		Poster.fetch(_picture(k, _pic.id))
	var veil := _Veil.new()
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(PRESET_FULL_RECT)
	add_child(veil)
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	_words = VBoxContainer.new()
	_words.add_theme_constant_override("separation", 14)
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_words)
	_words.anchor_left = 0.5
	_words.anchor_right = 1.0
	_words.anchor_top = 0.5
	_words.anchor_bottom = 0.5
	_words.offset_left = 30.0
	_words.offset_right = -64.0 - edge.right
	_words.grow_vertical = GROW_DIRECTION_BOTH
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", -6)
	head.mouse_filter = MOUSE_FILTER_IGNORE
	head.add_child(UiKit.label("Chapter %d  ·  %s" % [i + 1, s.when] if i >= 0 else str(s.when), 22, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	head.add_child(UiKit.label(s.name, 58, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_words.add_child(head)
	for p in s.tale:
		var part := VBoxContainer.new()
		part.add_theme_constant_override("separation", -3)
		part.mouse_filter = MOUSE_FILTER_IGNORE
		part.add_child(UiKit.label(p[0], 13, Color(Game.C_GOLD, 0.8), HORIZONTAL_ALIGNMENT_LEFT))
		var l := UiKit.label(p[1], 23, Color("f6ead0"), HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		part.add_child(l)
		part.modulate.a = 0.0
		_words.add_child(part)
		_parts.append(part)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	_words.add_child(row)
	_go = UiKit.button(s.get("go", "Ride out"), _begin, 280)
	row.add_child(_go)
	row.add_child(UiKit.button("Map", func(): Game.goto(Game.SCENE_MAP), 130))
	_go.grab_focus.call_deferred()
	if _scene != "" and not ResourceLoader.has_cached(_scene):
		ResourceLoader.load_threaded_request(_scene)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.7)
	if s.has("film") and Film.waits(s.film):        # how the last chapter ended
		Audio.stop_all_loops()
		_film = Film.show_on(self, s.film)
		_film.over.connect(func():
			_film = null
			_wait = 0.9
			Audio.play_music("mewar"))
	else:
		Audio.play_music("mewar")


func _process(delta: float) -> void:
	if _film:
		return
	_wait -= delta
	if _wait <= 0.0 and _shown < _parts.size():
		_next()
	if _asked and _loaded():
		_asked = false
		Audio.stop_all_loops()
		Game.goto(_scene)


## A passage can bring its own picture along (its third entry); the picture stays
## until another comes.
func _picture(k: int, otherwise: String) -> String:
	return _tale[k][2] if (_tale[k] as Array).size() > 2 else otherwise


func _show(id: String, fade: float) -> void:
	if _pic and _pic.id == id:
		return
	var old := _pic
	_pic = Poster.new(id)
	_pic.stand = 0.27
	_pics.add_child(_pic)
	if fade > 0.0:
		_pic.modulate.a = 0.0
		var tw := _pic.create_tween()
		tw.tween_property(_pic, "modulate:a", 1.0, fade)
		if old:
			tw.tween_callback(old.queue_free)


func _next() -> void:
	_show(_picture(_shown, _pic.id), 1.4)
	create_tween().tween_property(_parts[_shown], "modulate:a", 1.0, 0.9)
	_shown += 1
	_wait = EVERY


func _loaded() -> bool:
	return ResourceLoader.has_cached(_scene) or ResourceLoader.load_threaded_get_status(_scene) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _begin() -> void:
	if _then != "":
		open(_then)
		return
	if _scene == "":
		Game.goto(Game.SCENE_MENU)
		return
	_asked = true
	_go.text = "Riding out ..."
	_go.disabled = true


## A tap beside the buttons brings the next passage at once.
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		Game.goto(Game.SCENE_MAP)
	elif e is InputEventMouseButton and e.pressed and _shown < _parts.size():
		_next()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Game.goto(Game.SCENE_MAP)


class _Veil extends Control:
	func _draw() -> void:
		var c := Color(0.055, 0.03, 0.07)
		var w := size.x
		var h := size.y
		for f in [[0.30, 0.56, 0.0, 0.86], [0.56, 1.0, 0.86, 0.94]]:
			draw_polygon([Vector2(w * f[0], 0), Vector2(w * f[1], 0), Vector2(w * f[1], h), Vector2(w * f[0], h)], [Color(c, f[2]), Color(c, f[3]), Color(c, f[3]), Color(c, f[2])])
		draw_polygon([Vector2(0, h * 0.7), Vector2(w, h * 0.7), Vector2(w, h), Vector2(0, h)], [Color(c, 0.0), Color(c, 0.0), Color(c, 0.6), Color(c, 0.6)])
