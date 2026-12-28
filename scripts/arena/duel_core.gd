class_name DuelCore
extends RefCounted
## A duel between two people, as pure arithmetic. Whole numbers, no physics, no
## clock, no chance, nothing from the scene: the same presses give the same duel
## on every phone and on the referee's machine, and any moment of it can be put
## aside and taken up again. The picture (ArenaView) only looks at it.
##
## What beats what:
##   a cut        loses to a shield raised in time, which throws it back
##   a shield     loses to the great blow, which goes through it, and to being tired out
##   a great blow loses to a quick cut into its long wind-up, and to a dodge
##   a dodge      loses to whoever waits for its end

# what a thumb can say in one tick: one byte
const LEFT := 1
const RIGHT := 2
const CUT := 4
const BLOCK := 8
const DODGE := 16
const SUN := 32                  ## the blow of courage, when it is full
const GREAT := 64

enum S {STAND, WALK, BLOCK, BLOW, DODGE, HURT, CAUGHT, OPEN, DOWN}      ## CAUGHT: a blow on the shield; OPEN: thrown back or worn out
enum P {READY, FIGHT, PAUSE, OVER}

# the state: what belongs to the fight, then each man's own
enum G {TICK, PHASE, WAIT, CLOCK, ROUND, WON_A, WON_B, LAST, SIZE}
enum F {WHO, X, VX, FACE, ST, T, BLOW, HIT, HP, WIND, HEART, STUN, SAFE, HELD, WANT, WANT_T, ROW, SIZE}

const EDGE := 6500               ## how far the ring goes to either side, mm
const APART := 760               ## two men never stand nearer than this
const START := 1700
const FULL := 1000               ## health, wind and courage
const ROUNDS := 2                ## so many won, and the duel is won
const CLOCK_TICKS := 60 * 60
const READY_TICKS := 100
const PAUSE_TICKS := 150
const WIND_BACK := 5
const DODGE_COST := 230
const DODGE_LEN := 30
const DODGE_SPEED := 135
const DODGE_SAFE := Vector2i(3, 16)
const KEEP := 9                  ## a press is remembered so long
const GREAT_BLOW := 3
const SUN_BLOW := 4
const EARLY := 125               ## % of harm into a wind-up
const NEXT := 85                 ## % for each further blow of a row that he cannot answer

## What happened in the last step, for eyes and ears: [name, who, number].
## Not part of the state.
var told: Array = []
var s := PackedInt32Array()


func _init(a := 0, b := 0) -> void:
	s.resize(G.SIZE + 2 * F.SIZE)
	s[at(0, F.WHO)] = a
	s[at(1, F.WHO)] = b
	_line_up()


static func at(who: int, f: int) -> int:
	return G.SIZE + who * F.SIZE + f


func of(who: int, f: int) -> int:
	return s[G.SIZE + who * F.SIZE + f]


func _line_up() -> void:
	s[G.PHASE] = P.READY
	s[G.WAIT] = READY_TICKS
	s[G.CLOCK] = CLOCK_TICKS
	for i in 2:
		var o := at(i, 0)
		var who := s[o]
		var heart := s[o + F.HEART]          # courage is kept from round to round
		for k in range(1, F.SIZE):
			s[o + k] = 0
		s[o] = who
		s[o + F.X] = -START if i == 0 else START
		s[o + F.FACE] = 1 if i == 0 else -1
		s[o + F.HP] = FULL
		s[o + F.WIND] = FULL
		s[o + F.HEART] = heart


## Nought while it goes on; 1 or 2 for who has won; 3 for nobody.
func result() -> int:
	return s[G.LAST] if s[G.PHASE] == P.OVER else 0


func checksum() -> int:
	var h := 2166136261
	for v in s:
		h = ((h ^ (v & 0xffffffff)) * 16777619) & 0xffffffff
	return h


## One sixtieth of a second.
func step(in_a: int, in_b: int) -> void:
	told.clear()
	s[G.TICK] += 1
	match s[G.PHASE]:
		P.READY:
			_remember(0, in_a, false)
			_remember(1, in_b, false)
			s[G.WAIT] -= 1
			if s[G.WAIT] <= 0:
				s[G.PHASE] = P.FIGHT
				told.append(["fight", 0, 0])
			return
		P.PAUSE:
			_remember(0, in_a, false)
			_remember(1, in_b, false)
			for i in 2:
				_drift(i)
				s[at(i, F.T)] += 1
			s[G.WAIT] -= 1
			if s[G.WAIT] <= 0:
				if maxi(s[G.WON_A], s[G.WON_B]) >= ROUNDS:
					s[G.PHASE] = P.OVER
					s[G.LAST] = 3 if s[G.WON_A] == s[G.WON_B] else 1 if s[G.WON_A] > s[G.WON_B] else 2
					told.append(["over", 0, s[G.LAST]])
				else:
					s[G.ROUND] += 1
					_line_up()
			return
		P.OVER:
			return
	_remember(0, in_a, true)
	_remember(1, in_b, true)
	# both decide by the same picture of the fight, so neither seat is better
	var before := s.duplicate()
	_man(0, in_a, before)
	_man(1, in_b, before)
	_keep_apart()
	_blows()
	_judge()


## A press counts in the moment it begins, and is kept a little.
func _remember(i: int, press: int, live: bool) -> void:
	var o := at(i, 0)
	var fresh := press & ~s[o + F.HELD]
	s[o + F.HELD] = press
	if not live:
		s[o + F.WANT] = 0
		return
	var want := SUN if fresh & SUN else GREAT if fresh & GREAT else DODGE if fresh & DODGE else CUT if fresh & CUT else 0
	if want != 0:
		s[o + F.WANT] = want
		s[o + F.WANT_T] = KEEP
	elif s[o + F.WANT] == CUT and s[o + F.ST] == S.BLOW and s[o + F.BLOW] < 2:
		pass                                             # a cut asked for in a cut: the row goes on
	elif s[o + F.WANT_T] > 0:
		s[o + F.WANT_T] -= 1
		if s[o + F.WANT_T] == 0:
			s[o + F.WANT] = 0


func _go(o: int, st: int) -> void:
	s[o + F.ST] = st
	s[o + F.T] = 0


func _drift(i: int) -> void:
	var o := at(i, 0)
	s[o + F.X] = clampi(s[o + F.X] + s[o + F.VX], -EDGE, EDGE)
	s[o + F.VX] = s[o + F.VX] * 7 / 8


func _man(i: int, press: int, before: PackedInt32Array) -> void:
	var o := at(i, 0)
	var other := before[at(1 - i, F.X)]
	var man := DuelMen.at(s[o])
	s[o + F.T] += 1
	if s[o + F.SAFE] > 0:
		s[o + F.SAFE] -= 1
	var t := s[o + F.T]
	match s[o + F.ST]:
		S.STAND, S.WALK, S.BLOCK:
			if other != s[o + F.X]:
				s[o + F.FACE] = 1 if other > s[o + F.X] else -1
			s[o + F.ROW] = 0
			if _begin(o, i, press):
				pass
			elif press & BLOCK:
				s[o + F.VX] = 0
				if s[o + F.ST] != S.BLOCK:
					_go(o, S.BLOCK)
			else:
				var way := (1 if press & RIGHT else 0) - (1 if press & LEFT else 0)
				var pace: int = man.walk
				if way != 0 and way != s[o + F.FACE]:
					pace = pace * 3 / 4                   # backwards is slower
				s[o + F.VX] = way * pace
				if (S.WALK if way != 0 else S.STAND) != s[o + F.ST]:
					_go(o, S.WALK if way != 0 else S.STAND)
			if s[o + F.ST] != S.BLOCK:
				s[o + F.WIND] = mini(FULL, s[o + F.WIND] + WIND_BACK)
			else:
				s[o + F.WIND] = mini(FULL, s[o + F.WIND] + 1)
			s[o + F.X] = clampi(s[o + F.X] + s[o + F.VX], -EDGE, EDGE)
		S.BLOW:
			var b: Array = man.blows[s[o + F.BLOW]]
			var near := absi(other - s[o + F.X])
			# he steps into it, but never through the other man
			s[o + F.VX] = s[o + F.FACE] * int(b[5]) if t > int(b[0]) / 2 and t <= int(b[0]) + int(b[1]) and near > APART + 200 else 0
			s[o + F.X] = clampi(s[o + F.X] + s[o + F.VX], -EDGE, EDGE)
			var over := int(b[0]) + int(b[1])
			if t > over and s[o + F.BLOW] < 2 and s[o + F.WANT] == CUT and s[o + F.WIND] >= int(man.blows[s[o + F.BLOW] + 1][6]):
				_strike(o, i, s[o + F.BLOW] + 1)
			elif t > over + 4 and s[o + F.HIT] == 0 and s[o + F.WANT] == DODGE and s[o + F.WIND] >= DODGE_COST and t < over + 10:
				_begin(o, i, press)                     # a missed cut can be saved, for a price
			elif t >= over + int(b[2]):
				_go(o, S.STAND)
		S.DODGE:
			s[o + F.X] = clampi(s[o + F.X] + (s[o + F.VX] if t <= 18 else s[o + F.VX] / 4), -EDGE, EDGE)
			if t >= DODGE_LEN:
				s[o + F.VX] = 0
				_go(o, S.STAND)
		S.HURT, S.CAUGHT, S.OPEN:
			_drift(i)
			s[o + F.STUN] -= 1
			if s[o + F.STUN] <= 0:
				if s[o + F.ST] == S.OPEN or s[o + F.ROW] >= 3:
					s[o + F.SAFE] = maxi(s[o + F.SAFE], 20)      # nobody is kept down for ever
				s[o + F.VX] = 0
				_go(o, S.BLOCK if s[o + F.ST] == S.CAUGHT and press & BLOCK else S.STAND)
				if s[o + F.ST] == S.BLOCK:
					s[o + F.T] = 100                     # a shield that stayed up is no new shield
		S.DOWN:
			_drift(i)


## The press that is waiting, if he can.
func _begin(o: int, i: int, press: int) -> bool:
	var want := s[o + F.WANT]
	if want == 0:
		return false
	var man := DuelMen.at(s[o])
	match want:
		SUN:
			if s[o + F.HEART] < FULL:
				return false
			s[o + F.HEART] = 0
			_strike(o, i, SUN_BLOW)
		GREAT:
			if s[o + F.WIND] < int(man.blows[GREAT_BLOW][6]):
				return false
			_strike(o, i, GREAT_BLOW)
		CUT:
			if s[o + F.WIND] < int(man.blows[0][6]):
				return false
			_strike(o, i, 0)
		DODGE:
			if s[o + F.WIND] < DODGE_COST:
				return false
			s[o + F.WIND] -= DODGE_COST
			var way := (1 if press & RIGHT else 0) - (1 if press & LEFT else 0)
			s[o + F.VX] = (way if way != 0 else -s[o + F.FACE]) * DODGE_SPEED      # without a word from the pad: back
			s[o + F.WANT] = 0
			_go(o, S.DODGE)
			told.append(["dodge", i, 0])
	return true


func _strike(o: int, i: int, blow: int) -> void:
	s[o + F.WIND] -= int(DuelMen.at(s[o]).blows[blow][6])
	s[o + F.BLOW] = blow
	s[o + F.HIT] = 0
	s[o + F.WANT] = 0
	s[o + F.VX] = 0
	_go(o, S.BLOW)
	told.append(["swing", i, blow])


func _slips(o: int) -> bool:
	return s[o + F.ST] == S.DODGE and s[o + F.T] >= DODGE_SAFE.x and s[o + F.T] <= DODGE_SAFE.y


func _keep_apart() -> void:
	var a := at(0, 0)
	var b := at(1, 0)
	if s[a + F.ST] == S.DODGE or s[b + F.ST] == S.DODGE or s[a + F.ST] == S.DOWN or s[b + F.ST] == S.DOWN:
		return
	var gap := s[b + F.X] - s[a + F.X]
	var short := APART - absi(gap)
	if short <= 0:
		return
	# the same to both; on top of one another the one who faces right goes left
	var dir := signi(gap) if gap != 0 else s[a + F.FACE]
	var half := (short + 1) / 2
	s[a + F.X] -= dir * half
	s[b + F.X] += dir * half
	for o in [a, b]:                                     # against the edge only the other one gives way
		var past := absi(s[o + F.X]) - EDGE
		if past > 0:
			var side := signi(s[o + F.X])
			s[a + F.X] -= side * past
			s[b + F.X] -= side * past


## Does the blow of the man at `o` arrive in this tick?
func _lands(o: int, v: int) -> bool:
	if s[o + F.ST] != S.BLOW or s[o + F.HIT] != 0:
		return false
	var b: Array = DuelMen.at(s[o]).blows[s[o + F.BLOW]]
	var t := s[o + F.T]
	if t <= int(b[0]) or t > int(b[0]) + int(b[1]):
		return false
	var d := (s[v + F.X] - s[o + F.X]) * s[o + F.FACE]
	return d > -200 and d <= int(b[4]) and s[v + F.SAFE] == 0 and s[v + F.ST] != S.DOWN and not _slips(v)


func _blows() -> void:
	var a := at(0, 0)
	var b := at(1, 0)
	var first := _lands(a, b)
	var second := _lands(b, a)
	if first and second:                                 # both at once
		var ka := s[a + F.BLOW]
		var kb := s[b + F.BLOW]
		if (ka >= GREAT_BLOW) == (kb >= GREAT_BLOW):      # steel meets steel
			for o in [a, b]:
				s[o + F.HIT] = 1
				s[o + F.STUN] = 16
				s[o + F.VX] = -s[o + F.FACE] * 70
				_go(o, S.CAUGHT)
			told.append(["clash", 0, 0])
			return
		if ka >= GREAT_BLOW:
			second = false
		else:
			first = false
	if first:
		_land(0, 1)
	if second:
		_land(1, 0)


func _land(i: int, j: int) -> void:
	var o := at(i, 0)
	var v := at(j, 0)
	var man := DuelMen.at(s[o])
	var k := s[o + F.BLOW]
	var b: Array = man.blows[k]
	var push := s[o + F.FACE]
	s[o + F.HIT] = 1
	if s[v + F.ST] == S.BLOCK and s[v + F.FACE] != push and k != GREAT_BLOW:
		if s[v + F.T] <= int(DuelMen.at(s[v]).parry) and k != SUN_BLOW:
			# turned aside: the attacker stands open
			s[o + F.STUN] = 44
			s[o + F.VX] = -push * 60
			s[o + F.ROW] = 0
			_go(o, S.OPEN)
			s[v + F.HEART] = mini(FULL, s[v + F.HEART] + 170)
			s[v + F.WIND] = mini(FULL, s[v + F.WIND] + 120)
			told.append(["parry", j, 0])
			return
		s[v + F.WIND] -= 520 if k == SUN_BLOW else int(b[3]) * 3 / 2 + 20
		s[v + F.HEART] = mini(FULL, s[v + F.HEART] + 25)
		if s[v + F.WIND] <= 0:
			s[v + F.WIND] = 450
			s[v + F.STUN] = 62
			s[v + F.VX] = push * 80
			s[v + F.ROW] = 0
			_go(v, S.OPEN)
			told.append(["worn", j, 0])
			return
		s[v + F.STUN] = 13 if k < 2 else 17
		s[v + F.VX] = push * (60 if k < 2 else 95)
		_go(v, S.CAUGHT)
		told.append(["block", j, k])
		return
	var harm := int(b[3])
	var early := s[v + F.ST] == S.BLOW and s[v + F.HIT] == 0 and s[v + F.T] <= int(DuelMen.at(s[v]).blows[s[v + F.BLOW]][0])
	if early:
		harm = harm * EARLY / 100
	var row := s[v + F.ROW] if s[v + F.ST] in [S.HURT, S.OPEN] else 0
	for n in row:
		harm = harm * NEXT / 100
	harm = mini(harm, s[v + F.HP])
	s[v + F.HP] -= harm
	s[v + F.ROW] = row + 1
	s[o + F.HEART] = mini(FULL, s[o + F.HEART] + harm * 3 / 4)
	s[v + F.HEART] = mini(FULL, s[v + F.HEART] + harm / 2)
	s[v + F.STUN] = [21, 21, 30, 40, 44][k]
	s[v + F.VX] = push * int([45, 45, 150, 170, 190][k])
	_go(v, S.HURT)
	told.append(["early" if early else "hit", j, harm])


func _judge() -> void:
	var a := at(0, 0)
	var b := at(1, 0)
	s[G.CLOCK] -= 1
	var down_a := s[a + F.HP] <= 0
	var down_b := s[b + F.HP] <= 0
	if not down_a and not down_b:
		if s[G.CLOCK] > 0:
			return
		down_a = s[a + F.HP] <= s[b + F.HP]           # time: who has less has lost; the same, and both have
		down_b = s[b + F.HP] <= s[a + F.HP]
		told.append(["time", 0, 0])
	else:
		for o in ([a] if down_a else []) + ([b] if down_b else []):
			_go(o, S.DOWN)
	if down_b:
		s[G.WON_A] += 1
	if down_a:
		s[G.WON_B] += 1
	told.append(["round", 0, 3 if down_a and down_b else 1 if down_b else 2])
	s[G.PHASE] = P.PAUSE
	s[G.WAIT] = PAUSE_TICKS
