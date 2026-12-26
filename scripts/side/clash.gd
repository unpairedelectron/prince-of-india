class_name Clash
extends Node
## Two men fighting each other, for as long as it lasts. The blows are timed as
## a pair: the shield is already up when the blade reaches it, the man who is
## struck reacts to that blow, and nobody ever swings at the air. When the time
## comes one of them wins, and the fight is over.

signal over(winner: Warrior)

## Room for a blade between two men (as Foe3D.SPACE).
const APART := 1.4

enum B { MEET, REST, RAISE, FALL, FOLLOW, END }

var a: Warrior                   ## he wins
var b: Warrior
var beats := 4                   ## blows still to be exchanged before it may end
var hold := false                ## keeps going until this is cleared
var where := Vector2.ZERO
var blows := 0                   ## for the tests: blows struck, and how many met the other man
var met := 0
var _phase := B.MEET
var _t := 0.0
var _from: Warrior               ## whose blow this is
var _to: Warrior
var _cut := "slash"
var _last := false
var _tele := 0.5
var _rest := 0.3
var _met := false


static func between(winner: Warrior, loser: Warrior, at: Vector2, n := 4) -> Clash:
	var c := Clash.new()
	c.a = winner
	c.b = loser
	c.where = at
	c.beats = n
	winner.clash = c
	loser.clash = c
	c._from = winner if randf() < 0.5 else loser
	winner.level.add_child(c)
	c._meet()
	return c


func _meet() -> void:
	var s := signf(b.foot.x - a.foot.x)
	if s == 0.0:
		s = 1.0
	# not quite in line, so that both can be seen
	a.go(where + Vector2(-s * APART * 0.5, 0.12))
	b.go(where + Vector2(s * APART * 0.5, -0.12))


func _physics_process(delta: float) -> void:
	if _phase == B.END:
		return
	if not is_instance_valid(a) or not is_instance_valid(b):
		_end()
		return
	_t += delta
	match _phase:
		B.MEET:
			for w: Warrior in [a, b]:
				if not w.moving():
					w.play("guard")
			if not a.moving() and not b.moving():
				_next(0.15)
		B.REST:
			for w: Warrior in [a, b]:
				if w._anim.current_animation != "guard" and (not w._anim.is_playing() or _t > 0.12):
					w.play("guard")
			_close(delta)
			if _t >= _rest:
				_raise()
		B.RAISE:
			var c: Array = Foe3D.CUTS[_cut]
			if _from._anim.current_animation_position >= c[0]:
				_from._anim.pause()
			if _t >= _tele:
				_from.act(_cut, 0.0, 1.0, c[0])
				_met = false
				_go(B.FALL)
		B.FALL:
			var c: Array = Foe3D.CUTS[_cut]
			var at: float = c[1] - c[0]
			# his shield is there before the blade is
			if not _last and _t >= at - 0.07 and _t - delta < at - 0.07:
				_to.ward()
			if not _met and _t >= at:
				_met = true
				_blow()
				if _phase == B.END:
					return
			if _t >= c[2] - c[0]:
				_next(randf_range(0.2, 0.65))


func _go(p: B) -> void:
	_phase = p
	_t = 0.0


func _next(rest: float) -> void:
	_rest = rest
	_go(B.REST)


## They keep the distance a blade needs: the blows push them about.
func _close(delta: float) -> void:
	var gap := b.foot.x - a.foot.x
	var s := signf(gap)
	var fix := (absf(gap) - APART) * 0.5
	var step := clampf(fix, -1.4 * delta, 1.4 * delta)
	a.foot.x += s * step
	b.foot.x -= s * step
	a.face(gap)
	b.face(-gap)


func _raise() -> void:
	_last = beats <= 0 and not hold
	if _last:
		_from = a
		_cut = "cleave"
	else:
		# mostly blow and answer; now and then the same man strikes twice
		if randf() < 0.78:
			_from = b if _from == a else a
		_cut = "slash" if randf() < 0.55 else "backcut"
	_to = b if _from == a else a
	_tele = randf_range(0.34, 0.6) if not _last else 0.62
	_from.act(_cut, 0.16, Foe3D.CUTS[_cut][0] / (_tele * 0.7))
	_go(B.RAISE)


func _blow() -> void:
	beats -= 1
	blows += 1
	var dir := signf(_to.foot.x - _from.foot.x)
	if absf(_to.foot.x - _from.foot.x) < APART + 0.5 and absf(_to.foot.y - _from.foot.y) < 0.6:
		met += 1
	Audio.sfx("swing", 0.12, -17.0)
	var mid := _to.global_position + Vector3(-dir * 0.38, 1.25, 0.1)
	if _last:
		Combat3D.impact(mid, Vector3(-dir, 0, 0))
		Audio.sfx("hit", 0.1, -13.0)
		_to.clash = null
		_to.fall(true, dir)
		_end()
		return
	Combat3D.sparks(mid, Vector3(-dir, 0.4, 0), 7)
	Audio.sfx("block", 0.15, -15.0)
	if _to.dhal:
		_to.dhal.jolt(0.8)
	_to.foot.x += dir * 0.14


## The hero's blade comes into it from outside.
func struck(w: Warrior, dmg: float, heavy: bool, dir: float) -> void:
	if _phase == B.END or w != b:
		return
	w.hp -= dmg
	Combat3D.impact(w.global_position + Vector3(-dir * 0.2, 1.25, 0.2), Vector3(-dir, 0, 0))
	Audio.sfx("hit", 0.1, -7.0)
	if w.hp <= 0.0:
		w.clash = null
		w.fall(heavy, dir)
		_end()
		return
	beats = 0                        # he will not stand much longer
	w.act("hit", 0.04, 1.0)
	w.foot.x += dir * 0.25
	_from = a
	_next(0.35)


func _end() -> void:
	_phase = B.END
	var w := a if is_instance_valid(a) and not a.fallen else null
	for m in [a, b]:
		if is_instance_valid(m):
			(m as Warrior).clash = null
	if w:
		# he sees his blow through before he does anything else
		w._holding = 0.55
	over.emit(w)
	queue_free()
