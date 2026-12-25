extends Node
## The newcomer: he walks right (or left, if the prompt points there) and taps
## attack. He never jumps, blocks, dodges, climbs or looks for another button.
## On the way he cannot die, because only what stops him matters here; in the
## duels he can. Every chapter must let him through to its end.
## Run: LEVEL=haldighati godot --headless --fixed-fps 60 res://tests/newcomer_test.tscn

var lv
var t := 0.0
var lastx := 0.0
var still := 0.0
var log_t := 0.0
var deaths := 0

func _ready():
	Game.progress["side_done"]={}; Game.progress["suns"]={}; Game.progress["arms_won"]=[]
	lv=load("res://scenes/side/%s.tscn"%OS.get_environment("LEVEL")).instantiate(); add_child(lv); lv.finished.connect(func(_o): say("RESULT FINISHED after %d lost duels"%deaths); get_tree().quit())
func say(w): print("%s t=%.0f x=%.0f phase=%s prompt='%s' toast='%s'"%[w,t,lv.hero.global_position.x,str(lv.get("_phase")),lv.hud._prompt.text,lv.hud._toast.text if lv.hud.get("_toast") else ""])
func _physics_process(d):
	t+=d
	for a in ["attack","move_right","move_left"]: Input.action_release(a)
	if lv.hero==null: return
	var h=lv.hero
	if str(lv.get("_phase"))!="boss": h.hp=100.0
	elif not has_meta("b"): set_meta("b",1); say("DUEL"); h.died.connect(func(): deaths+=1)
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
	if h.input_enabled and absf(h.global_position.x-lastx)<4.0 and near==null: still+=d
	else:
		if still>12.0: say("WAS STILL %.0f s"%still)
		still=0.0; lastx=h.global_position.x
	if still>70.0: say("RESULT FAIL STUCK"); get_tree().quit()
	if t-log_t>40.0: log_t=t; say("..")
	if t>700.0: say("RESULT FAIL TIMEOUT deaths %d boss %s"%[deaths,str(lv.boss.hp) if is_instance_valid(lv.get("boss")) else "-"]); get_tree().quit()
