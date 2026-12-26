extends Node3D
var S := OS.get_environment("OUT") + "/sil_"      # a scene with this script, run in a window: the riders of assets/ui/art/next.webp
var black:=StandardMaterial3D.new()
func dark(n):
	for q in n.find_children("*","GeometryInstance3D",true,false):
		q.material_override=black
		if q is MeshInstance3D:
			for k in ["_tegha_","_gilt_","_shamshir_","_gurz_","_tabar_","_steel_"]:
				if k in q.name: q.visible=false
func _ready():
	black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; black.albedo_color=Color.BLACK; black.cull_mode=BaseMaterial3D.CULL_DISABLED
	var we=WorldEnvironment.new(); we.environment=Environment.new(); we.environment.background_mode=Environment.BG_COLOR; we.environment.background_color=Color.WHITE; add_child(we)
	var c=Camera3D.new(); c.fov=15.5; add_child(c); c.global_position=Vector3(0,2.0,14); c.look_at(Vector3(0,1.75,0)); c.current=true
	var n:=0
	for w in [["rear",0.25,"cleave",0.33],["rear",0.45,"cleave",0.33],["rear",0.6,"cleave",0.33],["rear",0.45,"guard",0.3],["idle",0.1,"idle",0.0],["gallop",0.3,"cleave",0.33]]:
		var h=load("res://assets/3d/chetak/chetak.glb").instantiate(); add_child(h); h.scale=Vector3.ONE*Rider.SCALE; h.rotation.y=PI*0.5
		var ha:AnimationPlayer=h.find_child("AnimationPlayer",true,false)
		ha.play(w[0]); ha.seek(ha.current_animation_length*w[1],true); ha.pause()
		var m=load("res://assets/3d/cast/pratap.glb").instantiate(); add_child(m); m.scale=Vector3.ONE*1.02
		var ma:AnimationPlayer=m.find_child("AnimationPlayer",true,false); ma.play(w[2]); ma.seek(w[3],true); ma.pause()
		RidePose.onto(m)
		dark(h); dark(m)
		var seat:Node3D=h.find_child("Seat",true,false)
		for i in 6:
			m.global_position=seat.global_position-seat.global_basis.y.normalized()*1.0; m.global_basis=Basis(Vector3.UP,PI*0.5)
			await RenderingServer.frame_post_draw
		if n==0: print("seat ",seat.global_basis.get_euler())
		get_viewport().get_texture().get_image().save_png(S+"%d.png"%n); n+=1
		h.queue_free(); m.queue_free(); await get_tree().process_frame
	get_tree().quit()
