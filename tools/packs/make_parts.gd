extends SceneTree
## Packs the files of build/extras/plan.json, as imported, into build/extras/partN.pck.
## godot --headless --path . --script res://tools/packs/make_parts.gd

func _init() -> void:
	var plan: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build/extras/plan.json"))
	for i in plan.size():
		var pck := PCKPacker.new()
		pck.pck_start("res://build/extras/part%d.pck" % i)
		for f: String in plan[i]:
			var note := "res://" + f + ".import"
			pck.add_file(note, note)
			var cfg := ConfigFile.new()
			cfg.load(note)
			var to: String = cfg.get_value("remap", "path")
			pck.add_file(to, to)
		pck.flush()
	quit()
