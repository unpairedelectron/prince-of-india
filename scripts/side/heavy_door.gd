class_name HeavyDoor
extends Node
## A leaf of a fort gate, four and a half metres of timber and iron. Barred, it
## rattles when it is struck. Free, it swings with its own weight, meets the wall
## and comes back a little. Off its hinge, it goes over slowly and then fast.

signal landed                       ## flat on the ground, or home against its stop

const TALL := 4.5
const RATTLE := 38.0                ## how stiffly the bar holds it, 1/s
const DAMP := 9.0
const DRAG := 0.55                  ## what the hinge takes from a swing, 1/s
const GRIND := 0.35                 ## and what it takes whatever the speed, rad/s2

enum M { BARRED, SWING, HAULED, FALL, STILL }

var leaf: Node3D
var mode := M.BARRED
var speed := 0.0                    ## rad/s
var sag := Vector3.ZERO             ## how it hangs after the blows so far
var _home := Vector3.ZERO
var _base := Vector3.ZERO
var _off := 0.0                     ## metres out of its place, along its own face
var _off_v := 0.0
var _twist := 0.0
var _twist_v := 0.0
var _stop := 0.0
var _slide := Vector3.ZERO
var _lie := -1.0
var _creak := 0.0
var _hits := 0
var _side := 1.0                    ## which way the leaf goes from its hinge


static func hang(on: Node3D, right := false) -> HeavyDoor:
	var d := HeavyDoor.new()
	d.name = "Weight"
	d.leaf = on
	d._home = on.position
	d._base = on.rotation
	d._side = -1.0 if right else 1.0
	on.add_child(d)
	return d


## A blow on the barred leaf, in metres a second along its own z.
func jolt(v: float) -> void:
	if mode == M.BARRED:
		_off_v += v
		_twist_v += v * randf_range(0.35, 0.65) * (1.0 if v > 0.0 else -1.0)


## From now on it hangs like this.
func hang_worse(by: Vector3) -> void:
	sag = by


## Free of the bar: it flies open to `to` (against how it hung at first).
func swing(to: float, v: float) -> void:
	mode = M.SWING
	_stop = _base.y + to
	speed = v * signf(to)
	_hits = 0
	Audio.sfx("creak", 0.06, -4.0, 1.25)


## Men have hold of it.
func haul(to: float, delta: float) -> void:
	mode = M.HAULED
	var a := _base.y + to
	speed = (a - leaf.rotation.y) / maxf(delta, 0.001)
	leaf.rotation = Vector3(_base.x, a, _base.z)
	leaf.position = _home


## Torn off: it goes over, `way` -1 to its own back, and slides as it goes.
func topple(v: float, slide := Vector3.ZERO, way := -1.0) -> void:
	mode = M.FALL
	_lie = way
	speed = v
	_slide = slide
	_hits = 0


func _physics_process(delta: float) -> void:
	match mode:
		M.BARRED:
			if absf(_off) + absf(_off_v) + absf(_twist) + absf(_twist_v) > 0.0004 or leaf.rotation != _base + sag:
				_off_v += (-RATTLE * RATTLE * _off - 2.0 * DAMP * _off_v) * delta
				_off += _off_v * delta
				_twist_v += (-RATTLE * RATTLE * _twist - 2.0 * DAMP * _twist_v) * delta
				_twist += _twist_v * delta
				_place()
		M.SWING:
			var d := signf(_stop - _base.y)
			speed = move_toward(speed, 0.0, (GRIND + DRAG * absf(speed)) * delta)
			leaf.rotation.y += speed * delta
			leaf.rotation.x = lerpf(leaf.rotation.x, _base.x, minf(1.0, 6.0 * delta))
			leaf.rotation.z = lerpf(leaf.rotation.z, _base.z, minf(1.0, 6.0 * delta))
			leaf.position = leaf.position.lerp(_home, minf(1.0, 10.0 * delta))
			if (leaf.rotation.y - _stop) * d >= 0.0 and speed * d > 0.0:
				leaf.rotation.y = _stop
				_knock(absf(speed), 1.75)
				speed = -signf(speed) * minf(absf(speed) * 0.2, 0.40)
				if absf(speed) < 0.12:
					_done()
			elif absf(speed) < 0.02:
				if (_stop - leaf.rotation.y) * d > 0.06 and _hits == 0:
					speed = 0.5 * d              # it never hangs half open: the men behind it shove
				else:
					_done()
		M.FALL:
			var a := absf(leaf.rotation.x - _base.x)
			speed += 1.5 * 9.8 / TALL * sin(maxf(a, 0.05)) * delta
			a += speed * delta
			_slide = _slide.move_toward(Vector3.ZERO, 5.0 * delta)
			leaf.position += _slide * delta
			if a >= PI * 0.5 - 0.05:
				a = PI * 0.5 - 0.05
				if speed > 0.0:
					_knock(speed * 1.6, TALL)
					_slide *= 0.3
					speed *= -0.16
				if absf(speed) < 0.14:
					_done()
			leaf.rotation.x = _base.x + a * _lie
			leaf.position.y = lerpf(_home.y, _home.y + 0.16, clampf(a / 1.5, 0.0, 1.0))
		M.HAULED:
			speed = move_toward(speed, 0.0, 6.0 * delta)
			_creak -= delta
			if absf(speed) > 0.10 and _creak <= 0.0:
				_creak = 1.35
				Audio.sfx("creak", 0.05, -5.0, clampf(0.80 + absf(speed) * 0.25, 0.8, 1.2))


func _place() -> void:
	leaf.rotation = _base + sag + Vector3(0, _twist, 0)
	leaf.position = _home + Basis(Vector3.UP, _base.y) * Vector3(0, 0, _off)


## Wood against stone: the harder, the louder; dust along its far edge.
func _knock(v: float, out: float) -> void:
	_hits += 1
	Audio.sfx("heavy", 0.05, clampf(-13.0 + v * 3.5, -16.0, 1.0), 0.72)
	if v > 0.8:
		Audio.sfx("gate", 0.05, clampf(-12.0 + v * 2.5, -14.0, -1.0), 0.85)
	for k in 3 if v > 1.2 else 1:
		var p := Vector3(_side * out * (0.35 + 0.3 * k), 0.05, 0.0) if mode == M.SWING else Vector3(_side * randf_range(0.2, 1.5), out * (0.35 + 0.3 * k), 0.1)
		Combat3D.dust(leaf.global_transform * p, clampf(v * 0.6, 0.5, 2.6))
	if v > 1.0:
		get_tree().call_group("shake_camera", "shake", clampf(v * 1.3, 1.0, 7.0))


func _done() -> void:
	speed = 0.0
	mode = M.STILL
	landed.emit()
