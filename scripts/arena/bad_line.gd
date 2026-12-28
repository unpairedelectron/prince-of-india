class_name BadLine
extends RefCounted
## A line between two phones as bad as one likes, for tests and for practice:
## time to arrive, its scatter, loss, doubles. Its own dice, so a bad evening can
## be had again exactly.

class End:
	extends RefCounted
	var line: BadLine
	var side := 0

	func send(b: PackedByteArray) -> void:
		line._put(side, b)

	func packets() -> Array:
		return line._take(side)


var ends: Array[End] = []
var now := 0
var travel := 0                  ## ticks one way
var scatter := 0
var loss := 0                    ## of 100
var double := 0
var cut := false                 ## nothing gets through
var sent_bytes := 0
var sent := 0
var _air: Array = [[], []]       ## for each side what is on its way to it: [when, bytes]
var _dice := RandomNumberGenerator.new()


func _init(one_way := 0, jitter := 0, lost := 0, doubled := 0, seed_ := 1) -> void:
	travel = one_way
	scatter = jitter
	loss = lost
	double = doubled
	_dice.seed = seed_
	for i in 2:
		var e := End.new()
		e.line = self
		e.side = i
		ends.append(e)


func _put(from: int, b: PackedByteArray) -> void:
	sent += 1
	sent_bytes += b.size()
	if cut:
		return
	for k in 2 if _dice.randi_range(0, 99) < double else 1:
		if _dice.randi_range(0, 99) >= loss:
			_air[1 - from].append([now + travel + _dice.randi_range(0, scatter), b.duplicate()])


func _take(side: int) -> Array:
	var out := []
	var rest := []
	for p in _air[side]:
		if p[0] <= now:
			out.append(p[1])
		else:
			rest.append(p)
	_air[side] = rest
	return out


## Whoever makes the ends run into each other makes a reference that never dies.
func close() -> void:
	for e in ends:
		e.line = null
