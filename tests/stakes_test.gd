extends Node
## Rides at the first stakes without jumping, then gets past them by BOT=jump|rein|foot.
## Without BOT nothing is ever pressed but the sword: Chetak must find the way himself.
## Prints PASS with the lowest health seen; TIMEOUT if he is stuck.
var lv; var t:=0.0; var log_t:=0.0; var ref:=0; var stage:="stuck"; var mode:=OS.get_environment("BOT"); var minhp:=100.0
func _ready(): lv=load("res://scenes/side/haldighati.tscn").instantiate(); add_child(lv)
func say(x): print("T%.1f %s hero=%.1f horse=%.1f v=%.1f hp=%.0f stage=%s stakes=%s"%[t,x,lv.hero.global_position.x,lv.chetak.global_position.x,lv.chetak.speed,lv.hero.hp,stage,lv._stakes])
func _physics_process(d):
	t+=d
	for a in ["attack","block","dodge","move_right","move_left","jump","interact"]: Input.action_release(a)
	if lv.hero==null or lv.chetak==null: return
	if not has_meta("c"): set_meta("c",1); lv.chetak.refused.connect(func(n): ref=n; say("REFUSED %d"%n))
	minhp=minf(minhp,lv.hero.hp)
	if t-log_t>4.0: log_t=t; say("..")
	var h=lv.hero; var c=lv.chetak
	match stage:
		"stuck":
			if mode=="":
				if int(t*30)%8==0: Input.action_press("attack")
				if c.global_position.x>230.0: say("PASS minhp=%.0f refused %d"%[minhp,ref]); get_tree().quit()
			elif ref>=1: stage="down" if mode=="foot" else ("rein" if mode=="rein" else "jump"); say("STAGE")
		"rein":
			Input.action_press("move_left")
			if c.global_position.x<40.0: stage="jump"; say("REINED BACK")
		"jump":
			for bx in lv._stakes:
				if bx-c.global_position.x>3.0 and bx-c.global_position.x<8.0 and int(t*30)%3==0: Input.action_press("jump")
			if c.global_position.x>110.0: say("PASS minhp=%.0f"%minhp); get_tree().quit()
		"down":
			if h.mount and int(t*2)%2==0: Input.action_press("interact")
			if h.mount==null: stage="chop"; say("ON FOOT")
		"chop":
			var foe=null
			for f in get_tree().get_nodes_in_group("foe3d"):
				if f.alive() and absf(f.global_position.x-h.global_position.x)<2.6: foe=f
			if h.mount: stage="down"
			elif foe and absf(foe.global_position.x-h.global_position.x)<2.2:
				if (foe.global_position.x-h.global_position.x)*h.forward().x<0: Input.action_press("move_right" if foe.global_position.x>h.global_position.x else "move_left")
				elif int(t*30)%6==0: Input.action_press("attack")
			elif lv._stakes.has(62.0):
				if 62.0-h.global_position.x>1.6: Input.action_press("move_right")
				elif int(t*30)%6==0: Input.action_press("attack")
			else: stage="remount"; say("STAKES DOWN")
		"remount":
			var far=absf(h.global_position.x-c.global_position.x)>2.4
			if h.global_position.x<70: Input.action_press("move_right")
			elif h.mount==null and int(t*2)%2==0: Input.action_press("interact")
			if h.mount: stage="jump"; say("REMOUNTED")
	if t>150.0: say("TIMEOUT"); get_tree().quit()
