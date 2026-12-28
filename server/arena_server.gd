extends RefCounted
## The arena's server: finds two who fit, passes on what their thumbs do, plays
## the same duel along (DuelCore, the phones' own file) and alone says who has won.
##
## It has no picture and no clock of its own: tick(now) in milliseconds, and a
## wire with take() -> [[address, bytes], ...] and give(address, bytes). So a test
## can run a hundred players in a second.
##
## Kept on disk of a player: a random number, his strength, how many duels. No
## name, no address, nothing about the phone. Addresses live only in memory.

const W := preload("res://scripts/arena/arena_words.gd")
const C := preload("res://scripts/arena/duel_core.gd")
const R := preload("res://scripts/arena/rollback.gd")

const STALE := 4000              ## ms without asking again: he has gone from the queue
const RANKED_TRIP := 200         ## ms from phone to phone and back, for a duel that counts
const FAR_TRIP := 320            ## beyond this no duel is worth fighting
const FAR_AFTER := 10000         ## so long a near one is looked for first
const LOAD := 30000              ## for both to have the scene
const SILENT := 8000             ## nothing from him for so long, while the other still speaks: he has left
const HOLDUP := 20000            ## all the time in one duel the other had to wait for him
const LONGEST := 600000
const AGAIN := 500               ## how often a result is said until it is heard
const HOUR := 3600000
const SAME_PAIR := 3             ## duels an hour of the same two that count
const LEFT := 3                  ## duels left in an hour, then
const REST := 600000             ## a rest
const MOST_PACKETS := 240        ## from one address in a second

var wire: Object
var players := {}                ## id (hex) -> {k: secret, r, d, v, n}
var queue := {}                  ## id -> {addr, man, seen, since, trip}
var duels := []
var most_players := 2000         ## at once, in queue and duels
var changed := false             ## there is something to write to disk
var fought := 0
var voids := 0
var dropped := 0                 ## packets that made no sense
var _by_token := {}              ## token -> [duel, seat]
var _by_id := {}                 ## id -> duel
var _pairs := {}                 ## "a b" -> [times]
var _left := {}                  ## id -> [times]
var _key := PackedByteArray()
var _now := 0
var _next_pairing := 0
var _next_sweep := 0
var _rate := {}
var _rate_from := 0
var _crypto := Crypto.new()


func _init(w: Object) -> void:
	wire = w
	_key = _crypto.generate_random_bytes(32)


func tick(now: int) -> void:
	_now = now
	if now - _rate_from >= 1000:
		_rate_from = now
		_rate.clear()
	for p in wire.take():
		var n: int = _rate.get(p[0], 0) + 1
		_rate[p[0]] = n
		if n > MOST_PACKETS or not _read(p[0], p[1]):
			dropped += 1
	for d in duels.duplicate():
		_watch(d)
	if now >= _next_pairing:
		_next_pairing = now + 250
		_pair()
	if now >= _next_sweep:
		_next_sweep = now + 60000
		_sweep()


func here() -> int:
	return queue.size() + duels.size() * 2


# ------------------------------------------------------------------ at the door

func _read(addr: String, b: PackedByteArray) -> bool:
	if b.size() < 5 or b.size() > 200:
		return false
	var kind := W.kind_of(b)
	if kind == 0:
		return _presses(addr, b)
	match kind:
		W.SEEK, W.JOIN, W.LEAVE, W.DELETE:
			return _asked(kind, addr, b)
		W.LOADED, W.ACK, W.QUIT:
			if b.size() != 9 or not _by_token.has(b.decode_u32(5)):
				return false
			var at: Array = _by_token[b.decode_u32(5)]
			var d: Dictionary = at[0]
			var i: int = at[1]
			d.addr[i] = addr
			match kind:
				W.LOADED:
					d.loaded[i] = true
					if d.go > 0:
						_tell_go(d, i)
				W.ACK:
					if d.over:
						d.heard[i] = true
				W.QUIT:
					if not d.over:
						_left_it(d, i)
			return true
	return false


func _cookie(addr: String, minute: int) -> PackedByteArray:
	return _crypto.hmac_digest(HashingContext.HASH_SHA256, _key, ("%s %d" % [addr, minute]).to_utf8_buffer()).slice(0, 8)


## Nothing is remembered of anybody before he has answered to the address he claims, and proved his number.
func _asked(kind: int, addr: String, b: PackedByteArray) -> bool:
	if b.size() != W.ASK + (32 if kind == W.JOIN else 0):
		return false
	var rules := b.decode_u16(5)
	var man := b[7]
	var stamp := b.decode_u32(8)
	var id := b.slice(12, 28)
	var cookie := b.slice(28, 36)
	var proof := b.slice(36, 52)
	var echo := b.decode_u32(52)
	if man >= DuelMen.ORDER.size():
		return false
	var minute := _now / 60000
	if cookie != _cookie(addr, minute) and cookie != _cookie(addr, minute - 1):
		var a := W.begin(W.COOKIE)
		a.put_data(_cookie(addr, minute))
		wire.give(addr, a.data_array)
		return true
	var key := id.hex_encode()
	var secret: PackedByteArray
	if kind == W.JOIN:
		secret = b.slice(W.ASK)
		if W.id_of(secret) != id:
			return false
	elif players.has(key):
		secret = players[key].k
	else:
		wire.give(addr, W.begin(W.UNKNOWN).data_array)
		return true
	if W.proof(secret, id, cookie, kind, man) != proof:
		return false
	match kind:
		W.LEAVE:
			queue.erase(key)
			return true
		W.DELETE:
			if _by_id.has(key):
				return true                              # after the duel; he asks again
			players.erase(key)
			queue.erase(key)
			_left.erase(key)
			for p in _pairs.keys():
				if key in p:
					_pairs.erase(p)
			changed = true
			wire.give(addr, W.begin(W.DELETED).data_array)
			return true
	if rules != DuelMen.RULES:
		_refuse(addr, W.No.VERSION, 0)
		return true
	if _by_id.has(key):                                  # the good news was lost on the way
		var d: Dictionary = _by_id[key]
		var i: int = d.id.find(key)
		if not d.over:
			d.addr[i] = addr
			_tell_match(d, i)
			return true
		d.heard[i] = true                                # he looks for the next one already: he has done with that one
	var rest := _resting(key)
	if rest > 0:
		_refuse(addr, W.No.REST, ceili(rest / 1000.0))
		return true
	if not queue.has(key):
		if here() >= most_players:
			_refuse(addr, W.No.FULL, 0)
			return true
		queue[key] = {"addr": addr, "man": man, "seen": _now, "since": _now, "trip": -1}
	if not players.has(key):
		players[key] = {"k": secret, "r": ArenaRank.NEW.r, "d": ArenaRank.NEW.d, "v": ArenaRank.NEW.v, "n": 0}
		changed = true
	var q: Dictionary = queue[key]
	q.addr = addr
	q.man = man
	q.seen = _now
	if echo > 0:
		var t := (_now & 0xffffffff) - echo
		if t >= 0 and t < 5000:
			q.trip = t if q.trip < 0 else (q.trip * 3 + t) / 4
	var w := W.begin(W.WAITING)
	w.put_u32(stamp)
	w.put_u32(maxi(1, _now & 0xffffffff))
	w.put_u16(mini(here(), 65535))
	wire.give(addr, w.data_array)
	return true


func _refuse(addr: String, why: int, n: int) -> void:
	var a := W.begin(W.REFUSE)
	a.put_u8(why)
	a.put_u16(clampi(n, 0, 65535))
	wire.give(addr, a.data_array)


func _resting(id: String) -> int:
	var l: Array = _left.get(id, []).filter(func(t): return _now - t < HOUR)
	return l[-1] + REST - _now if l.size() >= LEFT else 0


# ------------------------------------------------------------------ who meets whom

## Who has waited longest chooses first. The longer he waits, the less alike they need to be.
func _pair() -> void:
	for id in queue.keys():
		if _now - queue[id].seen > STALE:
			queue.erase(id)
	var ids := queue.keys().filter(func(i): return queue[i].trip >= 0)
	ids.sort_custom(func(a, b): return queue[a].since < queue[b].since)
	var gone := {}
	for x in ids.size():
		var a: String = ids[x]
		if gone.has(a):
			continue
		var best := ""
		var least := INF
		for y in range(x + 1, ids.size()):
			var b: String = ids[y]
			if gone.has(b):
				continue
			var trip: int = queue[a].trip + queue[b].trip
			var long: int = mini(_now - queue[a].since, _now - queue[b].since) if trip > RANKED_TRIP else _now - queue[a].since
			if trip > FAR_TRIP or trip > RANKED_TRIP and long < FAR_AFTER:
				continue
			var gap := absf(players[a].r - players[b].r)
			if gap > 120.0 + long * 0.02 and long < 45000:    # 20 more for every second; in the end anybody
				continue
			var cost := gap + trip * 0.5
			if cost < least:
				least = cost
				best = b
		if best != "":
			gone[a] = true
			gone[best] = true
			_begin(a, best)


func _new_token() -> int:
	while true:
		var t := _crypto.generate_random_bytes(4).decode_u32(0)
		if t != 0 and t != W.WORD and not _by_token.has(t):
			return t
	return 0


func _begin(a: String, b: String) -> void:
	if _crypto.generate_random_bytes(1)[0] & 1:          # which side is a matter of luck
		var t := a
		a = b
		b = t
	var qa: Dictionary = queue[a]
	var qb: Dictionary = queue[b]
	queue.erase(a)
	queue.erase(b)
	var trip: int = qa.trip + qb.trip
	var pair := "%s %s" % [mini_of(a, b), maxi_of(a, b)]
	var met: Array = _pairs.get(pair, []).filter(func(t): return _now - t < HOUR)
	var d := {"id": [a, b], "addr": [qa.addr, qb.addr], "man": [qa.man, qb.man], "token": [0, 0], "loaded": [false, false], "heard": [false, false],
			"core": C.new(qa.man, qb.man), "tick": 0, "press": [PackedByteArray(), PackedByteArray()], "last": [_now, _now], "talk": [_now, _now], "held": [0, 0], "seen": _now,
			"sums": {}, "wrong": [false, false], "ranked": trip <= RANKED_TRIP and met.size() < SAME_PAIR, "pair": pair,
			"delay": clampi(roundi(trip / 2.0 / 16.7 / 2.0), 1, 4), "made": _now, "go": 0, "over": false, "said": 0, "ended": 0, "words": [null, null], "told": 0}
	for i in 2:
		d.token[i] = _new_token()
		_by_token[d.token[i]] = [d, i]
		_by_id[d.id[i]] = d
	duels.append(d)
	for i in 2:
		_tell_match(d, i)


static func mini_of(a: String, b: String) -> String:
	return a if a < b else b


static func maxi_of(a: String, b: String) -> String:
	return b if a < b else a


func _tell_match(d: Dictionary, i: int) -> void:
	var w := W.begin(W.MATCH)
	w.put_u32(d.token[i])
	w.put_u8(i)
	w.put_u8(d.man[1 - i])
	w.put_u8(d.delay)
	w.put_u8(int(d.ranked))
	var him: Dictionary = players[d.id[1 - i]]
	w.put_16(roundi(him.r) if him.n >= 5 else -1)
	wire.give(d.addr[i], w.data_array)


func _tell_go(d: Dictionary, i: int) -> void:
	var w := W.begin(W.GO)
	w.put_u32(d.token[i])
	wire.give(d.addr[i], w.data_array)


# ------------------------------------------------------------------ the duel

## A packet of Rollback on its way through. What goes on is not what came but what
## is written down here: he cannot tell the other one something else than the referee.
func _presses(addr: String, b: PackedByteArray) -> bool:
	var token := b.decode_u32(0)
	if not _by_token.has(token) or b.size() < R.PACKET + 8:
		return false
	var d: Dictionary = _by_token[token][0]
	var i: int = _by_token[token][1]
	var n := b[16]
	var first := b.decode_u32(12)
	if n > R.SENT or b.size() != R.PACKET + n + 8 or d.go == 0:
		return false
	var mine: PackedByteArray = d.press[i]
	var his: PackedByteArray = d.press[1 - i]
	if first > mine.size() or first + n > his.size() + R.WINDOW + R.SENT + 8:
		return false
	d.talk[i] = _now
	d.addr[i] = addr                                     # from Wi-Fi to mobile in the middle of it: the same man
	for k in n:
		if first + k == mine.size():
			mine.append(b[R.PACKET + k] & 0x7f)
			d.last[i] = _now
		else:
			b[R.PACKET + k] = mine[first + k]
	d.press[i] = mine
	var at := b.decode_u32(R.PACKET + n)
	if at > 0 and d.sums.has(at) and d.sums[at] != b.decode_u32(R.PACKET + n + 4):
		d.wrong[i] = true
	b.encode_u32(R.PACKET + n, 0)                        # the referee compares, not the other phone
	b.encode_u32(R.PACKET + n + 4, 0)
	b.encode_u32(0, d.token[1 - i])
	wire.give(d.addr[1 - i], b)
	return true


func _watch(d: Dictionary) -> void:
	if d.over:
		if _now - d.said >= AGAIN:
			d.said = _now
			for i in 2:
				if not d.heard[i]:
					wire.give(d.addr[i], d.words[i])
		if (d.heard[0] and d.heard[1]) or _now - d.ended > 15000:
			for i in 2:
				_by_token.erase(d.token[i])
				if is_same(_by_id.get(d.id[i]), d):
					_by_id.erase(d.id[i])
			duels.erase(d)
		return
	if d.go == 0:
		if d.loaded[0] and d.loaded[1]:
			d.go = _now
			d.last = [_now, _now]
			d.talk = [_now, _now]
			d.seen = _now
			for i in 2:
				_tell_go(d, i)
		elif _now - d.made > LOAD:
			_end(d, 0, W.Why.NOT_LOADED)
		return
	# play along as far as both are known
	var core: DuelCore = d.core
	var far := mini(d.press[0].size(), d.press[1].size())
	while d.tick < far and core.result() == 0:
		if d.tick % R.CHECK_EVERY == 0 and d.tick > 0:
			d.sums[d.tick] = core.checksum()
			d.sums.erase(d.tick - R.CHECK_EVERY * 40)
		core.step(d.press[0][d.tick], d.press[1][d.tick])
		d.tick += 1
	if d.wrong[0] or d.wrong[1]:
		# one of them plays another duel than the referee: it is lost for him. Both: then the fault is ours
		_end(d, 0 if d.wrong[0] and d.wrong[1] else 2 if d.wrong[0] else 1, W.Why.DIFFERED)
		return
	if core.result() != 0:
		_end(d, core.result(), W.Why.FOUGHT)
		return
	var since: int = _now - d.seen
	d.seen = _now
	var a: int = d.press[0].size()
	var b: int = d.press[1].size()
	if absi(a - b) > R.WINDOW - 2:                       # one waits for the other: whose fault is it?
		d.held[0 if a < b else 1] += since
	for i in 2:
		if d.held[i] > HOLDUP or _now - d.talk[i] > SILENT and d.talk[1 - i] - d.talk[i] > SILENT - 2000:
			_left_it(d, i)
			return
	if _now - d.last[0] > SILENT + 3000 and _now - d.last[1] > SILENT + 3000:
		_end(d, 0, W.Why.TOO_LONG)
	elif _now - d.go > LONGEST:
		_end(d, 0, W.Why.TOO_LONG)


func _left_it(d: Dictionary, i: int) -> void:
	var l: Array = _left.get(d.id[i], []).filter(func(t): return _now - t < HOUR)
	l.append(_now)
	_left[d.id[i]] = l
	_end(d, 2 - i, W.Why.HE_LEFT)


## `who`: 1, 2, 3 for nobody, 0: it does not count at all.
func _end(d: Dictionary, who: int, why: int) -> void:
	d.over = true
	d.ended = _now
	d.said = _now - AGAIN
	if who == 0:
		voids += 1
	else:
		fought += 1
	var a: Dictionary = players[d.id[0]]
	var b: Dictionary = players[d.id[1]]
	var old := [roundi(a.r), roundi(b.r)]
	if who != 0 and d.ranked:
		var s := 1.0 if who == 1 else 0.0 if who == 2 else 0.5
		var na := ArenaRank.after(a, b, s)
		var nb := ArenaRank.after(b, a, 1.0 - s)
		a.merge(na, true)
		b.merge(nb, true)
		var met: Array = _pairs.get(d.pair, []).filter(func(t): return _now - t < HOUR)
		met.append(_now)
		_pairs[d.pair] = met
	if who != 0:
		a.n += 1
		b.n += 1
		changed = true
	for i in 2:
		var w := W.begin(W.RESULT)
		w.put_u32(d.token[i])
		w.put_u8(0 if who == 0 else 3 if who == 3 else 1 if who == i + 1 else 2)
		w.put_u8(W.Why.YOU_LEFT if why == W.Why.HE_LEFT and who != i + 1 else why)
		w.put_u8(int(d.ranked and who != 0))
		w.put_16(old[i])
		w.put_16(roundi(players[d.id[i]].r))
		w.put_u16(mini(players[d.id[i]].n, 65535))
		d.words[i] = w.data_array


func _sweep() -> void:
	for m in [_pairs, _left]:
		for k in m.keys():
			m[k] = m[k].filter(func(t): return _now - t < HOUR)
			if m[k].is_empty():
				m.erase(k)


# ------------------------------------------------------------------ the book

func book() -> String:
	var out := {}
	for id in players:
		var p: Dictionary = players[id]
		out[id] = [p.k.hex_encode(), p.r, p.d, p.v, p.n]
	return JSON.stringify(out)


## False: the book cannot be read. Then the server must not start and write an empty one over it.
func open_book(text: String) -> bool:
	var got: Variant = JSON.parse_string(text)
	if not got is Dictionary:
		return false
	for id in got:
		var e: Array = got[id]
		players[id] = {"k": str(e[0]).hex_decode(), "r": float(e[1]), "d": float(e[2]), "v": float(e[3]), "n": int(e[4])}
	return true
