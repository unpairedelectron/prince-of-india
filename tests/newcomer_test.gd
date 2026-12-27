extends Node
## The newcomer: he walks right (or left, if the prompt points there) and taps
## attack. He never jumps, blocks, dodges, climbs or looks for another button.
## On the way he cannot die, because only what stops him matters here; in the
## duels he can. Every chapter must let him through to its end.
## WILD=7 (any seed) makes him press every button at random while he goes on:
## nothing he does may leave the chapter in a state it cannot get out of.
## MORTAL=1 lets him fall anywhere, so every place to start again gets used.
## EASY=1 plays on Easy. On Normal he no longer wins a duel (1.1.0): a man who
## never blocks is not meant to, and nothing is given to him for falling.
## The falls are counted before the help is offered; after three he takes it.
## Run: LEVEL=haldighati godot --headless --fixed-fps 60 res://tests/newcomer_test.tscn

var lv
var t := 0.0
var lastx := 0.0
var still := 0.0
var lasty := 0.0                  # on a ladder he gets on upwards
var log_t := 0.0
var deaths := 0
var wild := int(OS.get_environment("WILD"))
var rng := RandomNumberGenerator.new()
var held := {}
var mortal := OS.get_environment("MORTAL") != ""
const BUTTONS := ["attack", "jump", "dodge", "block", "heavy", "special", "interact", "gallop", "move_up", "move_down", "move_left"]

func _ready():
	Game.settings["difficulty"] = "easy" if OS.has_environment("EASY") else "normal"
	rng.seed = wild; seed(wild)
	get_tree().node_added.connect(func(n): if n is HelpCard: n._answer.call_deferred(true))      # he takes the help
	Game.progress["side_done"]={}; Game.progress["suns"]={}; Game.progress["arms_won"]=[]
	lv=load("res://scenes/side/%s.tscn"%OS.get_environment("LEVEL")).instantiate(); add_child(lv); lv.finished.connect(func(_o): say("RESULT FINISHED after %d falls, %d gold, %d of it from men"%[deaths, Gear.gold(), lv._brings]); get_tree().quit())
func _press_anything(d):
	for a in held.keys():
		held[a] -= d
		if held[a] <= 0.0: Input.action_release(a); held.erase(a)
		elif a != "attack": Input.action_press(a)
	if rng.randf() < d * 2.4:
		var a: String = BUTTONS[rng.randi() % BUTTONS.size()]
		if InputMap.has_action(a) and not held.has(a): Input.action_press(a); held[a] = rng.randf_range(0.03, 0.9)
func say(w): print("%s t=%.0f x=%.0f phase=%s prompt='%s' toast='%s'"%[w,t,lv.hero.global_position.x,str(lv.get("_phase")),lv.hud._prompt.text,lv.hud._toast.text if lv.hud.get("_toast") else ""])
func _physics_process(d):
	t+=d
	for a in ["attack","move_right","move_left"]: Input.action_release(a)
	if lv.hero==null: return
	var h=lv.hero
	if not has_meta("d"): set_meta("d",1); h.died.connect(func(): deaths+=1; if mortal: say("FELL"))
	if str(lv.get("_phase"))!="boss" and not mortal: h.hp=100.0
	var near=null
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x-h.global_position.x)<3.2 and absf(f.global_position.y-h.global_position.y)<2.0 and (near==null or absf(f.global_position.x-h.global_position.x)<absf(near.global_position.x-h.global_position.x)): near=f
	if near:
		var dx=near.global_position.x-h.global_position.x
		if absf(dx)>1.6 or h.forward().x*dx<0: Input.action_press("move_right" if dx>0 else "move_left")
		elif int(t*60)%22==0: Input.action_press("attack")
	else:
		Input.action_press("move_left" if lv.hud._prompt.text.begins_with("«") else "move_right")
		if int(t*60)%40==0: Input.action_press("attack")
	if wild > 0: _press_anything(d)
	if h.input_enabled and absf(h.global_position.x-lastx)<4.0 and absf(h.global_position.y-lasty)<3.0 and near==null: still+=d
	else:
		if still>12.0: say("WAS STILL %.0f s"%still)
		still=0.0; lastx=h.global_position.x; lasty=h.global_position.y
	if still>70.0: say("RESULT FAIL STUCK"); get_tree().quit()
	if t-log_t>40.0: log_t=t; say("..")
	if t>(1700.0 if mortal else 1300.0): say("RESULT FAIL TIMEOUT deaths %d boss %s"%[deaths,str(lv.boss.hp) if is_instance_valid(lv.get("boss")) else "-"]); get_tree().quit()
