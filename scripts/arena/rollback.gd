class_name Rollback
extends RefCounted
## Two phones, one duel. Each runs the whole duel itself and sends only what its
## own thumb did. What the other one does is guessed (he goes on as before); when
## the truth arrives and differs, the duel is taken back to that moment and played
## again up to now, within the same frame.
##
## The link is anything with send(PackedByteArray) and packets() -> Array of
## PackedByteArray. It may lose, double, delay and shuffle what it carries.

const WINDOW := 10               ## ticks he may run ahead of what he knows; then he waits
const SENT := 24                 ## how many of the newest presses go into each packet at most
const KEEP := 128                ## moments kept; more than any window
const CHECK_EVERY := 30
const PACKET := 22               ## bytes before the presses
const SILENT := 60 * 8           ## ticks without a word until he is held to be gone

var core: DuelCore
var me := 0                      ## which of the two sits here
var link: Object
var delay := 2                   ## ticks between thumb and deed, the same on both phones or not
var session := 0                 ## packets of another duel are thrown away

var tick := 0                    ## the next one to be played
var known := -1                  ## newest press of his without a gap before it
var _mine := {}                  ## tick -> press
var _his := {}
var _used := {}                  ## tick -> what was guessed for him when it was played
var _past := {}                  ## tick -> the state before it
var _acked := -1                 ## newest of mine that he has
var _sums := {}                  ## tick -> checksum, of moments that are final
var _his_sums := {}
var _quiet := 0
var _his_tick := 0
var _his_lead := 0
var _slow := 0

var _told := {}                  ## tick -> what happened in it, as it stands now
var _shown := {}                 ## what the eye has had already

var broken := false              ## the two duels differ: never hidden, the duel counts for nothing
var gone := false                ## nothing heard for too long
var turned_back := 0             ## how often, and
var most_back := 0               ## how far at most
var waited := 0
var bad := 0                     ## packets that made no sense
var _worst := -1


func _init(c: DuelCore, seat: int, l: Object, lag := 2, id := 0) -> void:
	core = c
	me = seat
	link = l
	delay = clampi(lag, 0, 6)
	session = id
	for t in delay:
		_mine[t] = 0


## What he is thought to do in a tick: what he did, or what he did last.
func _theirs(t: int) -> int:
	if t <= known:
		return _his[t]
	return int(_his.get(known, 0)) & (DuelCore.LEFT | DuelCore.RIGHT | DuelCore.BLOCK)


## Once a tick of the clock, with what the thumb says now. False: he had to wait.
func advance(press: int) -> bool:
	_listen()
	_quiet += 1
	gone = _quiet > SILENT
	if _worst >= 0:
		_again(_worst)
		_worst = -1
	_settle()
	if broken or gone or tick - known > WINDOW or _ahead():
		waited += 1
		_tell()
		return false
	_mine[tick + delay] = press & 0x7f
	_play()
	_tell()
	return true


## Whoever is ahead of the other gives up a tick now and then, so that the guessing is shared.
func _ahead() -> bool:
	_slow += 1
	var lead := (tick - _his_tick) - _his_lead
	if _slow >= 20 and lead >= 4:
		_slow = 0
		return true
	return false


func _play() -> void:
	_past[tick] = core.s.duplicate()
	var h := _theirs(tick)
	_used[tick] = h
	if me == 0:
		core.step(_mine[tick], h)
	else:
		core.step(h, _mine[tick])
	_told[tick] = core.told.duplicate(true)
	tick += 1


## What is new for eyes and ears. A blow is shown at once, even if it is only
## guessed; rounds and the end only when they are certain. Nothing is shown twice
## because a moment was played twice.
func news() -> Array:
	var out := []
	for t in range(maxi(0, tick - KEEP + 2), tick):
		for e in _told.get(t, []):
			var sure: bool = t <= known
			if e[0] in ["round", "over", "time", "fight"] and not sure:
				continue
			var key := "%s%d" % [e[0], e[1]]
			var last: int = _shown.get(key, -1000)
			if t > last + 7:
				_shown[key] = t
				out.append(e)
	return out


func _again(from: int) -> void:
	var now := tick
	turned_back += 1
	most_back = maxi(most_back, now - from)
	core.s = (_past[from] as PackedInt32Array).duplicate()
	tick = from
	while tick < now:
		_play()


## What is certain for both is compared now and then; what is old is forgotten.
func _settle() -> void:
	var sure := mini(known + 1, tick)                    # the state before this tick is final
	var at := sure - sure % CHECK_EVERY
	if at > 0 and not _sums.has(at) and (_past.has(at) or at == tick):
		var c := DuelCore.new()
		c.s = _past[at] if at < tick else core.s
		_sums[at] = c.checksum()
	for t in _his_sums.keys():
		if _sums.has(t):
			if _sums[t] != _his_sums[t]:
				broken = true
			_his_sums.erase(t)
	for d in [_past, _used, _his, _told]:
		d.erase(tick - KEEP)
	_mine.erase(mini(tick - KEEP, _acked))
	if _sums.size() > 40:
		_sums.erase(_sums.keys()[0])


func _tell() -> void:
	var newest := tick + delay - 1
	var first := maxi(_acked + 1, 0)
	var n := clampi(newest - first + 1, 0, SENT)
	var check := 0
	for t in _sums:
		check = maxi(check, t)
	var b := PackedByteArray()
	b.resize(PACKET + n)
	b.encode_u32(0, session)
	b.encode_u32(4, known + 1)
	b.encode_u32(8, tick)
	b.encode_u32(12, first)
	b.encode_u8(16, n)
	b.encode_s8(17, clampi(tick - _his_tick, -100, 100))
	b.encode_u32(18, 0)
	for i in n:
		b[PACKET + i] = _mine[first + i]
	b.append_array(_sum_bytes(check))
	link.send(b)


func _sum_bytes(t: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_u32(0, t)
	b.encode_u32(4, int(_sums.get(t, 0)))
	return b


func _listen() -> void:
	for p in link.packets():
		if not _read(p):
			bad += 1


## Nothing in a packet is believed before it is measured.
func _read(b: PackedByteArray) -> bool:
	if b.size() < PACKET + 8 or b.decode_u32(0) != session:
		return false
	var n := b.decode_u8(16)
	if n > SENT or b.size() != PACKET + n + 8:
		return false
	var ack := b.decode_u32(4) - 1
	var his_tick := b.decode_u32(8)
	var first := b.decode_u32(12)
	if ack > tick + delay - 1 or first > known + 1 or first + n - 1 > tick + WINDOW + 60:
		return false
	_quiet = 0
	_acked = maxi(_acked, ack)
	if his_tick >= _his_tick:
		_his_tick = his_tick
		_his_lead = b.decode_s8(17)
	for i in n:
		var t := first + i
		if t != known + 1:
			continue                                     # had that one already: the first word counts
		var press := b[PACKET + i] & 0x7f
		_his[t] = press
		known = t
		if t < tick and _used.get(t, press) != press and (_worst < 0 or t < _worst):
			_worst = t
	var check := b.decode_u32(PACKET + n)
	if check > 0 and _his_sums.size() < 60 and not _his_sums.has(check):
		_his_sums[check] = b.decode_u32(PACKET + n + 4)
	return true
