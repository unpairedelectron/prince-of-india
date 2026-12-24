class_name Hud3D
extends CanvasLayer
## HUD and touch controls for the 3D mode: vitals, objective, toasts, a
## floating joystick (left half) and action buttons (right side).

var hero: Hero3D
var _hp: ProgressBar
var _st: ProgressBar
var _veer: ProgressBar
var _obj: Label
var _toast: Label
var _toast_t := 0.0
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_label: Label
var _stick: _Stick
var fade: ColorRect


func _ready() -> void:
	layer = 40
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)
	var tl := VBoxContainer.new()
	tl.position = Vector2(24, 18)
	root.add_child(tl)
	_hp = UiKit.bar(Color("c0392b"), 260, 18)
	_st = UiKit.bar(Color("d9a441"), 220, 12)
	_veer = UiKit.bar(Color("e8892b"), 220, 12)
	for pair in [["HEALTH", _hp], ["STAMINA", _st], ["VEER", _veer]]:
		var h := HBoxContainer.new()
		var l := UiKit.label(pair[0], 13, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size.x = 74
		h.add_child(l)
		h.add_child(pair[1])
		tl.add_child(h)
	_veer.value = 0
	_obj = UiKit.label("", 20, Color("f3e3c0"))
	_obj.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_obj.position = Vector2(-300, 16)
	_obj.custom_minimum_size = Vector2(600, 0)
	root.add_child(_obj)
	_toast = UiKit.label("", 30, Game.C_GOLD)
	_toast.set_anchors_preset(Control.PRESET_CENTER)
	_toast.position = Vector2(-300, -120)
	_toast.custom_minimum_size = Vector2(600, 0)
	root.add_child(_toast)
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.position = Vector2(-260, -90)
	_boss_box.visible = false
	_boss_label = UiKit.label("", 22, Game.C_GOLD)
	_boss_bar = UiKit.bar(Color("b3261e"), 520, 16)
	_boss_box.add_child(_boss_label)
	_boss_box.add_child(_boss_bar)
	root.add_child(_boss_box)
	var tag := UiKit.label("3D PREVIEW  -  realistic characters (MakeHuman CC0) + CMU motion capture", 13, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tag.position = Vector2(-620, 14)
	tag.custom_minimum_size = Vector2(600, 0)
	root.add_child(tag)
	if Game.touch_controls_enabled():
		_build_touch()
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.0)


func _build_touch() -> void:
	_stick = _Stick.new()
	add_child(_stick)
	var vs := get_viewport().get_visible_rect().size
	var br := Vector2(vs.x - 30, vs.y - 30)
	for spec in [["attack", "attack", Vector2(-120, -130), 70], ["jump", "jump", Vector2(-280, -90), 56],
			["block", "block", Vector2(-100, -300), 50], ["dodge", "dodge", Vector2(-260, -250), 48],
			["special", "special", Vector2(-420, -110), 44]]:
		var b := TouchButton.new()
		add_child(b)
		b.configure(spec[3], spec[1], spec[0], false)
		b.position = br + spec[2]


func bind(h: Hero3D) -> void:
	hero = h
	h.health_changed.connect(func(c, m): _hp.max_value = m; _hp.value = c)
	h.stamina_changed.connect(func(c, m): _st.max_value = m; _st.value = c)
	h.veer_changed.connect(func(c, m): _veer.max_value = m; _veer.value = c)
	_hp.max_value = h.MAX_HP
	_hp.value = h.hp
	_st.value = h.stamina


func objective(t: String) -> void:
	_obj.text = t


func toast(t: String, dur := 2.0) -> void:
	_toast.text = t
	_toast_t = dur
	_toast.modulate.a = 1.0


func show_boss(f: Foe3D) -> void:
	_boss_label.text = f.display_name
	_boss_bar.max_value = f.max_hp
	_boss_box.visible = true
	_boss_box.set_meta("foe", f)


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t / 0.5, 0.0, 1.0)
	if _boss_box.visible:
		var f: Foe3D = _boss_box.get_meta("foe")
		_boss_bar.value = maxf(0.0, f.hp)
		if not f.alive():
			_boss_box.visible = false
	if hero and _stick:
		hero.touch_move = _stick.value


## Floating joystick on the left half of the screen.
class _Stick extends Control:
	var value := Vector2.ZERO
	var _index := -1
	var _origin := Vector2.ZERO
	var _pos := Vector2.ZERO

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _input(e: InputEvent) -> void:
		var vs := get_viewport().get_visible_rect().size
		if e is InputEventScreenTouch:
			if e.pressed and e.position.x < vs.x * 0.42 and _index == -1:
				_index = e.index
				_origin = e.position
				_pos = e.position
			elif not e.pressed and e.index == _index:
				_index = -1
				value = Vector2.ZERO
			queue_redraw()
		elif e is InputEventScreenDrag and e.index == _index:
			_pos = e.position
			var d := _pos - _origin
			value = d.limit_length(90.0) / 90.0
			queue_redraw()

	func _draw() -> void:
		if _index == -1:
			return
		draw_circle(_origin, 90.0, Color(0.1, 0.08, 0.18, 0.35))
		draw_arc(_origin, 90.0, 0, TAU, 40, Color(Game.C_GOLD, 0.7), 3.0)
		draw_circle(_origin + value * 90.0, 34.0, Color(1, 0.93, 0.8, 0.6))
