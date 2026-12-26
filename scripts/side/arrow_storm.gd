class_name ArrowStorm
extends Node
## Open ground under their bowmen. Flight after flight comes down on whoever
## crosses it: the drum gives a moment's warning, then the shield has to be up.
## Hold BLOCK and he walks on beneath it; between two flights he can run. His men
## go with him, shields over their heads. Label: GAMEPLAY - FICTIONAL.

signal through(hits: int)

const EVERY := 2.7
const WARN := 1.0
const SHELTER := 3.4             ## so near to one of theirs they hold their arrows

var lv: SideLevel
var from := 0.0
var to := 0.0
var by: Node3D
var damage := 8.0
var on := false
var done := false
var hits := 0                    ## arrows he let through
var flights := 0
var _next := 0.8
var _told := false


static func over(level: SideLevel, a: float, b: float) -> ArrowStorm:
	var s := ArrowStorm.new()
	s.lv = level
	s.from = a
	s.to = b
	level.add_child(s)
	return s


func _ready() -> void:
	lv.hero.health_changed.connect(_hurt)


var _hp := 100.0

func _hurt(now: float, _most: float) -> void:
	if on and now < _hp - 0.5:
		hits += 1
	_hp = now


func _physics_process(delta: float) -> void:
	if done or lv.hero == null:
		return
	var h := lv.hero
	var x := h.global_position.x
	if x > to:
		_out()
		return
	on = x > from and h.state != Hero3D.S.DEAD
	if not on or not h.input_enabled:
		return
	if _next < 0.6 and _among_them(x):
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	flights += 1
	Audio.sfx("warn", 0.03, -7.0)
	if not _told or (hits >= 2 and flights % 3 == 0):
		_told = true
		lv.hud.toast("ARROWS!  HOLD BLOCK, and walk on beneath the shield.", 2.6)
	# where he is, and where he will be if he only runs
	var v := maxf(0.0, h.velocity.x)
	for s: float in [-0.6, maxf(1.5, v * 0.55), maxf(3.4, v * 1.1)]:
		var at := x + s
		if at < to + 1.0:
			ArrowRain.on(lv, Vector3(at, lv.ground_at(at, 0.0), 0), null, damage, false, WARN)
	get_tree().create_timer(WARN - 0.42, false).timeout.connect(_cover)


## They do not shoot into their own men: whoever closes with those is safe.
func _among_them(x: float) -> bool:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.state != Foe3D.S.IDLE and absf(f.global_position.x - x) < SHELTER:
			return true
	return false


func _cover() -> void:
	var band: Variant = lv.get("band")
	if not is_instance_valid(band):
		return
	for w: Warrior in band.men:
		if is_instance_valid(w) and w.clash == null and not w.fallen:
			w.cover(randf_range(0.95, 1.25))


func _out() -> void:
	done = true
	on = false
	if flights == 0:
		return
	if hits == 0:
		lv.hud.toast("NOT ONE ARROW GOT THROUGH", 2.6)
		lv.hero.veer = minf(lv.hero.MAX_VEER, lv.hero.veer + 40.0)
		lv.hero.veer_changed.emit(lv.hero.veer, lv.hero.MAX_VEER)
	Audio.sfx("war_cry", 0.0, -7.0)
	through.emit(hits)


## He fell under it: from the start of the open ground.
func again() -> void:
	if done:
		return
	on = false
	hits = 0
	flights = 0
	_next = 0.8
