class_name ServerWire
extends RefCounted
## UDP to the arena's server, by name ("arena.example.org:47800"). The name is
## looked up beside the picture, which never stands still for it.

const PORT := 47800

var why := ""                    ## what is wrong, for the player
var _udp := PacketPeerUDP.new()
var _name := ""
var _port := PORT
var _asked := -1
var _there := false


func _init(address: String) -> void:
	var cut := address.rfind(":")
	_name = address if cut < 0 or address.count(":") > 1 else address.left(cut)
	if _name != address:
		_port = int(address.substr(cut + 1))
	if _name.is_valid_ip_address():
		_to(_name)
	else:
		_asked = IP.resolve_hostname_queue_item(_name)


func _to(ip: String) -> void:
	_there = _udp.bind(0) == OK and _udp.set_dest_address(ip, _port) == OK
	if not _there:
		why = "The arena cannot be reached from this network."


func _look() -> void:
	if _asked < 0:
		return
	var s := IP.get_resolve_item_status(_asked)
	if s == IP.RESOLVER_STATUS_WAITING:
		return
	if s == IP.RESOLVER_STATUS_DONE:
		_to(IP.get_resolve_item_address(_asked))
	else:
		why = "The arena cannot be found. Is the phone online?"
	IP.erase_resolve_item(_asked)
	_asked = -1


func send(b: PackedByteArray) -> void:
	_look()
	if _there:
		_udp.put_packet(b)


## Only the server is listened to.
func packets() -> Array:
	_look()
	var out := []
	for i in 128:
		if not _there or _udp.get_available_packet_count() == 0:
			break
		var b := _udp.get_packet()
		if _udp.get_packet_port() == _port and b.size() <= 200:
			out.append(b)
	return out


func close() -> void:
	if _asked >= 0:
		IP.erase_resolve_item(_asked)
		_asked = -1
	_udp.close()
	_there = false
