class_name Meeting
extends RefCounted
## Before a duel over a line: both say hello until each knows that the other has
## heard him. They only fight by the same rules. Then ready() is the duel.

const WORD := 0x59454a41          ## "AJEY"
const SIZE := 24
const EVERY := 6
const PATIENCE := 60 * 15

var seat := 0                    ## 0: he who waited, 1: he who came
var man := 0
var link: Object
var other := -1                  ## whom the other one has chosen
var problem := ""                ## in words for the player, when it cannot be
var trip := 0                    ## ticks there and back
var _me := 0                     ## a number nobody else has, for this meeting
var _him := 0
var _heard := false              ## he has my number
var _t := 0
var _his_t := 0


func _init(which: int, fighter: int, l: Object) -> void:
	seat = which
	man = fighter
	link = l
	_me = randi() | 1


static func sensible(b: PackedByteArray) -> bool:
	return b.size() == SIZE and b.decode_u32(0) == WORD


func session() -> int:
	return ((_me * 31 + _him) if seat == 0 else (_him * 31 + _me)) & 0xffffffff


## Once a tick. The duel when both are ready, else null.
func ready() -> Rollback:
	_t += 1
	for b: PackedByteArray in link.packets():
		if sensible(b):
			if b.decode_u16(4) != DuelMen.RULES:
				problem = "The two games are of different versions. Please update both."
				continue
			if b.decode_u8(6) == seat or b.decode_u8(7) >= DuelMen.ORDER.size():
				continue
			_him = b.decode_u32(8)
			other = b.decode_u8(7)
			_heard = b.decode_u32(12) == _me
			_his_t = b.decode_u32(16)
			if b.decode_u32(20) > 0:
				trip = clampi(_t - b.decode_u32(20), 0, 60)
		elif _him != 0 and b.size() > 4 and b.decode_u32(0) == session():
			_heard = true                # he has begun already: so he has heard me
	if problem == "" and _him == 0 and _t > PATIENCE:
		problem = "Nobody has answered."
	if _t % EVERY == 1 or _heard:
		_hello()
	if problem != "" or _him == 0 or not _heard:
		return null
	var c := DuelCore.new(man if seat == 0 else other, other if seat == 0 else man)
	return Rollback.new(c, seat, link, clampi(trip / 4, 1, 4), session())


func _hello() -> void:
	var b := PackedByteArray()
	b.resize(SIZE)
	b.encode_u32(0, WORD)
	b.encode_u16(4, DuelMen.RULES)
	b.encode_u8(6, seat)
	b.encode_u8(7, man)
	b.encode_u32(8, _me)
	b.encode_u32(12, _him)
	b.encode_u32(16, _t)
	b.encode_u32(20, _his_t)
	link.send(b)
