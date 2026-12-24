class_name Arena3D
extends Fort3D
## 3D Arena: wave survival in the fort courtyard with the realistic characters.
## Wave n mixes one-hit minions, soldiers, brutes, archers (from wave 2) and
## musketeers (from wave 4); a captain every fifth wave.
## The run ends at the first defeat. Rewards Mohur and mastery XP; best wave is
## kept in Meta ("best_arena3d") and feeds the "endless_room" quests.

const GATE_SPAWNS := [Vector3(-14, 0.1, -26), Vector3(14, 0.1, -26), Vector3(0, 0.1, -28), Vector3(-15, 0.1, 6), Vector3(15, 0.1, 6)]

var wave := 0
var alive: Array = []
var defeats := 0
var _over := false
var _between := 0.0


func _spawn_foes() -> void:
	hud.objective("Survive the waves.")
	hud.toast("ARENA OF VALOUR", 3.0)
	_between = 3.0


func _process(delta: float) -> void:
	if hero == null or _over:
		return
	alive = alive.filter(func(f): return is_instance_valid(f) and f.state != Foe3D.S.DEAD)
	if alive.is_empty():
		_between -= delta
		if _between <= 0.0:
			_next_wave()
	if hero.global_position.y < -10.0 and hero.state != Hero3D.S.DEAD:
		_on_hero_died()


func _next_wave() -> void:
	wave += 1
	_between = 3.0
	var n_min := 2 + wave
	var n_sol := wave / 2
	var n_bru := wave / 3
	var i := 0
	for k in n_min:
		_add("minion", i); i += 1
	for k in n_sol:
		_add("soldier", i); i += 1
	for k in n_bru:
		_add("brute", i); i += 1
	for k in (1 + wave / 3 if wave >= 2 else 0):
		_add("archer", i); i += 1
	for k in (wave / 4 if wave >= 4 else 0):
		_add("musket", i); i += 1
	if wave % 5 == 0:
		var cap := _add("captain", i)
		cap.display_name = "Captain of Wave %d" % wave
		cap.hp *= 1.0 + 0.2 * (wave / 5 - 1)
		cap.max_hp = cap.hp
		hud.show_boss(cap)
	hud.toast("WAVE %d" % wave, 2.0)
	hud.objective("Wave %d   Defeated %d" % [wave, defeats])
	Meta._set_stat_max("endless_room", wave)
	Audio.sfx("checkpoint", 0.0, -4.0)


func _add(arch: String, i: int) -> Foe3D:
	var base: Vector3 = GATE_SPAWNS[i % GATE_SPAWNS.size()]
	var f := _foe(arch, base + Vector3(randf_range(-2, 2), 0, randf_range(-1.5, 1.5)))
	f.look_at(Vector3(hero.global_position.x, f.global_position.y, hero.global_position.z), Vector3.UP, true)
	f.damage *= 1.0 + 0.05 * (wave - 1)
	f.defeated.connect(func(_f):
		defeats += 1
		hud.objective("Wave %d   Defeated %d" % [wave, defeats]))
	alive.append(f)
	return f


func _on_hero_died() -> void:
	if _over:
		return
	_over = true
	var m: Dictionary = Meta._ensure()
	var best := wave > int(m.get("best_arena3d", 0))
	if best:
		m["best_arena3d"] = wave
	var reward := wave * 25 + defeats * 2
	Game.progress.coins = int(Game.progress.coins) + reward
	Meta.gain_xp(wave * 40)
	Game.save_game()
	await get_tree().create_timer(2.0).timeout
	var p := PanelContainer.new()
	p.theme = UiKit.theme()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UiKit.label("RUN OVER", 36, Game.C_GOLD))
	v.add_child(UiKit.label("Wave reached  %d      Defeated  %d" % [wave, defeats], 22))
	if best:
		v.add_child(UiKit.label("NEW BEST!", 24, Game.C_SAFFRON))
	v.add_child(UiKit.label("Mohur earned  %d" % reward, 20, Game.C_GOLD))
	v.add_child(UiKit.button("Try again", func(): Game.goto("res://scenes/3d/arena3d.tscn"), 300))
	v.add_child(UiKit.button("Main menu", func(): Game.goto(Game.SCENE_MENU), 300))
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	hud.add_child(c)
