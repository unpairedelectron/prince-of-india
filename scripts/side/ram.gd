class_name Ram
extends Node3D
## The battering ram and the four men who work it. They roll it along beside the
## hero, swing it round to face the gate, and beat on the doors with it.

signal struck                    ## the iron head has met the doors

const PLACES := [Vector2(-1.55, 0.9), Vector2(1.55, 0.9), Vector2(-1.55, -0.7), Vector2(1.55, -0.7)]
const PACE := 2.3
const REACH := 1.45              ## how far the log swings past its rest

var level: SideLevel
var crew: Array[Warrior] = []
var rolling := false
var at_gate := false
var beating := false
var every := 4.2                 ## seconds between blows
var _log: MeshInstance3D
var _t := 0.0
var _hit := false


static func build(lv: SideLevel, at: Vector2) -> Ram:
	var r := Ram.new()
	r.level = lv
	r.add_child(FortKit.single("ram"))
	r._log = FortKit.single("ram_log")
	r.add_child(r._log)
	r.rotation.y = -PI * 0.5       # its head toward +x
	r.position = Vector3(at.x, 0, at.y)
	lv.add_child(r)
	for i in 4:
		var w := Warrior.enlist(lv, "mewar", at)
		w.posed = true
		if not w._blade.is_empty():       # both hands on the ram
			(w._blade.mesh as MeshInstance3D).visible = false
		r.crew.append(w)
	r._place()
	return r


func _place() -> void:
	for i in crew.size():
		var w := crew[i]
		if not is_instance_valid(w):
			continue
		var p := global_transform * Vector3(PLACES[i].x, 0, PLACES[i].y + _log.position.z * 0.3)
		w.foot = Vector2(p.x, p.z)
		w.yaw = -rotation.y / (PI * 0.5)      # they look where the ram looks


## Rolls toward x at walking pace; false once it is there.
func roll(to_x: float, delta: float) -> bool:
	var gap := to_x - position.x
	rolling = gap > 0.05
	if rolling:
		position.x += minf(gap, PACE * delta)
	return rolling


## Swings round to face the gate, then starts to beat on it.
func turn_to(at: Vector2) -> void:
	at_gate = true
	rolling = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "rotation:y", 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "position", Vector3(at.x, 0, at.y), 2.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	rolling = false
	_t = every - 1.2
	beating = true


## The last blow carries it, and them, through the doorway.
func burst_through(depth: float) -> void:
	beating = false
	rolling = true
	var tw := create_tween()
	tw.tween_property(self, "position:z", position.z - depth, depth / 4.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_log, "position:z", 0.0, 0.8)


func _physics_process(delta: float) -> void:
	if beating:
		_t += delta
		var k := fmod(_t, every)
		var draw := every - 1.1       # drawn back slowly, let go, and a jolt home
		var z := 0.0
		if k < 0.5:
			z = lerpf(-REACH, 0.0, smoothstep(0.0, 0.5, k))
		elif k > draw:
			var q := (k - draw) / 1.1
			z = lerpf(0.0, 1.0, smoothstep(0.0, 0.72, q)) if q < 0.72 else lerpf(1.0, -REACH, pow((q - 0.72) / 0.28, 1.6))
		if _t > 1.0 and k < 0.5 and not _hit:
			_hit = true
			struck.emit()
		elif k > 0.6:
			_hit = false
		_log.position.z = z
	for w in crew:
		if is_instance_valid(w):
			w.pose("push", 1.25 if rolling else 0.0)
	_place()


func dismiss() -> void:
	for w in crew:
		if is_instance_valid(w):
			w.queue_free()
	crew.clear()
	queue_free()
