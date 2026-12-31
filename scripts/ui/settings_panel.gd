class_name SettingsPanel
extends PanelContainer
## Shared settings: touch button opacity & size, touch controls mode, volumes.

signal closed


func _ready() -> void:
	theme = UiKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	add_child(page)
	var head := HBoxContainer.new()
	page.add_child(head)
	var title := UiKit.label("Settings", 34, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for l: String in Hindi.NAMES:
		var b := UiKit.button(Hindi.NAMES[l], func(): Hindi.choose(l), 140)
		b.name = "Lang_" + l
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size.y = 44
		b.toggle_mode = true
		b.button_pressed = Hindi.now() == l
		head.add_child(b)
	Game.settings_changed.connect(_mark_language)
	var sides := HBoxContainer.new()             # two columns: one was taller than a phone
	sides.add_theme_constant_override("separation", 44)
	page.add_child(sides)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	sides.add_child(v)
	v.add_child(_slider("Button opacity", "button_opacity", 0.15, 1.0))
	v.add_child(_slider("Button size", "button_scale", 0.75, 1.3))
	v.add_child(_slider("Music volume", "music_volume", 0.0, 1.0))
	v.add_child(_slider("Effects volume", "sfx_volume", 0.0, 1.0))
	v.add_child(_choice("Touch controls", ["Auto", "On", "Off"], ["auto", "on", "off"], "touch_controls"))
	v.add_child(_choice("Vibration", ["On", "Off"], [true, false], "vibration"))
	v.add_child(_choice("Shake, flashes", ["Full", "Gentle", "None"], [1.0, 0.4, 0.0], "shake"))
	v.add_child(_choice("Words", ["Usual size", "Bigger"], [false, true], "big_words"))
	v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 500
	sides.add_child(v)
	var keys := Game.DIFFICULTY.keys()
	var note := UiKit.label(Game.difficulty().text, 18, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_choice("Difficulty", keys.map(func(k): return Game.DIFFICULTY[k].label), keys, "difficulty", func(_x): note.text = Game.difficulty().text))
	v.add_child(note)
	v.add_child(UiKit.label("Enemy speed changes from the next fight or level.", 17, Color(0.75, 0.7, 0.62), HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(_choice("Guard help", ["Off", "On: the dhal comes up by itself"], [false, true], "guard_help"))
	v.add_child(_choice("Clear figures", ["Off", "On: an edge round the fighters"], [false, true], "clear_figures"))
	var looks := Picture.LOOKS.keys()
	v.add_child(_choice("Detail", looks.map(func(w): return Picture.LOOKS[w]), looks, "effects"))
	var ways := Picture.CHOICES.keys()
	v.add_child(_choice("Picture", ways.map(func(w): return Picture.CHOICES[w]), ways, "picture", func(w): Game.picture.choose(w)))
	var shut := UiKit.button("Close", _close)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	page.add_child(foot)
	if Game.touch_controls_enabled():
		_move = UiKit.button("Move the buttons", _places)
		_move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(_move)
	if Game.with_pad or not Input.get_connected_joypads().is_empty():
		var pad := UiKit.button("Controller", _pad)
		pad.name = "Pad"
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(pad)
	shut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(shut)
	if Game.with_pad or not Game.touch_controls_enabled():
		shut.grab_focus.call_deferred()


var _move: Button

func _places() -> void:
	visible = false
	ButtonPlaces.open(self, func(): visible = true)


func _pad() -> void:
	visible = false
	PadPage.open(self, func():
		visible = true
		(find_child("Pad", true, false) as Button).grab_focus())


## One line: a name and what may be chosen. `then` is told the value.
func _choice(text: String, words: Array, values: Array, key: String, then := Callable()) -> Control:
	var h := HBoxContainer.new()
	h.add_child(_name(text))
	var o := OptionButton.new()
	for w in words:
		o.add_item(w)
	o.selected = maxi(0, values.find(Game.settings.get(key, values[0])))
	o.item_selected.connect(func(i):
		Game.set_setting(key, values[i])
		if then.is_valid():
			then.call(values[i]))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(o)
	return h


func _name(text: String) -> Label:
	var l := UiKit.label(text, 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size.x = 180
	return l


func _slider(text: String, key: String, lo: float, hi: float) -> Control:
	var h := HBoxContainer.new()
	var l := UiKit.label(text, 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size.x = 220
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(260, 40)
	s.value_changed.connect(func(val): Game.set_setting(key, val))
	h.add_child(s)
	return h


func _mark_language() -> void:
	for l: String in Hindi.NAMES:
		(find_child("Lang_" + l, true, false) as Button).set_pressed_no_signal(Hindi.now() == l)


func _close() -> void:
	closed.emit()
	queue_free()
