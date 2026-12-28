class_name UdpLink
extends RefCounted
## The plain line between two phones: UDP, nothing promised, as Rollback likes it.
## It talks to one address only. Not reachable from the game yet: the store
## version has no permission for the network (documentation/MULTIPLAYER_PLAN.md).

const MOST := 200                ## bytes; no packet of ours is longer
const AT_ONCE := 64              ## read in one tick at most: a flood must not stop the picture

var _udp := PacketPeerUDP.new()
var _known := ""
var _port := 0
var sent := 0
var strangers := 0


## Waits at a port for the first who says something sensible. False: the port is taken.
func wait_at(port: int, at := "*") -> bool:
	return _udp.bind(port, at) == OK


func reach(address: String, port: int) -> bool:
	_known = address
	_port = port
	return _udp.bind(0) == OK and _udp.set_dest_address(address, port) == OK


func send(b: PackedByteArray) -> void:
	if _port > 0:
		sent += 1
		_udp.put_packet(b)


func packets() -> Array:
	var out := []
	for i in AT_ONCE:
		if _udp.get_available_packet_count() == 0:
			break
		var b := _udp.get_packet()
		var from := _udp.get_packet_ip()
		var port := _udp.get_packet_port()
		if b.size() > MOST:
			continue
		if _port == 0:
			if not Meeting.sensible(b):
				strangers += 1
				continue
			_known = from
			_port = port
			_udp.set_dest_address(from, port)
		if from == _known and port == _port:
			out.append(b)
		else:
			strangers += 1
	return out


func close() -> void:
	_udp.close()
