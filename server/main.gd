extends Node
## Runs the arena's server at one UDP port.  ARENA_PORT (47800), ARENA_BOOK (user://players.json)

const Server := preload("res://server/arena_server.gd")

var _wire := Wire.new()
var _server: RefCounted
var _file := ""
var _write := 0
var _say := 0


func _ready() -> void:
	Engine.max_fps = 500             # a packet waits two thousandths of a second at most
	_file = OS.get_environment("ARENA_BOOK") if OS.has_environment("ARENA_BOOK") else "user://players.json"
	var port := int(OS.get_environment("ARENA_PORT")) if OS.has_environment("ARENA_PORT") else 47800
	_server = Server.new(_wire)
	if FileAccess.file_exists(_file) and not _server.open_book(FileAccess.get_file_as_string(_file)):
		printerr("The book of players cannot be read: ", _file)
		get_tree().quit(2)
		return
	if not _wire.open(port):
		printerr("Port %d is taken" % port)
		get_tree().quit(3)
		return
	print("The arena is open at port %d, %d players in the book, rules %d" % [port, _server.players.size(), DuelMen.RULES])


func _process(_delta: float) -> void:
	if _server == null:
		return
	var now := Time.get_ticks_msec() + 1000
	_server.tick(now)
	if now >= _write:
		_write = now + 10000
		save()
	if now >= _say:
		_say = now + 60000
		print("waiting %d, duels %d, fought %d, void %d, thrown away %d" % [_server.queue.size(), _server.duels.size(), _server.fought, _server.voids, _server.dropped])


func _exit_tree() -> void:
	save()


## Beside the old one first, then in its place.
func save() -> void:
	if _server == null or not _server.changed:
		return
	var f := FileAccess.open(_file + ".new", FileAccess.WRITE)
	if f == null or not f.store_string(_server.book()):
		printerr("The book cannot be written")
		return
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(_file + ".new"), ProjectSettings.globalize_path(_file)) == OK:
		_server.changed = false


class Wire extends RefCounted:
	var _udp := PacketPeerUDP.new()

	func open(port: int) -> bool:
		return _udp.bind(port, "*", 1 << 20) == OK

	func take() -> Array:
		var out := []
		while _udp.get_available_packet_count() > 0 and out.size() < 4000:
			var b := _udp.get_packet()
			out.append(["%s|%d" % [_udp.get_packet_ip(), _udp.get_packet_port()], b])
		return out

	func give(addr: String, b: PackedByteArray) -> void:
		var p := addr.rsplit("|", true, 1)
		_udp.set_dest_address(p[0], int(p[1]))
		_udp.put_packet(b)
