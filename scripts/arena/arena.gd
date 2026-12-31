class_name Arena
extends MenuStage
## A duel of two on the open ground: the picture, the sound and the thumbs around
## DuelCore. It fights over anything that can advance() and tell its news(): the
## computer (OnePhone) or another phone (Rollback). GAMEPLAY - FICTIONAL.

const SCENE := "res://scenes/side/arena.tscn"
const C := preload("res://scripts/arena/duel_core.gd")
const TICK := 1.0 / 60.0

static var mine := "pratap"
static var his := "bahlol"
static var level := 1
static var day := -1             ## the day whose duel this is (DayDuel), or none
static var net: ArenaNet         ## the line to the server, while he duels another player

var core: DuelCore
var fight: RefCounted
var men: Array[ArenaMan] = []
var board: ArenaBoard
var me := 0
var _part := 0.0
var _shake := 0.0
var _at := Vector2(0.0, 7.0)     ## where the lens looks, and from how far
var _backs := 0
var over := false
var _ended := 0.0


func _ready() -> void:
	Hero3D.lane = 0.0
	Engine.time_scale = 1.0
	_profile = PackedVector2Array([Vector2(-60, 0.5), Vector2(-20, 0.0), Vector2(20, 0.0), Vector2(60, 0.3)])
	ground_tint = Color(0.98, 0.93, 0.62)
	near_shade = 0.3
	photo = true
	Scenery.photo = true
	var live := PaintedLook.wanted
	PaintedLook.want(true)
	build_environment(Color("f0c792"), load("res://assets/env/photo/sky.jpg"))
	ground(_profile)
	_dress()
	Scenery.photo = false
	add_to_group("shake_camera")
	_lens = Camera3D.new()
	_lens.fov = 34.0
	_lens.far = 900.0
	add_child(_lens)
	_lens.current = true
	if net and net.st == ArenaNet.St.FOUND and fight == null:
		fight = net.fight
	if fight == null:
		net = null
		core = DuelCore.new(DuelMen.ORDER.find(mine), DuelMen.ORDER.find(his))
		fight = OnePhone.new(core, DuelMind.new(core, 1, level, randi()))
	else:
		core = fight.core
	me = fight.me
	for i in 2:
		var m := ArenaMan.new(core, i, DuelMen.ORDER[core.of(i, C.F.WHO)])
		add_child(m)
		men.append(m)
	men[0].other = men[1]
	men[1].other = men[0]
	if men[0].id == men[1].id:               # two of the same: the one over there wears another cloth
		Champion.dress(men[1 - me]._model, Color(0.42, 0.20, 0.17) * 1.7)
	board = ArenaBoard.new()
	board.arena = self
	add_child(board)
	PaintedLook.want(live)
	Game.apply_smoothing()
	Audio.play_music("duel")
	_look(0.0)


static func open(a: String, b: String, how: int) -> void:
	hang_up()
	day = -1
	mine = a
	his = b
	level = how
	Game.goto(SCENE)


## Found: into the ring with him.
static func meet(n: ArenaNet) -> void:
	net = n
	day = -1
	mine = DuelMen.ORDER[n.man]
	Game.goto(SCENE)


static func hang_up() -> void:
	if net:
		net.leave()
		net.close()
	net = null


## The server speaks last: it has played the duel along, and says who has won it.
func _line(delta: float) -> bool:
	net.poll(Time.get_ticks_msec())
	match net.st:
		ArenaNet.St.FOUND:
			net.loaded()
			board.wait("WAITING FOR THE OTHER")
			return false
		ArenaNet.St.FIGHTING:
			if fight.tick - fight.known > Rollback.WINDOW and fight.tick > 30 and not over:
				_ended += delta
				if _ended > 0.8:
					board.wait("THE LINE IS BAD")
			else:
				_ended = 0.0
				board.wait("")
			return true
	if not board.done:
		over = true
		board.wait("")
		board.finish_line(net)
	return false


func shake(k: float) -> void:
	_shake = maxf(_shake, k * 0.012)


func _process(delta: float) -> void:
	if fight == null or men.size() < 2:
		return
	# its own clock: the duel must run at the same pace on every phone, whatever a picture takes
	_part = minf(_part + delta / TICK, 6.0)
	if net and not _line(delta):
		_part = 0.0
	while _part >= 1.0:
		_part -= 1.0
		fight.advance(board.press())
	if fight.turned_back != _backs:
		_backs = fight.turned_back
		for m in men:
			m.corrected()
	for m in men:
		m.show_now(delta, _part)
	for e in fight.news():
		_tell(e)
	board.show_now()
	_look(delta)


## Both of them, whatever the screen's shape: near when they are near.
func _look(delta: float) -> void:
	var a := men[0].position.x
	var b := men[1].position.x
	var vp := get_viewport().get_visible_rect().size
	var wide := vp.x / maxf(1.0, vp.y)
	var want := Vector2((a + b) * 0.5, clampf((absf(a - b) + 4.2) / (0.6115 * wide), 5.6, 14.0))
	_at = want if delta == 0.0 else _at.lerp(want, 1.0 - exp(-5.0 * delta))
	_shake *= exp(-9.0 * delta)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	_lens.global_position = Vector3(_at.x, 1.30 + _at.y * 0.085, _at.y) + off
	_lens.look_at(Vector3(_at.x, 0.92 - _at.y * 0.012, 0) + off, Vector3.UP)
	if _sky_card:
		_sky_card.global_position = _lens.global_position + Vector3(0, 265.0, -850.0)
		sky.set_shader_parameter("scroll", 0.06 + _at.x * 0.0004)


## Something has happened: how it looks and sounds. Time is never slowed here, as it is in the story:
## the other phone would not wait.
func _tell(e: Array) -> void:
	var i: int = e[1]
	var m := men[i]
	var foe := men[1 - i]
	var dx := signf(foe.position.x - m.position.x)
	match e[0]:
		"swing":
			var great: bool = e[2] >= 2
			Audio.sfx("swing_heavy" if great else "swing", 0.1, -4.0)
			if e[2] == C.GREAT_BLOW:
				Audio.sfx("warn", 0.05, -8.0)
				Combat3D.flash(m.hand(), Color(1.0, 0.42, 0.18), 1.3, 0.0, 0.3)
			elif e[2] == C.SUN_BLOW:
				Audio.sfx("nagara", 0.0, -3.0)
				Combat3D.flash(m.hand(), Color(1.0, 0.82, 0.45), 1.8, 0.0, 0.35)
				Element.arc(m.light(), m.global_position + Vector3(0, 1.2, 0.1), Element.lie(dx, 35.0), 1.5, 170.0, 0.42, 1.0)
		"dodge":
			Audio.sfx("dodge", 0.1, -6.0)
			Combat3D.dust(m.global_position + Vector3(0, 0.05, 0), 0.6)
		"hit", "early":
			var hard: bool = e[2] >= 90
			Audio.sfx("hit", 0.12, 0.0)
			if hard:
				Audio.sfx("heavy", 0.06, -2.0, 0.8)
			Combat3D.cut_mark(m.chest(), Vector3(-dx, 0.4, 0), 1.5 if hard else 1.0)
			Combat3D.impact(m.chest(), Vector3(-dx, 0, 0))
			if foe.of(C.F.BLOW) == C.SUN_BLOW:
				Element.spray(foe.light(), m.chest(), Vector3(-dx, 0.4, 0), 16, 1.4)
			if m.living:
				m.living.struck(Vector3(-dx, 0, 0), 1.2 if hard else 0.8)
			Combat3D.rumble(7.0 if hard else 3.0, 0 if i != me else 60 if hard else 25)
			if e[0] == "early":
				board.say("CAUGHT IN THE WIND-UP" if i != me else "TOO SLOW", 0.9)
		"block":
			Audio.sfx("block", 0.08, 0.0)
			Combat3D.sparks(m.chest() + Vector3(dx * 0.4, 0, 0), Vector3(dx, 0.4, 0), 14, false)
			if m.dhal:
				m.dhal.jolt(1.0)
		"parry":
			Audio.sfx("parry", 0.05, 1.0)
			Combat3D.clash(m.chest() + Vector3(dx * 0.45, 0.1, 0), 1.0)
			Combat3D.sparks(m.chest() + Vector3(dx * 0.45, 0, 0), Vector3.UP, 26, true)
			Combat3D.rumble(4.0, 30 if i == me else 0)
			if m.dhal:
				m.dhal.shove()
			board.say("TURNED ASIDE" if i == me else "HE TURNS IT ASIDE", 0.9)
		"worn":
			Audio.sfx("guard_break", 0.05, 0.0)
			board.say("HIS SHIELD DROPS" if i != me else "OUT OF BREATH", 1.1)
		"clash":
			Audio.sfx("parry", 0.1, 0.0)
			Combat3D.clash((men[0].chest() + men[1].chest()) * 0.5 + Vector3(0, 0.2, 0.1), 1.2)
			Combat3D.rumble(4.0, 30)
		"fight":
			board.say("FIGHT", 0.8)
			Audio.sfx("nagara", 0.0, -2.0)
		"time":
			board.say("TIME", 1.2)
		"round":
			Audio.sfx("nagara", 0.0, 0.0, 0.8)
			board.say("BOTH ARE DOWN" if e[2] == 3 else "THE ROUND IS YOURS" if e[2] == me + 1 else "THE ROUND IS HIS", 2.2)
		"over":
			over = true
			if net == null:
				board.finish(e[2])
