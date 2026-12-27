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
var _shop: Button                ## the armoury, with the gold he has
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
	_box.add_theme_constant_override("separation", 7)
	_panel.add_child(_box)
	add_child(_panel)
	_back = UiKit.button("Main menu", func(): Game.goto(Game.SCENE_MENU), 200)
	add_child(_back)
	_shop = UiKit.button("", _armoury, 236)
	_shop.name = "Armoury"
	add_child(_shop)
	_shop_words()
	resized.connect(_layout)
	_layout()
	for i in MewarCampaign.STOPS.size():
		if just_won == MewarCampaign.STOPS[i].id and MewarCampaign.won(just_won):
			_fresh = i
	just_won = ""
	var next := MewarCampaign.next_index()
	var half := MewarCampaign.index_of(Halfway.last())
	choose(_fresh if _fresh >= 0 else half if half >= 0 else maxi(next, 0))
	if _fresh >= 0:
		_raise_banner()
	_wash()
	Audio.play_music("mewar")
	var card := RewardCard.show_on(self, Gear.unseen())
	if card:
		card.over.connect(_shop.grab_focus)


## A page lies over the map: "back" is meant for that.
func _covered() -> bool:
	return get_children().any(func(c): return (c is RewardCard or c is ArmouryPage) and not c.is_queued_for_deletion())


func _shop_words() -> void:
	_shop.text = "Armoury  %d" % Gear.gold()


func _armoury() -> void:
	var p := ArmouryPage.new()
	p.name = "ArmouryPage"
	p.closed.connect(func():
		_shop_words()
		_shop.grab_focus())
	add_child(p)


func _standing() -> String:
	var n := 0
	for s in MewarCampaign.STOPS:
		n += int(MewarCampaign.won(s.id))
	if n == 0:
		return "The Rana has bowed to no one. Ride out."
	if MewarCampaign.finished():
		return "Both stories are told.  %d of %d suns" % [MewarCampaign.suns_in_all(), MewarCampaign.STOPS.size() * 3]
	return "Your banner flies at %d of %d places.  %d of %d suns" % [n, MewarCampaign.STOPS.size(), MewarCampaign.suns_in_all(), MewarCampaign.STOPS.size() * 3]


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
	_shop.position = Vector2(48 + edge.left + 216, size.y - 88)
	_place_panel.call_deferred()


func _place_panel() -> void:
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"right": 0.0}
	_panel.reset_size()
	_panel.position = Vector2(size.x - PANEL_W - 40 - edge.right, (size.y - _panel.size.y) * 0.5)


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()


func choose(i: int) -> void:
	chosen = i
	var s: Dictionary = places[i]
	_clear()
	var is_won := MewarCampaign.won(s.id)
	_box.add_child(UiKit.label(s.name, 38, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(UiKit.label(("Chapter %d  ·  " % (i + 1) if i < MewarCampaign.STOPS.size() else "") + s.when, 20, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(_para(s.won if is_won and s.has("won") else s.text, 21, Color("f3e3c0")))
	if is_won and s.has("army"):
		_box.add_child(_para(s.army, 18, Game.C_SAFFRON))
	_box.add_child(_para(s.tag + ("\nMen coming over to Pratap: GAMEPLAY - FICTIONAL" if is_won and s.has("army") else ""), 14, Color(Game.C_GOLD, 0.85)))
	if s.has("deed"):
		_box.add_child(_suns(s))
	var go: Button = null
	if s.has("prize") and not WarPrizes.owned(s.prize):
		_box.add_child(_prize(s.prize, is_won))
	if s.scene != "":
		if WarPrizes.any_won():
			_box.add_child(_carrying())
		var half := not Halfway.of(s.id).is_empty()
		if half:                       # he was in the middle of it
			go = UiKit.button("Go on where he was", func(): Halfway.open(s), 0)
			go.name = "GoOn"
			go.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
			_box.add_child(go)
		var on := MewarCampaign.after(i) if is_won and not half else -1
		if on >= 0:                    # the march goes on: from a won place straight to the next chapter
			var turn: bool = s.id == "chavand" and places[on].id == "heir"      # his father's last page comes first
			go = UiKit.button("Read the last page" if turn else "Next:  %d.  %s" % [on + 1, places[on].name], func(): Chronicle.open("epilogue" if turn else places[on].id), 0)
			go.name = "Next"
			go.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
			_box.add_child(go)
		elif is_won and not half and i == MewarCampaign.STOPS.size() - 1 and MewarCampaign.finished():
			go = UiKit.button("Read the last page", func(): Chronicle.open("next"), 0)
			go.name = "Next"
			go.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
			_box.add_child(go)
		var ride := UiKit.button("From the start" if half else s.get("again", "Ride again") if is_won else s.get("go", "Ride out"), func():
			if is_won:                 # he knows the story by now
				Audio.stop_all_loops()
				Game.goto(s.scene)
			else:
				Chronicle.open(s.id), 0)
		ride.name = "Ride"
		if is_won:
			var two := HBoxContainer.new()
			two.add_theme_constant_override("separation", 8)
			var fastest := DuelAgain.best(s.id)
			var again := UiKit.button("The duel" if fastest <= 0.0 else "Duel  %s" % DuelAgain.words(fastest), func(): DuelAgain.open(s), 0)
			again.name = "Duel"
			var ways := [ride, again]
			if s.id == "haldighati":               # the ring again, for as long as he can stand
				var had := LongStand.best()
				var stand := UiKit.button("The ring" if had.is_empty() else "Ring  %d" % had.men, func():
					Audio.stop_all_loops()
					Haldighati.start_at = "stand"
					Game.goto(s.scene), 0)
				stand.name = "Stand"
				ways.append(stand)
			for b in ways:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if ways.size() > 2:
					b.add_theme_font_size_override("font_size", 19)
					for look in ["normal", "hover", "pressed", "focus"]:      # three of them fit where two did
						var box: StyleBox = b.get_theme_stylebox(look).duplicate()
						box.content_margin_left = 6.0
						box.content_margin_right = 6.0
						b.add_theme_stylebox_override(look, box)
				two.add_child(b)
			_box.add_child(two)
		else:
			_box.add_child(ride)
		if go == null:
			go = ride
	elif s.id != "chittor":
		_box.add_child(_para("This chapter is still being made.", 18, Color(0.9, 0.85, 0.75, 0.75)))
	if go:
		go.grab_focus.call_deferred()
	else:
		_pins[i].grab_focus.call_deferred()
	_place_panel.call_deferred()


## The suns it has brought, and in a line what the others are for.
func _suns(s: Dictionary) -> Control:
	var got := MewarCampaign.suns(s.id)
	var words := MewarCampaign.sun_words(s)
	var row := HBoxContainer.new()
	row.name = "Suns"
	row.add_theme_constant_override("separation", 1)
	var open: Array[String] = []
	for k in 3:
		row.add_child(SunRow.Medal.new(11.0, got[k]))
		if not got[k] and k > 0:
			open.append(words[k])
	var l := _para("All three suns are his" if open.is_empty() else "Still open:  " + ".  ".join(open), 16, Color("f3e3c0"))
	l.custom_minimum_size.x -= 88.0
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return row


## What is to be won there.
func _prize(id: String, is_won: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_picture(id, 78))
	var a: Dictionary = WarPrizes.ARMS[id]
	var l := _para(("Still to be taken: " if is_won else "To be won: ") + "%s.\n%s." % [a.name, a.line], 17, Color("ffe2a6"))
	l.custom_minimum_size.x = PANEL_W - 46 - 90
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


func _picture(id: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	if id != "":
		r.texture = WarPrizes.picture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## His sword and shield as they are now; a tap opens the choice.
func _carrying() -> Button:
	var b := UiKit.button("", _arms, 0)
	b.name = "Carrying"
	b.custom_minimum_size.y = 76
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_picture(WarPrizes.carried("sword"), 64))
	row.add_child(_picture(WarPrizes.carried("shield"), 64))
	row.add_child(UiKit.label("Arms and robe" if Robes.open("kesariya") else "Change arms", 20, Color("f3e3c0")))
	b.add_child(row)
	return b


## Pratap's arms: one of each, chosen before he sets out.
func _arms() -> void:
	_clear()
	_box.add_child(UiKit.label("Pratap's arms", 34, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	var all := WarPrizes.in_slot("sword") + WarPrizes.in_slot("shield")
	for id in all:
		_box.add_child(_arm_button(id, 68 if all.size() < 7 else 54))      # all eight must fit the screen
	_box.add_child(UiKit.label("Arms taken in battle: GAMEPLAY - FICTIONAL", 14, Color(Game.C_GOLD, 0.85), HORIZONTAL_ALIGNMENT_LEFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var robe := UiKit.button("His robe", _robes, 0)
	robe.name = "Robe"
	var done := UiKit.button("Done", func(): choose(chosen), 0)
	for b in [robe, done]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_box.add_child(row)
	done.grab_focus.call_deferred()
	_place_panel.call_deferred()


## His robes: the suns open them.
func _robes() -> void:
	_clear()
	_box.add_child(UiKit.label("Pratap's robes", 34, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	for id in Robes.ROBES:
		_box.add_child(_robe_button(id))
	_box.add_child(UiKit.label("The colours: GAMEPLAY - FICTIONAL", 14, Color(Game.C_GOLD, 0.85), HORIZONTAL_ALIGNMENT_LEFT))
	var done := UiKit.button("Done", func(): choose(chosen), 0)
	_box.add_child(done)
	done.grab_focus.call_deferred()
	_place_panel.call_deferred()


func _robe_button(id: String) -> Button:
	var r: Dictionary = Robes.ROBES[id]
	var is_open := Robes.open(id)
	var on := Robes.worn() == id
	var b := UiKit.button("", func():
		Robes.wear(id)
		Audio.sfx("mount", 0.05, -12.0)
		_robes(), 0)
	b.name = "Robe_" + id
	b.disabled = not is_open
	b.custom_minimum_size.y = 88
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := _picture("", 80)
	pic.texture = Robes.picture(id)
	if not is_open:
		pic.modulate = Color(0.42, 0.40, 0.42)
	row.add_child(pic)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -5)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(UiKit.label(r.name + ("   (worn)" if on else ""), 21, Color("fff0cc") if on else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(UiKit.label(r.line, 14, Color(0.9, 0.85, 0.75, 0.9), HORIZONTAL_ALIGNMENT_LEFT))
	if not is_open:
		var need := HBoxContainer.new()
		need.add_theme_constant_override("separation", 4)
		need.mouse_filter = Control.MOUSE_FILTER_IGNORE
		need.add_child(SunRow.Medal.new(9.0, false))
		need.add_child(UiKit.label("%d suns.  You have %d" % [r.suns, MewarCampaign.suns_in_all()], 15, Color(Game.C_GOLD, 0.95), HORIZONTAL_ALIGNMENT_LEFT))
		words.add_child(need)
	row.add_child(words)
	b.add_child(row)
	return b


func _arm_button(id: String, high := 68) -> Button:
	var a: Dictionary = WarPrizes.ARMS[id]
	var on := WarPrizes.carried(a.slot) == id
	var b := UiKit.button("", func():
		WarPrizes.carry(id)
		Audio.sfx("block" if a.slot == "shield" else "swing", 0.05, -10.0)
		_arms(), 0)
	b.name = "Arm_" + id
	b.custom_minimum_size.y = high
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_picture(id, high - 8))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -5)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(UiKit.label(a.name + ("" if not on else "   (carried)"), 20, Color("fff0cc") if on else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(UiKit.label(a.line, 14, Color(0.9, 0.85, 0.75, 0.9), HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	b.add_child(row)
	if not on:
		row.modulate = Color(0.78, 0.76, 0.74)
	return b


func _para(t: String, px: int, c: Color) -> Label:
	var l := UiKit.label(t, px, c, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = PANEL_W - 46
	l.add_theme_constant_override("line_spacing", -7)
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
	if e.is_action_pressed("ui_cancel") and not _covered():
		Game.goto(Game.SCENE_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _covered():
		Game.goto(Game.SCENE_MENU)


## Roads, banners and names, drawn over the land.
class _Marks extends Control:
	const THREAD := preload("res://assets/env/photo/flag_thread.webp")
	const INK := Color(0.17, 0.07, 0.09)
	var map: CampaignMap
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var next := MewarCampaign.next_index()
		var last := maxi(next, MewarCampaign.last_won())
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
			draw_arc(p, 20.0, 0, TAU, 40, Color("ffe9bd"), 2.5, true)
		draw_circle(p + Vector2(1, 2), 14.0, Color(INK, 0.55))
		draw_circle(p, 13.0, INK)
		draw_arc(p, 12.0, 0, TAU, 32, Game.C_GOLD, 2.0, true)
		if i < MewarCampaign.STOPS.size():             # its place in the campaign
			var no := str(i + 1)
			var nw := UiKit.HEAD.get_string_size(no, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string(UiKit.HEAD, p + Vector2(-nw * 0.5, 6), no, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe2a6"))
		else:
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

		if mine and s.has("deed"):
			var got := MewarCampaign.suns(s.id)
			for k in 3:
				HudBar.sun(self, q + Vector2(9 + k * 21, 17), 9.0, Color("ffcf5e") if got[k] else Color(0.25, 0.17, 0.16, 0.65))

	## The same banners that fly in the pass: red with a gold sun, or green.
	func _banner(p: Vector2, mewar: bool, height: float, seed_: int) -> void:
		if height <= 0.02:
			return
		var top := p + Vector2(0, -58)
		draw_line(p + Vector2(2, 0), top + Vector2(2, 1), Color(INK, 0.5), 4.0)
		draw_line(p, top, Color("5a3a22"), 3.0, true)
		draw_circle(top, 3.0, Game.C_GOLD)
		var c := Color("b8261a") if mewar else Color("2f5a40")
		var o := p + Vector2(1, -58.0 * height + (1.0 - height) * -4.0 + 3.0)
		var wide := 46.0 if mewar else 58.0
		var tall := 28.0
		const N := 9
		for k in N:                      # the cloth, and over it the gold: the same picture that flies in the chapters
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			for q in [[k, 0.0], [k + 1, 0.0], [k + 1, 1.0], [k, 1.0]]:
				var f: float = q[0] / float(N)
				var narrow := 1.0 if mewar else 1.0 - 0.94 * f
				var v: float = 0.5 + (q[1] - 0.5) * narrow
				pts.append(o + Vector2(f * wide, v * tall + sin(_t * 4.2 - f * 5.0 + seed_) * 3.6 * f + f * 1.5))
				uvs.append(Vector2((f + (0.0 if mewar else 1.0)) * 0.5, v))
			var slope := cos(_t * 4.2 - k / float(N) * 5.0 + seed_) * 0.16
			draw_colored_polygon(pts, c.lightened(maxf(slope, 0.0)).darkened(maxf(-slope, 0.0)))
			draw_colored_polygon(pts, Color("ffd275"), uvs, THREAD)
