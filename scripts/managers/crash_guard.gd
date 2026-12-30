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
var _file: FileAccess
var _worst_ms := 0.0
var _music_pos := 0.0
var _music_loops := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	# a browser tab is simply closed: no goodbye, so a leftover lock means nothing there
	previous_crashed = FileAccess.file_exists(LOCK) and not OS.has_feature("web")
	if FileAccess.file_exists(CRUMBS):
		previous_crumbs = FileAccess.get_file_as_string(CRUMBS)
	_lock(true)
	_file = FileAccess.open(CRUMBS, FileAccess.WRITE)
	crumb("start %s %s | %s | %s | %dx%d" % [ProjectSettings.get_setting("application/config/version", "?") + (" DEBUG" if OS.is_debug_build() else ""),
		OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(),
		DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y])
	if previous_crashed:
		crumb("previous session crashed -> safe mode")
	get_tree().node_added.connect(_on_node_added)
	OS.add_logger(_ErrorLog.new(self))
	crumb("engine %s, audio %s %d Hz, refresh %.0f Hz" % [Engine.get_version_info().string, AudioServer.get_driver_name(), AudioServer.get_mix_rate(), DisplayServer.screen_get_refresh_rate()])
	var hb := Timer.new()
	hb.wait_time = 1.0 if OS.is_debug_build() else 5.0
	hb.autostart = true
	hb.ignore_time_scale = true
	hb.timeout.connect(_heartbeat)
	add_child(hb)


func _process(_delta: float) -> void:
	_worst_ms = maxf(_worst_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	# a looping track jumping back to its start is worth a line of its own: 0.4.0 died there
	var m: AudioStreamPlayer = Audio._decks[Audio._deck].base
	if m and m.playing:
		var pos := m.get_playback_position()
		if pos < _music_pos - 1.0:
			_music_loops += 1
			crumb("music looped (%d)" % _music_loops)
		_music_pos = pos


## What the engine is doing, once a second in debug builds (5 s in release).
func _heartbeat() -> void:
	var line := "alive fps %d, worst cpu %.0f ms, draws %d, tris %dk, nodes %d, vram %d MB" % [Engine.get_frames_per_second(), _worst_ms,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
	_worst_ms = 0.0
	var hero := get_tree().get_first_node_in_group("hero3d") as Node3D
	if hero:
		line += ", x %.0f, foes %d" % [hero.global_position.x, get_tree().get_nodes_in_group("foe3d").size()]
		var lv := get_tree().current_scene
		if lv and "level_id" in lv:          # not by its class: this script starts before all others
			line += ", %s %s" % [lv.get("level_id"), lv.get("_phase")]
	if _music_pos > 0.0:
		line += ", music %.1f" % _music_pos
	crumb(line)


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
	if _file:
		_file.store_line(line)
		_file.flush()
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


## Text a player can paste to the developer. A message may cut it anywhere (30 Dec
## 2026: the end was gone, and with it the reason), so what matters comes first:
## why Android closed it, the last moments, and only then what went before.
func report() -> String:
	var s := "AJEYA crash report\n"
	s += "device: %s / %s / %s\n" % [OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name()]
	s += "version: %s\n" % ProjectSettings.get_setting("application/config/version", "?")
	var why := _file_text("exit_info.txt")
	if why != "":
		s += "\n-- why --\n" + "\n".join(Array(why.split("\n")).filter(func(l): return l.begins_with("reason=")).slice(0, 2)) + "\n"
	s += "\n-- the end --\n" + brief(previous_crumbs)
	for f in ["java_crash.txt", "exit_info.txt"]:
		var t := _file_text(f)
		if t != "":
			s += "\n-- %s --\n%s" % [f.get_basename(), t.left(5000)]
	var log_tail := _last_log_tail()
	if log_tail != "":
		s += "\n-- log --\n" + log_tail
	return s


## The last twelve lines as they are, newest first; of what was before them only what
## happened, and the pulse of the game once a minute.
static func brief(crumbs: String) -> String:
	var lines := Array(crumbs.split("\n", false))
	lines.reverse()
	var out := lines.slice(0, 12)
	var pulse := 0
	for l: String in lines.slice(12):
		if " alive " in l:
			pulse += 1
			if pulse % 12 != 0:
				continue
		elif "music looped" in l or " tap " in l:
			continue
		out.append(l)
		if out.size() >= 45:
			break
	return "\n".join(out) + "\n"


func _file_text(f: String) -> String:
	return FileAccess.get_file_as_string("user://" + f) if FileAccess.file_exists("user://" + f) else ""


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


## Engine errors and warnings go into the breadcrumbs too (file logging is
## not always available on phones), so a crash report shows what went wrong.
class _ErrorLog extends Logger:
	var _g: Node
	var _n := 0

	func _init(g: Node) -> void:
		_g = g

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		_n += 1
		if _n > 40:
			return
		var kind := "WARN" if error_type == ERROR_TYPE_WARNING else "ERR"
		var msg := "%s %s %s (%s:%d %s)" % [kind, code.left(120), rationale.left(120), file.get_file(), line, function]
		_g.call_deferred("crumb", msg)

	func _log_message(_message: String, _error: bool) -> void:
		pass
