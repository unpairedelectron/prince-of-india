class_name SpearRide
extends Node
## Amar Singh and the commander of the imperial van ride at each other. Mewar's
## tradition gives the day to one throw of his spear; how it went in truth no
## source agrees on (documentation/HISTORICAL_REFERENCES.md). Here the first
## spear breaks the shield, the second puts the man out of the saddle.
## ATTACK throws as he comes, BLOCK takes his cut as he passes.

signal down(x: float)

const PACE := 8.6
const HIS := 9.6
const FAR := 44.0                ## he comes from this far ahead
const LAST := 6                  ## by then his horse has had enough

var lv: SideLevel
var horse: Chetak
var hero: Hero3D
var foe: Rider
var spear: Bhala
var model := ""
var coat := "black"
var dress := Callable()          ## puts the commander's own colours on the man in the saddle
var passes := 0
var hits := 0
var thrown := 0
var over := false
var _near := false
var _flew := false
var _met := false
var _cutting := false
var _wait := 0.0


static func begin(level: SideLevel, h: Chetak, who: String, clothes: Callable) -> SpearRide:
	var s := SpearRide.new()
	s.lv = level
	s.horse = h
	s.hero = level.hero
	s.model = who
	s.dress = clothes
	level.add_child(s)
	return s


func _ready() -> void:
	foe = Rider.saddle(lv, model, horse.global_position.x + 40.0, -1.0, coat)
	if dress.is_valid():
		dress.call(foe._man)
	horse.can_rein = false
	set_physics_process(false)
	spear = Bhala.give(hero)


## At each other.
func go() -> void:
	hero.instead_of_cut = _on_attack
	horse.target_speed = PACE
	set_physics_process(true)
	_ride()


func gap() -> float:
	return foe.x - horse.global_position.x


## Another spear in his hand, and the man comes on again.
func _ride() -> void:
	passes += 1
	_near = false
	_flew = false
	_met = false
	_cutting = false
	if not is_instance_valid(spear):
		spear = Bhala.give(hero)
	foe.x = horse.global_position.x + FAR
	foe.charge(-1.0, HIS)
	foe.speed = HIS
	Audio.sfx("neigh", 0.08, -8.0)


func _physics_process(delta: float) -> void:
	if over or not is_instance_valid(foe):
		return
	if hero.state == Hero3D.S.DEAD:
		horse.target_speed = 0.0
		_calm()
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_ride()
		return
	var g := gap()
	if not _near and g < 17.0:
		_near = true
		spear.lift(_mark())
		lv.hud.prompt("ATTACK!  Throw the spear")
		Engine.time_scale = 0.42 if passes < 3 else 0.6
	if _near and not _flew and is_instance_valid(spear):
		spear.mark = _mark()
	if not _cutting and g < 5.2:
		_cutting = true
		_calm()
		if not _flew and is_instance_valid(spear):
			spear.lower()
		foe.cut()
		if not _flew:
			lv.hud.prompt("RAISE SHIELD!")
	if not _met and g < 0.9:
		_met = true
		_pass()
	if g < -16.0:
		foe.rein()
		foe.speed = 0.0
		if passes >= LAST:                       # the horse under him is done
			_fall()
			return
		_wait = 0.7


func _mark() -> Vector3:
	return foe._man.global_position + Vector3(0, 1.25, 0)


func _calm() -> void:
	if not lv.get_tree().paused:
		Engine.time_scale = 1.0
	lv.hud.prompt("")


func _on_attack() -> void:
	if over or _flew or not _near or _cutting or not is_instance_valid(spear):
		return
	_flew = true
	thrown += 1
	lv.hud.prompt("")
	var secs := clampf(gap() / 46.0, 0.10, 0.34)
	var at := _mark() + Vector3(-foe.speed * secs, 0.0, 0.0)
	var s := spear
	spear = null
	s.fling(at, secs, _lands.bind(s, at))


func _lands(s: Bhala, at: Vector3) -> void:
	if not is_instance_valid(foe) or over:
		return
	hits += 1
	Engine.time_scale = 1.0
	Combat3D.sparks(at, Vector3(-1, 0.6, 0), 34, true)
	Combat3D.impact(at, Vector3(1, 0.2, 0))
	Combat3D.hitstop(0.13)
	lv.cam.shake(6.0)
	if is_instance_valid(s):
		s.put_away()
	if hits >= 2:
		Audio.sfx("spike", 0.05, 0.0)
		_fall()
		return
	Audio.sfx("guard_break", 0.05, 0.0)
	Combat3D.splinters(at, Vector3(1, 0.6, 0.3))
	for m in foe._man.find_children("*_LeftForeArm", "MeshInstance3D", true, false):
		(m as Node3D).visible = false
	_met = true                                   # his arm is numb: no cut this time
	lv.hud.toast("HIS SHIELD IS BROKEN. A rider hands up another spear.", 2.6)


## Side by side for a moment: his sword, if the spear has not stopped him.
func _pass() -> void:
	if hero.state == Hero3D.S.DEAD:
		return
	lv.hud.prompt("")
	var r := hero.take_hit({"damage": 15.0, "dir": Vector3(-1, 0, 0), "weight": 1.3})
	if r == "blocked" or r == "parried":
		Combat3D.sparks(hero.global_position + Vector3(0.5, 1.5, 0), Vector3(-1, 0.4, 0), 26, true)
		lv.hud.toast("The shield holds. He turns and comes again.", 1.8)
	else:
		lv.hud.toast("He turns and comes again. Throw as he comes!", 2.0)


func _fall() -> void:
	over = true
	_calm()
	hero.instead_of_cut = Callable()
	if is_instance_valid(spear):
		spear.put_away()
	horse.target_speed = 0.0
	if gap() < 0.0:                                # behind: he has ridden round
		foe.x = horse.global_position.x + 9.0
	down.emit(foe.x)


## After a fall of his own: from the first pass.
func restart() -> void:
	_calm()
	hits = 0
	passes = 0
	thrown = 0
	_wait = 0.0
	for m in foe._man.find_children("*_LeftForeArm", "MeshInstance3D", true, false):
		(m as Node3D).visible = String(m.name).contains("_steel_")
	horse.target_speed = PACE
	if hero._ride:
		hero._ride.cast = 0.0
	hero.instead_of_cut = _on_attack
	_ride()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(hero):
		hero.instead_of_cut = Callable()
