class_name WarBand
extends Node
## The men who march with the hero, and the other fights of the battle.
##   follow():  comrades keep station just behind the lane; archers behind them
##   command(): their leader; he walks in front and is first into a fight
##   rival():   a Mughal waiting up the road for one of the comrades
##   pair():    two men already fighting as the hero comes up
## The man nearest the hero is his; his comrades take on the others, each in a
## fight of his own beside the lane. In a duel they stand back (may_help).
## Everybody is made when he is needed and removed when he is out of sight.

const AHEAD := 30.0              ## men are made this far up the road
const BEHIND := 26.0             ## and gone this far behind
const STATION := [Vector2(-1.7, -1.35), Vector2(-3.0, -2.1), Vector2(-0.5, -2.35), Vector2(-4.1, -2.9), Vector2(-5.1, -2.2),
	Vector2(-6.0, -1.5), Vector2(-6.7, -2.8), Vector2(-7.6, -2.1)]
const HELP_EVERY := 0.55         ## they do not all start forward at the same instant
const SEEK := 13.0               ## how far up the road they see a man coming for them
const LEAD := Vector2(1.7, -1.5) ## the commander walks in front

var level: SideLevel
var men: Array[Warrior] = []     ## who marches with him
var leader: Warrior              ## their commander: first into every fight
var following := false
var may_help := true             ## may draw a man off the hero
var back := 0.0                  ## they stand this much farther from the lane
var ahead := 0.0                 ## and this much farther along it (they lead the way)
var limit := INF                 ## they go no farther than this along the lane
var edge := -INF                 ## nor back beyond this (a gorge, a shut gate)
var narrow := Vector2(INF, INF)  ## between these x the rocks leave no room behind the lane
var surge := 0.0                 ## seconds for which they run on ahead of him
var helped := 0
var help_every := HELP_EVERY      ## longer when they have their own hands full
var _rivals: Array = []          ## [x, z, model, Warrior or null, done]
var _pairs: Array = []           ## [x, z, enemy, blows, spawned, Clash or null]
var _help_t := 2.0
var _eager := 0.0                ## after the war cry, for this long
var _bow_t := 1.0
var _depth := 0
var _loose: Array[Warrior] = []  ## winners and others not marching, to be cleared


func recruit(model: String, at: Vector2) -> Warrior:
	var w := Warrior.enlist(level, model, at)
	men.append(w)
	return w


## Our commander. He is one of the men, but goes ahead of them.
func command(model: String, at: Vector2) -> Warrior:
	leader = recruit(model, at)
	leader._model.scale = Vector3.ONE * 1.04
	return leader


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


## The war cry: swords go up, and for a while they do not wait to be asked.
func charge(seconds := 7.0) -> void:
	_eager = seconds
	_help_t = minf(_help_t, 0.45)
	_bow_t = minf(_bow_t, 0.7)
	for w in men:
		if is_instance_valid(w) and w.free_to_fight() and w != leader and not w.moving() and w._holding <= 0.0:
			w.hail(0.9)


## Ground has been taken: swords up, and forward.
func press_on(seconds: float) -> void:
	surge = seconds
	_eager = maxf(_eager, seconds)
	for w in men:
		if is_instance_valid(w) and w.free_to_fight() and w != leader and not w.moving() and w._holding <= 0.0:
			w.hail(0.8)


func in_fight() -> int:
	var n := 0
	for w in men:
		if is_instance_valid(w) and w.clash:
			n += 1
	return n


## Nobody is left for him to fight: what is still going on at the side ends soon.
func settle() -> void:
	for w in men:
		if is_instance_valid(w) and w.clash != null:
			w.clash.beats = mini(w.clash.beats, 1)
			w.clash.hold = false


func _spot(i: int, hx: float) -> Vector2:
	var s: Vector2 = LEAD if men[i] == leader and may_help else STATION[i % STATION.size()]
	var x := hx + s.x + ahead + (3.4 if surge > 0.0 and may_help else 0.0)
	if x > limit + s.x * 0.45:
		x = limit + s.x * 0.45
	if x < edge:
		x = edge + (i % STATION.size()) * 0.7
	x = level.firm(x)
	return Vector2(x, _room(x, s.y - back))


## In the rocks they squeeze in close behind the lane.
func _room(x: float, z: float) -> float:
	return maxf(z, -1.15 if absf(z) < 2.2 else -1.5) if x > narrow.x and x < narrow.y else z


func _ready() -> void:
	add_to_group("war_band")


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
			w.foot = Vector2(maxf(hx - 12.5, edge), to.y)
		var off := to - w.foot
		w.rest = "guard" if close or w.foot.x > limit - 8.0 else "idle"
		if w.moving() or absf(off.x) > 0.9 or absf(off.y) > 0.5:
			if off.length() < 0.12:
				w.halt()
				w.face(1.0)
			else:
				var far := absf(off.x)
				var pace := 6.2 if far > 5.0 else (5.2 if far > 1.6 else Warrior.WALK)
				if w == leader and off.x > 0.8:          # he will not be found behind
					pace = 7.4 if far > 1.6 else 6.0
				w.go(to, pace)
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
		if f.alive() and f.is_physics_processing() and not f.watching and f.archetype not in ["captain", "brute"] and d > 4.0 and d < 17.0 and (best == null or f.ranged or d > best.global_position.x - hx):
			best = f
	if best == null:
		return
	for w in men:
		if w.archer and w._holding <= 0.0 and not w.moving():
			_bow_t = 2.4 if _eager <= 0.0 else 1.3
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
			var x := level.firm(clampf((c.foot.x + w.foot.x) * 0.5, c.foot.x + 0.7, hx + 5.0), 2.1)
			_loose.append(w)
			Clash.between(c, w, Vector2(x, _room(x, r[1])), randi_range(4, 6))


## A battle, not a duel: the nearest man is the hero's, and his comrades go for
## the rest as soon as they come. The commander goes first and does not take long
## over it. Nobody takes a man the hero has already struck, nor a brute.
func _help(delta: float, hx: float) -> void:
	_help_t -= delta
	_eager -= delta
	surge -= delta
	if _help_t > 0.0 or level.hero.mount:
		return
	_help_t = 0.25
	var near: Array[Foe3D] = []
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.is_physics_processing() and not f.watching and f.global_position.x - hx < SEEK and hx - f.global_position.x < 9.0:
			near.append(f)
	if near.size() < 2:
		return
	near.sort_custom(func(p, q): return absf(p.global_position.x - hx) < absf(q.global_position.x - hx))
	near.pop_front()
	var c := leader if is_instance_valid(leader) and leader in men and leader.free_to_fight() and leader._holding <= 0.0 else null
	for f in near:
		if f.ranged or f.archetype not in ["minion", "soldier"] or f.state not in [Foe3D.S.CHASE, Foe3D.S.IDLE] or not is_nan(f.errand) \
				or f.hp < f.max_hp or absf(f.global_position.x - hx) < 2.0:
			continue
		if c == null:
			c = _nearest_free(f.global_position.x)
		if c == null:
			return
		_help_t = help_every if _eager <= 0.0 else 0.15
		_take_on(c, f, hx)
		return


## He leaves the hero's lane for a fight beside it.
func _take_on(c: Warrior, f: Foe3D, hx: float) -> void:
	helped += 1
	var small := f.archetype == "minion"
	var w := Warrior.enlist(level, "paidal" if small else "sipahi", Vector2(f.global_position.x, f.global_position.z), signf(hx - f.global_position.x))
	w._model.scale = f._model.scale
	w.hp = f.hp
	w.play(f._anim.current_animation)
	w._anim.seek(f._anim.current_animation_position, true)
	f.remove_from_group("foe3d")
	f.queue_free()
	_loose.append(w)
	# they meet part of the way, each pair at its own depth
	_depth = (_depth + 1) % 3
	var x := clampf(lerpf(c.foot.x, w.foot.x, 0.55), minf(c.foot.x, w.foot.x) + 0.7, maxf(c.foot.x, w.foot.x) - 0.7) if absf(c.foot.x - w.foot.x) > 1.6 else w.foot.x + 0.7 * signf(w.foot.x - c.foot.x + 0.01)
	for o in men:                    # not on top of the fight next to it
		if o != c and is_instance_valid(o) and o.clash and absf(o.clash.where.x - x) < 1.9:
			x = o.clash.where.x + 2.1 * signf(x - o.clash.where.x + 0.01)
	x = level.firm(minf(x, limit), 2.0)
	var blows := randi_range(0, 1) if small else randi_range(2, 3)
	if c != leader:
		blows = randi_range(2, 4) if small else randi_range(4, 6)
	Clash.between(c, w, Vector2(x, _room(x, -1.45 - _depth * 0.55)), blows)


## The hero's own blade reaches into a fight beside him: whoever is losing it
## there does not get up.
func cut_by(hero: Hero3D, reach: float, dmg: float, heavy: bool) -> bool:
	var best := before(hero, reach + 0.3)
	if best == null:
		return false
	strike(best, hero, dmg, heavy)
	return true


## The nearest enemy so far before the hero who is in a fight beside him.
func before(hero: Hero3D, reach: float) -> Warrior:
	var best: Warrior = null
	var ahead := signf(hero.forward().x)
	for w in _loose:
		if not is_instance_valid(w) or w.side == "mewar" or w.fallen or w.clash == null or w.clash._phase == Clash.B.MEET or w.foot.y < -2.8:
			continue
		var d: float = (w.foot.x - hero.global_position.x) * ahead
		if d > 0.1 and d < reach and (best == null or d < (best.foot.x - hero.global_position.x) * ahead):
			best = w
	return best


func strike(w: Warrior, hero: Hero3D, dmg: float, heavy: bool) -> void:
	if not w.fallen and w.clash:
		w.clash.struck(w, dmg, heavy, signf(hero.forward().x))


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
