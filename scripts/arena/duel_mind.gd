class_name DuelMind
extends RefCounted
## Somebody to fight when nobody is there. He presses the same buttons as a
## person, sees the duel as late as a person does and is wrong as often.

## [how many ticks late he sees, of 100 how often he answers right, how often he starts something]
const LEVELS := [[24, 25, 2], [18, 45, 4], [14, 65, 6], [11, 82, 8]]

var core: DuelCore
var me := 1
var late := 18
var sure := 45
var keen := 4
var _seen: Array = []
var _dice := RandomNumberGenerator.new()
var _plan := 0
var _plan_t := 0
var _judged := -1                ## the blow of his he has already made up his mind about


func _init(c: DuelCore, seat: int, level := 1, seed_ := 1) -> void:
	core = c
	me = seat
	late = LEVELS[level][0]
	sure = LEVELS[level][1]
	keen = LEVELS[level][2]
	_dice.seed = seed_


func press() -> int:
	_seen.append(core.s.duplicate())
	if _seen.size() > late:
		_seen.pop_front()
	var old: PackedInt32Array = _seen[0]                 # him as he was, myself as I am
	var o := DuelCore.at(1 - me, 0)
	var st := old[o + DuelCore.F.ST]
	var t := old[o + DuelCore.F.T]
	var gap := absi(old[o + DuelCore.F.X] - core.of(me, DuelCore.F.X))
	var to := DuelCore.RIGHT if core.of(me, DuelCore.F.FACE) > 0 else DuelCore.LEFT
	var off := (DuelCore.LEFT | DuelCore.RIGHT) ^ to
	if _plan_t > 0:
		_plan_t -= 1
		return _plan
	var man := DuelMen.at(old[o])
	if st == DuelCore.S.BLOW and gap < 2700:
		var k := old[o + DuelCore.F.BLOW]
		var born := old[DuelCore.G.TICK] - t
		var left := int(man.blows[k][0]) - t - _seen.size()
		if born != _judged:
			_judged = born
			if _dice.randi_range(0, 99) < sure:
				if k == DuelCore.GREAT_BLOW:
					# into the long wind-up if there is time, else out of the way
					if left > int(DuelMen.at(core.of(me, DuelCore.F.WHO)).blows[0][0]) and gap < 1700:
						return _do(DuelCore.CUT, 2)
					return _do(DuelCore.DODGE | off, 2)
				return _do(DuelCore.BLOCK, 20 + _dice.randi_range(0, 14))
	if st == DuelCore.S.OPEN and gap < 1900 and old[o + DuelCore.F.STUN] > 12:
		return _do(DuelCore.SUN if core.of(me, DuelCore.F.HEART) >= DuelCore.FULL else DuelCore.CUT, 2)
	if core.of(me, DuelCore.F.ST) == DuelCore.S.BLOW:
		# goes on with a row while it lands
		return DuelCore.CUT if core.of(me, DuelCore.F.HIT) and _dice.randi_range(0, 99) < 30 else 0
	var wind := core.of(me, DuelCore.F.WIND)
	if gap > 1900:
		if wind < 350:
			return 0
		return to if _dice.randi_range(0, 99) < 85 else 0
	if _dice.randi_range(0, 99) < keen and wind > 260:
		var r := _dice.randi_range(0, 99)
		if core.of(me, DuelCore.F.HEART) >= DuelCore.FULL and r < 45:
			return _do(DuelCore.SUN, 2)
		if st == DuelCore.S.BLOCK and r < 60 or r < 14:
			return _do(DuelCore.GREAT, 2)
		if r < 80:
			return _do(DuelCore.CUT, 2)
		return _do(DuelCore.BLOCK, 24)
	if gap < 1300 and _dice.randi_range(0, 99) < 8:
		return _do(off, 12)
	return 0


func _do(p: int, ticks: int) -> int:
	_plan = p
	_plan_t = ticks
	return p
