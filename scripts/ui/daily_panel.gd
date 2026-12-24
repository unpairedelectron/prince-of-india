class_name DailyPanel
extends PanelContainer
## Daily hub: 7-day login calendar, today's three quests, achievements, hero mastery.

signal closed

var _tab := "daily"
var _body: VBoxContainer
var _coins: Label
var _note: Label


func _ready() -> void:
	theme = UiKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(1080, 620)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	for t in [["daily", "Daily"], ["achievements", "Achievements"], ["mastery", "Mastery"]]:
		var b := UiKit.button(t[1], func(): _show(t[0]), 220)
		b.toggle_mode = true
		b.button_pressed = _tab == t[0]
		b.set_meta("tab", t[0])
		head.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_coins = UiKit.label("", 22, Game.C_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	head.add_child(_coins)
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1040, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_body = VBoxContainer.new()
	_body.custom_minimum_size.x = 1020
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)
	var bottom := HBoxContainer.new()
	_note = UiKit.label("", 16, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_note)
	bottom.add_child(UiKit.button("Close", func():
		closed.emit()
		queue_free(), 200))
	v.add_child(bottom)
	Meta.check_in()
	_show(_tab)


func _show(tab: String) -> void:
	_tab = tab
	for b in get_children()[0].get_children()[0].get_children():
		if b is Button and b.has_meta("tab"):
			b.button_pressed = b.get_meta("tab") == tab
	for c in _body.get_children():
		c.queue_free()
	_coins.text = "Mohur  %d" % int(Game.progress.coins)
	match tab:
		"daily": _daily()
		"achievements": _achievements()
		"mastery": _mastery()


func _daily() -> void:
	_body.add_child(UiKit.label("DAILY REWARD  -  day %d of your streak" % Meta.streak_day(), 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var day := ((Meta.streak_day() - 1) % 7) + 1
	var claimed: bool = Meta._ensure().claimed_login == Meta.today()
	for i in 7:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(136, 96)
		var col := VBoxContainer.new()
		p.add_child(col)
		col.add_child(UiKit.label("Day %d" % (i + 1), 16, Color("f3e3c0")))
		var reward: int = Meta.login_reward(i + 1)
		col.add_child(UiKit.label("%d Mohur" % reward, 20, Game.C_GOLD if i + 1 >= day else Color(0.6, 0.55, 0.5)))
		var mark := "TODAY" if i + 1 == day else ("done" if i + 1 < day else "")
		if i + 1 == day and claimed:
			mark = "claimed"
		col.add_child(UiKit.label(mark, 14, Game.C_SAFFRON))
		if i + 1 == day:
			p.modulate = Color(1.2, 1.1, 0.9)
		row.add_child(p)
	_body.add_child(row)
	if not claimed:
		_body.add_child(UiKit.button("Claim %d Mohur" % Meta.login_reward(Meta.streak_day()), func():
			var r := Meta.claim_login()
			_note.text = "+%d Mohur. Come back tomorrow for day %d." % [r, (day % 7) + 1]
			Audio.sfx("collect", 0.0, -2.0)
			_show("daily"), 360))
	else:
		_body.add_child(UiKit.label("Come back tomorrow to keep your streak. Missing a day starts it again from day 1.", 16, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT))
	_body.add_child(UiKit.label("TODAY'S QUESTS  (new quests every day)", 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for q in Meta.quests():
		var info: Array = Meta.quest_info(q)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var l := UiKit.label(info[0], 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size.x = 420
		h.add_child(l)
		var bar := UiKit.bar(Color("e8892b"), 240, 16)
		bar.max_value = info[2]
		bar.value = q.progress
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		var cnt := UiKit.label("%d/%d" % [q.progress, info[2]], 16, Color("f3e3c0"))
		cnt.custom_minimum_size.x = 80
		h.add_child(cnt)
		var b: Button
		if q.claimed:
			b = UiKit.button("Claimed", func(): pass, 200)
			b.disabled = true
		elif Meta.quest_done(q):
			b = UiKit.button("Claim %d" % info[3], func():
				_note.text = "+%d Mohur" % Meta.claim_quest(q)
				Audio.sfx("collect", 0.0, -2.0)
				_show("daily"), 200)
		else:
			b = UiKit.button("%d Mohur" % info[3], func(): pass, 200)
			b.disabled = true
		h.add_child(b)
		_body.add_child(h)
	var bonus_done: bool = Meta._ensure().quests.get("bonus_claimed", false)
	if Meta.all_quests_claimed() and not bonus_done:
		_body.add_child(UiKit.button("All quests done!  Claim %d bonus Mohur" % Meta.ALL_QUESTS_BONUS, func():
			_note.text = "+%d Mohur" % Meta.claim_bonus()
			_show("daily"), 480))
	else:
		_body.add_child(UiKit.label("Finish all three for a %d Mohur bonus%s." % [Meta.ALL_QUESTS_BONUS, " (claimed)" if bonus_done else ""], 16, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT))


func _achievements() -> void:
	var got: Array = Meta._ensure().achievements
	_body.add_child(UiKit.label("ACHIEVEMENTS  %d / %d" % [got.size(), Meta.ACHIEVEMENTS.size()], 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for id in Meta.ACHIEVEMENTS:
		var a: Array = Meta.ACHIEVEMENTS[id]
		var done: bool = id in got
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var st := UiKit.Star.new()
		st.filled = done
		st.custom_minimum_size = Vector2(30, 30)
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(st)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 560
		col.add_child(UiKit.label(a[0], 20, Game.C_GOLD if done else Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		col.add_child(UiKit.label(a[1], 15, Color(0.8, 0.76, 0.68), HORIZONTAL_ALIGNMENT_LEFT))
		h.add_child(col)
		var prog := mini(Meta.stat(a[2]), int(a[3]))
		h.add_child(UiKit.label("done" if done else "%d / %d" % [prog, a[3]], 16, Game.C_SAFFRON))
		h.add_child(UiKit.label("+%d Mohur" % a[4], 16, Color(0.85, 0.8, 0.7)))
		_body.add_child(h)


func _mastery() -> void:
	_body.add_child(UiKit.label("HERO MASTERY  -  fight as a hero to raise their level (max %d)" % Meta.MASTERY_MAX, 22, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for h in Campaigns.HERO_ORDER:
		var lvl: int = Meta.mastery_level(h)
		var mb: Dictionary = Meta.mastery_bonus(h)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var pr := HeroPortrait.new()
		pr.hero = h
		pr.locked = not Game.is_hero_unlocked(h)
		pr.custom_minimum_size = Vector2(110, 100)
		row.add_child(pr)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 560
		col.add_child(UiKit.label("%s  -  Level %d" % [Campaigns.HEROES[h].name, lvl], 20, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var bar := UiKit.bar(Color("c9a14a"), 520, 14)
		bar.max_value = 1.0
		bar.step = 0.01
		bar.value = Meta.mastery_progress(h)
		col.add_child(bar)
		col.add_child(UiKit.label("Health +%d%%   Damage +%d%%   Veer gain +%d%%" % [int(round((mb.health - 1.0) * 100)), int(round((mb.damage - 1.0) * 100)), int(round((mb.veer - 1.0) * 100))], 15, Color(0.85, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(col)
		_body.add_child(row)
