class_name CameraRig3D
extends Node3D
## Third-person orbit camera: follows the hero, yaw/pitch from mouse or a drag
## on the right half of the screen, spring arm so walls never block the view,
## eases back behind the hero while moving.

var target: Hero3D
var yaw := 0.0
var pitch := -0.32
var distance := 4.4
var _arm: SpringArm3D
var cam: Camera3D
var _drag_index := -1
var _drag_last := Vector2.ZERO
var _idle := 0.0


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.collision_mask = 1
	_arm.margin = 0.2
	add_child(_arm)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 400.0
	_arm.add_child(cam)
	cam.make_current()


func _unhandled_input(e: InputEvent) -> void:
	var vs := get_viewport().get_visible_rect().size
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_turn(e.relative)
	elif e is InputEventScreenTouch:
		if e.pressed and e.position.x > vs.x * 0.45 and _drag_index == -1:
			_drag_index = e.index
			_drag_last = e.position
		elif not e.pressed and e.index == _drag_index:
			_drag_index = -1
	elif e is InputEventScreenDrag and e.index == _drag_index:
		_turn(e.position - _drag_last)
		_drag_last = e.position


func _turn(rel: Vector2) -> void:
	yaw -= rel.x * 0.006
	pitch = clampf(pitch - rel.y * 0.004, -1.1, 0.25)
	_idle = 0.0


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	_idle += delta
	# ease behind the hero when running and the player is not steering the camera
	var hv := Vector2(target.velocity.x, target.velocity.z)
	if _idle > 1.2 and hv.length() > 3.0:
		yaw = lerp_angle(yaw, target.rotation.y, minf(1.0, 1.2 * delta))
	global_position = global_position.lerp(target.global_position + Vector3(0, 1.55, 0), minf(1.0, 10.0 * delta))
	rotation = Vector3(pitch, yaw, 0)
	target.cam_yaw = yaw
