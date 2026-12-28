class_name ArenaMan
extends Node3D
## One of the two in the arena, as he is seen. He decides nothing: every frame he
## takes his place and his pose from the duel (DuelCore), so that a moment played
## again after late news simply looks like the moment it is.

const C := preload("res://scripts/arena/duel_core.gd")
## clip, the moment in it when the steel arrives, where it is broken off
const BLOWS := [["slash", 0.18, 0.72], ["backcut", 0.16, 0.70], ["cleave", 0.37, 1.0], ["cleave", 0.37, 1.15], ["slash", 0.18, 0.86]]

var core: DuelCore
var who := 0                     ## which of the two
var id := "pratap"
var other: ArenaMan
var dhal: ShieldHold
var living: LivingBody
var _model: Node3D
var _anim: AnimationPlayer
var _blade := {}
var _trail: SwordTrail3D
var _key := ""                   ## which pose he is in; a new one is blended into
var _slip := 0.0                 ## how far he is drawn from where he is: runs out after late news
var _x := 0.0
var _turn := 0.0


func _init(c: DuelCore, seat: int, man: String) -> void:
	core = c
	who = seat
	id = man


func _ready() -> void:
	_model = (load("res://assets/3d/cast/%s.glb" % id) as PackedScene).instantiate()
	_model.rotation.y = PI
	_model.scale = Vector3.ONE * 0.93
	add_child(_model)
	if id == "pratap":
		Robes.dress(_model, "blue")
		# he stands here with his first sword and shield, whatever he has won in the story
		for spare in ["tegha", "shamshir", "tabar", "gurz", "gilt", "steel"]:
			for mi in _model.find_children("pratap_%s_*" % spare, "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
	for mi in _model.find_children("*_rideskirt_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = false
	_anim = _model.find_child("AnimationPlayer", true, false)
	living = LivingBody.give(_model, self)
	for a in ["idle", "walk", "guard"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	dhal = ShieldHold.give(_model)
	PaintedLook.apply(_model)
	_blade = Combat3D.blade_of(_model)
	if not _blade.is_empty():
		_trail = SwordTrail3D.new()
		_trail.source = func(): return Combat3D.blade_world(_blade)
		add_child(_trail)
	_x = at()
	_turn = -PI * 0.5 * of(C.F.FACE)
	rotation.y = _turn
	show_now(0.0, 0.0)


func of(f: int) -> int:
	return core.of(who, f)


func at() -> float:
	return of(C.F.X) / 1000.0


func light() -> String:
	return Element.OF.get(id, "gale")


## The duel has been taken back and played again: glide to the new place, no jump.
func corrected() -> void:
	_slip = clampf(_x - at(), -1.5, 1.5)


## `part`: how much of the next tick has gone by already.
func show_now(delta: float, part: float) -> void:
	_slip *= exp(-14.0 * delta)
	_x = at() + of(C.F.VX) / 1000.0 * part + _slip
	position = Vector3(_x, 0.0, 0.0)
	_turn = lerp_angle(_turn, -PI * 0.5 * of(C.F.FACE), 1.0 - exp(-18.0 * delta))
	rotation.y = _turn
	var st := of(C.F.ST)
	var t := of(C.F.T) + part
	if dhal and dhal.raised != (st in [C.S.BLOCK, C.S.CAUGHT]):
		dhal.raise(st in [C.S.BLOCK, C.S.CAUGHT])
	var cutting := false
	match st:
		C.S.STAND, C.S.BLOCK:
			_loop("guard", 1.0)
		C.S.WALK:
			var fwd: bool = signi(of(C.F.VX)) == of(C.F.FACE)
			_loop("walk", (1.75 if fwd else -1.4) * absf(of(C.F.VX)) / 42.0)
		C.S.BLOW:
			var k := of(C.F.BLOW)
			var b: Array = DuelMen.at(of(C.F.WHO)).blows[k]
			var pose: Array = BLOWS[k]
			var up := float(b[0])
			var end := float(b[0] + b[1] + b[2])
			# the arm draws back slowly and comes down fast
			var p: float = pose[1] * (0.62 * minf(1.0, t / maxf(1.0, up - 5.0)) + 0.38 * clampf((t - up + 5.0) / 6.0, 0.0, 1.0)) if t < up + 1.0 \
					else lerpf(pose[1], pose[2], (t - up - 1.0) / maxf(1.0, end - up - 1.0))
			_hold(pose[0], p, "blow%d" % k)
			cutting = t > up - 4.0 and t < up + b[1] + 4.0
		C.S.DODGE:
			_hold("roll", minf(1.0, t / 27.0) * _long("roll"), "dodge")
		C.S.HURT:
			var all := maxf(1.0, of(C.F.T) + of(C.F.STUN))
			_hold("hithead" if of(C.F.BLOW) >= 0 and all > 26.0 else "hit", t / all * _long("hit") * 0.95, "hurt%d" % of(C.F.ROW))
		C.S.CAUGHT:
			var all := maxf(1.0, of(C.F.T) + of(C.F.STUN))
			_hold("block", clampf(t / all, 0.0, 1.0) * _long("block"), "caught")
		C.S.OPEN:
			var all := maxf(1.0, of(C.F.T) + of(C.F.STUN))
			_hold("hithead", sqrt(clampf(t / all, 0.0, 1.0)) * _long("hithead") * 0.9, "open")
		C.S.DOWN:
			_hold("fall", minf(0.2 + t / 50.0, _long("fall") - 0.02), "down")
	if _trail:
		_trail.on = cutting
		_trail.plain = "red" if of(C.F.BLOW) == C.GREAT_BLOW else "steel"
		_trail.take_up(light() if of(C.F.BLOW) == C.SUN_BLOW and st == C.S.BLOW else "")


func _long(clip: String) -> float:
	return _anim.get_animation(clip).length


func _loop(clip: String, speed: float) -> void:
	if _key != clip:
		_key = clip
		_anim.play(clip, 0.14, speed)
	elif not is_equal_approx(_anim.get_playing_speed(), speed):
		_anim.play(clip, -1, speed)


func _hold(clip: String, sec: float, key: String) -> void:
	# a new blow after the same blow is a new pose
	if _key != key or _anim.current_animation != clip or sec < _anim.current_animation_position - 0.3:
		_key = key
		_anim.play(clip, 0.06, 0.0)
	_anim.seek(clampf(sec, 0.0, _long(clip) - 0.001), true)


func _clip_now() -> String:
	return _anim.current_animation


func hand() -> Vector3:
	return Combat3D.blade_world(_blade)[1] if not _blade.is_empty() else global_position + Vector3(0, 1.4, 0)


func chest() -> Vector3:
	return global_position + Vector3(0, 1.25, 0.15)
