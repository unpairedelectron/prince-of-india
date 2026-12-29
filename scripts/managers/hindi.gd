class_name Hindi
extends Translation
## The game in Hindi. Every label asks here as it is drawn, so the rest of the game
## goes on in English. data/hindi.json holds the lines; one with %s or %d in it is a
## mould: {1}, {2} in the Hindi are what stood there, translated in their turn;
## {1o} is a name before "ne" or "ko" (का turns into के).

const FILE := "res://data/hindi.json"
const NAMES := {"en": "English", "hi": "हिन्दी"}
## Where a line built of several may be cut, the widest cut first.
const CUTS := ["\n", ";  ", "   ", "  ", "; ", ": ", ". ", " · ", ", "]

static var watch := false            ## the tests: write down what stays English
static var missed := {}
static var _it: Hindi

var _said := {}                      ## lower case -> Hindi
var _moulds: Array = []              ## [RegEx, Hindi, how much of it is fixed]
var _known := {}
var _letters := RegEx.create_from_string("[A-Za-z]{2}")


## The language of the settings; before one is chosen, that of the phone.
static func apply(choice: String) -> void:
	if _it == null:
		_it = Hindi.new()
		_it._learn()
		TranslationServer.add_translation(_it)
		for pair in [["rozha_one", UiKit.HEAD], ["mukta_600", UiKit.BODY], ["mukta_600", ThemeDB.fallback_font]]:
			var f: Font = pair[1]
			f.fallbacks = [load("res://assets/ui/fonts/%s_hindi.woff2" % pair[0])]
	TranslationServer.set_locale(choice if NAMES.has(choice) else now())


## Before the engine goes down: it must not hold a script that is already gone.
static func leave() -> void:
	if _it:
		TranslationServer.remove_translation(_it)
		_it = null
		for f: Font in [UiKit.HEAD, UiKit.BODY, ThemeDB.fallback_font]:
			f.fallbacks = []


static func now() -> String:
	var c := String(Game.settings.get("language", ""))
	return c if NAMES.has(c) else ("hi" if OS.get_locale_language() == "hi" else "en")


static func other() -> String:
	return "en" if now() == "hi" else "hi"


func _learn() -> void:
	locale = "hi"
	var all: Dictionary = (load(FILE) as JSON).data
	var hole := RegEx.create_from_string("%(?:\\.\\d)?[sdf]")
	var sharp := RegEx.create_from_string("([\\\\.^$|?*+()\\[\\]{}])")
	for raw: String in all:
		var en := raw.strip_edges()
		var hi := String(all[raw]).strip_edges()
		var holes := hole.search_all(en)
		if holes.is_empty():
			_said[raw.replace("%%", "%").to_lower()] = all[raw]
			var k := en.replace("%%", "%").to_lower()
			_said[k] = hi
			if k.ends_with(":"):
				_said[k.trim_suffix(":")] = hi.trim_suffix(":")
			continue
		var p := ""
		var at := 0
		for h in holes:
			p += sharp.sub(en.substr(at, h.get_start() - at).replace("%%", "%"), "\\$1", true)
			p += "(.*?)" if h.get_string() == "%s" else "([0-9.]+)"
			at = h.get_end()
		p += sharp.sub(en.substr(at).replace("%%", "%"), "\\$1", true)
		_moulds.append([RegEx.create_from_string("(?is)^" + p + "$"), hi, en.length() - 2 * holes.size()])
	_moulds.sort_custom(func(a, b): return a[2] > b[2])


func _get_message(src: StringName, _context: StringName) -> StringName:
	var s := String(src)
	if _known.has(s):
		return _known[s]
	if s.length() > 1400:                # the licences stay in their own words
		return &""
	var out := say(s)
	if _known.size() > 3000:
		_known.clear()
	_known[s] = StringName("" if out == s else out)
	return _known[s]


func say(s: String) -> String:
	if _letters.search(s) == null:
		return s
	var bare := s.strip_edges()
	var low := s.to_lower()
	if _said.has(low):
		return _said[low]
	if bare != s:
		var i := s.find(bare)
		return s.left(i) + say(bare) + s.substr(i + bare.length())
	for tail in [".", ":", ")"]:         # the same line with a stop after it, or in brackets
		if low.ends_with(tail) and _said.has(low.trim_suffix(tail)):
			return _said[low.trim_suffix(tail)] + ("।" if tail == "." else tail)
	var gap := s.rfind("\n\n")           # a page and what was added to its foot
	while gap > 0:
		if _said.has(low.left(gap)) or not s.left(gap).contains("\n\n"):
			return say(s.left(gap)) + say(s.substr(gap))
		gap = s.rfind("\n\n", gap - 1)
	if low.begins_with("the ") and _said.has(low.substr(4)):
		return _said[low.substr(4)]
	for m in _moulds:
		var hit: RegExMatch = m[0].search(s)
		if hit == null or (m[2] < 5 and not _fits(hit)):
			continue
		var out: String = m[1]
		for i in range(1, hit.get_group_count() + 1):
			var said := say(hit.get_string(i))
			out = out.replace("{%d}" % i, said).replace("{%do}" % i, said.replace(" का ", " के "))
		return out
	for pair in ["[]", "()", "“”"]:
		if s.begins_with(pair[0]) and s.ends_with(pair[1]):
			return pair[0] + say(s.substr(1, s.length() - 2)) + pair[1]
	for tail in [".", ":"]:
		if s.ends_with(tail) and not s.trim_suffix(tail).contains(". "):
			var stem := say(s.trim_suffix(tail))
			if stem != s.trim_suffix(tail):
				return stem + ("।" if tail == "." else tail)
	for cut: String in CUTS:
		if s.contains(cut):
			var parts := PackedStringArray()
			for part in s.split(cut):
				parts.append(say(part))
			return (cut if cut != ". " else "। ").join(parts)
	if watch:
		missed[s] = true
	return s


## A mould that is nearly all holes ("%s, %s") only counts when it knows what fell in.
func _fits(hit: RegExMatch) -> bool:
	for i in range(1, hit.get_group_count() + 1):
		var g := hit.get_string(i)
		if _letters.search(g) != null and not _said.has(g.to_lower()) and not _said.has(g.to_lower().trim_prefix("the ")):
			return false
	return true


## Another language at once, in everything that is on the screen.
static func choose(lang: String) -> void:
	Game.set_setting("language", lang)
	apply(lang)
	for n in Game.get_tree().root.find_children("*", "CanvasItem", true, false):
		(n as CanvasItem).queue_redraw()
