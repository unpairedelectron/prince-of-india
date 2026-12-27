extends Control
## Between the first chapter and the others: what is still to come, how large it
## is, and how far it has got. Opens the waiting chapter by itself when all is there.

var _bar: ProgressBar
var _line: Label
var _go: Button


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	add_child(Poster.new("home"))
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.07, 0.62)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(PRESET_FULL_RECT)
	add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label("The rest of the story", 36, Game.C_GOLD))
	v.add_child(UiKit.label("Six more chapters, from the Aravalli hills to Dewair in 1606.\nThey are downloaded once and stay on this device.", 20))
	_bar = UiKit.bar(Game.C_SAFFRON, 620, 18)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(_bar)
	_line = UiKit.label("", 18)
	_line.custom_minimum_size.x = 640
	v.add_child(_line)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	_go = UiKit.button("Download", Extras.start, 260)
	row.add_child(_go)
	row.add_child(UiKit.button("Play Haldighati", func(): Game.goto("res://scenes/side/haldighati.tscn"), 260))
	row.add_child(UiKit.button("Back", _back, 160))
	Extras.asked = true
	Extras.changed.connect(_show)
	_show()
	_go.grab_focus.call_deferred()


func _back() -> void:
	Extras.then = ""
	Game.goto(Game.SCENE_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _show() -> void:
	var s := Extras.state
	if s == Extras.READY:
		Extras.changed.disconnect(_show)     # once is enough: we are on our way
		set_process(false)
		var to := Extras.then if Extras.then != "" else Game.SCENE_MENU
		Extras.then = ""
		Game.goto(to)
		return
	_go.disabled = s == Extras.LOADING
	_go.text = {Extras.LOADING: "Downloading", Extras.FAILED: "Try again"}.get(s, "Download")
	_process(0.0)


func _process(_d: float) -> void:
	_bar.value = Extras.share()
	match Extras.state:
		Extras.LOADING:
			_line.text = "%s of %s.  You can play Haldighati meanwhile." % [Extras.mb(Extras.done()), Extras.mb(Extras.total())]
		Extras.FAILED:
			_line.text = Extras.why + "  What has arrived is kept."
		_:
			_line.text = "%s to download. Wi-Fi is best." % Extras.mb(Extras.total() - Extras.done())
