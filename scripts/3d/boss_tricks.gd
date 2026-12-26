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

const OF := {
	"bahlol": ["charge", "sand"],
	"salar": ["slip", "knife"],
	"kiladar": ["feint", "stance"],
	"abdulla": ["quake", "gather"],
	"faujdar": ["stance", "slip"],
	"harawal": ["charge", "feint"],
}
const SAID := {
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
	if wait > 0.0 or not _at_it() or foe.hold_off > 0.0 or foe._cut_off():
		return false
	var may: Array = kinds.filter(func(k): return _can(k, dist))
	if may.is_empty():
		return false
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
	_dir = signf(foe.hero.global_position.x - foe.global_position.x)
	if _dir == 0.0:
		_dir = 1.0
	match kind:
		"charge", "knife", "gather":
			foe._act("roll" if kind == "knife" else "guard", 0.1)
			foe.velocity.x = -_dir * (6.0 if _room(-_dir, 1.4) else 0.0)
			Combat3D.dust(foe.global_position + Vector3(0, 0.05, 0), 0.6)
			Audio.sfx("dodge", 0.1, -6.0)
		"sand":
			foe._act("backcut", 0.1, 0.3)
		"slip":
			foe._act("guard", 0.08)
		"feint", "quake":
			foe._act("cleave", 0.14, 0.34 / 0.55)
		"stance":
			foe._act("block", 0.08)
			_shine(RED, 1.35)
			Audio.sfx("block", 0.05, -8.0, 0.8)
	began.emit(kind)


## Something else has happened to him: struck, shaken, turned.
func stop() -> void:
	now = ""


## He cannot be stopped by an ordinary cut while this lasts.
func steady() -> bool:
	return (now == "charge" and _step == 1) or (now == "quake" and _step == 0)


## What a man who knows him does now ("" = nothing special). For the bots.
func answer() -> String:
	var gap := absf(foe.hero.global_position.x - foe.global_position.x) if foe.hero else 99.0
	if not is_nan(_wave) and foe.hero:
		var to := (foe.hero.global_position.x - _wave) * _wave_dir
		if to > 0.0 and to < 2.0:
			return "jump"
	match now:
		"charge": return "dodge" if _step == 1 and gap < 2.8 else ("wait" if _step < 1 else "")
		"sand", "slip", "knife": return "block"
		"feint": return "wait"
		"stance": return "wait"
		"gather": return "strike"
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
		"charge": _charge(delta, to, dist)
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
		"quake": _quake(delta, to)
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
				_spent(1.25)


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
		_wave_end = _wave + _dir * Combat3D.clear_run(foe, _dir, 7.0)
		_done = false
		Audio.sfx("heavy", 0.05, 2.0, 0.7)
		Combat3D.rumble(8.0, 70)
	elif _step == 2 and _t > 0.65:
		_spent(1.15)


## The blow in the ground goes its own way, whatever becomes of him.
func _physics_process(delta: float) -> void:
	fury = maxf(0.0, fury - delta)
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
			if h.take_hit({"damage": foe.damage, "dir": Vector3(_wave_dir, 0, 0), "source": foe, "unblockable": true, "knock": true, "ground": true}) == "hit":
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
