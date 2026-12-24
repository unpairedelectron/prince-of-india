class_name SettingsPanel
extends PanelContainer
## Shared settings: touch button opacity & size, touch controls mode, volumes.

signal closed


func _ready() -> void:
	theme = UiKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.add_child(UiKit.label("Settings", 34, Game.C_GOLD))
	v.add_child(_slider("Button opacity", "button_opacity", 0.15, 1.0))
	v.add_child(_slider("Button size", "button_scale", 0.75, 1.3))
	v.add_child(_slider("Music volume", "music_volume", 0.0, 1.0))
	v.add_child(_slider("Effects volume", "sfx_volume", 0.0, 1.0))
	var h := HBoxContainer.new()
	h.add_child(UiKit.label("Touch controls", 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	var opt := OptionButton.new()
	for o in ["auto", "on", "off"]:
		opt.add_item(o.capitalize())
	opt.selected = ["auto", "on", "off"].find(Game.settings.touch_controls)
	opt.item_selected.connect(func(i): Game.set_setting("touch_controls", ["auto", "on", "off"][i]))
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(opt)
	v.add_child(h)
	var dh := HBoxContainer.new()
	dh.add_child(UiKit.label("Difficulty", 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	var dopt := OptionButton.new()
	var keys := Game.DIFFICULTY.keys()
	for k in keys:
		dopt.add_item(Game.DIFFICULTY[k].label)
	dopt.selected = keys.find(Game.settings.get("difficulty", "normal"))
	var note := UiKit.label(Game.difficulty().text, 16, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	dopt.item_selected.connect(func(i):
		Game.set_setting("difficulty", keys[i])
		note.text = Game.difficulty().text)
	dopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dopt)
	v.add_child(dh)
	v.add_child(note)
	v.add_child(UiKit.label("Takes effect from the next checkpoint or level.", 14, Color(0.75, 0.7, 0.62), HORIZONTAL_ALIGNMENT_LEFT))
	var eh := HBoxContainer.new()
	eh.add_child(UiKit.label("Visual effects", 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	var eopt := OptionButton.new()
	eopt.add_item("High (lights, bloom)")
	eopt.add_item("Low (older phones)")
	eopt.selected = 0 if Game.settings.get("effects", "high") == "high" else 1
	eopt.item_selected.connect(func(i): Game.set_setting("effects", ["high", "low"][i]))
	eopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eh.add_child(eopt)
	v.add_child(eh)
	v.add_child(UiKit.button("Close", _close))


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


func _close() -> void:
	closed.emit()
	queue_free()
