class_name LongStand
extends LastStand
## GAMEPLAY - FICTIONAL. The ring again, for whoever has won Haldighati: no Jhala
## Man comes, and there is no end but one. Each round brings more of them, every
## fifth an officer. What counts is how many went down before him.

const X := 474.0
const OFFICERS := ["salar", "faujdar", "abdulla", "harawal"]

var men_down := 0
var _harder := 1.0


static func open_at(level: Haldighati, h: Chetak) -> LongStand:
	var s := LongStand.new()
	s.lv = level
	s.horse = h
	s.hero = level.hero
	level.add_child(s)
	return s


## The best so far: {"rounds": int, "men": int}, or empty.
static func best() -> Dictionary:
	return Game.progress.get("stand", {})


func _open() -> void:
	mid = X
	var band := lv.band
	band.may_help = true
	band.following = true
	band.help_every = 2.4
	bearer = Warrior.enlist(lv, "mewar", _by_him())
	Chhatra.give(bearer._model)
	lv.cam.bounds = Vector2(mid - VIEW, mid + VIEW)
	lv.cam._x = mid
	Audio.play_music("ghati")
	Audio.sfx("nagara", 0.0, -5.0)
	lv.hud.caption("THE RING", "They come from both sides, and they do not stop.\nHow long can he stand?   GAMEPLAY - FICTIONAL", 2.4)
	await lv.wait(3.2)
	fighting = true
	_round(0)


## Who comes in round `k`: more each time, and harder men among them.
static func men_for(k: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var gap := maxf(0.15, 0.45 - 0.025 * k)
	var flagged := false                                    # every third round one of them brings a standard
	if k % 5 == 4:
		out.append([0.2, "captain", 1])
	for i in mini(6 + 2 * k, 24):
		var who := "soldier" if rng.randf() < minf(0.18 + 0.05 * k, 0.55) else "minion"
		if who == "soldier" and k >= 3 and rng.randf() < 0.3:
			who = "spear"
		elif who == "soldier" and k % 3 == 2 and not flagged:
			who = "alam"
			flagged = true
		out.append([gap * rng.randf_range(0.6, 1.4), who, 1 if rng.randf() < 0.55 else -1])
	for b in (0 if k < 2 else mini(1 + (k - 2) / 3, 3)):
		out.insert(rng.randi_range(2, out.size()), [0.4, "brute", 1 if rng.randf() < 0.5 else -1])
	return out


func _round(k: int) -> void:
	n = k
	_harder = minf(1.0 + 0.05 * k, 1.9)
	lv.captain_model = OFFICERS[(k / 5) % OFFICERS.size()]
	lv.band.help_every = 2.4 + 0.12 * k
	_tally()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if not await _fight(men_for(k, rng), 4, 7 + mini(k, 6) if k % 3 == 2 else 0):
		return
	var me := _token
	Audio.sfx("nagara", 0.0, -7.0)
	if k % 5 == 4:                                       # their officer is down: time for a mouthful of water
		hero.hp = minf(hero.MAX_HP, hero.hp + 60.0)
		hero.health_changed.emit(hero.hp, hero.MAX_HP)
		lv.hud.toast("Their officer is down. His men bring water.", 2.2)
	else:
		lv.hud.toast("Round %d" % (k + 2), 1.8)
	await lv.wait(2.2)
	if me == _token and hero.state != Hero3D.S.DEAD:
		_round(k + 1)


func _tally() -> void:
	lv.hud.objective("Round %d   ·   %d down" % [n + 1, men_down])


func _came(f: Foe3D) -> void:
	f.damage *= _harder
	f.defeated.connect(func(_f):
		men_down += 1
		_tally())
	if f.archetype == "captain":
		f.display_name = "An officer of the reserve"
		f.max_hp = 130.0 + 12.0 * n
		f.hp = f.max_hp
		f.damage = 11.0 * _harder
		lv.hud.show_boss(f)
		lv.hud.toast("An officer is among them", 1.8)


## He is down, and this time nobody comes for him.
func ended() -> void:
	_token += 1
	fighting = false
	lv.band.may_help = false
	var was := best()
	var record: bool = men_down > int(was.get("men", 0))
	if record:
		Game.progress["stand"] = {"rounds": n, "men": men_down}
		Game.save_game()
	await lv.wait(1.6)
	var text := "%d went down before him, and he stood through %s." % [men_down, "%d rounds" % n if n != 1 else "one round"]
	text += "\n\n" + ("No stand was longer than this one." if record else "The longest stand: %d men, %d rounds." % [was.men, was.rounds])
	lv.hud.end_card("THE RING", text, [], "To the map", func():
		Haldighati.start_at = "stand"
		get_tree().reload_current_scene())
