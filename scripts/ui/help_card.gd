class_name HelpCard
extends CanvasLayer
## After three falls to the same commander, or on the last life: help, free and only if it is wanted,
## and one thing from the armoury he can pay for. The game waits meanwhile.

var _lv: SideLevel
var _who: Foe3D
var _buy: Button


static func ask(lv: SideLevel, who: Foe3D) -> void:
	var c := HelpCard.new()
	c.name = "HelpCard"
	c._lv = lv
	c._who = who
	lv.add_child(c)


func _ready() -> void:
	layer = 60                           # over the darkness he comes back out of
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.02, 0.05, 0.7)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.theme = UiKit.theme()
	add_child(mid)
	var p := PanelContainer.new()
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("A hard fight", 38, Color("fff0cc")))
	var often := "once" if _lv._lost == 1 else "twice" if _lv._lost == 2 else "%d times" % _lv._lost
	if _lv.counts_lives() and _lv.lives == 0:
		v.add_child(_para("This is the last life. Fall again, and the chapter begins from its first step.", 20, Game.C_SAFFRON))
	v.add_child(_para("%s has struck him down %s. Do you want help? When Pratap is badly hurt, his wound is bound once in every try: %d health. It is free, and it costs no sun." % [_who.display_name, often, int(SideLevel.AID)]
		if _lv.level_id != "heir" else "%s has struck him down %s. Do you want help? When Amar Singh is badly hurt, his wound is bound once in every try: %d health. It is free, and it costs no sun." % [_who.display_name, often, int(SideLevel.AID)]))
	var id := Gear.advice()
	if id != "":
		_buy = UiKit.button("Buy the %s:  %d of %d gold" % [Gear.ALL[id].name, Gear.ALL[id].price, Gear.gold()], func(): _bought(id), 0)
		_buy.name = "Buy"
		v.add_child(_para(Gear.ALL[id].line + ".", 18, Game.C_SAFFRON))
		v.add_child(_buy)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var yes := UiKit.button("Take the help", func(): _answer(true), 250)
	yes.name = "Yes"
	yes.add_theme_stylebox_override("normal", UiKit.theme().get_stylebox("hover", "Button"))
	row.add_child(yes)
	var no := UiKit.button("No, I fight on", func(): _answer(false), 250)
	no.name = "No"
	row.add_child(no)
	v.add_child(row)
	yes.grab_focus.call_deferred()


func _para(t: String, px := 21, c := Color("f3e3c0")) -> Label:
	var l := UiKit.label(t, px, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 640
	return l


func _bought(id: String) -> void:
	if Gear.buy(id):
		_lv.hero.outfit()
		_buy.text = "The %s is yours" % Gear.ALL[id].name
		_buy.disabled = true
		Audio.sfx("mount", 0.05, -8.0)


func _answer(yes: bool) -> void:
	if yes:
		_lv.take_help()
	get_tree().paused = false
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_answer(false)


func _exit_tree() -> void:
	get_tree().paused = false
