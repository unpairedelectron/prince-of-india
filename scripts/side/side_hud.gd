class_name SideHud
extends CanvasLayer
## HUD for the 2.5D game, laid out like a fighting game on a phone:
## hero portrait and bars top-left, boss bar top-right, round movement
## pad bottom-left, a large attack button with jump / block / dodge / special
## around it bottom-right. Riding swaps to a riding set (attack, block, jump).

var hero: Hero3D
var fade: ColorRect
var _hp: HudBar
var _st: HudBar
var _veer: HudBar.Courage
var _obj: Label
var _obj_t := 0.0
var _shade: GradientTexture2D
const C_TITLE := Color("ffedc4")       ## pale: gold vanished against the evening sky
var _toast: Label
var _toast_t := 0.0
var _boss_box: VBoxContainer
var _boss_bar: HudBar
var _guard: HudBar               ## how far the commander's guard is worn down
var _boss_label: Label
var _boss_style: Label              ## which of the Six Swords he is
var ending := false                 ## the last form is open: its button is there
var _near_end := false              ## and he is near enough
var _boss: Node3D               ## a commander, or his elephant (has the same few fields)
var _root: Control
var _bars: Array = []
var _caption: VBoxContainer
var _cap_title: Label
var _cap_body: Label
var _cap_tw: Tween
var _cap_end := 0.0
var _btn := {}
var _prompt: Label
var _pause_btn: Button
var _resume := Callable()         ## closes the pause page while it is open
var _ended := false
var riding := false
var climbing := false
var peace := false
var last_page := ""                ## the page of the story that follows, instead of the map
var _vitals: Control
var _lives: HudBar.Lives
var _gold: GoldCount             ## seen only for a moment after it has grown
var _gold_tw: Tween
var only: Array = []               ## at the gun: nothing to press but these
var _horse := ""
var _cine := false


func _ready() -> void:
	if OS.has_feature("mobile"):       # a call comes in, the shade comes down: the fight waits
		Game.app_focus_lost.connect(func(): if may_pause(): _pause())
	layer = 40
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	# vitals
	var tl := HBoxContainer.new()
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	tl.position = Vector2(26 + edge.left, 16)
	tl.add_theme_constant_override("separation", 7)
	_vitals = tl
	_gold = GoldCount.new()
	_gold.position = Vector2(34 + edge.left, 86)
	_gold.modulate.a = 0.0
	_root.add_child(_gold)
	_root.add_child(tl)
	_veer = HudBar.Courage.new(62.0)
	_hp = HudBar.new(Color("c0392b"), 300, 20)
	_st = HudBar.new(Color("d9a441"), 226, 11)
	_st.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var bars := VBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 5)
	bars.add_child(_hp)
	bars.add_child(_st)
	_lives = HudBar.Lives.new()
	_lives.visible = false
	bars.add_child(_lives)
	tl.add_child(_veer)
	tl.add_child(bars)
	_obj = UiKit.label("", 24, C_TITLE)
	# between the two strength bars, on a second line where the screen is short of room
	_obj.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_obj.offset_left = 396.0
	_obj.offset_right = -396.0
	_obj.offset_top = 16.0
	_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj.add_theme_constant_override("line_spacing", -6)
	_obj.add_theme_constant_override("outline_size", 6)
	_obj.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_root.add_child(_obj)
	_toast = UiKit.label("", 32, C_TITLE)
	_toast.add_theme_font_override("font", UiKit.BODY)      # plain letters: read at a glance
	_toast.set_anchors_preset(Control.PRESET_CENTER)
	_toast.position = Vector2(-350, -262)
	_toast.custom_minimum_size = Vector2(700, 0)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_left = 0.0              # from the middle out to both sides, however long the words
	_toast.offset_right = 0.0
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_root.add_child(_toast)
	_speech = UiKit.label("", 25, Color("ffe9c4"))
	_speech.add_theme_font_override("font", UiKit.BODY)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.custom_minimum_size.x = SPEECH
	_speech.size.x = SPEECH
	_speech.add_theme_constant_override("outline_size", 9)
	_speech.add_theme_color_override("font_outline_color", Color(0.07, 0.02, 0.02, 0.9))
	_speech.add_theme_constant_override("line_spacing", -4)
	_speech.modulate.a = 0.0
	_root.add_child(_speech)
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_boss_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN     # longer words go inward, never off the edge
	_boss_box.offset_left = -30.0
	_boss_box.offset_right = -30.0
	_boss_box.offset_top = 14.0
	_boss_box.visible = false
	_boss_label = UiKit.label("", 22, C_TITLE, HORIZONTAL_ALIGNMENT_RIGHT)
	_boss_label.add_theme_constant_override("outline_size", 7)
	_boss_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_boss_bar = HudBar.new(Color("b3261e"), 340, 18, true)
	_boss_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_guard = HudBar.new(Color("e9d9b0"), 240, 9, true)
	_guard.size_flags_horizontal = Control.SIZE_SHRINK_END
	_guard.value = 0.0
	_boss_box.add_child(_boss_label)
	_boss_style = UiKit.label("", 19, Color("e3c98c"), HORIZONTAL_ALIGNMENT_RIGHT)
	_boss_style.add_theme_constant_override("outline_size", 6)
	_boss_style.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_boss_box.add_child(_boss_style)
	_boss_box.add_child(_boss_bar)
	_boss_box.add_child(_guard)
	_root.add_child(_boss_box)
	_prompt = UiKit.label("", 40, Color(1, 0.95, 0.8))
	_prompt.add_theme_font_override("font", UiKit.BODY)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-300, -215)
	_prompt.custom_minimum_size = Vector2(600, 0)
	_prompt.add_theme_constant_override("outline_size", 10)
	_prompt.add_theme_color_override("font_outline_color", Color(0.17, 0.05, 0.02, 0.95))
	_root.add_child(_prompt)
	# cinematic bars and captions
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.custom_minimum_size.y = 0
		_root.add_child(b)
		_bars.append(b)
	_caption = VBoxContainer.new()
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)      # below the men, never over their faces
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.offset_bottom = -8.0
	_caption.offset_top = -8.0
	_caption.custom_minimum_size = Vector2(1000, 0)
	_caption.add_theme_constant_override("separation", 0)
	_caption.modulate.a = 0.0
	_cap_title = UiKit.label("", 40, C_TITLE)
	_cap_title.add_theme_constant_override("outline_size", 10)
	_cap_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_cap_body = UiKit.label("", 23, Color("f3e3c0"))
	_cap_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cap_body.add_theme_constant_override("outline_size", 6)
	_cap_body.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_caption.add_child(_cap_title)
	_caption.add_child(_cap_body)
	# a soft shadow behind the words, so they read over trees and sky alike
	var g := Gradient.new()
	g.set_color(0, Color(0.06, 0.03, 0.05, 0.62))
	g.set_color(1, Color(0.06, 0.03, 0.05, 0.0))
	_shade = GradientTexture2D.new()
	_shade.gradient = g
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 0.5)
	_caption.draw.connect(func(): _caption.draw_texture_rect(_shade, Rect2(Vector2(-120, -70), _caption.size + Vector2(240, 140)), false))
	_root.add_child(_caption)
	# its lines are first measured without a width and come out a thousand px tall: back to what they need
	_caption.minimum_size_changed.connect(func(): _caption.reset_size.call_deferred())
	for l: Label in [_toast, _obj, _prompt]:            # the same shadow behind every line: pale walls swallow pale letters
		l.draw.connect(func():
			var under := _under(l)                      # wiped first: with no words there is no shadow either
			if l.text != "":
				var f := l.get_theme_font("font")
				var wide := minf(f.get_string_size(l.tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, l.size.x + 40.0)
				RenderingServer.canvas_item_add_texture_rect(under, Rect2(l.size.x * 0.5 - wide * 0.5 - 60.0, -14.0, wide + 120.0, l.size.y + 28.0), _shade.get_rid()))
	_pause_btn = UiKit.button("II", func(): _pause())
	_pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_btn.position = Vector2(-82, 90)
	_pause_btn.custom_minimum_size = Vector2(52, 52)
	_root.add_child(_pause_btn)
	for k in ["normal", "hover", "pressed", "focus"]:
		_pause_btn.add_theme_stylebox_override(k, UiKit.round_box(k, 26))
	if Game.touch_controls_enabled():
		_build_touch()
	Game.settings_changed.connect(_relayout)
	Game.settings_changed.connect(_word_size)
	Game.hands_changed.connect(func():
		_show_buttons(not _cine)
		if Game.with_pad and not _cine and not _ended and not get_tree().paused:
			toast(PadMap.legend(), 5.0))
	_word_size()
	get_viewport().size_changed.connect(_relayout)      # full screen, or a folded phone opened
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(fade)
	come_up(0.0, 1.2)


var _up: Tween

## The picture comes up out of black: after `after` seconds, within `secs`.
func come_up(after: float, secs: float) -> void:
	if _up:
		_up.kill()
	fade.color.a = 1.0
	_up = create_tween()
	_up.tween_interval(after)
	_up.tween_property(fade, "color:a", 0.0, secs)


## What is drawn beneath a label's own letters.
func _under(l: Label) -> RID:
	if not l.has_meta("under"):
		var r := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(r, l.get_canvas_item())
		RenderingServer.canvas_item_set_draw_behind_parent(r, true)
		l.set_meta("under", r)
		l.tree_exited.connect(func(): RenderingServer.free_rid(r))
	var u: RID = l.get_meta("under")
	RenderingServer.canvas_item_clear(u)
	return u


## Bigger letters, for whoever wants them.
func _word_size() -> void:
	var k := 1.22 if UiKit.big_words() else 1.0
	for w in [[_obj, 25], [_toast, 33], [_boss_label, 24], [_boss_style, 21], [_prompt, 42], [_cap_title, 42], [_cap_body, 25], [_speech, 27]]:
		(w[0] as Label).add_theme_font_size_override("font_size", int(w[1] * k))


## New size or opacity from the settings: lay the buttons out again.
func _relayout() -> void:
	if _btn.is_empty():
		return
	for b in _btn.values():
		b.get_parent().remove_child(b)
		b.queue_free()
	_btn.clear()
	_build_touch()
	set_riding(riding)
	var h := _horse
	_horse = "-"
	horse_button(h)
	_glow = -1.0


var _glow := -1.0
var _full := false
var _told := false               ## that his courage is full, and what to do with it
var _pads: Node2D
var _stick: TouchStick
var _reins := true               ## the pad reins the horse in; it is only shown while he can be


func _build_touch() -> void:
	if _pads == null:                     # beneath everything else: never on top of a panel or the fade
		_pads = Node2D.new()
		_root.add_child(_pads)
		_root.move_child(_pads, 0)
	var vs := get_viewport().get_visible_rect().size
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	var bl := Vector2(30 + edge.left, vs.y - 30)
	var br := Vector2(vs.x - 30 - edge.right, vs.y - 30)
	var k: float = Game.settings.button_scale
	var specs := [
		["attack", "attack", "attack", br + Vector2(-125, -135), 86],
		["jump", "jump", "jump", br + Vector2(-305, -85), 58],
		["block", "block", "block", br + Vector2(-110, -330), 58],
		["dodge", "dodge", "dodge", br + Vector2(-285, -265), 52],
		["special", "special", "special", br + Vector2(-440, -110), 46],
		["horse", "gallop", "interact", br + Vector2(-440, -240), 50],
		["swap", "bhala", "swap", br + Vector2(-245, -400), 46],
		["final", "final", "final", br + Vector2(-430, -400), 72],
	]
	for s in specs:
		var b := TouchButton.new()
		_pads.add_child(b)
		b.configure(s[4] * k, s[1], s[2])
		b.position = ButtonPlaces.at(s[0], br + (s[3] - br) * k, vs, s[4] * k)
		if s[0] == "final" and not (Game.settings.get("places", {}) as Dictionary).has("final"):
			b.position = ButtonPlaces.with_room(b.position, vs, s[4] * k, _btn.values().map(func(q): return [q.position, q.radius]))
		if s[0] == "attack":
			b.add_to_group("attack_button")          # HeroBow aims by it
		_btn[s[0]] = b
	_name_swap()
	if _stick == null:
		_stick = TouchStick.new()
		_pads.add_child(_stick)
	_stick.radius = 105.0 * k
	_stick.ladder = climbing
	_stick.home = ButtonPlaces.at("pad", bl + Vector2(135, -135) * k, vs, _stick.radius)
	_stick.zone = Rect2(0 if _stick.home.x < vs.x * 0.5 else vs.x * 0.55, vs.y * 0.30, vs.x * 0.45, vs.y * 0.70)
	_stick.keep_off = _btn.values()
	_stick.release()
	_show_buttons(true)


## How often he may still come back; -1 where nobody counts.
func show_lives(n: int) -> void:
	_lives.visible = n >= 0
	if n >= 0:
		_lives.left = n


func set_riding(on: bool) -> void:
	riding = on
	if _stick:
		_stick.release()
		_stick.reins = on
		_stick.gait = ""
	_show_buttons(true)


## On a ladder the pad goes up and down, and there is nothing to swing at.
func set_climbing(on: bool) -> void:
	climbing = on
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	if _stick:
		_stick.release()
		_stick.ladder = on
		_stick.queue_redraw()
	_show_buttons(true)


## Shows just these buttons and no pad; an empty list brings everything back.
func show_only(keys: Array) -> void:
	only = keys
	if _stick and not keys.is_empty():
		_stick.release()
	_show_buttons(true)


## His strength, where it can be lost.
func show_vitals(on: bool) -> void:
	create_tween().tween_property(_vitals, "modulate:a", 1.0 if on else 0.0, 0.4)


## A walk in peace: the pad alone.
func set_peace(on: bool) -> void:
	peace = on
	_vitals.visible = not on
	_show_buttons(true)


## The horse button: "GET DOWN", "RIDE" or "CALL"; "" hides it.
func horse_button(label: String) -> void:
	if label == _horse:
		return
	_horse = label
	if _btn.has("horse"):
		_btn["horse"].caption = label
		_btn["horse"].queue_redraw()
		_btn["horse"].visible = label != "" and not _cine


func _show_buttons(on: bool) -> void:
	on = on and not Game.with_pad
	if _stick:
		_stick.visible = on and not _cine and only.is_empty() and (_reins or not riding)
	for k in _btn:
		var show := on and not _cine and not peace
		if k == "dodge" and riding and not _tricks:
			show = false
		if climbing and k in ["attack", "jump", "special"]:
			show = false
		if not only.is_empty() and k not in only:
			show = false
		if k == "horse" and _horse == "":
			show = false
		if k == "swap" and (hero == null or hero.spear == null or riding or climbing):
			show = false
		if k == "final" and (not ending or riding or climbing):
			show = false
		_btn[k].visible = show


var bow_in_hand := false:         ## at the ford he shoots a bow that is not his own
	set(v):
		bow_in_hand = v
		_name_swap()


## The button shows what he would take into his hands.
func _name_swap() -> void:
	if _btn.has("swap") and hero:
		_btn["swap"].glyph = hero.next_weapon()
		_btn["swap"].queue_redraw()
	if _btn.has("attack") and hero:
		_btn["attack"].glyph = "bow" if bow_in_hand or hero.with_bow() else "bhala" if hero.with_bhala() else "attack"
		_btn["attack"].stock = Vector2i(hero.bow.left, HeroBow.QUIVER) if hero.with_bow() else Vector2i.ZERO
		_btn["attack"].queue_redraw()


## Rings round the button for a while: it is new.
func point_at_swap(seconds: float) -> void:
	if not _btn.has("swap"):
		return
	var b: TouchButton = _btn["swap"]
	var tw := b.create_tween().set_loops(int(seconds / 0.7))
	tw.tween_property(b, "scale", Vector2.ONE * 1.18, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)


## No words of the story on the screen at the moment.
func free_to_speak() -> bool:
	return not _cine and not _ended and _toast.modulate.a < 0.05 and (_caption == null or _caption.modulate.a < 0.05) and (_cap_tw == null or not _cap_tw.is_running())


func bind(h: Hero3D) -> void:
	hero = h
	h.took.connect(func(_w): _name_swap())
	if h.bow:
		h.bow.changed.connect(_name_swap)
	_name_swap()
	_show_buttons(true)
	h.health_changed.connect(func(c, m): _hp.max_value = m; _hp.value = c)
	h.stamina_changed.connect(func(c, m): _st.max_value = m; _st.value = c)
	h.veer_changed.connect(func(c, m):
		_veer.max_value = m
		_veer.value = c
		_full = c >= m)
	h.cried.connect(func(): Game.progress["cried"] = true)
	h.power_used.connect(func(which: String):
		var known: Dictionary = Game.progress.get("powers", {})
		known[which] = true
		Game.progress["powers"] = known
		_told = false)
	h.blinded.connect(_dust_in_eyes)
	h.skilled.connect(_skill_told)
	_hp.max_value = h.MAX_HP
	_hp.value = h.hp
	_st.value = h.stamina


var _skills_seen := []

## The first time in a chapter that a skill of his arms tells, it is named.
func _skill_told(id: String) -> void:
	if id in _skills_seen or _toast_t > 0.0 or _cine:
		return
	_skills_seen.append(id)
	toast("%s:  %s" % [WarPrizes.about(id).name, ArmSkills.ALL[id].name], 1.6)


## Courage is full: names the first of the four powers he has not used yet.
func _teach_power() -> bool:
	var known: Dictionary = Game.progress.get("powers", {})
	var sun := Game.how("special", "touch the sun")
	sun = sun[0].to_lower() + sun.substr(1)
	if not known.get("cry", Game.progress.get("cried", false)):
		toast("Courage is full.  %s:  give the war cry" % (sun[0].to_upper() + sun.substr(1)), 4.5)
	elif not known.get("rush", false):
		toast("Courage is full.  Hold TOWARDS him and %s:  the charge" % sun, 4.5)
	elif not known.get("ward", false):
		toast("Courage is full.  Hold AWAY from him and %s:  the shield of the sun" % sun, 4.5)
	elif not known.get("stoop", false):
		toast("Courage is full.  JUMP, and in the air %s:  the falcon's stoop" % sun, 4.5)
	return true


var _veil: TextureRect

## Sand in his eyes: thick at the edges, thin where he looks, and it clears.
func _dust_in_eyes(seconds: float) -> void:
	if _veil == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.62, 0.47, 0.28, 0.24), Color(0.55, 0.41, 0.24, 0.62), Color(0.42, 0.30, 0.17, 0.92)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.75)
		tex.width = 128
		tex.height = 64
		_veil = TextureRect.new()
		_veil.texture = tex
		_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_veil)
		_root.move_child(_veil, 0)            # beneath the buttons and the words
	_veil.modulate.a = 1.0
	var tw := _veil.create_tween()
	tw.tween_interval(seconds * 0.45)
	tw.tween_property(_veil, "modulate:a", 0.0, seconds * 0.55)


func gold(total: int) -> void:
	_gold.set_to(total)
	if _gold_tw:
		_gold_tw.kill()
	_gold.modulate.a = 0.0 if _cine or _ended else 1.0
	_gold_tw = create_tween()
	_gold_tw.tween_interval(2.2)
	_gold_tw.tween_property(_gold, "modulate:a", 0.0, 0.6)


func objective(t: String) -> void:
	_obj.text = t
	_obj_t = 7.0                      # long enough to read, then out of the picture


var _toast_at := 0

func toast(t: String, dur := 2.0) -> void:
	_toast.text = t
	# a long line on a narrow screen takes two rows: it ended under the pause button
	var room := _root.size.x - 330.0
	var f := _toast.get_theme_font("font")
	var wide := f.get_string_size(tr(t), HORIZONTAL_ALIGNMENT_LEFT, -1, _toast.get_theme_font_size("font_size")).x + 24.0
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > room else TextServer.AUTOWRAP_OFF
	wide = minf(maxf(wide, 700.0), room)
	_toast.custom_minimum_size.x = wide
	_toast.size = Vector2(wide, 0)
	_toast.position.x = (_root.size.x - wide) * 0.5
	_toast_t = dur
	_toast_at = Time.get_ticks_msec()
	_toast.position.y = _clear_line()          # at its place from the first moment, not sliding out from behind the title
	_toast.modulate.a = 1.0


const SPEECH := 460.0            ## so wide are a commander's words
var _speech: Label
var _speaker: Node3D
var _speech_t := 0.0

## What a commander says, over his head for as long as it takes to read.
func speak(who: Node3D, words: String) -> void:
	_speech.text = "\u201c%s\u201d" % words
	_speech.reset_size()
	_speech.size.x = SPEECH
	_speaker = who
	_speech_t = clampf(1.4 + words.length() * 0.035, 2.0, 3.6)
	_keep_speech(0.0)


func _keep_speech(delta: float) -> void:
	_speech_t -= delta
	var cam := get_viewport().get_camera_3d()
	if _speech_t <= 0.0 or _cine or _ended or cam == null or not is_instance_valid(_speaker) or not _speaker.is_inside_tree():
		_speech_t = 0.0
		_speech.modulate.a = 0.0
		return
	_speech.modulate.a = clampf(_speech_t / 0.35, 0.0, 1.0)
	var k := _root.size / Vector2(get_viewport().get_visible_rect().size)
	var at := cam.unproject_position(_speaker.global_position + Vector3(0, 2.25, 0)) * k
	var tall := _speech.get_combined_minimum_size().y
	var top := maxf(175.0, _clear_line())      # never into the lines above
	if _toast.modulate.a > 0.05 and _toast.text != "":
		top = maxf(top, _toast.position.y + _toast.get_combined_minimum_size().y + 4.0)
	var right := _root.size.x - SPEECH - (16.0 if _btn.is_empty() else 330.0)      # nor over the buttons
	_speech.position = Vector2(clampf(at.x - SPEECH * 0.5, 16.0, right), clampf(at.y - tall, top, maxf(top, _root.size.y * 0.62)))


## Where a line may stand: clear of the title above it.
func _clear_line() -> float:
	var low := _root.size.y * 0.5 - 262.0
	if not _cine and (_cap_end > Time.get_ticks_msec() * 0.001 - 0.8 or _caption.modulate.a > 0.05) and _caption.position.y < _root.size.y * 0.4:      # not while it is still at the foot
		low = maxf(low, _caption.position.y + _caption.get_combined_minimum_size().y + 6.0)
	return low


var _form: VBoxContainer
var _form_n: Label
var _form_name: Label
var _form_tw: Tween
var _form_at := {}

## The name of a form he has just used, small, under his own bars. The same one
## is not written again for a while: the eye belongs to the fight.
func form(which: String) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_form_at.get(which, -99999)) < 6000:
		return
	_form_at[which] = now
	if _form == null:
		_form = VBoxContainer.new()
		_form.add_theme_constant_override("separation", -6)
		_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_form_n = UiKit.label("", 21, Color("f3dfb0"), HORIZONTAL_ALIGNMENT_LEFT)
		_form_name = UiKit.label("", 34, Color(1.0, 0.74, 0.30), HORIZONTAL_ALIGNMENT_LEFT)
		_form_name.add_theme_font_override("font", preload("res://assets/ui/fonts/rozha_one.woff2"))
		for l: Label in [_form_n, _form_name]:
			l.add_theme_constant_override("outline_size", 8)
			l.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.02, 0.85))
			_form.add_child(l)
		_root.add_child(_form)
	_form_n.text = StormForms.of(which).n
	_form_name.text = StormForms.of(which).name
	_form_name.add_theme_color_override("font_color", tint(which))
	_form.position = Vector2(_gold.position.x - 28.0, 118)
	_form.modulate.a = 0.0
	if _form_tw:
		_form_tw.kill()
	_form_tw = create_tween().set_ignore_time_scale(true)
	_form_tw.tween_property(_form, "modulate:a", 1.0, 0.12)
	_form_tw.parallel().tween_property(_form, "position:x", _gold.position.x - 4.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_form_tw.tween_interval(1.0)
	_form_tw.tween_property(_form, "modulate:a", 0.0, 0.45)


static func tint(form_key: String) -> Color:
	return Color(0.74, 0.83, 1.0) if StarForms.FORMS.has(form_key) else Color(0.50, 0.96, 0.82) if StormForms.FORMS.has(form_key) else Color(1.0, 0.74, 0.30)


var _great: Label
var _great_tw: Tween

## The name of a terrible thing, struck across the picture and gone again.
func great(t: String, c := Color(1.0, 0.42, 0.24), top := 158.0) -> void:
	if _great == null:
		_great = UiKit.label(t, 62, c)
		_great.add_theme_font_override("font", preload("res://assets/ui/fonts/rozha_one.woff2"))
		_great.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_great.add_theme_color_override("font_shadow_color", Color(0.05, 0.01, 0.02, 0.9))
		_great.add_theme_constant_override("shadow_offset_x", 2)
		_great.add_theme_constant_override("shadow_offset_y", 4)
		_great.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_great.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_root.add_child(_great)
	_great.offset_top = top
	_great.offset_bottom = top + 90.0
	_great.text = t
	_great.add_theme_color_override("font_color", c)
	_great.pivot_offset = Vector2(_great.size.x * 0.5, 45.0)
	_great.scale = Vector2.ONE * 1.5
	_great.modulate.a = 0.0
	_toast_t = minf(_toast_t, 0.2)
	Audio.sfx("nagara", 0.0, -5.0, 0.75)
	if _great_tw:
		_great_tw.kill()
	_great_tw = create_tween()
	_great_tw.tween_property(_great, "modulate:a", 1.0, 0.14)
	_great_tw.parallel().tween_property(_great, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_great_tw.tween_interval(1.1)
	_great_tw.tween_property(_great, "modulate:a", 0.0, 0.5)


func prompt(t: String) -> void:
	_prompt.text = t


## Nothing over the picture for some (real) seconds.
## Whatever is written across the middle goes: what happens now needs the picture.
var _ink: ColorRect
var _ink_tw: Tween
var inked := 0                         ## for the tests

## Drawn lines towards `at` (a place in the world), for as long as `secs`; with
## `whole` the picture itself stands in two inks for a moment. The sheet reads
## the screen, so it is there only while it shows something.
func drawn(at: Vector3, secs := 0.3, whole := false, strong := 0.75) -> void:
	inked += 1
	if float(Game.settings.get("shake", 1.0)) <= 0.0:
		whole = false                     # no flashes for whoever wants a quiet picture
	if _ink == null:
		_ink = ColorRect.new()
		_ink.material = ShaderMaterial.new()
		(_ink.material as ShaderMaterial).shader = preload("res://shaders/ink.gdshader")
		_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_ink)
		move_child(_ink, 0)               # under every button and word
	var m := _ink.material as ShaderMaterial
	var size := get_viewport().get_visible_rect().size
	var cam := get_viewport().get_camera_3d()
	m.set_shader_parameter("centre", cam.unproject_position(at) / size if cam else Vector2(0.5, 0.5))
	m.set_shader_parameter("wide", size.x / size.y)
	m.set_shader_parameter("beat", float(inked % 7))
	m.set_shader_parameter("lines", strong)
	m.set_shader_parameter("ink", 1.0 if whole else 0.0)
	_ink.visible = true
	if _ink_tw:
		_ink_tw.kill()
	_ink_tw = create_tween().set_ignore_time_scale(true)
	if whole:
		_ink_tw.tween_interval(0.13)
		_ink_tw.tween_method(func(k: float): m.set_shader_parameter("ink", k), 1.0, 0.0, 0.10)
	_ink_tw.tween_method(func(k: float): m.set_shader_parameter("lines", k), strong, 0.0, secs)
	_ink_tw.tween_callback(_ink.hide)


func quiet_toast() -> void:
	_toast_t = 0.0
	_toast.modulate.a = 0.0


func quiet_words() -> void:
	_toast_t = 0.0
	_toast.modulate.a = 0.0
	if _cap_tw:
		_cap_tw.kill()
	_caption.modulate.a = 0.0


func clear_view(seconds: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	var over: Array = [_vitals, _boss_box, _pause_btn] + ([_pads] if _pads else [])
	tw.set_parallel(true)
	for c in over:
		tw.tween_property(c, "modulate:a", 0.0, 0.15)
	tw.chain().tween_interval(seconds)
	for c in over:
		tw.chain().tween_property(c, "modulate:a", 1.0, 0.4) if c == over[0] else tw.tween_property(c, "modulate:a", 1.0, 0.4)


## "SIXTH SWORD  ·  the Sandstorm style", or nothing.
static func style_of(f: Node3D) -> String:
	if not f is Foe3D or f.archetype != "captain":
		return ""
	var s: Array = Element.SWORDS.get(f.get_meta("style", ""), [])
	return "" if s.is_empty() else "%s  ·  %s" % [s[0], s[1]]


signal boss_shown(f: Foe3D)


func show_boss(f: Node3D) -> void:
	if f is Foe3D:
		boss_shown.emit(f)
	_boss = f
	_boss_label.text = f.display_name
	_boss_style.text = style_of(f)
	_boss_style.visible = _boss_style.text != ""
	_boss_bar.max_value = f.max_hp
	_boss_bar.value = f.hp
	_boss_bar._lost = f.hp
	_boss_bar.mark = Foe3D.END if f is Foe3D and f.archetype == "captain" and not f.second else 0.0
	_guard.max_value = Foe3D.POSTURE_MAX
	_boss_box.visible = true


## Letterbox bars in/out; controls hidden during cinematics.
func cinematic(on: bool) -> void:
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.135 if on else 0.0        # a title and one line fit into it
	for i in 2:
		var b: ColorRect = _bars[i]
		var tw := create_tween()
		tw.tween_property(b, "size:y", h, 0.5)
		if i == 1:
			tw.parallel().tween_property(b, "position:y", vs.y - h, 0.5)
	if on != _cine:
		if on and Time.get_ticks_msec() - _toast_at > 700:     # a hint from the play before does not stay over the scene
			_toast_t = minf(_toast_t, 0.2)
		_cine = on
		_move_caption()
	create_tween().tween_property(_boss_box, "modulate:a", 0.0 if on else 1.0, 0.3)      # the band would cut his bars in two
	_show_buttons(not on)
	_pause_btn.visible = not on


## A title card that fades in, holds, and fades out.
func caption(t: String, body := "", hold := 3.0) -> void:
	_toast_t = 0.0                    # one message at a time
	_toast.modulate.a = 0.0
	_obj_t = minf(_obj_t, 0.4)
	_cap_title.text = t
	_cap_body.text = body
	_cap_end = Time.get_ticks_msec() * 0.001 + 0.8 + hold
	_place_caption()
	# the words get their width only when they are laid out: before that they count as one
	# letter to a line, and the first title of a chapter stood far above the screen
	_place_caption.call_deferred()
	if is_inside_tree():
		get_tree().process_frame.connect(_place_caption, CONNECT_ONE_SHOT)
	_show_caption(0.8, hold)


func _show_caption(fade_in: float, hold: float) -> void:
	if _cap_tw:
		_cap_tw.kill()
	_cap_tw = create_tween()
	_cap_tw.tween_property(_caption, "modulate:a", 1.0, fade_in)
	_cap_tw.tween_interval(hold)
	_cap_tw.tween_property(_caption, "modulate:a", 0.0, 0.8)


## Looking on: at the lower edge, off the men's faces. Playing: in the sky, for the
## lower edge belongs to his thumbs.
func _place_caption() -> void:
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if _cine else Control.PRESET_CENTER_TOP)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN if _cine else Control.GROW_DIRECTION_END
	_caption.offset_top = -8.0 if _cine else 104.0
	_caption.offset_bottom = _caption.offset_top
	_caption.offset_left = -500.0
	_caption.offset_right = 500.0
	_caption.reset_size()


## The bars come or go while there is something to read: the words move with them.
func _move_caption() -> void:
	if _caption.modulate.a < 0.05:
		_place_caption()
		return
	var left := _cap_end - Time.get_ticks_msec() * 0.001
	_cap_tw.kill()
	_cap_tw = create_tween()
	_cap_tw.tween_property(_caption, "modulate:a", 0.0, 0.2)
	if left > 0.9:
		_cap_tw.tween_callback(func(): _place_caption(); _show_caption(0.25, left - 0.4))


func end_card(t: String, body: String, suns: Array = [], on_word := "", again := Callable(), again_word := "Stand again", again_first := false, start_word := "") -> void:
	_ended = true
	cinematic(true)
	var p := PanelContainer.new()
	p.theme = UiKit.theme()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label(t, 40, Game.C_GOLD))
	var l := UiKit.label(body, 20)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640, 0)
	v.add_child(l)
	if not suns.is_empty():
		v.add_child(SunRow.new(suns, 25.0, 204.0, true))
		var robes: Array = get_parent().get("new_robes") if get_parent().get("new_robes") else []
		if not robes.is_empty():
			v.add_child(_new_robe(robes[-1]))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var on := UiKit.button(on_word if on_word != "" else ("March on" if last_page == "" else "The last page" if last_page == "epilogue" else "Turn the page"), func():
		if last_page != "":
			Audio.stop_all_loops()
			Chronicle.open(last_page)
		else:
			Game.goto(Game.SCENE_MAP))
	row.add_child(on)
	var anew := UiKit.button("Play again" if on_word == "" else again_word, again if again.is_valid() else func(): Game.again())
	row.add_child(anew)
	if again_first:
		row.move_child(anew, 0)
	if start_word != "":
		row.add_child(UiKit.button(start_word, func(): Game.again()))
		row.move_child(row.get_child(-1), 1)
	(anew if again_first else on).grab_focus.call_deferred()
	var ahead: NextCard = NextCard.after(str(get_parent().get("level_id"))) if not suns.is_empty() and on_word == "" and last_page == "" else null
	if ahead:
		v.add_child(ahead)
		on.text = "To the map"
	v.add_child(row)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	c.modulate.a = 0.0
	_root.add_child(c)
	create_tween().tween_property(c, "modulate:a", 1.0, 1.0)
	if ahead:
		await get_tree().process_frame
		if is_instance_valid(p) and p.get_combined_minimum_size().y > get_viewport().get_visible_rect().size.y - 8.0:      # much has been won: then the map tells it
			ahead.queue_free()
			on.text = "March on"


## The suns have opened a new robe: worn at a touch.
func _new_robe(id: String) -> Button:
	var b := UiKit.button("", func(): Robes.wear(id), 0)
	b.name = "NewRobe"
	b.custom_minimum_size = Vector2(430, 84)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = Robes.picture(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(76, 76)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var l := UiKit.label("A new robe:  %s\nPut it on" % Robes.ROBES[id].name, 19, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	b.add_child(row)
	b.pressed.connect(func():
		Audio.sfx("mount", 0.05, -10.0)
		l.text = "%s\nWorn from the next march on" % Robes.ROBES[id].name)
	return b


## Not while something is only shown, nor over the last page of a chapter.
func may_pause() -> bool:
	return _pause_btn.visible and not _ended and not get_tree().paused


## Back on the phone: pauses, and goes on again.
func _back() -> void:
	if get_tree().paused:
		if _resume.is_valid():
			_resume.call()
	elif may_pause():
		_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _pause() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	var c := CenterContainer.new()
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("PAUSED", 34, Game.C_GOLD))
	var close := func():
		get_tree().paused = false
		_resume = Callable()
		bg.queue_free()
		c.queue_free()
	_resume = close
	var on := UiKit.button("Resume", close)
	v.add_child(on)
	if Game.with_pad or not Game.touch_controls_enabled():
		on.grab_focus.call_deferred()
	v.add_child(UiKit.button("Settings", func():
		c.visible = false
		_resume = Callable()
		var sp := SettingsPanel.new()
		var sc := CenterContainer.new()
		sc.process_mode = Node.PROCESS_MODE_ALWAYS
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		sc.add_child(sp)
		_root.add_child(sc)
		sp.closed.connect(func():
			sc.queue_free()
			_resume = close
			c.visible = true)))
	var pages := [["Sword forms", "THE FORMS OF THE SUN", SunForms.FORMS]]
	if hero and hero.spear:
		pages.append(["Spear forms", "THE FORMS OF THE STORM", StormForms.FORMS])
	if hero and hero.bow:
		pages.append(["Bow forms", "THE FORMS OF THE STARS", StarForms.FORMS])
	for page in pages:
		v.add_child(UiKit.button(page[0], func():
			c.visible = false
			_resume = Callable()
			var fc := CenterContainer.new()
			fc.process_mode = Node.PROCESS_MODE_ALWAYS
			fc.set_anchors_preset(Control.PRESET_FULL_RECT)
			var fp := PanelContainer.new()
			var fv := VBoxContainer.new()
			fv.add_theme_constant_override("separation", 3)
			fp.add_child(fv)
			fc.add_child(fp)
			fv.add_child(UiKit.label(page[1], 28, Game.C_GOLD))
			for k in page[2]:
				var one: Dictionary = page[2][k]
				var shut: bool = one.has("chapter") and not k in hero.storm and not (hero.bow and k in hero.bow.stars)
				fv.add_child(UiKit.label("%s  ·  %s" % [one.n, one.name], 19, Color("9a8f7c") if shut else tint(k), HORIZONTAL_ALIGNMENT_LEFT))
				var how := UiKit.label("Opens in chapter %d" % one.chapter if shut else one.how, 16, Color("9a8f7c") if shut else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
				how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				how.custom_minimum_size.x = 860
				fv.add_child(how)
			fv.add_child(UiKit.button("Back", func():
				fc.queue_free()
				_resume = close
				c.visible = true))
			_root.add_child(fc)))
	v.add_child(UiKit.button("Restart chapter", func():
		get_tree().paused = false
		Game.again()))
	v.add_child(UiKit.button("Main menu", func():
		get_tree().paused = false
		Game.goto(Game.SCENE_MENU)))
	c.add_child(p)
	_root.add_child(c)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or (e.is_action_pressed("ui_cancel") and not e is InputEventJoypadButton):      # on a controller that one is DODGE
		_pause()


## The button of the final blow: there from the moment a commander is far enough
## gone until he has recovered, fallen or been ended. Dim while he is out of reach.
func _final_blow() -> void:
	var there: bool = is_instance_valid(hero) and hero.at_his_end() and hero.state != Hero3D.S.SPECIAL
	var near: bool = there and hero.ending() != null
	if there == ending and near == _near_end and not there:
		return
	var way := Game.how("final", "")
	if there != ending or near != _near_end:
		if there and not ending:
			toast("HE IS SPENT.  " + ("Give him the FINAL BLOW" if way == "" else way + ": the FINAL BLOW"), 3.0)
			Audio.sfx("warn", 0.0, -3.0, 0.8)
		ending = there
		_near_end = near
		if _btn.has("final"):
			_btn["final"].lit = near
			_btn["final"].caption = "FINAL BLOW" if near else "GO TO HIM"
			_btn["final"].queue_redraw()
		_show_buttons(not _cine)
		if way != "" and (there or _prompt.text.ends_with("FINAL BLOW")):       # keys or a controller: nothing on the glass
			prompt(way + ":  FINAL BLOW" if near else "")
	if _btn.has("final"):
		_btn["final"].scale = Vector2.ONE * (1.06 + 0.08 * sin(Time.get_ticks_msec() * 0.011) if near else 1.0)


const RIDE_TIPS := ["The pad is the reins: pull BACK to slow him down, push FORWARD to send him on.",
	"DODGE: drop along his flank, and what flies at the saddle goes over it.",
	"Pad UP: stand on the saddle. ATTACK from there comes down harder.",
	"JUMP while he stands: he rears, and his hooves clear the way.",
	"JUMP again in the air: over your own head and back into the saddle."]
var _tricks := false             ## in the saddle with the reins in his hand: DODGE and the rest mean something
var _tip_t := 6.0


## The reins on the pad, DODGE in the saddle, and a word on each piece on his first rides.
func _horsemanship(delta: float) -> void:
	var can := riding and is_instance_valid(hero) and hero.mount is Chetak and (hero.mount as Chetak).can_rein
	if can != _tricks:
		_tricks = can
		if _btn.has("dodge"):
			_btn["dodge"].caption = "FLANK" if can else ""
			_btn["dodge"].queue_redraw()
		_show_buttons(true)
	if _stick:
		var g := (hero.mount as Chetak).gait() if can else ""
		if g != _stick.gait:
			_stick.gait = g
			_stick.queue_redraw()
	if not can or _cine or not hero.input_enabled or int(Game.progress.get("ride_told", 0)) >= RIDE_TIPS.size():
		return
	_tip_t -= delta
	if _tip_t <= 0.0 and _toast_t <= 0.0 and _prompt.text == "":
		_tip_t = 9.0
		toast(RIDE_TIPS[int(Game.progress.get("ride_told", 0))], 4.0)
		Game.progress["ride_told"] = int(Game.progress.get("ride_told", 0)) + 1
		Game.save_game()


func _process(delta: float) -> void:
	if riding and is_instance_valid(hero) and hero.mount is Chetak and (hero.mount as Chetak).can_rein != _reins:
		_reins = not _reins
		_show_buttons(true)
	if _full and not _told and free_to_speak() and is_instance_valid(hero) and hero.state != Hero3D.S.DEAD:      # not over a title or another line
		_told = _teach_power()
	_horsemanship(delta)
	_keep_speech(delta)
	_obj_t = maxf(0.0, _obj_t - delta)
	_obj.modulate.a = clampf(_obj_t / 0.6, 0.0, 1.0)
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t / 0.5, 0.0, 1.0)
		var low := _clear_line()
		_toast.position.y = low if _toast.modulate.a < 0.05 or low > _toast.position.y else move_toward(_toast.position.y, low, 420.0 * delta)
	# the special button is dim until courage is full, then it lights up
	_final_blow()
	if _btn.has("special"):
		var g := 1.0 if _veer.full() else 0.38
		if _btn["special"].charge != _veer.value / _veer.max_value:
			_btn["special"].charge = _veer.value / _veer.max_value
			_btn["special"].queue_redraw()
		if g != _glow:
			_glow = g
			_btn["special"].modulate = Color.WHITE if g >= 1.0 else Color(1, 1, 1, 0.62)
		_btn["special"].scale = Vector2.ONE * (1.06 + 0.06 * sin(Time.get_ticks_msec() * 0.005) if g >= 1.0 else 1.0)
	_pause_btn.position.y = _boss_box.position.y + _boss_box.size.y + 10.0 if _boss_box.visible else 90.0      # clear of his bars
	if _boss_box.visible and not is_instance_valid(_boss):
		_boss_box.visible = false
	elif _boss_box.visible:
		if _boss_bar.value != _boss.hp:
			_boss_bar.value = maxf(0.0, _boss.hp)
		if _guard.value != _boss.posture:
			_guard.value = _boss.posture
		_guard.color = Color("f0a03c") if _boss.broken else Color("e9d9b0")
		if not _boss.alive():
			_boss_box.visible = false
	if _prompt.text != "":
		_prompt.modulate.a = 0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
