extends Node
## Crash breadcrumbs and safe mode. Autoloaded first, as "CrashGuard".
##
## While the game is in the foreground a lock file exists. If the game starts
## and finds the lock, the previous session ended without closing or going to
## the background: it crashed. Then:
##   - safe mode: visual effects drop to Low for this session;
##   - the main menu offers "Copy crash report" (breadcrumbs + the last log
##     lines) so a player can paste it to the developer.
## Breadcrumbs are short lines (scene changes, level loads, plugin start-up)
## written straight to user://breadcrumbs.txt so they survive a hard crash.

const LOCK := "user://session.lock"
const CRUMBS := "user://breadcrumbs.txt"
const KEEP := 120

var previous_crashed := false
var previous_crumbs := ""
var _lines: PackedStringArray = []
var _t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	previous_crashed = FileAccess.file_exists(LOCK)
	if FileAccess.file_exists(CRUMBS):
		previous_crumbs = FileAccess.get_file_as_string(CRUMBS)
	_lock(true)
	crumb("start %s %s | %s | %s | %dx%d" % [ProjectSettings.get_setting("application/config/version", "?"),
		OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(),
		DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y])
	if previous_crashed:
		crumb("previous session crashed -> safe mode")
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n.get_parent() == get_tree().root and n != self:
		crumb("scene " + str(n.name) + " (" + (n.scene_file_path.get_file() if n.scene_file_path != "" else n.get_class()) + ")")


func safe_mode() -> bool:
	return previous_crashed


func crumb(msg: String) -> void:
	var line := "%7.1fs %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, msg]
	_lines.append(line)
	if _lines.size() > KEEP:
		_lines = _lines.slice(_lines.size() - KEEP)
	var f := FileAccess.open(CRUMBS, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines) + "\n")
		f.flush()
	print("[crumb] ", line)


func _lock(on: bool) -> void:
	if on:
		var f := FileAccess.open(LOCK, FileAccess.WRITE)
		if f:
			f.store_string(str(Time.get_unix_time_from_system()))
			f.flush()
	elif FileAccess.file_exists(LOCK):
		DirAccess.remove_absolute(LOCK)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_PREDELETE:
			crumb("paused/closing")
			_lock(false)
		NOTIFICATION_APPLICATION_RESUMED:
			crumb("resumed")
			_lock(true)


## Text a player can paste to the developer.
func report() -> String:
	var s := "AJEYA crash report\n"
	s += "device: %s / %s / %s\n" % [OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name()]
	s += "version: %s\n\n-- last session --\n" % ProjectSettings.get_setting("application/config/version", "?")
	var lines := previous_crumbs.split("\n")
	s += "\n".join(lines.slice(maxi(0, lines.size() - 40)))
	var log_tail := _last_log_tail()
	if log_tail != "":
		s += "\n-- log --\n" + log_tail
	return s


func _last_log_tail() -> String:
	var d := DirAccess.open("user://logs")
	if d == null:
		return ""
	var files := []
	for f in d.get_files():
		if f.ends_with(".log") and f != "godot.log":
			files.append(f)
	if files.is_empty():
		return ""
	files.sort()
	var txt := FileAccess.get_file_as_string("user://logs/" + files[-1])
	var keep := []
	for l in txt.split("\n"):
		if "ERROR" in l or "SCRIPT" in l or "at:" in l or "crumb" in l or "signal" in l.to_lower():
			keep.append(l)
	return "\n".join(keep.slice(maxi(0, keep.size() - 40)))
