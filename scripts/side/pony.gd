class_name Pony
extends Node3D
## A pack pony of the supply column: grain sacks on a wooden saddle. He stands,
## rears at a fright, and can be led away. He never blocks anybody.

const SCALE := 0.43
const WALK := 1.9

var level: SideLevel
var foot := Vector2.ZERO
var yaw := PI * 0.5              ## the model faces +Z
var _goal := Vector2.INF
var _pace := WALK
var _model: Node3D
var _anim: AnimationPlayer
var _busy := 0.0
var _step: HorseGait


static func tether(lv: SideLevel, at: Vector2, facing := 1.0) -> Pony:
	var p := Pony.new()
	p.level = lv
	p.foot = at
	p.yaw = PI * 0.5 * facing + randf_range(-0.12, 0.12)
	lv.add_child(p)
	return p


func _ready() -> void:
	_model = (load("res://assets/3d/pony/pony.glb") as PackedScene).instantiate()
	_model.scale = Vector3.ONE * SCALE * randf_range(0.95, 1.05)
	add_child(_model)
	PaintedLook.apply(_model)
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).lod_bias = 0.45
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "idle2", "idle_headlow", "walk", "gallop"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_step = HorseGait.onto(_model)
	var vis := VisibleOnScreenEnabler3D.new()
	vis.aabb = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 2.4, 2.8))
	vis.enable_node_path = NodePath("../" + String(_model.name))
	add_child(vis)
	_rest()
	_stand()


func _rest() -> void:
	_anim.play(["idle", "idle_headlow", "idle2"].pick_random(), 0.4, randf_range(0.8, 1.1))
	_anim.seek(randf() * _anim.current_animation_length)


## Up on his hind legs, and quiet again after it.
func shy(after := 0.0) -> void:
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
	if moving():
		return
	_anim.play("rear", 0.12, randf_range(0.85, 1.05))
	_busy = _anim.current_animation_length / 0.95
	Audio.sfx("neigh", 0.1, -9.0)


func go(to: Vector2, pace := WALK) -> void:
	_goal = to
	_pace = pace
	_busy = 0.0


func moving() -> bool:
	return _goal != Vector2.INF


func _stand() -> void:
	global_position = Vector3(foot.x, level.ground_at(foot.x, foot.y), foot.y)
	rotation.y = yaw


func _physics_process(delta: float) -> void:
	if moving():
		var to := _goal - foot
		var step := _pace * delta
		if to.length() <= step:
			foot = _goal
			_goal = Vector2.INF
			_rest()
		else:
			foot += to.normalized() * step
			yaw = lerp_angle(yaw, atan2(to.x, to.y), minf(1.0, 3.5 * delta))
			_step.step(delta, _pace)
	elif _step.weight > 0.0:
		_step.rest(delta * 0.5)
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			_rest()
	_stand()
