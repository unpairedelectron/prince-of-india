class_name ArenaRank
extends RefCounted
## How strong somebody is, reckoned from whom he beat: Glicko-2 (Mark Glickman,
## public domain). r: strength, d: how unsure that is, v: how much he varies.
## The ranks and their order are GAMEPLAY - FICTIONAL.

const NEW := {"r": 1500.0, "d": 350.0, "v": 0.06}
const TAU_ := 0.5
const SCALE := 173.7178
const RANKS := ["Sipahi", "Sowar", "Naik", "Jamadar", "Sardar", "Rawat"]
const STEP := 70                 ## strength between one step and the next
const BOTTOM := 1080


## `score`: 1 won, 0 lost, 0.5 nobody. Returns the new {r, d, v}.
static func after(me: Dictionary, other: Dictionary, score: float) -> Dictionary:
	return after_all(me, [[other, score]])


static func after_all(me: Dictionary, games: Array) -> Dictionary:
	var mu: float = (me.r - 1500.0) / SCALE
	var phi: float = me.d / SCALE
	var vol: float = me.v
	var inv := 0.0
	var sum := 0.0
	for g in games:
		var mj: float = (g[0].r - 1500.0) / SCALE
		var pj: float = g[0].d / SCALE
		var gj := 1.0 / sqrt(1.0 + 3.0 * pj * pj / (PI * PI))
		var e := 1.0 / (1.0 + exp(-gj * (mu - mj)))
		inv += gj * gj * e * (1.0 - e)
		sum += gj * (g[1] - e)
	var v := 1.0 / inv
	var delta := v * sum
	var a := log(vol * vol)
	var f := func(x: float) -> float:
		var ex := exp(x)
		return ex * (delta * delta - phi * phi - v - ex) / (2.0 * pow(phi * phi + v + ex, 2.0)) - (x - a) / (TAU_ * TAU_)
	var lo := a
	var hi: float
	if delta * delta > phi * phi + v:
		hi = log(delta * delta - phi * phi - v)
	else:
		var k := 1
		while f.call(a - k * TAU_) < 0.0 and k < 100:
			k += 1
		hi = a - k * TAU_
	var fl: float = f.call(lo)
	var fh: float = f.call(hi)
	for i in 100:
		if absf(hi - lo) <= 0.000001:
			break
		var c := lo + (lo - hi) * fl / (fh - fl)
		var fc: float = f.call(c)
		if fc * fh <= 0.0:
			lo = hi
			fl = fh
		else:
			fl *= 0.5
		hi = c
		fh = fc
	var vol2 := exp(lo * 0.5)
	var star := sqrt(phi * phi + vol2 * vol2)
	var phi2 := 1.0 / sqrt(1.0 / (star * star) + 1.0 / v)
	return {"r": clampf(1500.0 + SCALE * (mu + phi2 * phi2 * sum), 100.0, 4000.0), "d": clampf(SCALE * phi2, 45.0, 350.0), "v": vol2}


static func step_of(strength: int) -> int:
	return clampi(floori((strength - BOTTOM) / float(STEP)), 0, RANKS.size() * 3 - 1)


## "Naik II": within a rank I is the lowest.
static func words(strength: int) -> String:
	var s := step_of(strength)
	return "%s %s" % [RANKS[s / 3], ["I", "II", "III"][s % 3]]
