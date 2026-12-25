class_name RoofChase
extends Node3D
## GAMEPLAY - FICTIONAL. The court is lost, and a man with a torch goes up over
## the roofs: if the city cannot be held it is to burn. Pratap runs after him.
##   from house to house: JUMP
##   washing that the man has set alight: ATTACK, and it comes down
##   an awning at the height of his chest: DODGE, and he rolls beneath it
##   sentries on the roofs: one cut each
## There are straw shelters on five of the roofs. The man needs a moment for each,
## and has it only if Pratap is far behind. Nobody can lose him: when he is well
## ahead he looks back and waits.

signal over

const ROOFS := [["roof_14", 477.0, 9.0], ["roof_8", 490.3, 9.3], ["roof_14", 503.7, 8.8], ["roof_10", 518.1, 9.2], ["roof_14", 532.6, 9.6], ["roof_8", 546.0, 9.2],
	["roof_10", 557.5, 8.6], ["roof_14", 571.9, 9.0], ["roof_14", 588.5, 9.4], ["roof_10", 603.0, 9.8], ["roof_8", 614.4, 9.4], ["roof_14", 628.0, 8.9],
	["roof_10", 642.5, 9.3], ["roof_14", 656.9, 8.8], ["roof_8", 670.5, 9.2], ["roof_14", 684.0, 8.6]]
const START := 473.0
const END := 688.6                ## the last edge: beyond it there is only the lake
const STRAW := [506.0, 535.0, 574.0, 630.0, 659.5]
const WASHING := [500.4, 528.8, 568.6, 603.4, 653.4]
const LOW := [517.8, 558.2, 591.0, 642.6]
const GUARDS := [546.6, 585.0, 625.0, 670.8]
const REST := [473.0, 527.0, 566.5, 623.0]        ## where he goes on after a fall
const LEAD := 6.4                 ## with less than this the man has no time to stop
const STOPS := 1.3                ## how long it takes to light one
const HALF := 1.16                ## half as long as a low awning
const BACK := -2.3                ## the man keeps to the back of the roofs

var lv: Udaipur
var man: Warrior
var going := false
var burning := 0
var done := false
var falls := 0
var cleared := {"wash": 0, "low": 0}
var hurts := {"wash": 0, "low": 0}
var _kit: FortKit
var _wood: Scenery
var _wash := {}                   ## x -> [line, flames]
var _awn := {}                    ## x -> its cloth
var _passed := {}
var _tried := {}
var _torch: Node3D
var _stop := 0.0
var _at_straw := 0.0
var _cornered := 0.0
var _guard_set := {}


static func plan(level: Udaipur) -> RoofChase:
	var r := RoofChase.new()
	r.name = "RoofChase"
	r.lv = level
	level.chase = r
	level.add_child(r)
	return r


# ------------------------------------------------------------------ the roofs (built with the level, out of sight)

func _ready() -> void:
	seed(1572)
	_kit = FortKit.new()
	add_child(_kit)
	_wood = Scenery.new()
	add_child(_wood)
	_wood.leaf_tint = lv.scenery.leaf_tint
	for r in ROOFS:
		_kit.put(r[0], Vector3(r[1], r[2], 0))
	var kinds := ["house_b", "house_a", "house_c"]
	var x := 446.0
	var i := 0
	while x < 682.0:
		var k: String = kinds[(i * 2 + i / 4) % 3]
		var w: float = {"house_a": 9.0, "house_b": 7.4, "house_c": 11.0}[k]
		if i % 7 == 4:
			_kit.put("baradari", Vector3(x + 5.5, 5.6, -11.5))
			w = 11.0
		elif i % 5 == 3:
			_kit.put("kiosk", Vector3(x + 2.4, 6.2, -9.5), 0.0, Vector3.ONE * 1.1)
			w = 4.8
		else:
			_kit.put(k, Vector3(x + w * 0.5, [4.2, 2.4, 5.0, 3.2][i % 4], -9.0 - (i % 3) * 2.2))
		x += w + [1.0, 4.4, 0.6, 2.6, 5.2][i % 5]
		i += 1
	x = 450.0
	while x < 690.0:
		_kit.put(kinds[i % 3], Vector3(x, [1.2, -0.4, 2.2][i % 3], -25.0 - (i % 2) * 6.0))
		x += [16.0, 13.0, 23.0][i % 3]
		i += 1
	for n in ROOFS.size() - 1:                       # the lanes: a tree here, a banner's pole there
		var gap: float = Udaipur.FIRM[Udaipur.FIRM.size() - ROOFS.size() + n].y + 1.2
		if n % 3 == 1:
			_wood.add("neem%d" % (n % 2), Vector3(gap, 4.4, -7.4), Vector3.ONE * randf_range(0.95, 1.1), randf() * TAU)
	for p in [["pots", 479.6, -4.1], ["cot", 474.6, -4.1], ["line", 480.6, -4.4], ["pots", 488.4, -4.1], ["cot", 491.8, -4.2], ["pots", 509.4, -4.0], ["cot", 520.8, -4.2], ["pots", 514.6, -4.1],
			["pots", 538.4, -4.1], ["line", 545.0, -4.4], ["pots", 548.6, -4.1], ["cot", 554.4, -4.2], ["pots", 561.2, -4.1], ["pots", 577.4, -4.0], ["line", 585.6, -4.4], ["pots", 594.4, -4.1],
			["cot", 600.2, -4.2], ["pots", 606.8, -4.1], ["line", 613.8, -4.4], ["pots", 622.6, -4.0], ["cot", 639.4, -4.2], ["pots", 646.2, -4.1], ["pots", 663.0, -4.1], ["line", 670.4, -4.4], ["cot", 680.0, -4.2], ["pots", 686.8, -4.0]]:
		_kit.put(p[0], Vector3(p[1], lv.y(p[1]), p[2]), randf_range(-0.25, 0.25))
	for s in STRAW:
		_kit.put("lean", Vector3(s, lv.y(s) + 0.05, -4.0), 0.0, Vector3(0.62, 0.70, 0.56))
	for w in WASHING:
		_hang(w)
	for a in LOW:
		_stretch(a)
	_wood.flush()
	_kit.flush()
	lv._flags.append(lv.banner(Vector3(682.6, 8.6, -4.6), Color("22402c"), 4.6, Color(0.86, 0.78, 0.58)))
	for f in [[491.6, -2.8], [606.0, -2.8]]:
		var fl := Pigeons.new()
		add_child(fl)
		fl.position = Vector3(f[0], lv.y(f[0]), f[1])
	randomize()


## Washing, hung aslant over the way.
func _hang(at: float) -> void:
	if _wash.has(at):
		(_wash[at][0] as Node3D).queue_free()
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(at, lv.y(at), 0.05)
	n.rotation.y = 1.0
	var line := FortKit.single("line")
	line.scale = Vector3(0.62, 0.88, 1.0)
	n.add_child(line)
	var flames: Array[Node3D] = []
	for k in 4:
		var f := FortKit.flame(0.8 + 0.25 * (k % 2))
		n.add_child(f)
		f.position = Vector3(-1.1 + k * 0.72, 0.75 + 0.3 * (k % 2), 0.12)
		f.visible = false
		flames.append(f)
	_wash[at] = [n, flames]


## A low awning, for the shade: a man can creep in under it.
func _stretch(at: float) -> void:
	if _awn.has(at):
		((_awn[at] as Node3D).get_parent() as Node3D).queue_free()
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(at, lv.y(at), 0.2)
	n.scale = Vector3(0.28, 0.46, 0.62)
	n.add_child(FortKit.single("frame"))
	var c := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.9, 4.8)
	pm.subdivide_width = 20
	pm.subdivide_depth = 12
	c.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/awning.gdshader")
	if LOW.find(at) % 2 == 1:
		m.set_shader_parameter("color_a", Color(0.07, 0.12, 0.33))
	c.material_override = m
	c.position.z = -0.8
	c.custom_aabb = AABB(Vector3(-4.5, -0.5, -3), Vector3(9, 4, 6))
	n.add_child(c)
	_awn[at] = c


# ------------------------------------------------------------------ the chase

## The screen is black when this is called.
func open() -> void:
	var hero := lv.hero
	hero.revive(Vector3(START, lv.y(START) + 0.05, 0))
	hero.rotation.y = -PI * 0.5
	lv.cp_pos = hero.global_position
	lv._safe = START
	man = Warrior.enlist(lv, "paidal", Vector2(START + 7.0, BACK), 1.0, true)
	if not man._blade.is_empty():
		(man._blade.mesh as Node3D).visible = false
	_torch = Node3D.new()
	add_child(_torch)
	var stick := FortKit.single("torch")
	stick.scale = Vector3(0.8, 0.30, 0.8)
	_torch.add_child(stick)
	var f := FortKit.flame(0.55)
	f.position.y = 0.66
	_torch.add_child(f)
	var g := Kumbhalgarh._glow(2.2, Color(1.0, 0.46, 0.14), 0.3)
	g.position.y = 0.9
	_torch.add_child(g)
	_hold_torch()
	_guards(START)
	lv.cam._x = START + 3.0


func go() -> void:
	going = true
	man.go(Vector2(END, BACK), 5.0)
	_say()


func _say() -> void:
	lv.hud.objective("Stop the man with the torch.  Fires: %d of %d" % [burning, STRAW.size()])


func _guards(from: float) -> void:
	for x in GUARDS:
		if x > from and not _guard_set.has(x):
			_guard_set[x] = true
			lv.foe_later("minion", x, lv.y(x))


func _hold_torch() -> void:
	if not is_instance_valid(man) or not is_instance_valid(_torch) or done:
		return
	if man._blade.is_empty():
		_torch.global_position = man.global_position + Vector3(0.3, 1.1, 0.2)
	else:
		_torch.global_position = Combat3D.blade_world(man._blade)[0]
	_torch.rotation.z = -0.25 * man.yaw


func _physics_process(delta: float) -> void:
	if man == null or lv.hero == null:
		return
	_hold_torch()
	if not going:
		return
	var hero := lv.hero
	var hx := hero.global_position.x
	if hero.state != Hero3D.S.DEAD and not lv._wet:
		_meet(hx)
		for r: float in REST:                        # (only firm ground, and only forward)
			if hx > r and lv.cp_pos.x < r:
				lv.cp_pos = Vector3(r, lv.y(r) + 0.05, 0)
	_flee(hx, delta)


## What the man does: he runs, and lights what he has time to light.
func _flee(hx: float, delta: float) -> void:
	var fx := man.foot.x
	var lead := fx - hx
	for w: float in WASHING:
		if fx > w and not _tried.has(w):
			_tried[w] = true
			for f in _wash[w][1]:
				f.visible = true
			Audio.sfx("dummy", 0.1, -9.0)
	if _stop > 0.0:
		_stop -= delta
		if lead < 2.6:                                # too close: he leaves it
			_stop = 0.0
			_on()
			lv.hud.toast("He has no time for that one!", 1.4)
		elif _stop <= 0.0:
			_burn(_at_straw)
			_on()
		return
	for s: float in STRAW:
		if fx > s and not _tried.has(s):
			_tried[s] = true
			if lead > LEAD:
				_at_straw = s
				_stop = STOPS
				man.halt()
				man.yaw = 0.0
				return
			lv.hud.toast("He has no time for that one!", 1.4)
	if man.moving():
		# always in sight, never quite in reach
		man._pace = 5.9 if lead < 4.2 else (5.15 if lead < 9.0 else (4.4 if lead < 13.0 else 1.6))
		if lead >= 16.0:
			man.halt()
			man.face(-1.0)
	elif fx < END - 0.1:
		if lead < 13.0:
			_on()
	elif _cornered == 0.0:
		_at_bay()


func _on() -> void:
	man.face(1.0)
	man.go(Vector2(END, BACK), 5.0)


func _burn(s: float) -> void:
	burning += 1
	var y := lv.y(s)
	Audio.sfx("dummy", 0.05, -3.0)
	for k in 3:
		var f := FortKit.flame([2.0, 2.9, 2.2][k])
		add_child(f)
		f.position = Vector3(s - 0.9 + k * 0.85, y + [0.5, 0.6, 0.4][k], -3.0 + 0.1 * k)
		var full: Vector3 = f.scale
		f.scale = full * 0.15
		f.create_tween().tween_property(f, "scale", full, 1.6 + 0.4 * k)
	var g := Kumbhalgarh._glow(6.0, Color(1.0, 0.42, 0.12), 0.45)
	add_child(g)
	g.position = Vector3(s, y + 1.6, -3.0)
	lv._fires.append(Vector3(s, y + 1.6, -2.0))
	Combat3D.smoke(Vector3(s, y + 2.0, -3.4), Vector3.UP)
	lv.hud.toast("The straw is alight. Closer, or he will light the next!", 1.8)
	_say()


# ------------------------------------------------------------------ what is in Pratap's way

func _meet(hx: float) -> void:
	var hero := lv.hero
	var say := ""
	for w: float in WASHING:
		if _passed.has(w):
			continue
		var gap := w - hx
		if gap > 0.0 and gap < 5.0:
			say = "ATTACK: CUT IT DOWN!"
		if gap < 2.7 and gap > -0.4 and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and hero._t > hero._cut.hit - 0.02 and hero._t < hero._cut.hit + 0.30:
			_passed[w] = true
			cleared.wash += 1
			_fell(w)
			Combat3D.hitstop(0.04)
			say = ""
		elif gap < 0.25:
			_passed[w] = true
			hurts.wash += 1
			_fell(w)
			hero.take_hit({"damage": 6.0 if falls == 0 else 3.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
			if hurts.wash <= 2:
				lv.hud.toast("ATTACK a moment sooner, and he cuts it down.", 1.8)
			say = ""
	for a: float in LOW:
		if _passed.has(a):
			continue
		var gap := a - HALF - hx
		if gap > 0.0 and gap < 5.0:
			say = "DODGE: ROLL UNDER!"
		if gap < 0.15:
			_passed[a] = true
			if hero.state == Hero3D.S.DODGE:
				cleared.low += 1
			else:
				hurts.low += 1
				_tangle(a)
			say = ""
	if _cornered == 0.0:
		lv.hud.prompt(say)


func _fell(w: float) -> void:
	var n: Node3D = _wash[w][0]
	Audio.sfx("branch", 0.1, -3.0)
	Combat3D.splinters(n.position + Vector3(0, 1.5, 0.2), Vector3(0.6, 0.6, 0.3))
	var tw := n.create_tween().set_parallel(true)
	tw.tween_property(n, "scale:y", 0.07, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for f in _wash[w][1]:
		tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.5)


func _tangle(a: float) -> void:
	var c: MeshInstance3D = _awn[a]
	var tw := c.create_tween()
	tw.tween_method(func(k: float): c.material_override.set_shader_parameter("drop", k), 0.0, 1.0, 0.3)
	Audio.sfx("branch", 0.1, -6.0)
	lv.hero.take_hit({"damage": 3.0, "dir": Vector3(-0.3, 0, 0), "unblockable": true})
	if hurts.low <= 2:
		lv.hud.toast("DODGE as he comes to it, and he rolls beneath.", 1.8)


# ------------------------------------------------------------------ the last roof

func _at_bay() -> void:
	_cornered = 0.01
	lv.hud.prompt("")
	man.halt()
	man.rest = "idle"
	man.face(-1.0)
	man.go(Vector2(END, -0.35), 1.6)
	var t := 0.0
	var told := false
	while t < 14.0:
		await get_tree().physics_frame
		if not is_inside_tree() or done:
			return
		if not going or lv.hero.state == Hero3D.S.DEAD or lv._wet:
			if not going:
				return
			continue
		t += get_physics_process_delta_time() if told else 0.0
		man.face(-1.0)
		var gap := man.foot.x - lv.hero.global_position.x
		if gap < 5.0 and not told:
			told = true
			lv.hud.toast("Nowhere left to run.", 1.6)
		if told:
			lv.hud.prompt("ATTACK: STRIKE THE TORCH")
		lv.hero.global_position.x = minf(lv.hero.global_position.x, END - 1.7)
		if gap < 2.7 and lv.hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and lv.hero._t > lv.hero._cut.hit - 0.02:
			break
	_caught()


## The torch goes into the lake. He goes free.
func _caught() -> void:
	done = true
	going = false
	lv.hud.prompt("")
	var from := _torch.global_position
	Combat3D.sparks(from + Vector3(0, 0.6, 0), Vector3(0.6, 0.7, 0), 26, true)
	Combat3D.hitstop(0.10)
	Audio.sfx("parry", 0.05, 0.0)
	var tw := _torch.create_tween()
	tw.tween_method(func(k: float):
		_torch.global_position = from + Vector3(6.4 * k, 2.6 * sin(minf(k * 1.5, 1.0) * PI) - 11.0 * k * k, -1.2 * k)
		_torch.rotation.z = -14.0 * k, 0.0, 1.0, 1.15)
	tw.tween_callback(func():
		_torch.visible = false
		Audio.sfx("splash", 0.05, -8.0))
	man.learn("kneel", "kisan")
	man.rest = "kneel"
	man.play("kneel")
	over.emit()


# ------------------------------------------------------------------ after a fall

func again() -> void:
	falls += 1
	var x := lv.hero.global_position.x
	_stop = 0.0
	_cornered = 0.0
	for w: float in WASHING:
		if w > x and _passed.has(w):
			_passed.erase(w)
			_hang(w)
		if w > x:
			_tried.erase(w)
	for a: float in LOW:
		if a > x and _passed.has(a):
			_passed.erase(a)
			_stretch(a)
	man.foot = Vector2(minf(lv.firm(x + 7.5), END - 1.0), BACK)
	man.rest = "guard"
	for w: float in WASHING:
		if w < man.foot.x and w > x:
			_tried[w] = true
			for f in _wash[w][1]:
				f.visible = true
	lv.hud.prompt("")
	going = true
	_on()
	_say()


func close() -> void:
	going = false
	if is_instance_valid(man):
		man.queue_free()
	man = null
