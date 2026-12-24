extends Control
## Main menu over a live view of the pass: Play, Chapters, Historical Codex,
## Settings, Credits.

const GALLERY := [
	["Maharana Pratap", "HISTORICAL RECORD", "Pratap Singh (1540-1597) of the Sisodia dynasty became Maharana of Mewar in 1572. He is remembered for resisting incorporation into the Mughal empire under Akbar for the rest of his life."],
	["Kumbhalgarh", "HISTORICAL RECORD", "A 15th-century hill fort of Mewar in the Aravalli range, built under Rana Kumbha. Part of the UNESCO World Heritage property 'Hill Forts of Rajasthan' (2013). Traditionally associated with Pratap's birth."],
	["Haldighati", "HISTORICAL RECORD", "A mountain pass whose yellowish soil gives it its name. On 18 June 1576 Mewar's forces fought the Mughal army commanded by Raja Man Singh of Amber here. The battle did not end the conflict."],
	["Chetak", "TRADITIONAL ACCOUNT", "Pratap's horse. Tradition holds that the wounded Chetak carried him to safety after Haldighati and died soon after. The story is widely told; not every detail is documented."],
	["Bahlol Khan", "TRADITIONAL ACCOUNT", "Popular tradition tells of Pratap cutting down the Mughal commander Bahlol Khan with a single stroke. Retellings disagree on whether it happened at Haldighati or at Dewair in 1582. The duel in this game, and how it is fought, is invented."],
	["The hunger at Gogunda", "HISTORICAL RECORD", "After Haldighati the imperial army held Gogunda, but little grain reached it over the hill roads, and accounts tell of great want in the camp. It left in late September 1576."],
	["Rana Punja", "HISTORICAL RECORD", "Accounts of Haldighati name Punja of Panarwa as the leader of the Bhil archers who fought at Pratap's side. Whether he was a Bhil himself or a Solanki Rajput is argued over today. His look and what he does in this game are invented."],
	["The raid in the rains", "GAMEPLAY - FICTIONAL", "Raids on supply columns are often mentioned in retellings, but we have found no account of one like this. The high path, the column and its ponies, the captain (a qafila-salar is the leader of a caravan), the bridge and the duel are invented."],
	["Dewair", "HISTORICAL RECORD", "In 1582 Mewar's forces attacked the Mughal post at Dewair, in the hills north of Kumbhalgarh, and took it. Other imperial posts in Mewar were given up afterwards. Pratap later ruled from Chavand and died in 1597."],
	["The Kiladar", "GAMEPLAY - FICTIONAL", "Retellings name different men as the commander at Dewair, and some seem to mix it with a later battle there in 1606. So the game gives him no name: a kiladar is simply the keeper of a fort. He, his duel, the ram, the beacon and the look of the fort are invented."],
	["Kumbhalgarh won back", "HISTORICAL RECORD", "Shahbaz Khan took the fort for Akbar in April 1578; Pratap had left it before it fell. Mewar held it again in the years after Dewair. Writers differ on the year (1583 and 1585 are both given), and some say the garrison left without a fight. The night climb, the guns, the opened gate and the duel are invented."],
	["Abdullah Khan", "GAMEPLAY - FICTIONAL", "Several general histories name an Abdullah Khan as the commander who lost Kumbhalgarh; we have not found this in a scholarly source yet. His look, his mace and his duel are invented."],
	["Bhamashah", "TRADITIONAL ACCOUNT", "Pratap's minister and treasurer. Tradition holds that he gave his own fortune to keep the struggle going after Haldighati, and accounts also name him as a leader of men. We know of no account that places him at Kumbhalgarh: that he leads the climbers here is invented."],
	["The great lamps", "TRADITIONAL ACCOUNT", "Folklore says that Rana Kumbha burned huge lamps on the fort, fed with ghee and cotton, so that the farmers in the valley could work by night. That Pratap lights one again in this game is invented."],
	["Gogunda", "HISTORICAL RECORD", "The town in the hills where Pratap was made Maharana in 1572. The imperial army held it after Haldighati, went hungry there, and left; Mewar held it again afterwards. The accounts differ on the dates."],
	["Udaipur", "HISTORICAL RECORD", "The city that Pratap's father, Udai Singh II, founded beside the lake. 1559 is the year most often given. Mewar lost it after Haldighati and held it again in Pratap's later years; when and how is told in different ways. The crossing, the roofs, the gate and the duel are invented."],
	["Lake Pichola", "TRADITIONAL ACCOUNT", "Said to have been made in the 14th century by a Banjara, a carrier of grain, and made larger by Udai Singh when he built his city. The famous palaces on its islands came later, in the 17th and 18th centuries, so this game does not show them."],
	["The Faujdar", "GAMEPLAY - FICTIONAL", "A faujdar was an officer of the Mughal empire who commanded the troops of a district. We have found no source that names the man who held Udaipur, so this one has no name. He, his steel shield and his duel are invented."],
	["Chhatrapati Shivaji Maharaj", "HISTORICAL RECORD", "Shivaji Bhonsle (1630-1680) built an independent Maratha kingdom in the Sahyadri mountains from a chain of hill forts, and was crowned Chhatrapati at Raigad in 1674. He is remembered for his forts, his navy and his administration."],
	["Ganimi Kava", "HISTORICAL RECORD", "The Maratha way of war: speed, surprise, knowledge of the hills, and refusing battle on the enemy's terms."],
	["Pavan Khind", "HISTORICAL RECORD", "The pass where Baji Prabhu Deshpande's rear guard held off the pursuit in July 1660 so that Shivaji could reach Vishalgad."],
	["Rani Lakshmibai", "HISTORICAL RECORD", "Queen of Jhansi (c. 1828-1858). After the East India Company annexed her kingdom she led its defence in the uprising of 1857-58 and died fighting near Gwalior on 17 June 1858."],
	["The Doctrine of Lapse", "HISTORICAL RECORD", "A Company policy under which a princely state was annexed if its ruler died without a natural heir. Adopted heirs, like Jhansi's Damodar Rao, were not recognised."],
	["Lachit Borphukan", "HISTORICAL RECORD", "Commander of the Ahom kingdom of Assam (1622-1672). He recovered Guwahati in 1667 and defeated a much larger Mughal force on the Brahmaputra at Saraighat in 1671."],
	["The Ahom kingdom", "HISTORICAL RECORD", "A kingdom in the Brahmaputra valley that lasted nearly six hundred years (1228-1826) and repeatedly turned back invasions from the west."],
	["The men beside Pratap", "HISTORICAL RECORD", "Accounts of Haldighati place Bhil archers and an Afghan contingent under Hakim Khan Sur in Mewar's army, beside Pratap's own men."],
	["Hakim Khan Sur", "HISTORICAL RECORD", "An Afghan commander in Mewar's service. He led the vanguard at Haldighati and died in the battle. His look and what he does in the game are invented."],
	["Kunwar Amar Singh", "TRADITIONAL ACCOUNT", "Pratap's eldest son, Maharana after him from 1597. Several accounts give him one wing of the army at Dewair in 1582; we have not found this in a scholarly source yet. His look and what he does in the game are invented."],
	["Bahlol Khan's men", "GAMEPLAY - FICTIONAL", "In this game some of Bahlol Khan's men lay down their swords and join Pratap. No record of that is known to us. The soldiers who march with him here are invented."],
	["Arms taken in battle", "GAMEPLAY - FICTIONAL", "The tegha, a broad curved sword, the shamshir, a slender one, the gurz, a flanged mace, and the dhal, a round shield, are real kinds of arms. The ones that Pratap takes from his beaten opponents in this game, and what they do for him, are invented."],
	["About this game", "GAMEPLAY - FICTIONAL", "Level layouts, traps, ordinary soldiers and the way every duel is fought are invented. These were wars between kingdoms and empires, with people of many communities on every side; no opponent in the game stands for a faith or a people."],
]

var _menu: VBoxContainer
var _continue_btn: Button
var _overlay: Control
static var _greeted := false


## The 2.5D chapters, in story order. A chapter with no scene is still being made.
const CHAPTERS := [
	["haldighati", "Haldighati", "Maharana Pratap and Chetak, 1576", "res://scenes/side/haldighati.tscn"],
	["hills", "The Aravalli Hills", "Rana Punja and the raid in the rains, 1576", "res://scenes/side/hills.tscn"],
	["dewair", "Dewair", "Mewar comes down from the hills, 1582", "res://scenes/side/dewair.tscn"],
	["kumbhalgarh", "Kumbhalgarh", "Over the great wall by night, after Dewair", "res://scenes/side/kumbhalgarh.tscn"],
	["udaipur", "Udaipur", "Across the lake to his father's city, after Dewair", "res://scenes/side/udaipur.tscn"],
	["sinhagad", "Sinhagad", "Tanaji and the night climb, 1670", ""],
	["jhansi", "Jhansi", "Rani Lakshmibai's leap from the fort, 1858", ""],
	["saraighat", "Saraighat", "Lachit Borphukan on the Brahmaputra, 1671", ""],
]


func _play_haldighati() -> void:
	Audio.stop_all_loops()
	Game.goto("res://scenes/side/haldighati.tscn")


func _on_chapters() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UiKit.label("CHAPTERS", 34, Game.C_GOLD))
	var done: Dictionary = Game.progress.get("side_done", {})
	var both := HBoxContainer.new()                  # what can be played, and what is being made
	both.add_theme_constant_override("separation", 48)
	v.add_child(both)
	var ready_ones := VBoxContainer.new()
	var others := VBoxContainer.new()
	for side in [ready_ones, others]:
		side.add_theme_constant_override("separation", 14)
		both.add_child(side)
	for c in CHAPTERS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var info := VBoxContainer.new()
		info.custom_minimum_size.x = 390
		info.add_child(UiKit.label(c[1] + ("   [done]" if done.get(c[0], false) else ""), 24, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(UiKit.label(c[2], 16, Color(0.9, 0.85, 0.75, 0.8), HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(info)
		var path: String = c[3]
		if path == "":
			row.custom_minimum_size.y = 64
			info.add_child(UiKit.label("In production", 16, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
			others.add_child(row)
			continue
		row.add_child(UiKit.button("Play", func():
			Audio.stop_all_loops()
			Game.goto(path), 170))
		ready_ones.add_child(row)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	v.add_child(UiKit.button("Back", func():
		bg.queue_free()
		cc.queue_free()))
	cc.add_child(p)
	add_child(cc)


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(MenuStage.new())
	var veil := _Veil.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var title := VBoxContainer.new()
	title.position = Vector2(64, 30)
	title.add_theme_constant_override("separation", -14)
	add_child(title)
	title.add_child(UiKit.label(Campaigns.GAME_TITLE, 104, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	title.add_child(UiKit.label("Legends Who Never Bowed", 32, Color("fff0cc"), HORIZONTAL_ALIGNMENT_LEFT))
	for l in title.get_children():
		l.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.06, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	add_child(_menu)
	# One game: the 2.5D campaign. (The old 2D levels, the daily rewards and the
	# armoury belong to the earlier game and change nothing here, so they are not
	# offered; their code stays until it is removed.)
	_continue_btn = UiKit.button("Play", func(): Game.goto(Game.SCENE_MAP), 330)
	_menu.add_child(_continue_btn)
	_menu.add_child(UiKit.button("Chapters", _on_chapters, 330))
	_menu.add_child(UiKit.button("Historical Codex", _on_gallery, 330))
	_menu.add_child(UiKit.button("Settings", _on_settings, 330))
	_menu.add_child(UiKit.button("Credits", _on_credits, 330))
	Meta.check_in()
	if OS.is_debug_build() or OS.has_feature("web"):   # test builds only: straight to the duel
		_menu.add_child(UiKit.button("Test: the duel", func():
			Haldighati.start_at = "duel"
			_play_haldighati(), 330))
		_menu.add_child(UiKit.button("Test: the roofs", func():
			Audio.stop_all_loops()
			Udaipur.start_at = "roofs"
			Game.goto("res://scenes/side/udaipur.tscn"), 330))
	(_menu.get_child(0) as Button).grab_focus()
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	title.position.x += edge.left
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_right = -64.0 - edge.right
	_menu.offset_left = _menu.offset_right - 330.0
	var note := UiKit.label("Test build " + str(ProjectSettings.get_setting("application/config/version")), 14, Color(0.9, 0.85, 0.75, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	note.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	note.position = Vector2(20, -34)
	add_child(note)
	# the web page asks for a mode up front: go there without the menu, once
	if OS.has_feature("web") and not CrashGuard.has_meta("web_started"):
		CrashGuard.set_meta("web_started", true)
		var asked := OS.get_cmdline_user_args()
		if asked.has("map"):
			Game.goto.call_deferred(Game.SCENE_MAP)
			return
		for chapter in ["hills", "dewair", "kumbhalgarh", "udaipur"]:
			if asked.has(chapter):
				Audio.stop_all_loops()
				Game.goto.call_deferred("res://scenes/side/%s.tscn" % chapter)
				return
		if asked.has("duel") or asked.has("chapter"):
			Haldighati.start_at = "duel" if asked.has("duel") else ""
			_play_haldighati.call_deferred()
			return
	Audio.play_music("mewar")
	if CrashGuard.previous_crashed and not CrashGuard.has_meta("told"):
		CrashGuard.set_meta("told", true)
		_greeted = true
		_crash_notice.call_deferred()


func _modal(content: Control) -> void:
	_close_overlay()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	c.add_child(content)
	add_child(dim)
	_overlay = dim


func _close_overlay() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


# ------------------------------------------------------------- hero select

func _on_heroes() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label("CHOOSE YOUR LEGEND", 34, Game.C_GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var first: Button = null
	for h in Campaigns.HERO_ORDER:
		var card := _hero_card(h)
		row.add_child(card)
		if first == null:
			first = card.get_meta("button")
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	var g_open := Game.is_gauntlet_unlocked()
	var g := UiKit.button("FINALE: The Gauntlet of Legends" if g_open else "Gauntlet of Legends - win every hero's last level", _on_gauntlet, 640)
	g.disabled = not g_open
	g.add_theme_font_size_override("font_size", 18)
	bottom.add_child(g)
	bottom.add_child(UiKit.button("Armoury", _on_armoury, 200))
	bottom.add_child(UiKit.button("Back", _close_overlay, 200))
	v.add_child(bottom)
	_modal(p)
	if first:
		first.grab_focus()


## The end goal: the Gauntlet, played with any hero the player chooses.
func _on_gauntlet() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("THE GAUNTLET OF LEGENDS", 32, Game.C_GOLD))
	v.add_child(UiKit.label("Choose the legend who will face the Shadow of Conquest.", 18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for h in Campaigns.HERO_ORDER:
		var col := VBoxContainer.new()
		var pr := HeroPortrait.new()
		pr.hero = h
		pr.custom_minimum_size = Vector2(200, 170)
		col.add_child(pr)
		col.add_child(UiKit.button(Campaigns.HEROES[h].name.split(" ")[-1], func():
			Game.progress.hero = h
			Audio.stop_all_loops()
			Game.play_chapter("gauntlet"), 200))
		row.add_child(col)
	v.add_child(UiKit.button("Back", _on_heroes))
	_modal(p)


func _hero_card(h: String) -> Control:
	var cfg: Dictionary = Campaigns.HEROES[h]
	var unlocked := Game.is_hero_unlocked(h)
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(262, 0)
	card.add_theme_constant_override("separation", 6)
	var portrait := HeroPortrait.new()
	portrait.hero = h
	portrait.custom_minimum_size = Vector2(262, 200)
	portrait.locked = not unlocked
	card.add_child(portrait)
	var name_l := UiKit.label(cfg.name, 21, Game.C_GOLD)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.custom_minimum_size = Vector2(262, 56)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(name_l)
	card.add_child(UiKit.label(cfg.epithet, 17, Game.C_SAFFRON))
	card.add_child(UiKit.label(cfg.region, 15, Color(0.85, 0.8, 0.7)))
	var b: Button
	if unlocked:
		card.add_child(UiKit.label("Stars  %d / %d" % [Game.hero_stars(h), cfg.levels.size() * 3], 17))
		b = UiKit.button("Select", _on_levels.bind(h), 262)
	else:
		var prev: String = Campaigns.HERO_ORDER[Campaigns.HERO_ORDER.find(h) - 1]
		var lock := UiKit.label("Locked", 17, Color(0.8, 0.6, 0.5))
		card.add_child(lock)
		var need: String = Campaigns.LEVELS[Campaigns.HEROES[prev].levels[0]].title
		b = UiKit.button("Clear \"%s\"" % need, func(): pass, 262)
		b.disabled = true
		b.add_theme_font_size_override("font_size", 15)
	card.add_child(b)
	card.set_meta("button", b)
	return card


func _on_levels(h: String) -> void:
	var cfg: Dictionary = Campaigns.HEROES[h]
	var p := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	p.add_child(hb)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(330, 0)
	left.add_theme_constant_override("separation", 8)
	hb.add_child(left)
	var portrait := HeroPortrait.new()
	portrait.hero = h
	portrait.custom_minimum_size = Vector2(330, 230)
	left.add_child(portrait)
	left.add_child(UiKit.label(cfg.name, 24, Game.C_GOLD))
	left.add_child(UiKit.label("%s  -  %s" % [cfg.epithet, cfg.years], 16, Game.C_SAFFRON))
	for t in [cfg.pitch, "%s: %s" % [cfg.ability.to_upper(), cfg.ability_text]]:
		var l := UiKit.label(t, 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 330
		left.add_child(l)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	hb.add_child(v)
	v.add_child(UiKit.label("LEVELS", 28, Game.C_GOLD))
	var first: Button = null
	for id in cfg.levels:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var b := UiKit.button(Campaigns.label(id), func():
			Audio.stop_all_loops()
			Game.play_chapter(id), 560)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		b.disabled = not Game.is_level_unlocked(id)
		row.add_child(b)
		for i in 3:
			var st := UiKit.Star.new()
			st.filled = i < Game.stars_for(id)
			st.custom_minimum_size = Vector2(30, 30)
			st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(st)
		v.add_child(row)
		if not b.disabled:
			first = b   # focus the furthest level reached
	v.add_child(UiKit.label("Each level is harder than the last. Clear one to open the next.", 15, Color(0.85, 0.8, 0.7)))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	var diff_btn := UiKit.button("Difficulty: " + Game.difficulty().label, func(): pass, 270)
	diff_btn.pressed.connect(func():
		var keys: Array = Game.DIFFICULTY.keys()
		Game.set_setting("difficulty", keys[(keys.find(Game.settings.get("difficulty", "normal")) + 1) % keys.size()])
		diff_btn.text = "Difficulty: " + Game.difficulty().label)
	row2.add_child(diff_btn)
	row2.add_child(UiKit.button("Back", _on_heroes, 270))
	v.add_child(row2)
	_modal(p)
	if first:
		first.grab_focus()


# ------------------------------------------------------------- other panels

func _crash_notice() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("Sorry - the game closed unexpectedly last time", 26, Game.C_GOLD))
	v.add_child(UiKit.label("Visual effects are now on Low (safe mode). If it happens again, please tap\n\"Copy crash report\" and paste it to the developer - it says where it went wrong.", 18))
	var note := UiKit.label("", 16, Game.C_SAFFRON)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiKit.button("Copy crash report", func():
		DisplayServer.clipboard_set(CrashGuard.report())
		note.text = "Copied. Paste it into a message to the developer.", 320))
	row.add_child(UiKit.button("Continue", _close_overlay, 220))
	v.add_child(row)
	v.add_child(note)
	_modal(p)


func _on_daily() -> void:
	var d := DailyPanel.new()
	d.closed.connect(func():
		_close_overlay()
		Game.goto(Game.SCENE_MENU))   # refresh the badge
	_modal(d)


func _on_endless() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("ENDLESS VALOUR", 32, Game.C_GOLD))
	v.add_child(UiKit.label("Room after room, each harder than the last. How far can you go?   Best: room %d" % Meta._ensure().best_endless, 18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for h in Campaigns.HERO_ORDER:
		var b := UiKit.button(Campaigns.HEROES[h].name.split(" ")[-1], func():
			Game.progress.hero = h
			Audio.stop_all_loops()
			Endless.start("endless"), 220)
		b.disabled = not Game.is_hero_unlocked(h)
		row.add_child(b)
	v.add_child(row)
	v.add_child(UiKit.label("DAILY RAID  -  " + Endless.raid_title(), 28, Game.C_GOLD))
	v.add_child(UiKit.label(Endless.raid_description(), 18))
	v.add_child(UiKit.label("Same raid for everyone today. Today's best: %d" % (Meta._ensure().best_raid if Meta._ensure().raid_date == Meta.today() else 0), 16, Color(0.85, 0.8, 0.7)))
	v.add_child(UiKit.button("Start today's raid", func():
		Audio.stop_all_loops()
		Endless.start("raid"), 400))
	if PlayGames.available():
		var lb := HBoxContainer.new()
		lb.add_child(UiKit.button("Endless leaderboard", func(): PlayGames.show_leaderboard("endless"), 300))
		lb.add_child(UiKit.button("Raid leaderboard", func(): PlayGames.show_leaderboard("daily_raid"), 300))
		v.add_child(lb)
	v.add_child(UiKit.label("3D ARENA  -  survive waves with the realistic 3D heroes.   Best: wave %d" % int(Meta._ensure().get("best_arena3d", 0)), 18, Game.C_GOLD))
	v.add_child(UiKit.button("Enter the 3D Arena", func():
		Audio.stop_all_loops()
		Game.goto("res://scenes/3d/arena3d.tscn"), 400))
	v.add_child(UiKit.button("Back", _close_overlay))
	_modal(p)


func _on_armoury() -> void:
	var a := ArmouryPanel.new()
	a.closed.connect(_close_overlay)
	_modal(a)


func _on_settings() -> void:
	var s := SettingsPanel.new()
	s.closed.connect(_close_overlay)
	_modal(s)


func _on_gallery() -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(900, 560)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UiKit.label("Historical Codex", 32, Game.C_GOLD))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(860, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 830
	list.add_theme_constant_override("separation", 14)
	sc.add_child(list)
	for e in GALLERY:
		list.add_child(UiKit.label(e[0], 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		list.add_child(UiKit.label("[" + e[1] + "]", 14, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
		var b := UiKit.label(e[2], 19, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 820
		list.add_child(b)
	v.add_child(UiKit.button("Close", _close_overlay))
	_modal(p)


func _on_credits() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UiKit.label("Credits", 32, Game.C_GOLD))
	for line in ["Design & development: the %s team" % Campaigns.GAME_TITLE, "Engine: Godot Engine 4 (MIT licence)",
			"Sound effects: Oculus Audio Pack 1, (c) 2015 Oculus VR, LLC, used under CC BY 4.0, edited and mixed", "More recordings (CC0): Fenodyrie, PixelsphereStudios, saturdaysoundguy, Ali_6868, cyoung510, sazanami12, Kenney, OpenGameArt", "Music: original, composed for this game; instruments from MuseScore General and FluidR3 GM (MIT licence), S. Christian Collins, Frank Wen, Michael Cowgill", "Typefaces: Rozha One and Mukta (SIL Open Font License)",
			"3D characters: MakeHuman (CC0), built with MPFB2. Horse: Quaternius (CC0)",
			"Map relief: Mapzen Terrain Tiles; SRTM courtesy of the U.S. Geological Survey", "Motion capture: mocap.cs.cmu.edu (CMU Graphics Lab, NSF EIA-0196217)", "Levels, traps, soldiers and bosses are fictional and labelled in-game.",
			"Historical framing: see the Historical Codex"]:
		v.add_child(UiKit.label(line, 18))
	v.add_child(UiKit.button("Close", _close_overlay))
	_modal(p)


## Dusk gathers at the edges, so the words on both sides can be read.
class _Veil extends Control:
	func _draw() -> void:
		var c := Color(0.10, 0.04, 0.09)
		var w := size.x
		var h := size.y
		draw_polygon([Vector2(w * 0.52, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.52, h)], [Color(c, 0.0), Color(c, 0.72), Color(c, 0.72), Color(c, 0.0)])
		draw_polygon([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.42), Vector2(0, h * 0.42)], [Color(c, 0.5), Color(c, 0.3), Color(c, 0.0), Color(c, 0.0)])
