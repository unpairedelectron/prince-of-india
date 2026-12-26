class_name Film
extends Control
## A short film between two chapters, over everything else on the page. A tap
## (or any key) ends it. Art, made with Kling AI: not a scene of the game.

signal over

var _v: VideoStreamPlayer
var _t := 0.0
var _gone := false
var _hint: Label


## Is it there, and has it not been shown yet?
static func waits(id: String) -> bool:
	return ResourceLoader.exists(file(id)) and not (Game.progress.get("films", {}) as Dictionary).get(id, false)


static func file(id: String) -> String:
	return "res://assets/film/%s.ogv" % id


static func show_on(where: Control, id: String) -> Film:
	var f := Film.new()
	f.name = id
	f.set_anchors_preset(PRESET_FULL_RECT)
	f.mouse_filter = MOUSE_FILTER_STOP
	where.add_child(f)
	var seen: Dictionary = Game.progress.get("films", {})
	seen[id] = true
	Game.progress["films"] = seen
	Game.save_game()
	return f


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	_v = VideoStreamPlayer.new()
	_v.stream = load(file(name))
	_v.expand = true
	_v.volume_db = linear_to_db(maxf(0.0001, float(Game.settings.get("music_volume", 0.7)))) + 3.0
	_v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_v)
	_v.finished.connect(_end)
	resized.connect(_fit)
	_hint = UiKit.label("Tap to go on", 18, Color("f6ead0"), HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_hint.offset_top = -44.0
	_hint.offset_right = -40.0
	_hint.modulate.a = 0.0
	add_child(_hint)
	_fit()
	_v.play()


## The whole height of the screen; a little of the wide sides is cut.
func _fit() -> void:
	var film := Vector2(1248, 528)
	var k := maxf(size.x / film.x, size.y / film.y) if size.x / maxf(1.0, size.y) > 1.9 else size.x / film.x
	_v.size = film * k
	_v.position = (size - _v.size) * Vector2(0.42, 0.5)


func _process(delta: float) -> void:
	_t += delta
	_hint.modulate.a = 0.6 * clampf(_t - 1.5, 0.0, 1.0)
	if _t > 14.0 or (_t > 2.0 and not _v.is_playing()):      # it never holds anybody up
		_end()


func _input(e: InputEvent) -> void:
	if _gone or _t < 0.8:
		return
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if _gone:
		return
	_gone = true
	over.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.7)
	tw.tween_callback(queue_free)
