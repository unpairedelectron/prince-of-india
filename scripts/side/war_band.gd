class_name WarBand
extends Node
## The men who march with the hero, and the other fights of the battle.
##   follow():  comrades keep station just behind the lane; archers behind them
##   rival():   a Mughal waiting up the road for one of the comrades
##   pair():    two men already fighting as the hero comes up
## The hero's own opponents stay his: a comrade steps in only when several come
## at once, and then he draws one of them off the lane into a fight of his own.
## Everybody is made when he is needed and removed when he is out of sight.

const AHEAD := 30.0              ## men are made this far up the road
const BEHIND := 26.0             ## and gone this far behind
const STATION := [Vector2(-1.7, -1.35), Vector2(-3.0, -2.1), Vector2(-0.5, -2.35), Vector2(-4.1, -2.9), Vector2(-5.1, -2.2),
	Vector2(-6.0, -1.5), Vector2(-6.7, -2.8), Vector2(-7.6, -2.1)]
const HELP_EVERY := 5.0

var level: SideLevel
var men: Array[Warrior] = []     ## who marches with him
var following := false
var may_help := true             ## may draw a man off the hero
var back := 0.0                  ## they stand this much farther from the lane
var limit := INF                 ## they go no farther than this along the lane
var narrow := Vector2(INF, INF)  ## between these x the rocks leave no room behind the lane
var helped := 0
var _rivals: Array = []          ## [x, z, model, Warrior or null, done]
var _pairs: Array = []           ## [x, z, enemy, blows, spawned, Clash or null]
var _help_t := 2.0
var _bow_t := 1.0
var _loose: Array[Warrior] = []  ## winners and others not marching, to be cleared


func recruit(model: String, at: Vector2) -> Warrior:
	var w := Warrior.enlist(level, model, at)
	men.append(w)
	return w


func rival(x: float, z := -1.9, model := "paidal") -> void:
	_rivals.append([x, z, model, null, false])


func pair(x: float, z: float, enemy := "paidal", blows := 5) -> void:
	_pairs.append([x, z, enemy, blows, false, null])


## After a death: the comrades are back at his side and the road ahead is as it was.
func regroup(x: float) -> void:
	for r in _rivals:
		if r[0] > x - 4.0 and not is_instance_valid(r[3]):
			r[4] = false
			r[3] = null
	for p in _pairs:
		if p[0] > x - 4.0 and not is_instance_valid(p[5]):
			p[4] = false
	if following:
		for i in men.size():
			var w := men[i]
			if is_instance_valid(w) and w.clash == null:
				w.halt()
				w.foot = _spot(i, x)
	_help_t = 4.0


func in_fight() -> int:
	var n := 0
	for w in men:
		if is_instance_valid(w) and w.clash:
			n += 1
	return n


func _spot(i: int, hx: float) -> Vector2:
	var s: Vector2 = STATION[i % STATION.size()]
	var x := hx + s.x
	if x > limit + s.x * 0.45:
		x = limit + s.x * 0.45
	return Vector2(x, _room(x, s.y - back))


## In the rocks they squeeze in close behind the lane.
func _room(x: float, z: float) -> float:
	return maxf(z, -1.15 if absf(z) < 2.2 else -1.5) if x > narrow.x and x < narrow.y else z


func _physics_process(delta: float) -> void:
	var hero := level.hero
	if hero == null:
		return
	var hx: float = hero.mount.global_position.x if hero.mount else hero.global_position.x
	_stage_pairs(hx)
	_stage_rivals(hx)
	men = men.filter(func(w): return is_instance_valid(w) and not w.fallen)
	if following and hero.state != Hero3D.S.DEAD:
		_march(hx)
		_shoot(delta, hx)
		if may_help:
			_help(delta, hx)
	for w in _loose:
		if is_instance_valid(w) and (hx - w.foot.x > BEHIND or w.foot.x - hx > AHEAD + 16.0):
			w.queue_free()
	_loose = _loose.filter(func(w): return is_instance_valid(w))


func _march(hx: float) -> void:
	var close := _enemy_near(hx, 13.0)
	for i in men.size():
		var w := men[i]
		if w.clash or w._holding > 0.0 or w._laid:
			continue
		var to := _spot(i, hx)
		if w.foot.x < hx - 16.0:       # left behind: he catches up out of sight
			w.foot = Vector2(hx - 12.5, to.y)
		var off := to - w.foot
		w.rest = "guard" if close or w.foot.x > limit - 8.0 else "idle"
		if w.moving() or absf(off.x) > 0.9 or absf(off.y) > 0.5:
			if off.length() < 0.12:
				w.halt()
				w.face(1.0)
			else:
				w.go(to, 6.2 if absf(off.x) > 5.0 else (4.4 if absf(off.x) > 1.6 else Warrior.WALK))
		else:
			w.face(1.0)


func _enemy_near(hx: float, d: float) -> bool:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - hx) < d:
			return true
	return false


# ------------------------------------------------------------------ the archers

func _shoot(delta: float, hx: float) -> void:
	_bow_t -= delta
	if _bow_t > 0.0 or not may_help:
		return
	var best: Foe3D = null
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		var d := f.global_position.x - hx
		# never the man he is fighting: only those still coming
		if f.alive() and f.archetype not in ["captain", "brute"] and d > 4.0 and d < 17.0 and (best == null or f.ranged or d > best.global_position.x - hx):
			best = f
	if best == null:
		return
	for w in men:
		if w.archer and w._holding <= 0.0 and not w.moving():
			_bow_t = 2.4
			w.loose_at(best)
			return


# ------------------------------------------------------------------ the other fights

func _nearest_free(x: float) -> Warrior:
	var best: Warrior = null
	for w in men:
		if w.free_to_fight() and (best == null or absf(w.foot.x - x) < absf(best.foot.x - x)):
			best = w
	return best


func _stage_rivals(hx: float) -> void:
	for r in _rivals:
		if r[4]:
			continue
		if r[3] == null:
			if r[0] - hx < AHEAD and r[0] - hx > -4.0 and following:
				r[3] = Warrior.enlist(level, r[2], Vector2(r[0], _room(r[0], r[1])), -1.0)
			continue
		var w: Warrior = r[3]
		if not is_instance_valid(w):
			r[4] = true
			continue
		if w.clash or w.foot.x - hx > 10.0:
			continue
		var c := _nearest_free(w.foot.x)
		if c:
			r[4] = true
			var x := clampf((c.foot.x + w.foot.x) * 0.5, c.foot.x + 0.7, hx + 5.0)
			_loose.append(w)
			Clash.between(c, w, Vector2(x, _room(x, r[1])), randi_range(4, 6))


## Several at once are on the hero: a comrade takes one of them on.
func _help(delta: float, hx: float) -> void:
	_help_t -= delta
	if _help_t > 0.0 or level.hero.mount:
		return
	var near: Array[Foe3D] = []
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - hx) < 8.0:
			near.append(f)
	if near.size() < 3:
		return
	near.sort_custom(func(p, q): return absf(p.global_position.x - hx) < absf(q.global_position.x - hx))
	for i in range(near.size() - 1, 0, -1):
		var f := near[i]
		if f.ranged or f.archetype not in ["minion", "soldier"] or f.state != Foe3D.S.CHASE or absf(f.global_position.x - hx) < 2.6:
			continue
		var c := _nearest_free(f.global_position.x)
		if c == null:
			return
		_help_t = HELP_EVERY
		helped += 1
		var w := Warrior.enlist(level, "paidal" if f.archetype == "minion" else "sipahi", Vector2(f.global_position.x, f.global_position.z), signf(hx - f.global_position.x))
		w._model.scale = f._model.scale
		w.play(f._anim.current_animation)
		w._anim.seek(f._anim.current_animation_position, true)
		f.remove_from_group("foe3d")
		f.queue_free()
		_loose.append(w)
		var x := w.foot.x + (0.7 if w.foot.x > hx else -0.7)
		Clash.between(c, w, Vector2(x, _room(x, -1.9)), randi_range(3, 5))
		return


func _stage_pairs(hx: float) -> void:
	for p in _pairs:
		if not p[4]:
			if p[0] - hx < AHEAD and p[0] - hx > -4.0:
				p[4] = true
				var m := Warrior.enlist(level, "mewar", Vector2(p[0] - 0.7, p[1]), 1.0, false)
				var e := Warrior.enlist(level, p[2], Vector2(p[0] + 0.7, p[1]), -1.0, false)
				_loose.append(m)
				_loose.append(e)
				var c := Clash.between(m, e, Vector2(p[0], p[1]), p[3])
				c.hold = true
				c.over.connect(_won)
				p[5] = c
				return                 # one pair a frame: no hitch
		elif is_instance_valid(p[5]) and (p[5] as Clash).hold and p[0] - hx < 7.0:
			(p[5] as Clash).hold = false       # decided as he comes up


## The winner of a fight by the road salutes, then goes on up the pass.
func _won(w: Warrior) -> void:
	if w == null:
		return
	await get_tree().create_timer(0.7, false).timeout
	if not is_instance_valid(w):
		return
	w.hail(1.2)
	await get_tree().create_timer(1.4, false).timeout
	if is_instance_valid(w):
		w.go(w.foot + Vector2(40.0, 0.0), 5.0)
