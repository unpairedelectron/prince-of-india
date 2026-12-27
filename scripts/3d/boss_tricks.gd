class_name BossTricks
extends Node
## What a commander does that nobody expects. Each has two tricks of his own
## and uses them when he likes, never on a count. Every trick shows itself
## before it bites and has an answer; the first time one catches the hero, the
## answer is said in words (see SAID). GAMEPLAY - FICTIONAL.
##
## charge  gives ground, then runs him down: DODGE, and he is open
## sand    kicks up dust, then cuts: behind the shield it does nothing
## slip    rolls past and cuts from the other side: BLOCK
## knife   hops back and throws: BLOCK or DODGE
## feint   the great blow that is none, then a fast cut: BLOCK the second
## stance  waits to be struck, and answers: hold back, then strike
## quake   the blow goes into the ground and runs along it: JUMP
## gather  gets his breath back, and is quicker after it: strike him before
##
## Once he is losing, each of them has one great thing left (GREAT):
## whirl   spins behind his blade and comes on: get away, or ROLL through
## volley  calls his bowmen, three flights: BLOCK, or be elsewhere
## fire    throws burning oil at his feet: ROLL out of it
## tremor  three blows into the ground: JUMP three times
## vanish  gone in smoke, and behind him, twice: BLOCK and turn
## storm   runs him down three times: DODGE each, then he is spent
## riders  calls three horsemen through the fight: DODGE as each comes
##
## And his own element is in his blade by then (Element.OF):
## wave    a crescent of it leaves the blade: BLOCK it, JUMP it, or turn it
##         back on him with a well-timed shield

const OF := {
	"bahlol": ["charge", "sand"],
	"salar": ["slip", "knife"],
	"kiladar": ["feint", "stance"],
	"abdulla": ["quake", "gather"],
	"faujdar": ["stance", "slip"],
	"harawal": ["charge", "feint"],
	"sultan": ["knife", "quake"],
}
const GREAT := {"bahlol": "whirl", "salar": "volley", "kiladar": "fire", "abdulla": "tremor", "faujdar": "vanish", "harawal": "storm", "sultan": "riders"}
const NAMES := {"whirl": "THE WHIRLWIND", "volley": "THE SKY OF ARROWS", "fire": "THE BURNING OIL", "tremor": "THE EARTH SPLITS",
	"vanish": "THE MAN OF SMOKE", "storm": "THE STORM", "riders": "THE HORSEMEN", "wave": ""}
const LOSING := 0.55             ## of his strength: from here on
const SAID := {
	"wave": "The wind of his cut goes on without him. BLOCK or JUMP. Blocked at the last moment, it goes back.",
	"edge": "This one shook the ground: no shield holds it. JUMP over it.",
	"whirl": "Get away from the turning blade, or DODGE through it. He is giddy after it.",
	"volley": "Where the ground glows amber, arrows fall. Move, or hold BLOCK.",
	"fire": "Oil burns where it lands. DODGE out of it at once.",
	"tremor": "Three blows into the ground. JUMP over each of them.",
	"vanish": "He comes out of the smoke behind you. Hold BLOCK and turn.",
	"storm": "He runs three times. DODGE each time, then he is spent.",
	"riders": "Horsemen ride through. DODGE as each one reaches you.",
	"charge": "He runs you down. DODGE, and strike his back.",
	"sand": "Dust in the eyes! Hold BLOCK when he stoops.",
	"slip": "He slips past you. Hold BLOCK and turn with him.",
	"knife": "He hops back to throw. BLOCK it, or DODGE.",
	"feint": "The great blow was a feint. BLOCK the quick one after it.",
	"stance": "He wants to be struck. Wait until his shield comes down.",
	"quake": "The blow runs along the ground. JUMP over it.",
	"gather": "He has his breath back. Strike while he gathers it.",
}
const RED := Color(1.0, 0.24, 0.12)
const IVORY := Color(1.0, 0.95, 0.82)

signal began(kind: String)
## It has caught the hero.
signal caught(kind: String)

var foe: Foe3D
var kinds: Array = []
var wait := 8.0                  ## until the next one
var now := ""                    ## the one he is at
var used := {}                   ## kind -> how often (for the tests)
var fury := 0.0                  ## quicker for this long, after he has gathered himself
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _step := 0
var _dir := 1.0                  ## towards the hero, as it began
var _done := false
var _last := ""
var _wave := NAN                 ## the blow that runs along the ground: where it is
var _wave_end := 0.0
var _wave_dir := 1.0
var _puff := 0.0
var great := ""                  ## what is left to him when he is losing
var _great_due := false
var _riders: Array = []          ## the horsemen he has called: [Rider, has met him]
var _count := 0                  ## how far he is with a thing done three times


static func give(f: Foe3D, names: Array) -> BossTricks:
	var b := BossTricks.new()
	b.foe = f
	b.kinds = names
	b.rng.randomize()
	b.wait = b.rng.randf_range(6.0, 10.0)
	f.tricks = b
	f.add_child(b)
	return b


func _hard() -> float:
	return float(Game.difficulty().windup)


## Called while he is free to choose: does he do something now?
func due(dist: float) -> bool:
	if great != "" and great not in kinds and foe.hp < foe.max_hp * LOSING:
		kinds = kinds + ([great, "wave"] if foe.element != "" else [great])
		_great_due = true
		wait = minf(wait, 0.5)
	if wait > 0.0 or not _at_it() or foe.hold_off > 0.0 or foe._cut_off():
		return false
	var may: Array = kinds.filter(func(k): return _can(k, dist))
	if may.is_empty():
		return false
	if _great_due and great in may:              # the first time it is not left to chance
		_great_due = false
		begin(great)
		return true
	if may.size() > 1 and _last in may and rng.randf() < 0.65:
		may.erase(_last)
	begin(may[rng.randi() % may.size()])
	return true


## The two of them are fighting, on one level.
func _at_it() -> bool:
	var h := foe.hero
	return h != null and h.input_enabled and h.mount == null and h.state != Hero3D.S.DEAD and foe.is_physics_processing() \
		and foe.state not in [Foe3D.S.IDLE, Foe3D.S.DEAD] \
		and absf(h.global_position.x - foe.global_position.x) < 9.0 and absf(h.global_position.y - foe.global_position.y) < 0.6


func _can(kind: String, dist: float) -> bool:
	match kind:
		"sand", "stance", "feint": return dist < 2.8
		"slip": return dist < 3.0 and _room(signf(foe.hero.global_position.x - foe.global_position.x), dist + 1.7)
		"whirl": return dist < 4.5
		"wave": return dist > 1.4 and dist < 7.0
		"fire": return dist > 1.2 and dist < 7.0
		"vanish": return dist < 5.0
		"gather": return foe.posture > 25.0 or foe.hp < foe.max_hp * 0.8
	return dist < 7.0


## Firm ground and no wall for `far` metres that way.
func _room(dx: float, far: float) -> bool:
	return Combat3D.clear_run(foe, dx, far) >= far - 0.05 and _on_his_ground(foe.global_position.x + dx * far)


func _on_his_ground(x: float) -> bool:
	return x >= foe.ground.x and x <= foe.ground.y


func begin(kind: String) -> void:
	_last = kind
	used[kind] = int(used.get(kind, 0)) + 1
	wait = rng.randf_range(6.0, 12.5)
	foe._chain = []
	foe._go(Foe3D.S.TRICK)
	now = kind
	_step = 0
	_t = 0.0
	_done = false
	_count = 0
	_dir = signf(foe.hero.global_position.x - foe.global_position.x)
	if _dir == 0.0:
		_dir = 1.0
	match kind:
		"charge", "knife", "gather", "storm", "volley", "fire", "wave", "riders":
			foe._act("roll" if kind in ["knife", "volley", "wave", "riders"] else "guard", 0.1)
			foe.velocity.x = -_dir * (6.0 if _room(-_dir, 1.4) else 0.0)
			Combat3D.dust(foe.global_position + Vector3(0, 0.05, 0), 0.6)
			Audio.sfx("dodge", 0.1, -6.0)
		"sand":
			foe._act("backcut", 0.1, 0.3)
		"slip":
			foe._act("guard", 0.08)
		"feint", "quake", "tremor":
			foe._act("cleave", 0.14, 0.34 / 0.55)
		"whirl":
			foe._act("backcut", 0.12, 0.35)
			Audio.sfx("nagara", 0.05, -6.0)
		"vanish":
			foe._act("guard", 0.08)
			_shine(IVORY, 1.6)
		"stance":
			if foe.dhal and foe.dhal.there():
				foe._act("guard", 0.10, 0.3, 0.05)
			else:
				foe._act("block", 0.08)
			_shine(RED, 1.35)
			Audio.sfx("block", 0.05, -8.0, 0.8)
	began.emit(kind)


## Something else has happened to him: struck, shaken, turned.
func stop() -> void:
	now = ""
	foe.visible = true


## The duel begins again: he has everything left, the great thing too.
func afresh() -> void:
	stop()
	kinds = kinds.filter(func(k): return k != great and k != "wave")
	_great_due = false
	fury = 0.0
	_wave = NAN
	wait = rng.randf_range(5.0, 9.0)


## He cannot be stopped by an ordinary cut while this lasts.
func steady() -> bool:
	return (now in ["charge", "storm"] and _step == 1) or (now in ["quake", "tremor"] and _step == 0) or (now == "whirl" and _step == 1) or (now == "vanish" and _step >= 1)


## What a man who knows him does now ("" = nothing special). For the bots.
func answer() -> String:
	var gap := absf(foe.hero.global_position.x - foe.global_position.x) if foe.hero else 99.0
	if not is_nan(_wave) and foe.hero:
		var to := (foe.hero.global_position.x - _wave) * _wave_dir
		if to > 0.0 and to < 2.0:
			return "jump"
	for w in foe.get_tree().get_nodes_in_group("element_wave"):
		if w.hostile() and foe.hero and absf(w.global_position.x - foe.hero.global_position.x) < 3.2:
			return "jump" if w.id == "stone" else "block"
	for r in _riders:
		if is_instance_valid(r[0]) and not r[1] and foe.hero:
			var to: float = (foe.hero.global_position.x - r[0].x) * r[0].dir
			if to > 0.0 and to < 2.6:
				return "dodge"
	match now:
		"wave": return "block" if foe.element != "stone" else "wait"
		"charge", "storm": return "dodge" if _step == 1 and gap < 2.8 else ("wait" if _step < 1 else "")
		"sand", "slip", "knife", "vanish", "volley": return "block"
		"whirl": return "dodge" if _step == 1 and gap < 2.3 else ("away" if gap < 4.0 else "wait")
		"feint": return "wait"
		"stance": return "wait"
		"gather": return "strike"
	for g in foe.get_parent().get_children():
		if g is GroundFire and foe.hero and absf(g.global_position.x - foe.hero.global_position.x) < GroundFire.HALF + 0.3:
			return "dodge"
	return "wait" if now != "" else ""


## A cut lands on him while he waits for it.
func baited(info: Dictionary) -> bool:
	if now != "stance" or _step != 0 or info.has("power"):
		return false
	caught.emit("stance")
	foe._go(Foe3D.S.CHASE)
	foe._wind_up("slash", true)
	foe._tele = 0.12                         # too quick for a second cut to meet it
	return true


func _shine(c: Color, size := 1.3) -> void:
	Combat3D.flash(foe._tip(), c, size, 0.0, 0.24)
	if c == RED:
		Audio.sfx("warn", 0.02, -6.0)


func _next() -> void:
	_step += 1
	_t = 0.0


## He is at the end of it and open for a while.
func _spent(seconds: float) -> void:
	now = ""
	foe._go(Foe3D.S.RECOVER)
	foe._open = true
	foe._seen = 0
	foe.set_meta("reload", seconds)


## Foe3D calls this instead of its own state.
func step(delta: float, to: Vector3, dist: float) -> void:
	_t += delta
	var h := foe.hero
	if h == null or h.state == Hero3D.S.DEAD:
		now = ""
		foe._go(Foe3D.S.CHASE)
		return
	match now:
		"charge", "storm": _charge(delta, to, dist)
		"whirl": _whirl(delta, to, dist)
		"volley": _volley(delta, to)
		"riders": _call_riders(delta, to)
		"fire": _fire(delta, to)
		"wave": _hurl(delta, to)
		"vanish": _vanish(delta, to)
		"sand": _sand(delta, to, dist)
		"slip": _slip(delta, to, dist)
		"knife": _knife(delta, to)
		"feint": _feint(delta, to)
		"stance":
			foe._brake(delta)
			foe._face(to, delta)
			if foe._anim.current_animation == "block" and foe._anim.current_animation_position > 0.3:
				foe._anim.pause()
			if _t > 1.35:
				_spent(1.0)
		"quake", "tremor": _quake(delta, to)
		"gather":
			foe._brake(delta)
			foe._face(to, delta)
			foe._play("guard", 0.6)
			_puff -= delta
			if _puff <= 0.0:
				_puff = 0.45
				Combat3D.flash(foe.global_position + Vector3(0, 1.3, 0.2), Color(1.0, 0.55, 0.2), 0.8 + _t * 0.4, 0.0, 0.4)
			foe.posture = maxf(0.0, foe.posture - 22.0 * delta)
			foe.posture_changed.emit(foe.posture)
			if _t > 2.3:
				fury = 7.0
				_shine(RED, 2.0)
				Audio.sfx("nagara", 0.05, -9.0)
				caught.emit("gather")
				now = ""
				foe._go(Foe3D.S.CHASE)
				foe._cool = 0.2
		_:
			foe._go(Foe3D.S.CHASE)


func _charge(delta: float, to: Vector3, dist: float) -> void:
	match _step:
		0:
			foe._brake(delta, 14.0)
			foe._face(to, delta)
			if _t - delta < 0.38 * _hard() and _t >= 0.38 * _hard():
				_shine(RED, 1.8)
				Combat3D.dust(foe.global_position + Vector3(0, 0.05, 0), 0.9)
			if _t > 0.72 * _hard():
				_dir = signf(to.x) if absf(to.x) > 0.05 else _dir
				foe._act("sprint", 0.1, 1.35)
				_next()
		1:
			var left := Combat3D.clear_run(foe, _dir, 0.7)
			var out := left < 0.6 or not _on_his_ground(foe.global_position.x + _dir * 0.7)
			foe.velocity.x = 0.0 if out else _dir * 9.0
			_puff -= delta
			if _puff <= 0.0:
				_puff = 0.09
				Combat3D.dust(foe.global_position + Vector3(0, 0.05, 0), 0.5)
			var h := foe.hero
			if not _done and dist < 1.25 and h.global_position.y - foe.global_position.y < 0.9:
				if _strike(1.25, true):
					_done = true
					if foe.state != Foe3D.S.TRICK:
						return                      # thrown back off his shield
					foe.velocity.x = _dir * 2.0
					_spent(0.6)
					return
			var gone := (foe.global_position.x - h.global_position.x) * _dir
			if gone > 1.7 or out or _t > 1.15:
				if now == "storm" and _count < 2:         # round, and at him again
					_count += 1
					foe.velocity.x = 0.0
					foe._act("guard", 0.08)
					_done = false
					_step = 0
					_t = 0.12
					return
				_spent(1.9 if now == "storm" else 1.25)


func _sand(delta: float, to: Vector3, dist: float) -> void:
	foe._brake(delta)
	foe._face(to, delta)
	if foe._anim.current_animation_position > 0.12:
		foe._anim.pause()
	if _step == 0 and _t > 0.2:
		_next()
		Combat3D.flash(foe.global_position + Vector3(_dir * 0.5, 0.25, 0.2), IVORY, 1.1, 0.0, 0.22)
	elif _step == 1 and _t > 0.3 * _hard():
		_next()
		var h := foe.hero
		for k in 3:
			Combat3D.dust(foe.global_position + Vector3(_dir * (0.5 + k * 0.5), 0.3 + k * 0.45, 0.1), 1.1 + k * 0.4)
		Audio.sfx("land", 0.1, 0.0, 0.8)
		var facing := h.forward().x * -_dir > 0.3
		if dist < 3.2 and h._iframes <= 0.0 and h.state != Hero3D.S.DODGE and h.ward <= 0 and not (h.state == Hero3D.S.BLOCK and facing):
			h.blind(2.4)
			caught.emit("sand")
	elif _step == 2 and _t > 0.12:
		_cut("slash")


func _slip(delta: float, to: Vector3, dist: float) -> void:
	if _step == 0:
		foe._brake(delta)
		foe._face(to, delta)
		if _t > 0.3 * _hard():
			_next()
			foe._act("roll", 0.05, 1.5, 0.12)
			Audio.sfx("dodge", 0.1, -3.0)
			foe.set_meta("slip_v", (dist + 1.55) / 0.42)
	elif _step == 1:
		foe.velocity.x = _dir * float(foe.get_meta("slip_v"))
		if _t > 0.42 or Combat3D.clear_run(foe, _dir, 0.5) < 0.45:
			foe.velocity.x = 0.0
			foe.rotation.y = atan2(_dir, 0.0)       # and is facing his back
			var before := foe.hero.hp
			_cut("slash")
			foe._tele = maxf(0.34, foe._tele)
			_watch_cut(before, "slip")


func _knife(delta: float, to: Vector3) -> void:
	foe._brake(delta, 12.0)
	foe._face(to, delta)
	if _step == 0 and _t > 0.42:
		_next()
		foe._act("slash", 0.1, 0.16 / (0.4 * _hard()))
	elif _step == 1:
		if foe._anim.current_animation_position >= 0.15:
			foe._anim.pause()
		if _t - delta < 0.2 * _hard() and _t >= 0.2 * _hard():
			_shine(IVORY)
		if _t > 0.46 * _hard():
			_next()
			foe._act("slash", 0.0, 1.0, 0.16)
			var from := foe.global_position + Vector3(_dir * 0.7, 1.35, 0)
			var at := foe.hero.global_position + Vector3(0, 1.15, 0)
			var p := Projectile3D.fire(foe.get_parent(), "knife", from, Combat3D.ballistic(from, at, 15.0, 4.0), foe.damage * 0.8, foe)
			p.gravity = 4.0
			Audio.sfx("swing", 0.1, -2.0, 1.25)
			_watch_cut(foe.hero.hp, "knife")
	elif _step == 2 and _t > 0.5:
		_spent(0.45)


func _feint(delta: float, to: Vector3) -> void:
	foe._brake(delta)
	foe._face(to, delta)
	if foe._anim.current_animation_position >= 0.33:
		foe._anim.pause()
	if _step == 0 and _t > 0.62 * _hard():
		_next()
		_shine(RED, 1.7)
	elif _step == 1 and _t > 0.3:
		var before := foe.hero.hp
		_cut("backcut")
		foe._tele = maxf(0.36, foe._tele)
		_watch_cut(before, "feint")


func _quake(delta: float, to: Vector3) -> void:
	foe._brake(delta)
	if _step == 0:
		foe._face(to, delta)
		if foe._anim.current_animation_position >= 0.33:
			foe._anim.pause()
		if _t - delta < 0.5 * _hard() and _t >= 0.5 * _hard():
			_shine(RED, 1.9)
		if _t > 0.85 * _hard():
			_next()
			_dir = signf(to.x) if absf(to.x) > 0.05 else _dir
			foe._act("cleave", 0.0, 1.0, 0.34)
	elif _step == 1 and _t > 0.09:
		_next()
		_wave = foe.global_position.x + _dir * 0.9
		_wave_dir = _dir
		GroundCrack.at(foe.get_parent(), Vector3(_wave, foe.global_position.y, 0.0), 3.4, Color(1.0, 0.36, 0.14))
		_wave_end = _wave + _dir * Combat3D.clear_run(foe, _dir, 7.0)
		_done = false
		Audio.sfx("heavy", 0.05, 2.0, 0.7)
		Combat3D.rumble(8.0, 70)
	elif _step == 2 and _t > 0.65:
		if now == "tremor" and _count < 2:
			_count += 1
			_step = 0
			_t = 0.12
			foe._act("cleave", 0.12, 0.34 / 0.42)
			return
		_spent(1.7 if now == "tremor" else 1.15)


## Behind his own blade, round and round, and forward with it.
func _whirl(delta: float, to: Vector3, dist: float) -> void:
	if _step == 0:
		foe._brake(delta)
		foe._face(to, delta)
		if _t - delta < 0.3 and _t >= 0.3:
			_shine(RED, 2.2)
		if _t > 0.75 * _hard():
			_next()
			foe._act("slash", 0.05, 0.0, 0.16)       # the arm stays out, he turns
			_puff = 0.0
	elif _step == 1:
		foe.rotation.y += 15.0 * delta
		var on := signf(to.x)
		foe.velocity.x = on * 3.1 if dist > 0.7 and _on_his_ground(foe.global_position.x + on * 0.6) else 0.0
		_puff -= delta
		if _puff <= 0.0:
			_puff = 0.42
			Audio.sfx("swing_heavy", 0.08, -2.0)
			Combat3D.dust(foe.global_position + Vector3(0, 0.05, 0), 1.1)
			Combat3D.cut_mark(foe.global_position + Vector3(on * 0.7, 1.15, 0.25), Vector3(on, 0.05, 0), 1.5)
			if dist < 2.0 and absf(foe.hero.global_position.y - foe.global_position.y) < 1.2:
				_dir = on
				_strike(0.62, false)
				if foe.state != Foe3D.S.TRICK:
					return                              # a well-timed shield stops even this
		if _t > 2.5:
			foe.velocity.x = 0.0
			foe.rotation.y = atan2(-to.x, 0.0)
			foe._act("hithead", 0.1, 0.45)            # giddy
			_spent(1.9)


## Steps back and lifts his sword: somewhere behind him bows are bent.
func _volley(delta: float, to: Vector3) -> void:
	foe._brake(delta, 12.0)
	foe._face(to, delta)
	if _step == 0 and _t > 0.4:
		_next()
		foe._act("cleave", 0.12, 0.34 / 0.3)
		Audio.sfx("war_cry", 0.05, -7.0, 0.85)
		_shine(RED, 1.8)
	elif _step == 1:
		if foe._anim.current_animation_position >= 0.33:
			foe._anim.pause()
		if _t > 0.5 + _count * 0.95 and _count < 3:
			_count += 1
			var h := foe.hero
			var at := h.global_position.x + (0.0 if _count != 2 else signf(h.velocity.x) * 1.6)
			var a := ArrowRain.on(foe.get_parent(), Vector3(at, foe.global_position.y, 0), foe, foe.damage * 0.42, false, 0.95 * _hard())
			_watch_rain(a)
		if _t > 3.5:
			_spent(1.2)


## Lifts his sword, and out of the dusk they come, one after the other, from
## before him and from behind.
func _call_riders(delta: float, to: Vector3) -> void:
	foe._brake(delta, 12.0)
	foe._face(to, delta)
	if _step == 0 and _t > 0.4:
		_next()
		foe._act("cleave", 0.12, 0.34 / 0.3)
		Audio.sfx("war_cry", 0.05, -6.0, 0.85)
		Audio.sfx("neigh", 0.05, -6.0)
		_shine(RED, 1.8)
	elif _step == 1:
		if foe._anim.current_animation_position >= 0.33:
			foe._anim.pause()
		if _t > 0.35 + _count * 1.7 * _hard() and _count < 3:
			_ride_through(_dir if _count % 2 == 0 else -_dir)
			_count += 1
		if _t > 0.35 + 3.0 * 1.7 * _hard() + 0.3:
			_spent(1.7)


func _ride_through(d: float) -> void:
	var h := foe.hero
	var from := h.global_position.x - d * 14.5
	var r: Rider = null
	for one in _riders:                          # a man who has ridden through comes round again
		if is_instance_valid(one[0]) and absf(one[0].x - h.global_position.x) > 12.0 and one[1]:
			r = one[0]
			one[1] = false
	if r == null:
		r = Rider.saddle(foe.get_parent(), "sipahi", from, d, ["brown", "black"][_riders.size() % 2])
		_riders.append([r, false])
	r.x = from
	r.row = -0.3
	r.charge(d, 11.5)
	r.speed = 11.5
	Audio.sfx("neigh", 0.12, -9.0)


## What the horsemen do is their own affair, whatever becomes of him.
func _watch_riders() -> void:
	var h := foe.hero
	for one in _riders:
		if not is_instance_valid(one[0]):
			continue
		var r: Rider = one[0]
		var gap := (h.global_position.x - r.x) * r.dir
		if not one[1] and gap < 5.0 and r._pose.cut_t < 0.0:
			r.cut()
			Combat3D.flash(Vector3(r.x, foe.global_position.y + 2.2, 0.4), RED, 1.4, 0.0, 0.24)
			Audio.sfx("warn", 0.02, -6.0)
		if not one[1] and gap < 0.7:
			one[1] = true
			if h.mount == null and h.state != Hero3D.S.DEAD and foe.alive() and h.global_position.y - foe.global_position.y < 1.1:
				if h.take_hit({"damage": foe.damage * 0.65, "dir": Vector3(r.dir, 0, 0), "source": foe, "unblockable": true, "knock": true}) == "hit":
					caught.emit("riders")
		if gap < -26.0:
			r.queue_free()
	_riders = _riders.filter(func(o): return is_instance_valid(o[0]) and not o[0].is_queued_for_deletion())


func _watch_rain(a: ArrowRain) -> void:
	var before := foe.hero.hp
	await get_tree().create_timer(a.warn + 0.4, false).timeout
	if is_instance_valid(foe) and is_instance_valid(foe.hero) and foe.hero.hp < before - 0.5:
		caught.emit("volley")


## How each style sends its cut on past the point of the sword: how many, how
## fast (m/s), how far (m), harm (times his damage), wind-up (s).
const SENDS := {
	"sand": [2, 7.5, 6.5, 0.9, 0.66],
	"rain": [4, 10.0, 5.5, 0.4, 0.34],
	"ember": [2, 8.5, 5.0, 0.7, 0.60],
	"stone": [1, 7.0, 7.0, 1.3, 0.85],
	"mist": [2, 8.0, 6.5, 0.9, 0.55],
	"storm": [1, 17.0, 8.0, 1.2, 0.80],
	"night": [3, 10.5, 7.5, 0.7, 0.50],
	"sun": [2, 9.5, 6.5, 0.8, 0.60],
}


## The wind of his blade goes on without it.
func _hurl(delta: float, to: Vector3) -> void:
	var how: Array = SENDS[foe.element]
	foe._brake(delta, 12.0)
	foe._face(to, delta)
	var clip: String = "cleave" if foe.element in ["stone", "storm"] else ("slash" if _count % 2 == 0 else "backcut")
	var top: float = Foe3D.CUTS[clip][0]
	if _step == 0 and _t > (0.42 if _count == 0 else 0.0):
		_next()
		foe._act(clip, 0.08, top / (float(how[4]) * 0.7 * _hard()))
		_shine(RED if foe.element == "stone" else Element.KINDS[foe.element].glow, 2.0)
		if _count == 0:
			Element.spray(foe.element, foe._tip(), Vector3.UP, 14)
			Audio.sfx("nagara", 0.05, -10.0, float(Element.KINDS[foe.element].sound))
	elif _step == 1:
		if foe._anim.current_animation_position >= top - 0.02:
			foe._anim.pause()
		if _t > float(how[4]) * _hard():
			_next()
			foe._act(clip, 0.0, 1.0, top)
			var dx := signf(to.x) if absf(to.x) > 0.05 else _dir
			Element.arc(foe.element, foe.global_position + Vector3(dx * 0.6, 1.2, 0.25), Element.lie(dx, 30.0 if _count % 2 == 0 else -30.0), 1.9, 200.0, 0.3)
			var w := ElementWave.throw_it(foe, foe.element, dx, foe.damage * float(how[3]), how[2], how[1])
			w.caught.connect(func(): caught.emit("edge" if foe.element == "stone" else "wave"))
	elif _step == 2 and _t > (0.18 if int(how[0]) > 2 else 0.45):
		_count += 1
		if _count < int(how[0]):
			_step = 0
			_t = 0.0
			return
		_spent(1.2)


## Two pots of burning oil, the second where he is running to.
func _fire(delta: float, to: Vector3) -> void:
	foe._brake(delta, 12.0)
	foe._face(to, delta)
	if _step == 0 and _t > 0.42:
		_next()
		foe._act("slash", 0.1, 0.16 / (0.4 * _hard()))
		_shine(Color(1.0, 0.55, 0.15), 1.7)
	elif _step == 1:
		if foe._anim.current_animation_position >= 0.15:
			foe._anim.pause()
		if _t > 0.5 * _hard():
			_next()
			_count += 1
			foe._act("slash", 0.0, 1.0, 0.16)
			var h := foe.hero
			_throw_pot(h.global_position.x + clampf(h.velocity.x * 0.35, -2.2, 2.2))
	elif _step == 2 and _t > 0.75:
		if _count < 2:
			_step = 0
			_t = 0.42
			return
		_spent(1.1)


func _throw_pot(x: float) -> void:
	x = clampf(x, foe.ground.x, foe.ground.y)
	var lv := foe.get_parent()
	var pot := FortKit.flame(0.42)
	lv.add_child(pot)
	var from := foe.global_position + Vector3(_dir * 0.6, 1.5, 0.1)
	var to := Vector3(x, foe.global_position.y, 0.0)
	Audio.sfx("swing", 0.1, -2.0, 0.8)
	pot.global_position = from
	var tw := pot.create_tween()
	tw.tween_method(func(k: float): pot.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.5, 0), 0.0, 1.0, 0.55)
	tw.tween_callback(func():
		pot.queue_free()
		if is_instance_valid(foe) and foe.alive():
			var g := GroundFire.at(to, foe, foe.damage * 0.45)
			g.caught.connect(func(): caught.emit("fire")))


## Smoke, and he is not there. Dust shows where he will step out of it.
func _vanish(delta: float, to: Vector3) -> void:
	foe._brake(delta, 20.0)
	match _step:
		0:
			foe._face(to, delta)
			if _t > 0.35 * _hard():
				_next()
				_smoke_at(foe.global_position)
				foe.visible = false
				Audio.sfx("dodge", 0.1, 0.0, 0.7)
				foe._shift(0.0)
		1:
			if _t > 0.3:
				_next()
				var h := foe.hero
				var side := signf(h.forward().x) * -1.0       # behind his back
				if not _on_his_ground(h.global_position.x + side * 1.5) or Combat3D.clear_run(h, side, 1.6) < 1.5:
					side = -side
				_dir = -side
				foe.global_position.x = h.global_position.x + side * 1.45
				foe.global_position.y = h.global_position.y + 0.05 if h.is_on_floor() else foe.global_position.y
				foe.velocity = Vector3.ZERO
				_smoke_at(foe.global_position)
		2:
			if _t > 0.16:
				foe.visible = true
				foe.rotation.y = atan2(-_dir, 0.0)
				foe._act("cleave", 0.0, 0.34 / 0.36)
				_shine(RED, 1.6)
				_next()
		3:
			if _t > 0.44 * _hard():
				_next()
				foe._act("cleave", 0.0, 1.0, 0.34)
		4:
			if _t > 0.1 and not _done:
				_done = true
				Audio.sfx("swing_heavy", 0.08, -1.0)
				if absf(to.x) < 2.2 and signf(to.x) == _dir:
					_strike(0.9, false)
					if foe.state != Foe3D.S.TRICK:
						return
			if _t > 0.42:
				_count += 1
				if _count < 2:
					_done = false
					_step = 0
					_t = 0.1
					return
				_spent(1.4)


func _smoke_at(p: Vector3) -> void:
	for k in 5:
		Combat3D.dust(p + Vector3((k % 2) * 0.5 - 0.25, 0.2 + k * 0.4, 0.25), 2.2)
	Combat3D.smoke(p + Vector3(0, 0.9, 0.2), Vector3.UP)


## The blow in the ground goes its own way, whatever becomes of him.
func _physics_process(delta: float) -> void:
	fury = maxf(0.0, fury - delta)
	if not _riders.is_empty() and foe.hero:
		_watch_riders()
	if now == "" and _at_it():
		wait -= delta * (1.3 if foe.hp < foe.max_hp * 0.5 else 1.0)
	if is_nan(_wave):
		return
	var h := foe.hero
	_wave += _wave_dir * 6.2 * delta
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.045
		Combat3D.dust(Vector3(_wave, foe.global_position.y + 0.1, foe.global_position.z + 0.1), 1.4)
	if h and not _done and absf(h.global_position.x - _wave) < 0.45:
		_done = true
		if h.is_on_floor() and h.global_position.y - foe.global_position.y < 0.35 and h.mount == null:
			if h.take_hit({"damage": foe.damage * 0.75, "dir": Vector3(_wave_dir, 0, 0), "source": foe, "unblockable": true, "knock": true, "ground": true}) == "hit":
				caught.emit("quake")
	if (_wave_end - _wave) * _wave_dir <= 0.0 or not foe.alive():
		_wave = NAN


func _cut(c: String) -> void:
	now = ""
	foe._go(Foe3D.S.CHASE)
	foe._wind_up(c, true)


func _strike(k: float, unblockable: bool) -> bool:
	var res := foe.hero.take_hit({"damage": foe.damage * k, "dir": Vector3(_dir, 0, 0), "source": foe, "unblockable": unblockable, "knock": unblockable, "weight": foe.weight})
	if res == "hit":
		caught.emit(now if now != "" else _last)
	return res != "ignored"


## Did what followed the trick land?
func _watch_cut(before: float, kind: String) -> void:
	await get_tree().create_timer(0.85, false).timeout
	if is_instance_valid(foe) and is_instance_valid(foe.hero) and foe.hero.hp < before - 0.5:
		caught.emit(kind)
