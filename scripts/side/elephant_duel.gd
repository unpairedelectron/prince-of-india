class_name ElephantDuel
extends Node
## Pratap on Chetak against the war elephant of Man Singh. TRADITIONAL ACCOUNT:
## the ballads of Mewar, retold by Tod, say that Chetak set his hooves on the
## elephant's brow, that the spear killed the driver and that Man Singh lived;
## some historians doubt that the two ever met.
## Chetak gallops in again and again. When the trunk goes up, the shield does
## too: a lash caught on its steel boss costs the animal more than him. When the
## elephant trumpets, its brow is open: JUMP, then ATTACK. The first spear stops
## in the howdah, the second finds the driver. Nothing helps him but his own
## hands, and after a fall it stands there as strong as at the beginning.

signal won

enum { RIDE, BACK, PERCH, OVER }

const PASSES := ["sweep", "open", "sweep", "sweep", "open"]    ## a missed "open" comes round again
const PACE := 9.0
const RUN_UP := 12.0

var lv: SideLevel
var horse: Chetak
var hero: Hero3D
var ele: Elephant
var spear: Bhala
var state := RIDE
const LASH := 18.0              ## what the trunk costs him
const BOSS := 10.0              ## what it costs the elephant to strike his shield,
const HOOVES := 50.0            ## to have Chetak on its brow,
const SPEAR := 60.0             ## and the first spear

var passes := 0                 ## how often he has ridden at it
var blocked := 0
var ups := 0                    ## times his spear went home from up there
var shaken := 0                 ## times he was up there and did not throw
var missed := 0
var thrown := false
var _swung := false
var _open := false
var _asked := false
var _told := -99999


static func begin(level: SideLevel, h: Chetak, e: Elephant) -> ElephantDuel:
	var d := ElephantDuel.new()
	d.lv = level
	d.horse = h
	d.hero = level.hero
	d.ele = e
	level.add_child(d)
	return d


func _ready() -> void:
	spear = Bhala.give(hero)
	hero.instead_of_cut = _on_attack
	horse.instead_of_jump = _on_jump
	ele.blow.connect(_on_blow)
	horse.can_rein = false
	horse.target_speed = PACE
	lv.hud.show_boss(ele)


## Its strength goes down, but only the last spear ends it.
func _cost(v: float) -> void:
	ele.hp = maxf(8.0, ele.hp - v)


func plan() -> String:
	return PASSES[passes % PASSES.size()]


func gap() -> float:
	return ele.brow().x - horse.global_position.x


func _physics_process(_d: float) -> void:
	if hero.state == Hero3D.S.DEAD or state == PERCH or state == OVER:
		return
	if state == BACK:
		if horse._shy <= 0.0 and is_nan(horse._back_to) and ele.clip == "":
			state = RIDE
			passes += 1
			_swung = false
			_open = false
			_asked = false
			if not is_instance_valid(spear):
				spear = Bhala.give(hero)          # another from the quiver at his saddle
			horse.target_speed = PACE
		elif horse._shy <= 0.0 and is_nan(horse._back_to):
			horse.target_speed = 0.0                 # it is not ready for him yet
		return
	var g := gap()
	if plan() == "sweep":
		if not _swung and g < PACE * Elephant.BLOW_AT + 3.2:
			_swung = true
			ele.act("sweep")
			lv.hud.prompt("RAISE SHIELD!")
		elif g < 2.4:
			_turn_back()
		return
	if not _swung and g < 17.0:
		_swung = true
		ele.act("trumpet")
	if not _open and g < 9.5:
		_open = true
		Engine.time_scale = 0.38
		lv.hud.prompt("JUMP!  Onto its brow")
		Audio.sfx("neigh", 0.05, -4.0)
	# On Easy he has seen enough after two misses, and goes up unasked, as over the stakes.
	if g < 4.8 and (_asked or missed >= 2 and Game.settings.get("difficulty", "normal") == "easy"):
		_perch()
	elif g < 3.6:
		missed += 1
		_turn_back()
		lv.hud.toast("Chetak shies away. Tap JUMP as he closes in.", 2.6)


func _turn_back() -> void:
	state = BACK
	Engine.time_scale = 1.0
	lv.hud.prompt("")
	horse.refuse(RUN_UP)


func _on_jump() -> void:
	if state == RIDE and _open:
		_asked = true
		lv.hud.prompt("")
	elif state == RIDE and plan() == "sweep":
		_hint("Not now: its trunk is up. Raise the shield.")


func _on_attack() -> void:
	if state == PERCH:
		thrown = true
	elif state != OVER:
		_hint("Too far to throw. Chetak must reach its brow.")


func _hint(t: String) -> void:
	if Time.get_ticks_msec() - _told > 5000:
		_told = Time.get_ticks_msec()
		lv.hud.toast(t, 2.2)


## The trunk lashes out at the height of a rider.
func _on_blow() -> void:
	if state != RIDE or hero.state == Hero3D.S.DEAD:
		return
	lv.hud.prompt("")
	if gap() < 5.4:
		var r := hero.take_hit({"damage": LASH, "dir": Vector3(-1, 0, 0), "weight": 1.5, "shake": 1.5})
		Combat3D.rumble(6.0, 70)
		if r == "blocked" or r == "parried":
			blocked += 1
			_cost(BOSS)
			Combat3D.sparks(hero.global_position + Vector3(0.5, 1.5, 0), Vector3(-1, 0.4, 0), 26, true)
			lv.hud.toast("The trunk breaks on his shield", 1.6)
		if hero.state == Hero3D.S.DEAD:
			horse.target_speed = 0.0
			return
	_turn_back()


# ------------------------------------------------------------------ on its brow

## Chetak goes up on his hind legs and sets his hooves on the elephant's head.
func _perch() -> void:
	state = PERCH
	thrown = false
	horse.held = true
	horse.speed = 0.0
	horse.velocity = Vector3.ZERO
	Engine.time_scale = 0.6
	Audio.sfx("horse_jump", 0.0, 0.0)
	horse._anim.play("gallop_jump", 0.12, 0.75)
	horse._anim.seek(0.2, true)
	ele.act("struck", 0.12)
	var from := horse.global_position
	var to := Vector3(ele.x - 2.56 - 0.60, lv.ground_at(ele.x - 3.5, 0.0) + 0.34, 0)      # hooves on the lowered brow
	var tw := create_tween()
	tw.tween_method(func(k: float):
		horse.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.35, 0)
		horse._model.rotation.x = -deg_to_rad(16.0) * smoothstep(0.0, 0.8, k), 0.0, 1.0, 0.36)
	await tw.finished
	horse._anim.speed_scale = 0.0
	ele.hold(true)
	Combat3D.impact(ele.brow(), Vector3(-1, 0.3, 0))
	Combat3D.dust(ele.brow(), 1.2)
	_cost(HOOVES)
	Audio.sfx("heavy", 0.0, 1.0)
	Audio.sfx("hoof_land", 0.0, 2.0)
	Combat3D.rumble(9.0, 90)
	Engine.time_scale = 0.3
	hero._buf = ""                       # an early tap does not throw it blindly
	var last := ups >= 1
	spear.lift(ele.driver_at() if last else _howdah_at())
	lv.hud.prompt("ATTACK!  Throw the spear")
	thrown = false
	for i in 190:                        # about three seconds: these frames are not slowed down
		if thrown:
			break
		spear.mark = ele.driver_at() if last else _howdah_at()
		await get_tree().physics_frame
	lv.hud.prompt("")
	if hero.state == Hero3D.S.DEAD:
		return
	if thrown and last:
		await _throw()
	elif thrown:
		await _first_spear()
	else:
		await _shaken_off()


## The boards of the howdah, under Man Singh's hand.
func _howdah_at() -> Vector3:
	return ele.driver_at() + Vector3(1.15, 0.25, 0.25)


## Man Singh ducks, the spear stands in the wood, and the elephant throws them off.
func _first_spear() -> void:
	ups += 1
	var at := _howdah_at()
	ele.duck(true)
	Engine.time_scale = 0.4
	var mine := spear
	mine.fling(at, 0.2, func():
		Combat3D.impact(at, Vector3(1, 0.2, 0))
		Combat3D.sparks(at, Vector3(-1, 0.6, 0), 16)
		Audio.sfx("spike", 0.05, 0.0)
		Combat3D.rumble(5.0, 60)
		_cost(SPEAR))
	await lv.wait(0.42)
	Engine.time_scale = 1.0
	if is_instance_valid(mine):
		mine.put_away()
	hero._ride.spear = 0.0
	ele.duck(false)
	ele.hold(false)
	Audio.sfx("trumpet", 0.05, 1.0)
	await _come_down(2.2, 0.5)
	lv.hud.toast("The spear stands in the howdah. Once more, for the driver!", 2.8)
	_turn_back()


func _come_down(back: float, secs: float) -> void:
	var from := horse.global_position
	var to := Vector3(from.x - back, lv.ground_at(from.x - back, 0.0) + 0.02, 0)
	var tilt := horse._model.rotation.x
	horse._anim.speed_scale = 1.0
	var tw := create_tween()
	tw.tween_method(func(k: float):
		horse.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.25, 0)
		horse._model.rotation.x = tilt * (1.0 - smoothstep(0.1, 0.95, k)), 0.0, 1.0, secs)
	await tw.finished
	horse._model.rotation.x = 0.0
	horse.held = false
	Combat3D.dust(horse.global_position + Vector3(0.6, 0.05, 0), 1.4)
	Audio.sfx("hoof_land", 0.05, -2.0)


func _shaken_off() -> void:
	Engine.time_scale = 1.0
	spear.lower()
	ele.hold(false)
	Audio.sfx("trumpet", 0.05, 0.0)
	await _come_down(2.2, 0.5)
	missed += 1
	shaken += 1
	lv.hud.toast("It throws him off. Tap ATTACK while he is up there.", 2.6)
	_turn_back()


func _throw() -> void:
	state = OVER
	ups += 1
	var at := ele.driver_at()
	ele.duck(true)                        # Man Singh sees it coming
	Engine.time_scale = 0.4
	spear.fling(at, 0.2, func():
		Combat3D.impact(at, Vector3(1, 0.2, 0))
		Audio.sfx("spike", 0.05, 0.0)
		Combat3D.rumble(5.0, 60)
		ele.hp = 0.0
		ele.driver_falls())
	await lv.wait(0.42)
	Engine.time_scale = 1.0
	if is_instance_valid(spear):
		spear.put_away()
	ele.hold(false)
	Audio.sfx("trumpet", 0.03, 2.0)
	await _come_down(1.6, 0.42)
	# its head goes up, and a tusk finds Chetak's leg
	horse.wounded = true
	horse.target_speed = 0.0
	horse.hurt(0.0)
	Combat3D.sparks(horse.global_position + Vector3(0.7, 0.7, 0), Vector3(-1, 0.6, 0), 14)
	Audio.sfx("neigh", 0.0, 0.0)
	lv.hud.toast("CHETAK IS WOUNDED", 2.2)
	hero.instead_of_cut = Callable()
	horse.instead_of_jump = Callable()
	won.emit()


## After a fall: everything as it was before the first pass, the elephant's strength too.
func restart() -> void:
	Engine.time_scale = 1.0
	lv.hud.prompt("")
	state = RIDE
	passes = 0
	blocked = 0
	missed = 0
	shaken = 0
	ups = 0
	ele.hp = ele.max_hp
	ele.duck(false)
	lv.hud.show_boss(ele)
	if not is_instance_valid(spear) or spear.flying:
		spear = Bhala.give(hero)
	_swung = false
	_open = false
	_asked = false
	thrown = false
	horse.held = false
	horse._model.rotation.x = 0.0
	horse.target_speed = PACE
	hero._ride.spear = 1.0


func _exit_tree() -> void:
	if is_instance_valid(hero):
		hero.instead_of_cut = Callable()
	if is_instance_valid(horse):
		horse.instead_of_jump = Callable()
