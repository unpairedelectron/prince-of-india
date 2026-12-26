class_name Licences
extends RefCounted
## What the engine, its parts and the typefaces ask to have shown.


static func texts() -> Array:
	var out := [["Godot Engine", Engine.get_license_text()]]
	for f in [["Rozha One", "rozha_one_OFL.txt"], ["Mukta", "mukta_OFL.txt"], ["Sword light, after EDGEFLUX (godot-4-free-vfx)", "edgeflux_shaders_MIT.txt"]]:
		var path: String = "res://assets/ui/fonts/" + f[1]
		if FileAccess.file_exists(path):
			out.append([f[0], FileAccess.get_file_as_string(path)])
	var parts := PackedStringArray()
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts:
			parts.append("%s: %s. %s" % [c.name, "; ".join(PackedStringArray(p.copyright)), p.license])
	out.append(["Parts of the engine", "\n".join(parts)])
	var all := Engine.get_license_info()
	for name: String in all:
		out.append([name, all[name]])
	return out
