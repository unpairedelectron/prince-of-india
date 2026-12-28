class_name GroundHold
extends GroundTaken
## A piece of the field that is still theirs. Their standard stands on it; while
## the hero stands by it, it comes down and his own goes up. They come back for
## it, and with one of them beside him it goes slower, but it never goes back.
## Label: GAMEPLAY - FICTIONAL.

signal taken

const NEAR := 5.0                ## so close he must stand
const SECONDS := 8.0
const GREEN := Vector2(0.30, 0.70)   ## how far it has gone when they come back for it

var lv: SideLevel
var x := 0.0
var k := 0.0                     ## 0 theirs, 1 ours
var waves: Array = []            ## what comes back for it, and then once more
var done := false
var by_it := false
var came: Array[Foe3D] = []
var _sent := 0
var _top := 0.0
var _turned := false
var _placed := false
var _wall: StaticBody3D          ## he does not leave it to them: only he feels it


static func at(level: SideLevel, where: float, z: float, back: Array) -> GroundHold:
	var g := GroundHold.new()
	g.lv = level
	g.x = where
	g.waves = back
	level.add_child(g)
	g.add_to_group("ground_hold")
	g.global_position = Vector3(where, level.ground_at(where, z) - 0.05, z)
	g._make()
	g.visible = true
	g.scale = Vector3.ONE * 1.35
	SideLevel.turn_flag(g._mat, 0.0)
	g._top = g._cloth.position.y
	g._stay()
	return g


## He goes no farther than the ground he is to take.
func _stay() -> void:
	_wall = StaticBody3D.new()
	_wall.collision_layer = 1 << 9
	_wall.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.4, 12, 6)
	cs.shape = sh
	_wall.add_child(cs)
	lv.add_child(_wall)
	_wall.global_position = Vector3(x + NEAR - 0.4, lv.ground_at(x, 0.0) + 5.0, 0)


func _physics_process(delta: float) -> void:
	if done or lv.hero == null:
		return
	var h := lv.hero
	if not _placed:                  # begun beyond it: a test shortcut, or the game taken up again
		_placed = true
		h.collision_mask |= 1 << 9
		if h.global_position.x > x + NEAR or lv.duel != null:
			_leave_it()
			return
	var was := by_it
	by_it = h.state != Hero3D.S.DEAD and h.input_enabled and absf(h.global_position.x - x) < NEAR
	if by_it and not was:
		lv.hud.prompt("HOLD THE GROUND")
	elif was and not by_it:
		lv.hud.prompt("")
	if not by_it:
		return
	var pressed := false
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.state != Foe3D.S.IDLE and absf(f.global_position.x - h.global_position.x) < 3.2:
			pressed = true
	k = minf(1.0, k + delta / SECONDS * (0.35 if pressed else 1.0))
	while _sent < waves.size() and k > GREEN[_sent]:
		_send(waves[_sent])
		_sent += 1
	# down the pole with theirs, and up with his
	_cloth.position.y = _top - 2.3 * (1.0 - absf(k * 2.0 - 1.0))
	if k >= 0.5 and not _turned:
		_turned = true
		SideLevel.turn_flag(_mat, 1.0)
		Audio.sfx("nagara", 0.0, -8.0)
	if k >= 1.0:
		_ours()


func _leave_it() -> void:
	done = true
	_wall.queue_free()
	_cloth.position.y = _top
	SideLevel.turn_flag(_mat, 1.0)


func _send(who: Array) -> void:
	lv.hud.toast("THEY WANT IT BACK", 1.8)
	Audio.sfx("warn", 0.02, -5.0)
	came = came.filter(func(f): return is_instance_valid(f) and f.alive())
	for i in who.size():
		var fx := x + 14.0 + i * 1.5
		var f := lv.foe(who[i], fx, lv.ground_at(fx, 0.0))
		f.state = Foe3D.S.CHASE
		came.append(f)


func _ours() -> void:
	done = true
	_wall.queue_free()
	by_it = false
	lv.hud.prompt("")
	Combat3D.dust(global_position + Vector3(0, 0.1, 0.1), 1.3)
	Combat3D.rumble(3.0, 40)
	Audio.sfx("victory", 0.0, -9.0)
	lv.voices.say("men_ground", null, 2)
	for w: Warrior in lv.get("band").men:
		if is_instance_valid(w) and w.free_to_fight() and absf(w.foot.x - x) < 9.0:
			w.hail(1.2)
	lv.ground_ours(self)
	taken.emit()


## He fell: whatever was not yet won has to be won again, all of it.
func again() -> void:
	by_it = false
	for f in came:
		if is_instance_valid(f):
			f.queue_free()
	came.clear()
	if done:
		return
	k = 0.0
	_sent = 0
	_turned = false
	_cloth.position.y = _top
	SideLevel.turn_flag(_mat, 0.0)
