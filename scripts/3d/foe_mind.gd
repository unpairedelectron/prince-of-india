class_name FoeMind
extends Node
## A commander watches how he is fought, and learns it. GAMEPLAY - FICTIONAL,
## and so is every word he says.
##
## What he watches: how the hero opens (OPENERS) and how he meets a blow
## (DEFENCES). When most of the last few were the same he KNOWS it. He says so
## first, aloud and stepping back behind his shield; only then does he use it:
##   cuts    the plain string      he is gone before it lands, and comes back in
##   heavy   the great cut         the same, further
##   air     out of a jump         he is not where the hero comes down
##   thrust  the spear's length    he comes in under the point, behind his shield
##   arrow   the bow               he runs in behind his shield
##   dodge   always rolls away     he holds his blade back, for the roll to end
##   parry   always turns it       he holds his blade back, so that the shield is early
##   block   stands behind it      the great blow, which no shield holds
## The way out is to do something else. Two other openings in a row and he has
## lost the thread: that shakes his guard. He never knows two openings at once,
## and does not answer every time (REST).

const OPENERS := ["cuts", "heavy", "air", "thrust", "arrow", "pass", "power"]
const DEFENCES := ["dodge", "parry", "block"]
const NEAR := 9.0                ## he speaks to a man in front of him, not across the fort
const PLAIN := ["pass", "power"]          ## these he cannot learn: they are earned
## difficulty -> [of the last so many openings, so many the same, defences likewise]
const LEARNS := {"easy": [6, 5, 5, 4], "normal": [5, 4, 4, 3], "hard": [4, 3, 3, 3]}
const REST := {"easy": 6.0, "normal": 4.5, "hard": 2.8}      ## seconds between two answers
const SHAKEN := 22.0             ## what it costs his guard to be surprised
const HOW := {"cuts": "He knows your cuts. JUMP, DODGE or HOLD ATTACK first.", "heavy": "He sees the great cut coming. Open with something else.",
	"air": "He waits for you to come down. Attack from the ground.", "thrust": "He comes in under the spear. Let him, and BLOCK or DODGE.",
	"arrow": "He runs in behind his shield. Meet him with the blade.", "dodge": "He holds his blow back for your roll. BLOCK it, or wait longer.",
	"parry": "He holds his blow back. Wait for it.", "block": "He will break your shield. DODGE the red blow."}
const WORDS := {
	"bahlol": {"cuts": "The same three cuts. I could count them asleep.", "heavy": "You lift that arm like a gate. I see it coming.", "air": "Birds come down too, Rana.",
		"thrust": "A long arm. I will come inside it.", "arrow": "Arrows? Then I shall come and fetch the bow.", "dodge": "Roll, then. I can wait.", "parry": "You wait for my blade. Then wait.",
		"block": "Hide behind it. I will go through it.", "lost": "Hm. That was new.", "fall": "Up again? Show me something I have not seen."},
	"salar": {"cuts": "Quick, quick, slow. I know this song.", "heavy": "Too slow. I was gone before you began.", "air": "I watch your feet, not your sword.",
		"thrust": "Every spear has an inside.", "arrow": "I grew up dodging arrows.", "dodge": "You always leave. I shall wait where you land.", "parry": "So patient. So am I.",
		"block": "A wall? I have climbed walls.", "lost": "Where did you learn that?", "fall": "Again, then. I know a little more of you now."},
	"kiladar": {"cuts": "I have held this gate against better strings than that.", "heavy": "A ram is slower, but not by much.", "air": "Nobody jumps over my wall twice.",
		"thrust": "Poke at the gate all day. It opens on you.", "arrow": "This shield has met arrows before.", "dodge": "Run about the yard. I hold the gate.", "parry": "You want me to strike first. In my own time.",
		"block": "I know shields. I know how they break.", "lost": "That is not how you began.", "fall": "The gate still stands. Come."},
	"abdulla": {"cuts": "Tap, tap, tap. My mace falls once.", "heavy": "I taught that blow. I know how it starts.", "air": "What goes up, my mace meets.",
		"thrust": "Closer, and your spear is a stick.", "arrow": "Pins. Let me through and I will show you iron.", "dodge": "I am heavy, not hasty.", "parry": "You listen for the swing. Listen longer.",
		"block": "A shield is a drum to me.", "lost": "Good. That one I did not hear.", "fall": "Take your breath. I have mine."},
	"faujdar": {"cuts": "You write the same letter every time.", "heavy": "You announce yourself like a herald.", "air": "The lake is that way, if you wish to dive.",
		"thrust": "A fine reach. Mine is patience.", "arrow": "Keep your distance. I shall not.", "dodge": "Left, right. I have seen the whole dance.", "parry": "You are waiting for me. How polite.",
		"block": "Even polished steel gives way.", "lost": "Now that was well done.", "fall": "I have read this page. Turn it."},
	"harawal": {"cuts": "I ride at the front. I have seen that charge.", "heavy": "Swing it. I shall be behind it.", "air": "Jump! The ground waits.",
		"thrust": "I have ridden down longer spears than yours.", "arrow": "Shoot! It is a short road to you.", "dodge": "You run well. I run better.", "parry": "Not yet. Not yet. Not yet.",
		"block": "Stand still, then, and be broken.", "lost": "Ha! There is life in you yet.", "fall": "Is that the best of Mewar? Get up!"},
	"sultan": {"cuts": "You learnt three cuts, prince. I have counted them.", "heavy": "All your weight, and all your secrets.", "air": "Young men always jump.",
		"thrust": "Your point is far away. You are not.", "arrow": "A bow, prince? I am coming.", "dodge": "You will tire of rolling before I do.", "parry": "You are waiting. So was I.",
		"block": "A prince behind a door.", "lost": "So you can think. Good.", "fall": "Stand, prince. The day is long."},
}

## What he says when he has said the other already.
const AGAIN := {
	"bahlol": {"cuts": "Still the same three? I am almost sorry.", "heavy": "The gate again. Lift it, I have time.", "block": "Behind the wood once more. Wood splits.", "dodge": "You liked rolling so well. Roll again.", "lost": "So. There is more in that arm.", "fall": "A stubborn one. Good. Come."},
	"salar": {"cuts": "The song again. I could hum it.", "heavy": "That swing I saw yesterday.", "block": "Still behind the wall? I have a ladder.", "dodge": "Dance on. I know where it ends.", "lost": "A new step! Who would have thought.", "fall": "The rain has not stopped either. Again."},
	"kiladar": {"cuts": "Knock, knock, knock. The gate stays shut.", "heavy": "The ram again. The gate remembers it.", "block": "Your shield is a door. I keep doors.", "dodge": "Round the yard once more. I am still here.", "lost": "That found a crack. It will not twice.", "fall": "I have stood longer sieges than you."},
	"abdulla": {"cuts": "Tapping again. Iron does not mind.", "heavy": "Slow and heavy is my trade, not yours.", "block": "I hear that drum. I shall beat it.", "dodge": "Hop away. The mace waits.", "lost": "Hm! That rang true.", "fall": "Still on your feet? Then so is this."},
	"faujdar": {"cuts": "The same letter, and the same spelling.", "heavy": "The herald again. I heard you.", "block": "Hold it high. I shall go through the middle.", "dodge": "The dance once more? I lead now.", "lost": "Oh, very good. I must look closer.", "fall": "Another page, then. Write it better."},
	"harawal": {"cuts": "Again that charge! I am already behind you.", "heavy": "Swing wide, I ride between.", "block": "A wall in the open field? I ride walls down.", "dodge": "Run, turn, run. My horse did it better.", "lost": "Ha! Do that again and I shall cheer.", "fall": "Up! The front rank does not lie down."},
	"sultan": {"cuts": "One, two, three. Shall I count aloud?", "heavy": "You show me that blow before you give it.", "block": "The door again. I have the key.", "dodge": "You roll, I breathe. Who tires first?", "lost": "There. That was your own.", "fall": "Again, prince. I have all day."},
}

signal said(words: String, kind: String)
signal answered(kind: String)
signal surprised

var foe: Foe3D
var style := "bahlol"
var knows := ""                  ## the opening he has read, and has said so
var expects := ""                ## how he thinks his blow will be met
var openings: Array = []
var meets: Array = []
var answers := 0
var _due: Array = []             ## [kind, how long it may still be said]
var _rest := 0.0
var _new := 0                    ## other openings in a row since he knew one
var _calm := 0.0                 ## so long he learns nothing new
var _was := 0
var _was_t := 0.0
var _hit := false
var _parries := 0
var _slips := 0
var _wary := 0.0                 ## in the middle of an answer: the shield holds
var _comes := false              ## and a blow of his follows it
var _great := false
var _said := {}                  ## kind -> how often


static func give(f: Foe3D, how: String) -> FoeMind:
	var m := FoeMind.new()
	m.foe = f
	m.style = how if WORDS.has(how) else "bahlol"
	m.process_physics_priority = -1          # he sees it before he moves
	f.mind = m
	f.add_child(m)
	return m


static func _level() -> String:
	var d := String(Game.settings.get("difficulty", "normal"))
	return d if LEARNS.has(d) else "normal"


## By turns, where he has two lines for it.
func words(kind: String) -> String:
	var n: int = _said.get(kind, 0)
	_said[kind] = n + 1
	return AGAIN[style][kind] if n % 2 == 1 and AGAIN[style].has(kind) else WORDS[style][kind]


## Still in the fight, and himself.
func _able() -> bool:
	return foe.alive() and not foe.second and foe.is_physics_processing() and not foe.watching and foe.hero != null \
			and foe.hero.mount == null and foe.hero.state != Hero3D.S.DEAD and not foe.at_end()


func _physics_process(delta: float) -> void:
	_rest -= delta
	_calm -= delta
	_wary -= delta
	if foe.state != Foe3D.S.GUARD:           # something else came of it
		_comes = false
	if not _able():
		return
	var h := foe.hero
	var began := h.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY, Hero3D.S.SPECIAL] and (h.state != _was or h._t < _was_t)
	var kind := _opening(h) if began else ""
	_was = h.state
	_was_t = h._t
	if kind != "" and (kind == "arrow" or absf(h.global_position.x - foe.global_position.x) < 4.5):
		opened(kind)
	_watch_defence(h)
	_speak(delta)


## Which kind of opening this is; "" for what only follows from one.
func _opening(h: Hero3D) -> String:
	if h.state == Hero3D.S.SPECIAL:
		return "power"
	if h.with_bow():
		return "arrow" if h._cut.has("bow") else ""
	if h._cut == Hero3D.WHEEL or h._cut == Hero3D.HAIL:
		return "air"
	if h._cut == Hero3D.PASS or h._cut == Hero3D.DAWN or h._cut == Hero3D.GUST or h._cut == Hero3D.GUST_ANSWER:
		return "pass"
	if _was in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]:
		return ""
	if h.state == Hero3D.S.HEAVY:
		return "heavy"
	return "thrust" if h.with_bhala() else "cuts"


## The hero opens like this. Known: he is ready for it. Otherwise he learns.
func opened(kind: String) -> void:
	var n: Array = LEARNS[_level()]
	openings.append(kind)
	while openings.size() > n[0]:
		openings.pop_front()
	if knows != "":
		if kind == knows:
			_new = 0
			_answer(kind)
		else:
			_new += 1
			if _new >= 2:
				_lose()
		return
	if _calm <= 0.0 and _due.is_empty() and not kind in PLAIN and openings.count(kind) >= n[1]:
		_due = [kind, 5.0]


func met(kind: String) -> void:
	var n: Array = LEARNS[_level()]
	meets.append(kind)
	while meets.size() > n[2]:
		meets.pop_front()
	if expects != "":
		if meets.size() >= 2 and meets[-1] != expects and meets[-2] != expects:      # he does it otherwise now
			expects = ""
			meets.clear()
		return
	if _due.is_empty() and meets.count(kind) >= n[3]:
		_due = [kind, 5.0]


## How his own blow was met.
func _watch_defence(h: Hero3D) -> void:
	if h.parries > _parries:
		met("parry")
	elif h.slips > _slips:
		met("dodge")
	elif foe._hit_done and not _hit and foe.state == Foe3D.S.ATTACK and h.state == Hero3D.S.BLOCK \
			and absf(h.global_position.x - foe.global_position.x) < foe.reach + 0.6:
		met("block")
	_parries = h.parries
	_slips = h.slips
	_hit = foe._hit_done


## He steps back behind his shield and says it. Only from then on does he use it.
func _speak(delta: float) -> void:
	if _due.is_empty() or absf(foe.hero.global_position.x - foe.global_position.x) > NEAR or not foe.hero.input_enabled:
		return
	_due[1] -= delta
	if _due[1] <= 0.0:
		_due = []
		return
	if foe.state != Foe3D.S.CHASE or foe.broken or not foe.is_on_floor():
		return
	var kind: String = _due[0]
	_due = []
	if kind in DEFENCES:
		expects = kind
	elif kind != "fall":
		knows = kind
		_new = 0
		_rest = 0.8
	if kind != "fall":
		foe.hold_off = maxf(foe.hold_off, 0.8)
		Combat3D.flash(foe.global_position + Vector3(0, 1.68 * foe._model.scale.y, 0.25), Color(1.0, 0.86, 0.5), 0.7, 0.0, 0.3)
	said.emit(words(kind), kind)


## The third time he expects the same again, and there is something else.
func _lose() -> void:
	knows = ""
	openings.clear()
	_new = 0
	_calm = 7.0
	surprised.emit()
	if not foe.add_posture(SHAKEN):
		said.emit(words("lost"), "lost")


func _answer(kind: String) -> void:
	if _rest > 0.0 or foe.broken or foe.lance or foe.hold_off > 0.0 or foe._cut_off() or not foe.is_on_floor():
		return
	if not (foe.state in [Foe3D.S.CHASE, Foe3D.S.IDLE, Foe3D.S.GUARD] or (foe.state == Foe3D.S.RECOVER and not foe._open) \
			or (foe.state == Foe3D.S.STAGGER and foe._stagger < 1.0 and foe._t > 0.3)):      # out of a light blow, never out of a parry
		return
	var to := signf(foe.hero.global_position.x - foe.global_position.x)
	var away := kind in ["cuts", "heavy", "air"]
	if away and foe.test_move(foe.global_transform, Vector3(-to * 1.2, 0, 0)):      # his back is to the wall
		return
	_rest = REST[_level()]
	_comes = true
	answers += 1
	foe._chain = []
	foe._go(Foe3D.S.GUARD)
	foe._answer = 0.62 if kind == "air" else 0.55 if kind == "heavy" else 0.42
	_wary = foe._answer
	foe.ward()
	foe.velocity.x = -to * (8.6 if kind != "cuts" else 7.8) if away else to * (8.0 if kind == "arrow" else 5.5)
	Combat3D.dust(foe.global_position + Vector3(to * 0.3, 0.05, 0), 0.7)
	Audio.sfx("dodge", 0.08, -9.0)
	answered.emit(kind)


## In the middle of an answer nothing of the hero's blade gets past his shield.
func holds() -> bool:
	return _wary > 0.0 and foe.state == Foe3D.S.GUARD


## The end of it: he comes back in. True if he does. His blow is one that can be seen.
func comes_back(dist: float) -> bool:
	if not _comes:
		return false
	_comes = false
	if dist > foe.reach + 2.2 or foe.hero == null or foe.hero.state == Hero3D.S.DEAD:
		return false
	foe._wind_up("slash")
	foe._tele *= 0.85
	return true


## His next string, bent to what he expects.
func shape(chain: Array) -> Array:
	if chain.is_empty() or not _able():
		return chain
	match expects:
		"dodge", "parry":
			if not chain[0].ends_with("~") and chain[0] != "cleave":
				chain[0] += "~"
		"block":
			_great = not _great                     # every other one: the rest is left as it is
			if _great:
				return ["cleave"]
	return chain


## The hero fell. He remembers a little, and says so; what he knew he has to
## see again.
func after_fall() -> void:
	knows = ""
	expects = ""
	_new = 0
	_comes = false
	_wary = 0.0
	openings = openings.slice(-1)
	meets = meets.slice(-1)
	_due = ["fall", 9.0]
