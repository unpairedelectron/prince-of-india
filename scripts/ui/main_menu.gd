extends Control
## Main menu over a live view of the pass: Play, Chapters, Historical Codex,
## Settings, Credits.

const GALLERY := [
	["Maharana Pratap", "INSPIRED BY HISTORY", "Pratap Singh (1540-1597) of the Sisodia dynasty became Maharana of Mewar in 1572. He is remembered for resisting incorporation into the Mughal empire under Akbar for the rest of his life."],
	["Kumbhalgarh", "INSPIRED BY HISTORY", "A 15th-century hill fort of Mewar in the Aravalli range, built under Rana Kumbha. Part of the UNESCO World Heritage property 'Hill Forts of Rajasthan' (2013). Traditionally associated with Pratap's birth."],
	["Haldighati", "INSPIRED BY HISTORY", "A mountain pass whose yellowish soil gives it its name. On 18 June 1576 Mewar's forces fought the Mughal army commanded by Raja Man Singh of Amber here. The battle did not end the conflict."],
	["Chetak", "TRADITIONAL ACCOUNT", "Pratap's horse. Tradition holds that the wounded Chetak carried him to safety after Haldighati and died soon after. The story is widely told; not every detail is documented."],
	["Bahlol Khan", "TRADITIONAL ACCOUNT", "Popular tradition tells of Pratap cutting down the Mughal commander Bahlol Khan with a single stroke. Retellings disagree on whether it happened at Haldighati or at Dewair in 1582. The duel in this game, and how it is fought, is invented."],
	["Man Singh's elephant", "TRADITIONAL ACCOUNT", "Both armies brought war elephants to Haldighati. The ballads of Mewar say that Chetak set his hooves on the head of Man Singh's own, and that Pratap's spear killed the driver while Man Singh ducked and lived. The tellings differ on whether a tusk or a sword in the trunk wounded Chetak, and some historians doubt that the two men ever met. This game follows the tusk; the lash of the trunk and how it is fought are invented."],
	["Jhala Man of Sadri", "TRADITIONAL ACCOUNT", "When the battle turned at Haldighati, the accounts of Mewar say, a chief named Jhala Man, also called Bida, took the royal umbrella from over Pratap and held it over his own head. The Mughals took him for the king and went for him; Pratap was got away, and Jhala Man was killed. The drums, and the cry that Akbar himself had come, are told of Mihtar Khan, who led the Mughal rear guard. His face and dress in this game are invented."],
	["The forms of the sun", "GAMEPLAY - FICTIONAL", "The rulers of Mewar count their line from the sun, and the sun is on their flag. The five named forms of Pratap's sword in this game, and the last one called Sunset, are invented. The light on the blades is only a way of drawing a fast cut."],
	["The bhala", "TRADITIONAL ACCOUNT", "The long spear. Paintings and statues often show Pratap with one, and the ballads put one in his hand against Man Singh's elephant. Popular retellings give great weights for his spear and armour; we have found no good source for them, so this game names none."],
	["The forms of the storm", "GAMEPLAY - FICTIONAL", "From the second chapter on Pratap may fight with the bhala in place of the sword, and later his son too. The six forms and the last one, the Spear of Destruction, are invented, like the light on the point. No source says which weapon he used in which of these places."],
	["The bow", "GAMEPLAY - FICTIONAL", "Archers fought on both sides in these wars, and accounts place Bhil bowmen at Pratap's side. That he shot in these fights himself is the game's own idea, and so are the forms of the stars. From the third chapter on you may use the bow in place of the sword or the spear."],
	["The Six Swords", "GAMEPLAY - FICTIONAL", "In this game the soldiers rank the six commanders Pratap meets from Sixth Sword to First, each with a style of his own: Sandstorm, Ember, Monsoon, Mountain, Lake Mist and Lightning. No source knows such a ranking; it is made up for the duels."],
	["The hunger at Gogunda", "INSPIRED BY HISTORY", "After Haldighati the imperial army held Gogunda, but little grain reached it over the hill roads, and accounts tell of great want in the camp. It left in late September 1576."],
	["Rana Punja", "INSPIRED BY HISTORY", "Accounts of Haldighati name Punja of Panarwa as the leader of the Bhil archers who fought at Pratap's side. Whether he was a Bhil himself or a Solanki Rajput is argued over today. His look and what he does in this game are invented."],
	["The raid in the rains", "GAMEPLAY - FICTIONAL", "Raids on supply columns are often mentioned in retellings, but we have found no account of one like this. The high path, the column and its ponies, the captain (a qafila-salar is the leader of a caravan), the bridge, the duel and the raft with the grain are invented."],
	["Dewair", "INSPIRED BY HISTORY", "In 1582 Mewar's forces attacked the Mughal post at Dewair, in the hills north of Kumbhalgarh, and took it. Other imperial posts in Mewar were given up afterwards. Pratap later ruled from Chavand and died in 1597."],
	["The Kiladar", "GAMEPLAY - FICTIONAL", "Retellings name different men as the commander at Dewair, and some seem to mix it with a later battle there in 1606. So the game gives him no name: a kiladar is simply the keeper of a fort. He, his duel, the ram, the beacon, the three messengers and the look of the fort are invented."],
	["Kumbhalgarh won back", "INSPIRED BY HISTORY", "Shahbaz Khan took the fort for Akbar in April 1578; Pratap had left it before it fell. Mewar held it again in the years after Dewair. Writers differ on the year (1583 and 1585 are both given), and some say the garrison left without a fight. The night climb, the opened gate, the ride up the hill on the garrison's elephant, the guns and the duel are invented."],
	["Abdullah Khan", "GAMEPLAY - FICTIONAL", "Several general histories name an Abdullah Khan as the commander who lost Kumbhalgarh; we have not found this in a scholarly source yet. His look, his mace and his duel are invented."],
	["Bhamashah", "TRADITIONAL ACCOUNT", "Pratap's minister and treasurer. Tradition holds that he laid the fortune of his house at Pratap's feet when there was nothing left to pay an army with; James Tod reckoned that it would have kept twenty-five thousand men for twelve years. Some historians hold that it was the state's own treasure, which he had kept safe. Accounts also name him as a leader of men. The camp where he brings it here is invented, and so is his place at the head of the climbers at Kumbhalgarh."],
	["Bread of grass seed", "TRADITIONAL ACCOUNT", "The ballads tell that in the years in the hills Pratap's children ate bread made of grass seed, that a wild cat stole even that, and that for a moment he thought of giving in. It is one of the best loved stories of Mewar, and historians doubt it."],
	["The great lamps", "TRADITIONAL ACCOUNT", "Folklore says that Rana Kumbha burned huge lamps on the fort, fed with ghee and cotton, so that the farmers in the valley could work by night. That Pratap lights one again in this game is invented."],
	["Gogunda", "INSPIRED BY HISTORY", "The town in the hills where Pratap was made Maharana in 1572. The imperial army held it after Haldighati, went hungry there, and left; Mewar held it again afterwards. The accounts differ on the dates."],
	["Udaipur", "INSPIRED BY HISTORY", "The city that Pratap's father, Udai Singh II, founded beside the lake. 1559 is the year most often given. Mewar lost it after Haldighati and held it again in Pratap's later years; when and how is told in different ways. The crossing, the roofs, the gate, the man with the torch and the duel are invented. No source says that the garrison tried to burn the city."],
	["Lake Pichola", "TRADITIONAL ACCOUNT", "Said to have been made in the 14th century by a Banjara, a carrier of grain, and made larger by Udai Singh when he built his city. The famous palaces on its islands came later, in the 17th and 18th centuries, so this game does not show them."],
	["The Faujdar", "GAMEPLAY - FICTIONAL", "A faujdar was an officer of the Mughal empire who commanded the troops of a district. We have found no source that names the man who held Udaipur, so this one has no name. He, his steel shield and his duel are invented."],
	["Chavand", "INSPIRED BY HISTORY", "Pratap's last capital, in the hills of Chappan south of Udaipur, from 1585. He took the place from Rathor chiefs. The ruins of a palace still stand on the hill, and the temple of Chamunda there is said to be his. He died here in January 1597."],
	["Jagannath Kachhwaha", "INSPIRED BY HISTORY", "A son of Raja Bharmal of Amber and a general of Akbar. He was sent against Mewar in December 1584. After about a year his army went home without the Rana, and no great army came against Pratap again. He does not appear in this game. The beacons, the villages at the pass, the bow at the ford and the camp are invented."],
	["The Harawal-Sardar", "GAMEPLAY - FICTIONAL", "The harawal is the vanguard of an army. We have found no source that names the man who led it here, so this one has no name. He, his black horse, his axe and his duel are invented."],
	["The bay horse", "GAMEPLAY - FICTIONAL", "Tradition remembers Chetak, and no horse after him. What Pratap rode in his later years we do not know; the bay in this game is invented."],
	["The death of Pratap", "INSPIRED BY HISTORY", "He died at Chavand in January 1597, on the 19th or the 29th, depending on the calendar used. Several accounts speak of a hunting injury. After him his son Amar Singh fought on until the peace of 1615."],
	["The paintings of Chavand", "INSPIRED BY HISTORY", "In 1605, under Amar Singh, the painter Nisaradi (also read as Nasiruddin) finished a Ragamala here: a set of pictures of the modes of music. It is among the oldest dated works of Mewar painting."],
	["Chhatrapati Shivaji Maharaj", "INSPIRED BY HISTORY", "Shivaji Bhonsle (1630-1680) built an independent Maratha kingdom in the Sahyadri mountains from a chain of hill forts, and was crowned Chhatrapati at Raigad in 1674. He is remembered for his forts, his navy and his administration."],
	["Ganimi Kava", "INSPIRED BY HISTORY", "The Maratha way of war: speed, surprise, knowledge of the hills, and refusing battle on the enemy's terms."],
	["Pavan Khind", "INSPIRED BY HISTORY", "The pass where Baji Prabhu Deshpande's rear guard held off the pursuit in July 1660 so that Shivaji could reach Vishalgad."],
	["Rani Lakshmibai", "INSPIRED BY HISTORY", "Queen of Jhansi (c. 1828-1858). After the East India Company annexed her kingdom she led its defence in the uprising of 1857-58 and died fighting near Gwalior on 17 June 1858."],
	["The Doctrine of Lapse", "INSPIRED BY HISTORY", "A Company policy under which a princely state was annexed if its ruler died without a natural heir. Adopted heirs, like Jhansi's Damodar Rao, were not recognised."],
	["Lachit Borphukan", "INSPIRED BY HISTORY", "Commander of the Ahom kingdom of Assam (1622-1672). He recovered Guwahati in 1667 and defeated a much larger Mughal force on the Brahmaputra at Saraighat in 1671."],
	["The Ahom kingdom", "INSPIRED BY HISTORY", "A kingdom in the Brahmaputra valley that lasted nearly six hundred years (1228-1826) and repeatedly turned back invasions from the west."],
	["The men beside Pratap", "INSPIRED BY HISTORY", "Accounts of Haldighati place Bhil archers and an Afghan contingent under Hakim Khan Sur in Mewar's army, beside Pratap's own men."],
	["Hakim Khan Sur", "INSPIRED BY HISTORY", "An Afghan commander in Mewar's service. He led the vanguard at Haldighati and died in the battle. His look and what he does in the game are invented."],
	["Kunwar Amar Singh", "TRADITIONAL ACCOUNT", "Pratap's eldest son, Maharana after him from 1597. Several accounts give him one wing of the army at Dewair in 1582; we have not found this in a scholarly source yet. His look and what he does in the game are invented."],
	["Bahlol Khan's men", "GAMEPLAY - FICTIONAL", "In this game some of Bahlol Khan's men lay down their swords and join Pratap. No record of that is known to us. The soldiers who march with him here are invented."],
	["Arms taken in battle", "GAMEPLAY - FICTIONAL", "The tegha, a broad curved sword, the shamshir, a slender one, the gurz, a flanged mace, the tabar, an axe on a long shaft, and the dhal, a round shield, are real kinds of arms. The ones that Pratap carries and takes from his beaten opponents in this game, their names (Toofan, Naagin, Vajraghat and the others) and what they do for him are invented."],
	["The Arena", "GAMEPLAY - FICTIONAL", "On the map a duel can be fought for its own sake, as any of eight men against any other, against the computer or another player. They never met like this, and what they can do there is invented: everybody is equally strong, and nothing is won or lost but the duel."],
	["What his arms have taught him", "GAMEPLAY - FICTIONAL", "Each talwar and each dhal he carries has one skill that a master can teach him for gold. The skills and their names are invented; no sword or shield in a museum is said to have done such things."],
	["Tricks in the saddle", "GAMEPLAY - FICTIONAL", "In this game Pratap hangs at his horse's flank, stands on the saddle, turns over in the air above it, and has the horse rear among the enemy. Riders of many countries have trained such things. That he did any of them is invented."],
	["The two standards", "TRADITIONAL ACCOUNT", "Mewar's kings traced their line to the sun. James Tod, writing in the early 19th century, gives their banner as a golden sun on a crimson field. Akbar's standard has been described as a shining sun on a long three-cornered flag. No cloth from Haldighati is known to survive: the face in the sun of Mewar follows the later emblem of the house, and the green of the Mughal flags is taken from later paintings, not from Akbar's own time."],
	["What the commanders say", "GAMEPLAY - FICTIONAL", "In this game a commander watches how he is fought, says when he has seen through it, and changes his own way. Every word they speak is invented; none of it is taken from a source."],
	["Powers in a duel", "GAMEPLAY - FICTIONAL", "When courage is full the sun button gives one of four: the war cry, which his bowmen answer when his men are with him; with the stick held towards the enemy, the charge that cuts through everyone in a line; with the stick held away, the shield of the sun, which throws the next two blows back; and from a jump the falcon's stoop, which breaks the ground. Once in a life the blow that would fell him does not. The commanders have tricks of their own, and each keeps one terrible thing for when he is losing. Every one of them shows itself before it bites, and has an answer. All of it is invented for play; no source describes how these men fought hand to hand."],
	["Taking ground", "GAMEPLAY - FICTIONAL", "Where the enemy has been driven off, one of Pratap's men plants the red standard with the sun. He gets a little of his breath back there, and his men press on ahead of him."],
	["Pratap's robes", "GAMEPLAY - FICTIONAL", "The colours he can wear here are invented. Kesariya, saffron, is remembered in Rajasthan as the colour warriors put on for a fight they did not expect to survive: TRADITIONAL ACCOUNT."],
	["About this game", "GAMEPLAY - FICTIONAL", "Level layouts, traps, ordinary soldiers and the way every duel is fought are invented. These were wars between kingdoms and empires, with people of many communities on every side; no opponent in the game stands for a faith or a people."],
]

var _menu: VBoxContainer
var _show: MenuShow
var _continue_btn: Button
var _overlay: Control
static var _greeted := false


## Heroes whose chapters are planned; nothing of them can be played yet.
const PLANNED := [
	["Sinhagad", "Tanaji and the night climb, 1670"],
	["Jhansi", "Rani Lakshmibai's leap from the fort, 1858"],
	["Saraighat", "Lachit Borphukan on the Brahmaputra, 1671"],
]


func _play_haldighati() -> void:
	Audio.stop_all_loops()
	Game.goto("res://scenes/side/haldighati.tscn")


## The campaign in its order. Any chapter can be opened from here.
func _on_chapters() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("Pratap, and Amar Singh after him", 34, Game.C_GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)
	var next := MewarCampaign.ahead()
	var first: Button = null
	for i in MewarCampaign.STOPS.size():
		var s: Dictionary = MewarCampaign.STOPS[i]
		if s.scene == "":
			continue
		var card := _ChapterCard.new(i, i == next)
		card.pressed.connect(func():
			Audio.sfx("ui", 0.02, -6.0)
			if Halfway.of(s.id).is_empty():
				Chronicle.open(s.id)
			else:                      # the map asks whether he goes on or begins again
				Game.progress["last_in"] = s.id
				Game.goto(Game.SCENE_MAP))
		grid.add_child(card)
		if first == null or i == next:
			first = card
	grid.add_child(_Later.new())
	var back := UiKit.button("Back", _close_overlay, 220)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	_modal(p)
	if first:
		first.grab_focus.call_deferred()


## What is planned after these: words on dark cloth, nothing to press.
class _Later extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(286, 172)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var a := Color("2a1a30")
		var b := Color("0c0714")
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [a, a, b, b])
		HudBar.sun(self, Vector2(size.x - 34, 30), 15.0, Color(Game.C_GOLD, 0.35))
		draw_string(UiKit.HEAD, Vector2(14, 34), tr("Coming later"), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("ffc27a"))
		for k in PLANNED.size():
			var y := 62.0 + k * 40.0
			draw_string(UiKit.BODY, Vector2(14, y), tr(PLANNED[k][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("fff0cc"))
			var px := 15
			while px > 11 and UiKit.BODY.get_string_size(tr(PLANNED[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 24:
				px -= 1
			draw_string(UiKit.BODY, Vector2(14, y + 17), tr(PLANNED[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("d9c7a4"))
		draw_rect(Rect2(Vector2.ZERO, size), Color(Game.C_GOLD, 0.3), false, 1.0)


## A chapter as a picture with its number and name.
class _ChapterCard extends Button:
	var i := 0
	var next := false
	var _pic: Texture2D

	func _init(which := 0, is_next := false) -> void:
		i = which
		next = is_next
		custom_minimum_size = Vector2(286, 172)
		tooltip_text = MewarCampaign.STOPS[i].name
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var id: String = MewarCampaign.STOPS[i].get("poster", MewarCampaign.STOPS[i].id)
		_pic = load(Poster.files(id)[0])
		for sg in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			sg.connect(queue_redraw)

	func _draw() -> void:
		var s: Dictionary = MewarCampaign.STOPS[i]
		var lit := has_focus() or is_hovered()
		var id: String = s.get("poster", s.id)
		# a window on the picture around the hero
		var k := size.y / Poster.SIZE.y * 1.12
		var span := size / k
		var from := Vector2(clampf(Poster.ALL[id].hero * Poster.SIZE.x - span.x * 0.46, 0, Poster.SIZE.x - span.x), 0.0)
		draw_texture_rect_region(_pic, Rect2(Vector2.ZERO, size), Rect2(from, span))
		var c := Color(0.07, 0.03, 0.08)
		draw_polygon([Vector2(0, size.y * 0.32), Vector2(size.x, size.y * 0.32), size, Vector2(0, size.y)], [Color(c, 0), Color(c, 0), Color(c, 0.92), Color(c, 0.92)])
		var f := UiKit.HEAD
		draw_string(f, Vector2(14, size.y - 55), "%d.  %s" % [i + 1, tr(s.name)], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("fff0cc"))
		draw_string(UiKit.BODY, Vector2(14, size.y - 33), tr(s.when), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffc27a"))
		var px := 18                     # the whole line, never cut off
		while px > 11 and UiKit.BODY.get_string_size(tr(s.line), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 22:
			px -= 1
		draw_string(UiKit.BODY, Vector2(14, size.y - 11), tr(s.line), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("fff0d2"))
		var word := tr("Won" if MewarCampaign.won(s.id) else ("Next" if next else ""))
		if word != "":
			var w := UiKit.BODY.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_rect(Rect2(size.x - w - 26, 0, w + 26, 28), Color("a8281a") if not next else Color("b8701c"))
			draw_string(UiKit.BODY, Vector2(size.x - w - 13, 20), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff0cc"))
		draw_rect(Rect2(Vector2.ZERO, size), Color(Game.C_GOLD, 1.0 if lit else 0.45), false, 3.0 if lit else 1.0)


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if get_tree().current_scene == self or get_tree().current_scene == null:
		Game.greet()
	_show = MenuShow.new()
	add_child(_show)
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
	_menu.add_theme_constant_override("separation", 2)
	add_child(_menu)
	# One game: the 2.5D campaign. (The old 2D levels, the daily rewards and the
	# armoury belong to the earlier game and change nothing here, so they are not
	# offered; their code stays until it is removed.)
	_continue_btn = _Row.new("Play", _play, _where())
	_menu.add_child(_continue_btn)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_menu.add_child(gap)
	_menu.add_child(_Row.new("Chapters", _on_chapters))
	_menu.add_child(_Row.new("Historical Codex", _on_gallery))
	_menu.add_child(_Row.new("Settings", _on_settings))
	_menu.add_child(_Row.new("Credits", _on_credits))
	Meta.check_in()
	if OS.is_debug_build() or OS.has_feature("web"):   # test builds only: straight to a fight
		var tests := HBoxContainer.new()
		tests.add_theme_constant_override("separation", 8)
		_menu.add_child(tests)
		for t in [["Test: the duel", func():
				Haldighati.start_at = "duel"
				_play_haldighati()], ["Test: the elephant", func():
				Haldighati.start_at = "elephant"
				_play_haldighati()], ["Test: the umbrella", func():
				Haldighati.start_at = "ring"
				_play_haldighati()]]:
			var b := UiKit.button(t[0], t[1], 0)
			b.add_theme_font_size_override("font_size", 16)
			b.custom_minimum_size.y = 48
			tests.add_child(b)
	(_menu.get_child(0) as Button).grab_focus()
	var edge := UiKit.safe_margins(get_viewport()) if OS.has_feature("mobile") else {"left": 0.0, "right": 0.0}
	title.position.x += edge.left
	_show.left = 64.0 + edge.left
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_right = -64.0 - edge.right
	_menu.offset_left = _menu.offset_right - 360.0
	var lang := UiKit.button(Hindi.NAMES[Hindi.other()], func(): Hindi.choose(Hindi.other()), 0)
	lang.name = "Language"
	lang.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # each language in its own letters
	lang.custom_minimum_size = Vector2(130, 48)
	lang.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lang.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lang.offset_top = 20.0
	lang.offset_right = -64.0 - edge.right
	add_child(lang)
	Game.settings_changed.connect(_name_language)
	var note := UiKit.label(("Test build " if OS.is_debug_build() else "") + str(ProjectSettings.get_setting("application/config/version")), 14, Color(0.9, 0.85, 0.75, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	note.offset_right = -20.0 - edge.right
	note.offset_top = -30.0
	add_child(note)
	# the web page asks for a mode up front: go there without the menu, once
	if OS.has_feature("web") and not CrashGuard.has_meta("web_started"):
		CrashGuard.set_meta("web_started", true)
		var asked := OS.get_cmdline_user_args()
		if asked.has("map"):
			Game.goto.call_deferred(Game.SCENE_MAP)
			return
		for chapter in ["hills", "dewair", "kumbhalgarh", "udaipur", "chavand"]:
			if asked.has(chapter):
				Audio.stop_all_loops()
				Game.goto.call_deferred("res://scenes/side/%s.tscn" % chapter)
				return
		for part in ["duel", "elephant", "ring", "chapter"]:
			if asked.has(part):
				Haldighati.start_at = part if part != "chapter" else ""
				_play_haldighati.call_deferred()
				return
	if not Extras.ready():
		_offer_the_rest(edge.right)
	Audio.play_music("mewar")
	if CrashGuard.previous_crashed and not CrashGuard.has_meta("told"):
		CrashGuard.set_meta("told", true)
		_greeted = true
		_crash_notice.call_deferred()


## In the corner, as long as the later chapters are not on the device.
func _offer_the_rest(edge: float) -> void:
	if not Extras.asked and Extras.state == Extras.WAITING and not CrashGuard.previous_crashed:
		Game.goto.call_deferred(Extras.SCENE)
	var more := UiKit.button("", func():
		Extras.then = ""
		Game.goto(Extras.SCENE), 0)
	more.add_theme_font_size_override("font_size", 18)
	more.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	more.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	more.offset_right = -20.0 - edge
	more.offset_top = 20.0
	add_child(more)
	var tell := func():
		if is_instance_valid(more):
			more.visible = not Extras.ready()
			var which := "chapters 2 to %d" % MewarCampaign.STOPS.size()
			more.text = "Downloading " + which if Extras.state == Extras.LOADING else "Get %s  (%s)" % [which, Extras.mb(Extras.total() - Extras.done())]
	tell.call()
	Extras.changed.connect(tell)


## A new Rana begins the story; one on the way opens the map, where he left off.
func _play() -> void:
	if MewarCampaign.last_won() < 0 and Halfway.last() == "":
		Chronicle.open(MewarCampaign.STOPS[0].id)
	else:
		Game.goto(Game.SCENE_MAP)


func _where() -> String:
	if Halfway.last() != "":
		var half := MewarCampaign.index_of(Halfway.last())
		return "Go on:  %d.  %s" % [half + 1, MewarCampaign.STOPS[half].name]
	var i := MewarCampaign.ahead()
	if i < 0:
		return "Both stories are told. More legends are coming."
	return ("Begin:  %d.  %s" if MewarCampaign.last_won() < 0 else "Next:  %d.  %s") % [i + 1, MewarCampaign.STOPS[i].name]


## A line of the menu: words on the dusk, a gold mark and a glow when chosen.
class _Row extends Button:
	var _words := ""
	var _under := ""
	var _lit := 0.0

	func _init(words := "", cb := Callable(), under := "") -> void:
		_words = words
		_under = under
		name = words.validate_node_name()
		custom_minimum_size = Vector2(360, 104 if under != "" else 54)
		tooltip_text = ""
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		pressed.connect(func():
			CrashGuard.crumb("tap " + _words)
			Audio.sfx("ui", 0.02, -6.0)
			cb.call())

	func _process(delta: float) -> void:
		var want := 1.0 if has_focus() or is_hovered() or button_pressed else 0.0
		if _lit != want:
			_lit = move_toward(_lit, want, delta * 6.0)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var main := _under != ""
		var c := Color("a5301a") if main else Color("7a2a1c")
		var a := 0.92 if main else 0.75 * _lit
		draw_polygon([Vector2.ZERO, Vector2(w, 0), size, Vector2(0, h)], [Color(c, a), Color(c, a * 0.12), Color(c, a * 0.12), Color(c, a)])
		if main:
			draw_polygon([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.5), Vector2(0, h * 0.5)], [Color(1, 0.75, 0.4, 0.22), Color(1, 0.75, 0.4, 0.0), Color(1, 0.75, 0.4, 0.0), Color(1, 0.75, 0.4, 0.0)])
			for y in [0.5, h - 0.5]:
				draw_polyline_colors([Vector2(0, y), Vector2(w, y)], [Color(Game.C_GOLD, 0.95), Color(Game.C_GOLD, 0.0)], 1.5)
		draw_rect(Rect2(0, 0, 4, h), Color(Game.C_GOLD, 1.0 if main else 0.25 + 0.75 * _lit))
		var x := 26.0 + 8.0 * _lit
		var f := UiKit.HEAD
		if main:
			draw_string(f, Vector2(x, 54), tr(_words), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color("fff4dc"))
			draw_string(UiKit.BODY, Vector2(x + 2, 84), tr(_under), HORIZONTAL_ALIGNMENT_LEFT, w - x - 8, 20, Color("ffe2a6"))
		else:
			draw_string(f, Vector2(x, h * 0.5 + 9), tr(_words), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f3e3c0").lerp(Color.WHITE, _lit))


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
	dim.modulate.a = 0.0                 # it comes forward, it does not jump out
	content.scale = Vector2.ONE * 0.97
	var tw := dim.create_tween().set_parallel(true)
	tw.tween_property(dim, "modulate:a", 1.0, 0.14)
	tw.tween_property(content, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	content.resized.connect(func(): content.pivot_offset = content.size * 0.5)


## Back closes what is open; with nothing open it leaves the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _overlay and is_instance_valid(_overlay) and not _overlay.is_queued_for_deletion():
			_close_overlay()
		else:
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()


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
	v.add_child(UiKit.label("The picture is a plain one this time, to be safe. If it happens again, please tap\n\"Copy crash report\" and paste it to the developer - it says where it went wrong.", 18))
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


func _name_language() -> void:
	(get_node("Language") as Button).text = Hindi.NAMES[Hindi.other()]


func _on_settings() -> void:
	var s := SettingsPanel.new()
	s.closed.connect(_close_overlay)
	_modal(s)


func _on_gallery() -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1060, 640)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UiKit.label("Historical Codex", 32, Game.C_GOLD))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1010, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 980
	list.add_theme_constant_override("separation", 14)
	sc.add_child(list)
	for e in GALLERY:
		list.add_child(UiKit.label(e[0], 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		list.add_child(UiKit.label("[" + e[1] + "]", 16, Game.C_SAFFRON, HORIZONTAL_ALIGNMENT_LEFT))
		var b := UiKit.label(e[2], 22, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 970
		list.add_child(b)
	v.add_child(UiKit.button("Close", _close_overlay))
	_modal(p)


## The licences in their own words, as they ask for.
func _on_licences() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UiKit.label("Licences", 32, Game.C_GOLD))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(900, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sc.add_child(list)
	for part in Licences.texts():
		list.add_child(UiKit.label(part[0], 22, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var b := UiKit.label(part[1], 14, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 870
		list.add_child(b)
	v.add_child(UiKit.button("Back", _on_credits))
	_modal(p)


## Google asks for this inside the game too. It must say the same as documentation/store/privacy_policy.md.
const PRIVACY := [
	"This game collects no personal information, and we receive none.",
	"What stays on this device: your settings, your progress, and a short technical log of the last sessions (version, phone model, what the game was doing) that helps to find the cause of a crash. The log is sent to nobody. Uninstalling the game deletes all of it.",
	"It downloads nothing, sends nothing, and does not ask to use the internet. No ads, no analytics, no accounts, no purchases.",
	"If you installed it from Google Play, Google handles the installation and may give us crash statistics that do not name you, under Google's own privacy policy.",
	"The game is meant for players of 13 and over, and collects nothing from anyone, including children.",
	"The full policy: www.globalainews.in/ajeya/privacy-policy\nPublisher: Lightning Robot. Write to us: samfischer14aug@gmail.com",
]

func _on_privacy() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label("Privacy", 32, Game.C_GOLD))
	for line: String in PRIVACY:
		var l := UiKit.label(line, 20, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 860
		v.add_child(l)
	v.add_child(UiKit.button("Back", _on_credits))
	_modal(p)


func _on_credits() -> void:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	v.add_child(UiKit.label("Credits", 32, Game.C_GOLD))
	for line in ["Lead Developer: Shiv Shakti Mishra", "Lead Tester: Ashish Upadhyay", "Engine: Godot Engine 4 (MIT licence)",
			"Sound effects: Oculus Audio Pack 1, (c) 2015 Oculus VR, LLC, used under CC BY 4.0, edited and mixed", "More recordings (CC0): Fenodyrie, PixelsphereStudios, saturdaysoundguy, Ali_6868, cyoung510, sazanami12, Kenney, OpenGameArt", "Chapter pictures, poster and film: made with Kling AI from our own directions; they are art, not scenes of the game", "Music: original, composed for this game; instruments from MuseScore General and FluidR3 GM (MIT licence), S. Christian Collins, Frank Wen, Michael Cowgill", "Typefaces: Rozha One and Mukta (SIL Open Font License)",
			"3D characters: MakeHuman (CC0), built with MPFB2. Horse: Quaternius (CC0)",
			"Map relief: Mapzen Terrain Tiles; SRTM courtesy of the U.S. Geological Survey", "Motion capture: mocap.cs.cmu.edu (CMU Graphics Lab, NSF EIA-0196217)", "Levels, traps, soldiers and bosses are fictional and labelled in-game.",
			"Historical framing: see the Historical Codex"]:
		var l := UiKit.label(line, 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1040
		v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiKit.button("Licences", _on_licences, 260))
	row.add_child(UiKit.button("Privacy", _on_privacy, 260))
	row.add_child(UiKit.button("Close", _close_overlay, 260))
	v.add_child(row)
	_modal(p)
