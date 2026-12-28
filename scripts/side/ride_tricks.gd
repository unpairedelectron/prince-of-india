class_name RideTricks
extends RefCounted
## What Maharana Pratap can do on the back of a horse he has the reins of. No magic,
## only horsemanship, and each piece is good for something:
##   DODGE          he drops along the flank: what comes at the saddle goes over it
##   pad up         he stands on the saddle; a cut from there comes down with his weight
##   JUMP from there, or a second JUMP in the air: over his own head and back into the saddle
## (JUMP while the horse stands is the horse's own: Chetak.rear_up.)

signal done(what: String)

const HANG := 0.75               ## seconds at the flank for a tap,
const HANG_MOST := 1.6           ## and at most, with the button held
const OVER := 0.70               ## the somersault
const HANG_COST := 15.0
const OVER_COST := 20.0
const FALL := 1.5                ## a cut out of the stand hits so much harder
const AGAIN := 6.0               ## courage for show only this often

var hero: Hero3D
var what := ""                   ## "", "hang", "stand" or "over"
var t := 0.0
var hang := 0.0                  ## 0..1, how far he is in each of them
var stand := 0.0
var slips := 0                   ## blows and arrows that went over him
var _rest := 0.0


func _init(h: Hero3D) -> void:
	hero = h


## Only where the player holds the reins: not in a joust, not on an elephant.
static func may(h: Hero3D) -> bool:
	return h.input_enabled and h.mount is Chetak and (h.mount as Chetak).can_rein and h.hp > 0.0


func step(delta: float) -> void:
	t += delta
	_rest -= delta
	if what != "" and (not may(hero) or not hero.state in [Hero3D.S.MOVE, Hero3D.S.ATTACK, Hero3D.S.HEAVY]):
		stop()
	match what:
		"":
			_begin()
		"hang":
			if t > HANG_MOST or (t > HANG and not hero._held("dodge")):
				stop()
		"stand":
			if hero._pressed("jump"):
				_over()
			elif hero._pressed("dodge"):
				_hang()
			elif not hero._held("move_up") and t > 0.35:
				stop()
		"over":
			if t >= OVER:
				_seated()
	hang = move_toward(hang, 1.0 if what == "hang" else 0.0, delta / 0.16)
	stand = move_toward(stand, 1.0 if what == "stand" else 0.0, delta / (0.12 if hero.state == Hero3D.S.ATTACK else 0.24))
	var p := hero._ride
	if p:
		p.hang = hang
		p.stand = stand
		p.over = clampf(t / OVER, 0.0, 1.0) if what == "over" else -1.0


func _begin() -> void:
	if not may(hero) or hero.state != Hero3D.S.MOVE:
		return
	if hero._pressed("dodge"):
		_hang()
	elif hero._held("move_up"):
		what = "stand"
		t = 0.0
		Audio.sfx("swing", 0.05, -14.0, 0.7)
	elif hero._pressed("jump") and (hero.mount as Chetak).aloft():
		_over()


func _hang() -> void:
	if hero.stamina < HANG_COST:
		return
	hero._use_stamina(HANG_COST)
	what = "hang"
	t = 0.0
	Audio.sfx("dodge", 0.08, -7.0)


func _over() -> void:
	if hero.stamina < OVER_COST:
		return
	hero._use_stamina(OVER_COST)
	what = "over"
	t = 0.0
	Audio.sfx("dodge", 0.05, -5.0, 0.8)


func _seated() -> void:
	stop()
	Audio.sfx("mount", 0.05, -6.0)
	Combat3D.rumble(2.0, 25)
	if _rest <= 0.0:                 # he and his men take heart from it, but not from the same thing over and over
		_rest = AGAIN
		_courage(10.0)
	done.emit("over")


func stop() -> void:
	what = ""
	t = 0.0


## The cut takes him out of the stand and down into the saddle; what it is worth.
func cut_from() -> float:
	var k := FALL if what == "stand" and stand > 0.6 else 1.0
	if what != "over":
		stop()
	return k


## Is he out of the way of whatever comes at the saddle?
func clear() -> bool:
	return (what == "hang" and hang > 0.5) or (what == "over" and t > 0.08 and t < OVER - 0.08)


func slipped() -> void:
	slips += 1
	_courage(6.0)
	Audio.sfx("parry", 0.0, -11.0, 1.5)
	done.emit("slip")


func _courage(v: float) -> void:
	hero.veer = minf(Hero3D.MAX_VEER, hero.veer + v)
	hero.veer_changed.emit(hero.veer, Hero3D.MAX_VEER)
