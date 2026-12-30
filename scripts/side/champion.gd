class_name Champion
extends Node
## One man who closes the road (data/champions.gd): nobody comes to a commander
## without going through his guard. He fights in a manner of his own, his men
## come to him twice, and only when he is down does the way open. Whoever falls
## against him meets him again at full strength, like any other fight.
## Label: GAMEPLAY - FICTIONAL.

signal fallen

const UNSEEN := 1 << 9           ## only the hero feels these walls
const NAMES_FAR := 4.0           ## so far inside his ground the fight begins
const FAR := 25.0                ## beyond that it is another place: the elephants' road, the roofs
const OUT := 3.0                 ## the hero is put on record so far before the far end
const APART := 4.0
const BOUND := 0.62              ## of the hero's strength is the least he brings to a commander

var lv: SideLevel
var who := {}
var man: Foe3D
var on := false                  ## they are fighting
var done := false
var _men: Array[Foe3D] = []
var _sent := 0
var _walls: Array[Node] = []
var _bounds := Vector2(-INF, INF)
var _after: Array[Callable] = []
var _placed := false


## Every champion of this chapter. A single duel fought again has none.
static func post(level: SideLevel) -> void:
	if level.duel != null:
		return
	var skip := str(level.get("start_at")) if str(level.get("start_at")) != "" else OS.get_environment("SIDE_START")
	if level.back_in.is_empty() and (skip == "duel" or (skip != "" and level.level_id == "haldighati")):
		return                                              # begun at the commander: a test, or the ring again
	for w in Champions.of(level.level_id):
		var c := Champion.new()
		c.name = "Champion_" + w.id
		c.lv = level
		c.who = w
		c.add_to_group("champion")
		level.add_child(c)


## For tests that set the hero down somewhere: nobody bars the way any more.
static func dismiss(level: SideLevel) -> void:
	for c: Champion in level.get_tree().get_nodes_in_group("champion"):
		if c.lv == level:
			c.done = true
	for g: GroundHold in level.get_tree().get_nodes_in_group("ground_hold"):
		if g.lv == level and not g.done:
			g._leave_it()


## Is one of them still in the way of `then`? Then it is done when he is down.
static func bars(level: SideLevel, then: Callable) -> bool:
	for c: Champion in level.get_tree().get_nodes_in_group("champion"):
		if c.lv == level and not c.done and c.who.get("door", false):
			if then not in c._after:
				c._after.append(then)
			return true
	return false


static func fighting(level: SideLevel) -> Champion:
	for c: Champion in level.get_tree().get_nodes_in_group("champion"):
		if c.lv == level and c.on:
			return c
	return null


func _physics_process(_d: float) -> void:
	var h := lv.hero
	if done or h == null:
		return
	var g: Vector2 = who.ground
	var x := h.global_position.x
	if not _placed:
		_placed = true
		# begun beyond him: a test shortcut, or the game taken up again at the duel
		var near := x > g.y and x < g.y + FAR
		if near or (x > g.x + 0.5 and lv.back_in.is_empty()) or _behind_him():
			_pass()
			return
	if on:
		_watch()
	elif who.has("phase") and lv.get("_phase") != who.phase and lv.get("_phase") != "boss":
		pass
	elif x > g.y + 1.0 and x < g.y + FAR:
		_pass()
	elif x > g.x + NAMES_FAR and x < g.y and h.mount == null and h.input_enabled and h.is_physics_processing() and h.is_on_floor() and h.state != Hero3D.S.DEAD:
		_begin()


## The hero comes back to a place he had reached only over this man (Halfway): he
## stays beaten, however far on that place is. 1.10.1 let him begin again from any
## distance, was told at once that the hero is not there, and began again: thirty
## new men a second, until the phone closed the game.
func _behind_him() -> bool:
	if lv.back_in.is_empty():
		return false
	var g: Vector2 = who.ground
	var o: Array = Halfway.ORDER.get(lv.level_id, [])
	var was := float(lv.back_in.get("x", -INF))
	return o.find(lv.back_in.get("act", "")) >= o.find("duel") or was > g.y or absf(was - (g.y - OUT)) < 0.8


## He is out of the story: whatever waited for him goes on.
func _pass() -> void:
	done = true
	for f in _after:
		f.call()
	_after.clear()


func _begin() -> void:
	on = true
	_sent = 0
	var g: Vector2 = who.ground
	for x in [g.x, g.y]:
		_wall(x)
	lv.hero.collision_mask |= UNSEEN
	lv._pending = lv._pending.filter(func(p): return p[0] < g.x or p[0] > g.y)
	lv.cp_pos = Vector3(g.x + 2.6, lv.ground_at(g.x + 2.6, 0.0) + 0.2, 0)
	lv._felled.clear()
	_bounds = lv.cam.bounds
	var room := minf(6.0, (g.y - g.x) * 0.5 - 0.5)
	lv.cam.bounds = Vector2(g.x + room, g.y - room)
	_others(false)
	_call_him(g.y - 2.6)
	lv.hud.caption(String(who.name).to_upper(), who.words, 2.0)
	lv.hud.objective("Defeat %s." % _mid(who.name))
	Audio.sfx("warn", 0.02, -4.0)


func _mid(n: String) -> String:
	return "the " + n.trim_prefix("The ") if n.begins_with("The ") else n


func _wall(x: float) -> void:
	var w := StaticBody3D.new()
	w.collision_layer = UNSEEN
	w.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.4, 14, 6)
	cs.shape = sh
	w.add_child(cs)
	lv.add_child(w)
	w.global_position = Vector3(x, lv.ground_at(x, 0.0) + 5.0, 0)
	_walls.append(w)


func _call_him(x: float) -> void:
	var was := [lv.captain_model, lv.captain_style]
	lv.captain_model = who.look
	lv.captain_style = "-"                                  # his own trick, not the commander's
	man = lv.foe("captain", x, lv.ground_at(x, 0.0), -1.0, who.name)
	lv.captain_model = was[0]
	lv.captain_style = was[1]
	man.second = true
	man._model.scale = Vector3.ONE * 1.04
	man.max_hp = who.hp
	man.hp = who.hp
	man.damage = who.damage
	man.speed = who.speed
	man.reach = 2.1
	man.guards = who.get("guards", 2)
	man.weight = who.get("weight", 1.0)
	man.poise = 0.95
	man.telegraph *= 1.10
	var strings: Array = who.strings
	man.strings = [strings, strings]
	BossTricks.give(man, [who.trick])
	dress(man._model, who.dye * 1.7)
	man.defeated.connect(func(_f): _down())
	man.state = Foe3D.S.CHASE
	_keep(man)
	man.hold_off = 0.9
	lv.hud.show_boss(man)


## No commander's cloak, and his cloth in his own colour.
static func dress(model: Node3D, dye: Color) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.contains("_cloak") or n.contains("_twin_"):
			mi.visible = false
			continue
		if n.contains("_shield_") or n.contains("_weapon_"):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			var kind := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if m and kind in ["cloth", "brocade"]:
				m = m.duplicate()
				m.set_shader_parameter("albedo", dye if kind == "cloth" else dye.lerp(Color(0.62, 0.48, 0.24), 0.45))
				mi.set_surface_override_material(i, m)


func _watch() -> void:
	var hx := lv.hero.global_position.x
	if hx < who.ground.x - 6.0 or hx > who.ground.y + 6.0:      # a scene took the hero away: nobody is walled in
		again()
		return
	for f in _men + [man]:                          # nor is he thrown off the roof, or out of the hero's reach
		if is_instance_valid(f) and f.alive():
			var at := clampf(f.global_position.x, who.ground.x + 0.5, who.ground.y - 0.5)
			if at != f.global_position.x:
				f.global_position.x = at
				f.velocity.x = 0.0
	if Engine.get_physics_frames() % 15 == 0:
		_others(false)                 # one who has only now come on
	if not is_instance_valid(man) or not man.alive():
		return
	var men: Array = who.men
	if _sent < men.size() and man.hp < man.max_hp * [0.67, 0.34][_sent]:
		var g: Vector2 = who.ground
		lv.hud.toast("HE CALLS HIS MEN", 1.6)
		Audio.sfx("warn", 0.03, -5.0)
		man.hold_off = maxf(man.hold_off, 1.6)
		for i in men[_sent].size():
			var x: float = g.y - 0.8 - i * 0.9 if i % 2 == 0 else g.x + 0.8 + i * 0.5
			var f := lv.foe(men[_sent][i], x, lv.ground_at(x, 0.0), -1.0 if i % 2 == 0 else 1.0)
			f.state = Foe3D.S.CHASE
			_keep(f)
			_men.append(f)
		_sent += 1


## They fight here, and do not walk off a roof doing it.
func _keep(f: Foe3D) -> void:
	f.ground = Vector2(who.ground.x + 0.4, who.ground.y - 0.4)


func _down() -> void:
	if done:
		return
	on = false
	done = true
	lv.slowmo(0.35, 0.6)
	_open()
	lv.hud.toast("%s IS DOWN.  THE WAY IS OPEN." % String(who.name).to_upper(), 2.6)
	Audio.sfx("victory", 0.0, -8.0)
	var h := lv.hero
	h.veer = minf(Hero3D.MAX_VEER, h.veer + 20.0)
	h.veer_changed.emit(h.veer, Hero3D.MAX_VEER)
	var g: Vector2 = who.ground
	lv.cp_pos = Vector3(g.y - OUT, lv.ground_at(g.y - OUT, 0.0) + 0.2, 0)
	for f in _men:                                          # without him they have no heart for it
		if is_instance_valid(f) and f.alive():
			f.hp = minf(f.hp, f.max_hp * 0.35)
			f.ground = Vector2(-INF, INF)
	fallen.emit()
	if who.get("door", false) and h.state != Hero3D.S.DEAD and h.hp < h.MAX_HP * BOUND:
		h.hp = h.MAX_HP * BOUND
		h.health_changed.emit(h.hp, h.MAX_HP)
	if _after.is_empty():
		return
	await lv.wait(2.4)
	if h.state == Hero3D.S.DEAD:                            # one of his men, in the last moment
		await lv.wait(2.0)
	for f in _after:
		f.call()
	_after.clear()


## His master looks on, and does not reach over the line.
func _others(may: bool) -> void:
	for f: Foe3D in lv.get_tree().get_nodes_in_group("foe3d"):
		if f != man and f.archetype == "captain" and f.alive():
			f.set_physics_process(may)
			f.velocity = Vector3.ZERO
			f._play("idle")
			if not may and f.global_position.x < who.ground.y + APART:      # out of reach of a blade over the line
				f.global_position.x = who.ground.y + APART


func _open() -> void:
	_others(true)
	for w in _walls:
		w.queue_free()
	_walls.clear()
	lv.cam.bounds = _bounds


## The hero fell: the whole fight again.
func again() -> void:
	if not on:
		return
	on = false
	_open()
	for f in _men + [man]:
		if is_instance_valid(f):
			f.queue_free()
	_men.clear()
	man = null
