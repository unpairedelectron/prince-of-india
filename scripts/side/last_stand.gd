class_name LastStand
extends Node
## Haldighati, after the elephant. Mihtar Khan's drums bring up the Mughal
## reserve and they close in from both sides. Chetak is cut, so Pratap sends him
## out of the press and fights on foot under the royal umbrella, three rounds.
## Then Jhala Man of Sadri takes the umbrella and holds it over his own head:
## TRADITIONAL ACCOUNT. They go for him, and Pratap can be got away.

signal over

const HALF := 8.5                ## how far he may go from the middle
const FROM := 17.5               ## they come from here, out of the picture
const VIEW := 7.5                ## the camera goes this far with him: never under the buttons
const MOST := 7                  ## no more than this on him and his men at once
## [seconds after the one before, who, side]
const ROUNDS := [
	[[0.0, "minion", 1], [0.3, "minion", 1], [0.7, "minion", -1], [0.3, "minion", 1], [0.5, "soldier", 1], [0.4, "minion", -1], [0.6, "minion", 1], [0.4, "minion", -1]],
	[[0.0, "minion", -1], [0.2, "minion", 1], [0.3, "soldier", -1], [0.4, "minion", 1], [0.3, "minion", 1], [0.5, "minion", -1], [0.4, "soldier", 1], [0.3, "minion", 1], [0.4, "minion", -1], [0.3, "soldier", 1]],
	[[0.0, "soldier", 1], [0.3, "minion", 1], [0.2, "minion", -1], [0.4, "soldier", -1], [0.6, "brute", 1], [0.5, "minion", -1], [0.3, "minion", -1], [0.5, "soldier", 1], [0.3, "minion", 1], [0.4, "minion", 1], [0.3, "soldier", -1], [0.3, "minion", 1]],
]

var lv: Haldighati
var horse: Chetak
var hero: Hero3D
var mid := 0.0
var n := 0                       ## the round being fought
var bearer: Warrior              ## who holds the umbrella over Pratap
var jhala: Warrior
var fighting := false
var falls := 0
var sent := 0                    ## for the tests: how many came, and from behind him
var sent_left := 0
var volleys := 0
var _token := 0


static func begin(level: Haldighati, h: Chetak) -> LastStand:
	var s := LastStand.new()
	s.lv = level
	s.horse = h
	s.hero = level.hero
	level.add_child(s)
	return s


func _ready() -> void:
	process_physics_priority = 10              # after he has moved
	_open()


func _open() -> void:
	var band := lv.band
	lv.cinematic(true)
	Audio.play_music("ghati")
	if hero.mount:
		await lv.wait(1.0)                     # watch it go
		horse.target_speed = 0.0
		while absf(horse.speed) > 0.6:
			await get_tree().physics_frame
		horse.dismount(horse.global_position + Vector3(1.1, 0.25, 0))
		lv.hud.set_riding(false)
		Audio.sfx("mount", 0.0, -4.0)
	mid = hero.global_position.x
	hero.rotation.y = PI * 0.5
	lv.hud.toast("Chetak is cut in the leg. Pratap sends him out of the press.", 2.4)
	await lv.wait(0.7)
	horse.trample = false                      # out of the press with him
	horse.obstacles.clear()
	horse.set_dir(-1.0)
	horse.target_speed = 5.2
	# the Khan's men guard the road behind: few against many, here
	for w in lv.khan_men:
		if is_instance_valid(w) and w in band.men:
			band.men.erase(w)
			w.go(Vector2(mid - 32.0 - randf() * 5.0, w.foot.y - 1.0), 4.6)
			band._loose.append(w)
	band.may_help = true
	band.help_every = 2.6                       # they have their own hands full
	band.limit = INF
	band.back = 0.0
	band.following = true
	bearer = Warrior.enlist(lv, "mewar", Vector2(mid - 11.5, -0.95))
	Chhatra.give(bearer._model)
	bearer.go(_by_him(), 4.2)
	await lv.wait(2.0)
	Audio.sfx("nagara", 0.0, -5.0)
	hero.rotation.y = -PI * 0.5
	lv.hud.caption("THE DRUMS", "Mihtar Khan brings up the Mughal reserve, beating his kettledrums\nand crying that Akbar himself has come.", 2.8)
	await lv.wait(4.2)
	hero.rotation.y = -PI * 0.5
	lv.checkpoints.append(Vector3(mid, lv.y(mid) + 0.2, 0))
	lv.cp_pos = lv.checkpoints[lv.checkpoints.size() - 1]
	lv.cam.bounds = Vector2(mid - VIEW, mid + VIEW)
	lv.cinematic(false)
	hero.hp = hero.MAX_HP
	hero.health_changed.emit(hero.hp, hero.MAX_HP)
	lv.hud.objective("The royal umbrella shows them where he is. They come from both sides!")
	fighting = true
	_round(0)


func _by_him() -> Vector2:
	return Vector2(hero.global_position.x - 0.85, -0.85)


func _foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func _round(k: int) -> void:
	n = k
	var men: Array = ROUNDS[k].duplicate()
	for i in mini(falls, 3):                    # each fall, fewer come
		if men.size() > 3:
			men.remove_at(1)
	if not await _fight(men, [0, 5, 3][k], [0, 7, 9][k]):
		return
	var me := _token
	if k + 1 < ROUNDS.size():
		Audio.sfx("nagara", 0.0, -7.0)
		lv.hud.toast(["The drums again. More of them.", "They will not stop coming."][k], 2.4)
		hero.hp = minf(hero.MAX_HP, hero.hp + 30.0)      # a breath
		hero.health_changed.emit(hero.hp, hero.MAX_HP)
		await lv.wait(2.2)
		if me == _token:
			_round(k + 1)
	else:
		_umbrella()


## They come, one after the other, until nobody is left. False: it was broken off.
## Before man number `archers_at` a volley of `arrows` comes down.
func _fight(men: Array, archers_at: int, arrows: int) -> bool:
	_token += 1
	var me := _token
	var i_man := 0
	for m in men:
		i_man += 1
		if arrows > 0 and i_man == archers_at:   # the archers do not care whom they hit
			volleys += 1
			lv._arrow_volley(arrows, 2.2, 17.0)
		await lv.wait(m[0] + 0.25)
		while me == _token and (hero.state == Hero3D.S.DEAD or _foes().size() >= MOST):
			await get_tree().physics_frame
		if me != _token:
			return false
		var x: float = mid + FROM * m[2]
		var f := lv.foe(m[1], x, lv.y(x), -float(m[2]))
		f.state = Foe3D.S.CHASE
		f._cool = 0.25                          # they do not wait to be cut down
		f.speed *= 1.15
		_came(f)
		sent += 1
		if m[2] < 0:
			sent_left += 1
			if sent_left == 1:
				lv.hud.toast("Behind you!", 1.4)
	while me == _token and (not _foes().is_empty() or lv.band.in_fight() > 0 or hero.state == Hero3D.S.DEAD):
		if _foes().is_empty():
			lv.band.settle()
		await get_tree().physics_frame
	return me == _token


## Override: this man has just come.
func _came(_f: Foe3D) -> void:
	pass


func _physics_process(_d: float) -> void:
	if fighting:
		var x := hero.global_position.x
		if absf(x - mid) > HALF:
			hero.global_position.x = clampf(x, mid - HALF, mid + HALF)
		if is_instance_valid(bearer) and not bearer.moving() and absf(bearer.foot.x - _by_him().x) > 0.7:
			bearer.go(_by_him(), 4.6 if absf(bearer.foot.x - _by_him().x) > 1.8 else 2.4)
		elif is_instance_valid(bearer) and not bearer.moving():
			bearer.face(1.0)
	if is_instance_valid(horse) and hero.mount != horse and horse.target_speed > 0.0 and horse.global_position.x < mid - 24.0:
		horse.target_speed = 0.0               # he waits there until he is called
		horse.speed = 0.0


## After a fall: the same round again, with fewer of them.
func restart() -> void:
	falls += 1
	for f in _foes():
		f.queue_free()
	if is_instance_valid(bearer):
		bearer.halt()
		bearer.foot = _by_him()
	_round(n)


## Jhala Man takes the umbrella from over the king's head.
func _umbrella() -> void:
	_token += 1
	fighting = false
	var band := lv.band
	lv.cinematic(true)
	band.may_help = false
	Audio.play_music("farewell")
	Audio.sfx("nagara", 0.0, -4.0)
	var x := hero.global_position.x
	bearer.go(Vector2(x - 0.95, -0.7), 3.0)
	jhala = Warrior.enlist(lv, "jhala", Vector2(x - 11.0, -0.75))
	jhala._model.scale = Vector3.ONE * 1.03
	jhala.rest = "idle"
	jhala.go(Vector2(x - 2.0, -0.55), 4.6)
	band.back = 1.6                             # the others give them room
	lv.close_up = 5.4
	lv.cam.bounds = Vector2(-INF, INF)
	bearer.rest = "idle"
	lv.hud.caption("JHALA MAN OF SADRI", "The drums come nearer on every side. Wherever the umbrella goes,\nthe whole army follows it.", 2.6)
	await lv.wait(0.8)
	hero.rotation.y = PI * 0.5                  # Pratap turns to him
	var t := 0.0
	while jhala.moving() and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	await lv.wait(0.7)
	for c in bearer._model.find_children("Chhatra", "", true, false):
		c.queue_free()
	Chhatra.give(jhala._model, 0.03)
	Audio.sfx("dodge", 0.05, -2.0)
	bearer.go(Vector2(x - 3.4, -1.7), 2.4)
	await lv.wait(0.9)
	lv.hud.caption("HE TAKES THE UMBRELLA", "Under it he will be taken for his king, and the king can live.\nTRADITIONAL ACCOUNT", 3.4)
	await lv.wait(2.4)
	lv.close_up = 0.0
	jhala.rest = "guard"
	jhala.go(Vector2(x + 3.6, -1.25), 4.4)      # past him, and at them
	lv._shown = jhala
	await lv.wait(0.7)
	hero.rotation.y = -PI * 0.5
	Audio.sfx("nagara", 0.0, -5.0)
	lv._hold_the_pass()
	var foe := Warrior.enlist(lv, "sipahi", Vector2(x + 15.0, -1.3), -1.0)
	band._loose.append(foe)
	band._loose.append(jhala)
	band._loose.append(bearer)
	var c := Clash.between(jhala, foe, Vector2(x + 4.6, -1.3), 9)
	c.hold = true
	await lv.wait(3.4)
	lv._shown = null
	over.emit()
