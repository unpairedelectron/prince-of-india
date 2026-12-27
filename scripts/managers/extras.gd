extends Node
## The later chapters' pictures, models and music. The version for Google Play has
## everything inside and never downloads. Only the small test APK holds just the
## menu, Haldighati and the endless ring; what the other six chapters need comes
## once over the network, in parts, and stays on the device. Every part is checked
## against its SHA-256 before it is used, and a dropped connection costs one part
## at most. In the editor and in the browser everything is there from the start.

signal changed

enum {WAITING, LOADING, FAILED, READY}

const LIST := "res://data/extras.json"
const DIR := "user://extras/"
const SCENE := "res://scenes/menus/fetch.tscn"

var state := READY
var why := ""                    ## what went wrong, in words for the player
var then := ""                   ## the scene that waits for the download
var base_url := ""
var parts: Array = []
var asked := false               ## the card was shown since the game started
var _have := 0                   ## bytes on the device, whole parts only
var _at := 0
var _tries := 0
var _http: HTTPRequest


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if not FileAccess.file_exists(LIST):
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	parts = d.parts
	base_url = d.url
	if ResourceLoader.exists(d.probe):
		_clear()
		return
	state = WAITING
	DirAccess.make_dir_recursive_absolute(DIR)
	_sweep()
	for p: Dictionary in parts:
		if _mount(p):
			_have += int(p.size)
	_look()


func ready() -> bool:
	return state == READY


## True if this scene cannot be opened yet.
func lacks(scene: String) -> bool:
	return state != READY and scene.begins_with("res://scenes/side/") and not scene.ends_with("/haldighati.tscn")


func total() -> int:
	var n := 0
	for p: Dictionary in parts:
		n += int(p.size)
	return n


func done() -> int:
	return _have + (maxi(_http.get_downloaded_bytes(), 0) if _http else 0)


func share() -> float:
	return clampf(float(done()) / maxf(total(), 1.0), 0.0, 1.0)


static func mb(bytes: int) -> String:
	return "%d MB" % ceili(bytes / 1000000.0)


func start() -> void:
	if state == LOADING or state == READY:
		return
	_tries = 0
	why = ""
	state = LOADING
	_at = 0
	_next()
	changed.emit()


## All is inside: what an earlier version downloaded only takes up room.
func _clear() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("ajeya-") and (f.ends_with(".pck") or f.ends_with(".pck.part")):
			DirAccess.remove_absolute(DIR + f)
	DirAccess.remove_absolute(DIR)           # goes only if it is empty now


## What is not in the list any more, or was cut short, is of no use.
func _sweep() -> void:
	var names := parts.map(func(p): return p.file)
	for f in DirAccess.get_files_at(DIR):
		if f not in names:
			DirAccess.remove_absolute(DIR + f)


func _mount(p: Dictionary) -> bool:
	if p.get("in", false):
		return true
	var path: String = DIR + p.file
	if not FileAccess.file_exists(path):
		return false
	if FileAccess.get_sha256(path) != p.sha256 or not ProjectSettings.load_resource_pack(path, false):
		DirAccess.remove_absolute(path)
		return false
	p["in"] = true
	return true


func _look() -> void:
	if parts.all(func(p): return p.get("in", false)):
		state = READY
		changed.emit()


func _next() -> void:
	while _at < parts.size() and parts[_at].get("in", false):
		_at += 1
	if _at >= parts.size():
		_look()
		return
	_http = HTTPRequest.new()
	_http.download_file = DIR + parts[_at].file + ".part"
	_http.download_chunk_size = 262144
	_http.body_size_limit = int(parts[_at].size)
	add_child(_http)
	_http.request_completed.connect(_came)
	if _http.request(base_url + parts[_at].file) != OK:
		_came.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _process(delta: float) -> void:
	if _http == null:
		return
	# nothing for twenty seconds: this connection is dead, whatever it says
	var n := _http.get_downloaded_bytes()
	_quiet = 0.0 if n != _last else _quiet + delta
	_last = n
	if _quiet > 20.0:
		_http.cancel_request()
		_came(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())


var _quiet := 0.0
var _last := -1


func _came(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if _http == null:
		return
	_http.queue_free()
	_http = null
	_quiet = 0.0
	_last = -1
	var p: Dictionary = parts[_at]
	var got: String = DIR + p.file + ".part"
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		DirAccess.rename_absolute(got, DIR + p.file)
		if _mount(p):
			_have += int(p.size)
			_tries = 0
			_next()
			changed.emit()
			return
	if FileAccess.file_exists(got):
		DirAccess.remove_absolute(got)
	_tries += 1
	if _tries < 3:
		get_tree().create_timer(1.5 * _tries).timeout.connect(_next)
		return
	state = FAILED
	if result == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR or result == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN:
		why = "There is no room for it on this device."
	elif code >= 400:
		why = "The files are not on the server at the moment (%d)." % code
	elif result == HTTPRequest.RESULT_SUCCESS:
		why = "A file arrived damaged."
	else:
		why = "No connection."
	changed.emit()
