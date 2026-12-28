class_name Voices
extends Node
## What the men say (data/voices.json), in Hindi or in English, with the words on
## the screen in English either way. One man speaks at a time; whoever speaks moves
## his mouth. The lines are ours: GAMEPLAY - FICTIONAL, never shown as history.
## Made by tools/audio_pipeline/make_voices.py.

const DIR := "res://assets/audio/voice/"
const TALK_GAP := 0.7            ## seconds of quiet after a line that nobody may break with a lesser one
const NAMES := {"pratap": "Pratap", "amar": "Amar Singh", "men": "His men"}
const OPENING := {"haldighati": "pratap_ghati", "hills": "pratap_hills", "dewair": "pratap_dewair", "kumbhalgarh": "pratap_kumbhalgarh",
	"udaipur": "pratap_udaipur", "chavand": "pratap_chavand", "heir": "amar_heir"}
## whose lines the commander of a chapter speaks
const COMMANDER := {"haldighati": "bahlol", "hills": "salar", "dewair": "kiladar", "kumbhalgarh": "abdulla", "udaipur": "faujdar",
	"chavand": "harawal", "heir": "sultan"}
const SEES_EVERY := 26.0

static var _all := {}
static var _shape := {}          ## id_language -> how loud, 25 times a second

var lv: SideLevel
var last := ""                   ## the line spoken last (for tests)
var spoken: Array[String] = []
var _p: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _rank := 0
var _quiet := 0.0
var _due: Array = []             ## [seconds, id, who, rank]
var _sees := 9.0
var _low := false
var _n := 0
var _rival: Foe3D


static func lines() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/voices.json")).lines
		if FileAccess.file_exists("res://data/voice_shapes.json"):
			_shape = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice_shapes.json"))
	return _all


static func language() -> String:
	return Game.settings.get("voices", "hi")


static func file(id: String, l: String) -> String:
	return "%s%s/%s.ogg" % [DIR, l, id]


func _ready() -> void:
	lines()
	_p = AudioStreamPlayer.new()
	add_child(_p)
	_crowd = AudioStreamPlayer.new()
	add_child(_crowd)


## Called when the level stands: every occasion to speak.
func attend(level: SideLevel) -> void:
	lv = level
	var h := lv.hero
	h.cried.connect(func():
		say(_his("cry"), h, 2)
		after(0.55, "men_cry", null, 1))
	h.died.connect(func():
		_due.clear()
		_low = false
		say(_his("fall"), h, 3))
	h.health_changed.connect(func(now: float, most: float):
		if now > most * 0.5:
			_low = false
		elif not _low and now > 0.0 and now < most * 0.25:
			_low = true
			after(0.5, _his("low"), h, 1))
	lv.hud.boss_shown.connect(_commander)
	if lv.whole and lv.back_in.is_empty() and lv.duel == null:
		after(1.6, OPENING.get(lv.level_id, ""), h, 2)


func _his(what: String) -> String:
	return ("amar_" if lv.hero_id == "amar" else "pratap_") + what


func _answer() -> String:
	_n += 1
	return _his("answer_%d" % (1 + (_n - 1) % (2 if lv.hero_id == "amar" else 3)))


func _commander(f: Foe3D) -> void:
	if f.second or f.has_meta("spoke"):
		return
	f.set_meta("spoke", true)
	_rival = f
	var who: String = COMMANDER.get(lv.level_id, "")
	say(who + "_meet", f, 3)
	after(length(who + "_meet") + TALK_GAP + 0.1, _answer(), lv.hero, 1)
	f.turned.connect(func(): after(0.5, who + "_half", f, 2))
	f.defeated.connect(func(_f):
		_due.clear()
		after(0.9, who + "_end", f, 3)
		after(length(who + "_end") + TALK_GAP + 1.0, _his("won_%d" % (1 if lv.hero_id == "amar" else 1 + randi() % 2)), lv.hero, 2))


## In a while, if nothing more important is being said then.
func after(sec: float, id: String, who: Node3D, rank := 1) -> void:
	if id != "":
		_due.append([sec, id, who, rank])


func length(id: String) -> float:
	var l := language()
	return String(_shape.get(id + "_" + (l if l != "off" else "hi"), "")).length() / 25.0


func talking() -> bool:
	return _quiet > 0.0


## Says it, unless something that matters more is being said. True if it is said.
func say(id: String, who: Node3D, rank := 1) -> bool:
	if not lines().has(id) or _all[id][0] != "men" and (_quiet > 0.0 and rank <= _rank and rank < 3):
		return false
	var line: Array = _all[id]
	if line[0] == "men":              # a crowd: over whatever is said
		spoken.append(id)
		_crowd.stream = null if language() == "off" else load(file(id, language()))
		_crowd.volume_db = -3.0 + _loudness()
		_crowd.play()
		if not talking():
			lv.hud.subtitle(NAMES.men, line[2], length(id) + 0.8)
		return true
	var l := language()
	last = id
	spoken.append(id)
	_rank = rank
	_quiet = length(id) + TALK_GAP
	var name_: String = NAMES.get(line[0], "")
	if name_ == "" and who is Foe3D:
		name_ = who.display_name
	lv.hud.subtitle(name_, line[2], _quiet + 0.5)
	_p.stop()
	if l == "off":
		return true
	var s: AudioStream = load(file(id, l)) if ResourceLoader.exists(file(id, l)) else null
	if s == null:
		return true
	_p.stream = s
	_p.volume_db = 1.0 + _loudness()
	_p.play()
	Audio.hush(length(id))
	var body := living(who)
	if body:
		body.speak(String(_shape.get(id + "_" + l, "")).to_ascii_buffer())
	return true


static func _loudness() -> float:
	return linear_to_db(maxf(float(Game.settings.get("voice_volume", 1.0)), 0.001))


static func living(who: Node3D) -> LivingBody:
	if not is_instance_valid(who) or who.get("_model") == null:
		return null
	return (who.get("_model") as Node).find_child("LivingBody", true, false) as LivingBody


func _process(d: float) -> void:
	if lv == null:
		return
	_quiet -= d
	for i in range(_due.size() - 1, -1, -1):
		_due[i][0] -= d
		if _due[i][0] > 0.0:
			continue
		var due: Array = _due[i]
		_due.remove_at(i)
		if due[2] == null or is_instance_valid(due[2]):
			say(due[1], due[2], due[3])
	_sees -= d
	if _sees <= 0.0 and not talking():
		_sees = 1.0
		_soldiers()


## Now and then one of the enemy shouts when they come at him.
func _soldiers() -> void:
	var h := lv.hero
	if lv.get("_phase") == "boss" or h.state == Hero3D.S.DEAD or not h.input_enabled:
		return
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and not f.watching and f.archetype in ["soldier", "minion", "spear"] and f.state == Foe3D.S.CHASE \
				and absf(f.global_position.x - h.global_position.x) < 8.0:
			_n += 1
			var k := 1 + _n % 3
			if say("foe_see_%d" % (3 if k == 1 and lv.hero_id == "amar" else k), f, 0):
				_sees = SEES_EVERY
			return
