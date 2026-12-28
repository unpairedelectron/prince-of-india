class_name ButtonPlaces
extends Control
## The player puts every button, and the pad, where the thumbs want them. What is
## kept is a share of the screen's width and height, so it fits a folded phone too.

const BUTTONS := [["attack", "attack", Vector2(-125, -135), 86.0], ["jump", "jump", Vector2(-305, -85), 58.0],
	["block", "block", Vector2(-110, -330), 58.0], ["dodge", "dodge", Vector2(-285, -265), 52.0],
	["special", "special", Vector2(-440, -110), 46.0], ["horse", "gallop", Vector2(-440, -240), 50.0],
	["swap", "bhala", Vector2(-245, -400), 46.0], ["final", "final", Vector2(-430, -400), 72.0]]      # the last one last: it looks for room
const TOP := 150.0                 ## above it are the strength bars

signal closed
var _parts := {}                   ## name -> [node, radius]
var _held := ""
var _from := Vector2.ZERO          ## where it was, should it be let go on top of another
var _grip := Vector2.ZERO


## Where button `key` belongs: the player's own place, or `usual`.
static func at(key: String, usual: Vector2, vs: Vector2, r: float) -> Vector2:
	var p: Variant = (Game.settings.get("places", {}) as Dictionary).get(key)
	if not p is Array or (p as Array).size() != 2:
		return usual
	return inside(Vector2(float(p[0]) * vs.x, float(p[1]) * vs.y), vs, r)


## The usual place, or the nearest one with nothing on it: the others may have
## been moved there. `others`: [position, radius] of each.
static func with_room(usual: Vector2, vs: Vector2, r: float, others: Array) -> Vector2:
	var best := inside(usual, vs, r)
	var free := func(p: Vector2) -> bool: return others.all(func(o): return p.distance_to(o[0]) >= (r + o[1]) * 0.93)
	if free.call(best):
		return best
	var far := INF
	for x in range(int(r) + 6, int(vs.x - r) - 6, 20):
		for y in range(int(TOP + r), int(vs.y - r) - 6, 20):
			var p := Vector2(x, y)
			if p.distance_to(usual) < far and free.call(p):
				far = p.distance_to(usual)
				best = p
	return best


static func inside(p: Vector2, vs: Vector2, r: float) -> Vector2:
	return Vector2(clampf(p.x, r + 6.0, vs.x - r - 6.0), clampf(p.y, TOP + r, vs.y - r - 6.0))


static func open(from: Node, then: Callable) -> ButtonPlaces:
	var l := CanvasLayer.new()
	l.layer = 90
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child(l)
	var e := ButtonPlaces.new()
	l.add_child(e)
	e.closed.connect(func():
		l.queue_free()
		then.call())
	return e


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.06, 0.10, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.offset_top = 14.0
	top.add_theme_constant_override("separation", 6)
	top.add_child(UiKit.label("Slide each button to where your thumb wants it", 26, Game.C_GOLD))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.add_child(UiKit.button("Swap sides", mirror, 210.0))
	row.add_child(UiKit.button("Usual places", usual, 210.0))
	var ready := UiKit.button("Done", _done, 210.0)
	row.add_child(ready)
	ready.grab_focus.call_deferred()
	top.add_child(row)
	add_child(top)
	_lay.call_deferred()


func _lay() -> void:
	for p in _parts.values():
		p[0].queue_free()
	_parts.clear()
	var vs := get_viewport_rect().size
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	var k: float = Game.settings.button_scale
	var br := Vector2(vs.x - 30 - edge.right, vs.y - 30)
	for s in BUTTONS:
		var b := TouchButton.new()
		b.configure(s[3] * k, s[1], "")
		b.shape = null                             # only its picture: it does nothing here
		b.position = at(s[0], br + s[2] * k, vs, s[3] * k)
		if s[0] == "final" and not (Game.settings.get("places", {}) as Dictionary).has("final"):
			b.position = with_room(b.position, vs, s[3] * k, _parts.values().map(func(q): return [q[0].position, q[1]]))
		add_child(b)
		_parts[s[0]] = [b, s[3] * k]
	var pad := TouchStick.new()
	pad.radius = 105.0 * k
	pad.home = at("pad", Vector2(30 + edge.left, vs.y - 30) + Vector2(135, -135) * k, vs, pad.radius)
	pad.position = pad.home
	add_child(pad)
	pad.set_process_input(false)
	_parts["pad"] = [pad, pad.radius]


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			for key in _parts:
				var n: Node2D = _parts[key][0]
				if n.position.distance_to(e.position) < _parts[key][1]:
					_held = key
					_from = n.position
					_grip = n.position - e.position
		elif _held != "":
			_let_go()
	elif e is InputEventMouseMotion and _held != "":
		var n: Node2D = _parts[_held][0]
		n.position = inside(e.position + _grip, get_viewport_rect().size, _parts[_held][1])
		n.modulate = Color(1.0, 0.45, 0.4) if _over(_held) else Color(1.0, 0.95, 0.7)


## On top of another one it cannot stay.
func _let_go() -> void:
	var n: Node2D = _parts[_held][0]
	n.modulate = Color.WHITE
	if _over(_held):
		create_tween().tween_property(n, "position", _from, 0.15)
	else:
		_keep(_held, n.position)
		Audio.sfx("ui", 0.02, -6.0)
	_held = ""


func _over(key: String) -> bool:
	for o in _parts:
		if o != key and (_parts[o][0] as Node2D).position.distance_to((_parts[key][0] as Node2D).position) < (float(_parts[o][1]) + float(_parts[key][1])) * 0.92:
			return true
	return false


func _keep(key: String, p: Vector2) -> void:
	var vs := get_viewport_rect().size
	var all: Dictionary = (Game.settings.get("places", {}) as Dictionary).duplicate()
	all[key] = [p.x / vs.x, p.y / vs.y]
	Game.set_setting("places", all)


## For the left hand: everything changes sides.
func mirror() -> void:
	var vs := get_viewport_rect().size
	var all := {}
	for key in _parts:
		var p: Vector2 = (_parts[key][0] as Node2D).position
		all[key] = [1.0 - p.x / vs.x, p.y / vs.y]
	Game.set_setting("places", all)
	_lay()


func usual() -> void:
	Game.set_setting("places", {})
	_lay()


func _done() -> void:
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_done()
