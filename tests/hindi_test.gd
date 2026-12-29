extends "res://tests/page_test.gd"
## Every page again in Hindi: nothing stands outside, nothing stays English, and
## every letter of every line is in the two typefaces.

## What is right in Latin letters: names of firms and programs, buttons of a controller.
const LATIN := ["lb", "rb", "ii", "iii", "ajeya", "english"]


func lang() -> String:
	Hindi.watch = true
	return "hi"


func _more() -> void:
	var left := []
	var law := ""                    # the licences stay in their own words
	for part in Licences.texts():
		law += part[0] + part[1]
	for s: String in Hindi.missed:
		if not s.to_lower() in LATIN and not law.contains(s):
			left.append(s)
	check("nothing on the pages stays English", left.is_empty(), "\n".join(left.slice(0, 40)))
	var h := Hindi.new()
	h._learn()
	var all: Dictionary = (load(Hindi.FILE) as JSON).data
	var holes := RegEx.create_from_string("%(?:\\.\\d)?[sdf]")
	var bad := []
	var no_letter := {}
	for en: String in all:
		var hi: String = all[en]
		for i in holes.search_all(en).size():
			if not hi.contains("{%d" % (i + 1)) and not en.contains("duel%s"):
				bad.append(en)
		for c in hi:
			for f: FontFile in [UiKit.HEAD, UiKit.BODY]:
				if c != "\n" and not f.has_char(c.unicode_at(0)) and not f.fallbacks[0].has_char(c.unicode_at(0)):
					no_letter[c] = true
	check("each number and name has its place in the Hindi line", bad.is_empty(), str(bad))
	check("the typefaces hold every letter", no_letter.is_empty(), str(no_letter.keys()))
	for p in [["Defeat the Captain of the Wall.", "दीवार के सरदार को हराएँ।"], ["Chapter 3", "अध्याय 3"], ["THE KILADAR", "क़िलेदार"], ["Attack +5   Stamina +8", "प्रहार +5   दम +8"], ["1:07", "1:07"],
			["The curved sword.\n\nGold:  +40.  He has 125.", "The curved sword.\n\nसोना:  +40।  उनके पास 125 है।"],
			["It took him 1:07, and he was struck once.\n\nNo duel here was faster.", "उन्हें 1:07 लगे, और उन पर एक वार लगा।\n\nयहाँ इससे तेज़ द्वंद्व कोई नहीं हुआ।"]]:
		check("'%s'" % p[0], h.say(p[0]) == p[1], h.say(p[0]))
	Hindi.choose("en")
	check("and back to English", tr("Settings") == "Settings", tr("Settings"))
	Hindi.choose("hi")
	check("and to Hindi", tr("Settings") == "सेटिंग्स", tr("Settings"))
	Game.settings.language = ""
	Hindi.apply("en")
	Game.save_game()
