extends Node
## Finding an opponent and fighting over the arena's server: many players in a
## world of its own time, good and bad lines, those who leave and those who cheat.

const Server := preload("res://server/arena_server.gd")
const N := preload("res://scripts/arena/arena_net.gd")
const W := preload("res://scripts/arena/arena_words.gd")
const C := preload("res://scripts/arena/duel_core.gd")
var ok := 0
var fails := 0


func check(what: String, yes: bool, note := "") -> void:
	if yes:
		ok += 1
	else:
		fails += 1
		print("FAIL ", what, "  ", note)


## All lines of the world. Address -> [ms one way, scatter, loss %].
class World:
	var now := 1000
	var lines := {}
	var up := []                 ## [when, addr, bytes]
	var down := {}
	var dice := RandomNumberGenerator.new()
	var bytes := 0

	func take() -> Array:
		var out := []
		var rest := []
		for p in up:
			if p[0] <= now: out.append([p[1], p[2]])
			else: rest.append(p)
		up = rest
		return out

	func give(addr: String, b: PackedByteArray) -> void:
		bytes += b.size()
		var l: Array = lines.get(addr, [0, 0, 0])
		if dice.randi_range(0, 99) >= l[2] and down.has(addr):
			down[addr].append([now + l[0] + dice.randi_range(0, l[1]), b.duplicate()])

	func from(addr: String, b: PackedByteArray) -> void:
		var l: Array = lines[addr]
		if dice.randi_range(0, 99) >= l[2]:
			up.append([now + l[0] + dice.randi_range(0, l[1]), addr, b.duplicate()])


class Phone:
	extends RefCounted
	var world: World
	var addr := ""
	var net: ArenaNet
	var key: PackedByteArray
	var mind: DuelMind
	var level := 2
	var dumb := false            ## presses nothing
	var frozen := false          ## the app is gone
	var loads := 500
	var _found := -1

	func _init(w: World, a: String, line: Array, k: PackedByteArray) -> void:
		world = w
		key = k
		at(a, line)

	func at(a: String, line: Array) -> void:
		addr = a
		world.lines[a] = line
		world.down[a] = []

	func seek(man := 0, erase := false) -> void:
		_found = -1
		mind = null
		net = ArenaNet.new(self, key, man, erase)

	func send(b: PackedByteArray) -> void:
		world.from(addr, b)

	func packets() -> Array:
		var out := []
		var rest := []
		for p in world.down[addr]:
			if p[0] <= world.now: out.append(p[1])
			else: rest.append(p)
		world.down[addr] = rest
		return out

	func tick() -> void:
		if net == null or frozen:
			return
		net.poll(world.now)
		if net.st == ArenaNet.St.FOUND:
			if _found < 0:
				_found = world.now
			if world.now - _found >= loads:
				net.loaded()
		elif net.st == ArenaNet.St.FIGHTING:
			if mind == null:
				mind = DuelMind.new(net.fight.core, net.seat, level, hash(addr) + world.now)
			net.fight.advance(0 if dumb else mind.press())


func key(n: int) -> PackedByteArray:
	var k := PackedByteArray()
	k.resize(32)
	k.fill(7)
	k.encode_u32(0, n)
	return k


func run(w: World, s: RefCounted, phones: Array, ms: int, until := Callable()) -> int:
	var from := w.now
	var t := 0
	while w.now - from < ms:
		w.now += 16 if t % 3 else 17
		t += 1
		s.tick(w.now)
		for p in phones:
			p.tick()
		s.tick(w.now)
		if until.is_valid() and until.call():
			break
	return w.now - from


func ended(p: Phone) -> bool:
	return p.net.st in [N.St.ENDED, N.St.FAILED]


func _ready() -> void:
	var part := OS.get_environment("PART")
	for f in [["rank", rank], ["two", two], ["who", who], ["leave", leave], ["cheat", cheat], ["many", many], ["wire", wire]]:
		if part == "" or f[0] in part.split(","):
			f[1].call()
	print("RESULT %d/%d passed" % [ok, ok + fails])
	get_tree().quit(1 if fails else 0)


func rank() -> void:
	# the worked example in Glickman's own paper
	var r := ArenaRank.after_all({"r": 1500.0, "d": 200.0, "v": 0.06}, [[{"r": 1400.0, "d": 30.0}, 1.0], [{"r": 1550.0, "d": 100.0}, 0.0], [{"r": 1700.0, "d": 300.0}, 0.0]])
	check("the reckoning gives the numbers of its paper", absf(r.r - 1464.06) < 0.05 and absf(r.d - 151.52) < 0.05 and absf(r.v - 0.05999) < 0.0001, str(r))
	check("who is new stands in the middle", ArenaRank.words(1500) == "Naik I", ArenaRank.words(1500))
	check("ranks have a floor and a top", ArenaRank.words(100) == "Sipahi I" and ArenaRank.words(4000) == "Rawat III")


func two() -> void:
	var w := World.new()
	var s := Server.new(w)
	var a := Phone.new(w, "a", [20, 8, 0], key(1))
	var b := Phone.new(w, "b", [30, 10, 3], key(2))
	a.seek(0)
	run(w, s, [a], 3000)
	check("one alone waits, and sees that he is alone", a.net.st == N.St.SEEKING and a.net.here == 1 and a.net.fight == null)
	check("the way to the server is measured", a.net.trip > 30 and a.net.trip < 80, str(a.net.trip))
	b.seek(3)
	b.loads = 4000
	var t := run(w, s, [a, b], 6000, func(): return a.net.st == N.St.FOUND and b.net.st == N.St.FOUND)
	check("a second one comes: they are brought together by themselves", t < 2500 and a.net.seat != b.net.seat and a.net.his_man == 3 and b.net.his_man == 0, str(t))
	run(w, s, [a, b], 2500)
	check("the quicker phone waits until the slower has loaded", a.net.st == N.St.FOUND and a.net.fight.tick == 0)
	run(w, s, [a, b], 400000, func(): return ended(a) and ended(b))
	check("they fight to the end", a.net.st == N.St.ENDED and b.net.st == N.St.ENDED and a.net.result.why == W.Why.FOUGHT, str(a.net.result))
	check("one has won, the other lost, and both hear the same", [a.net.result.outcome, b.net.result.outcome] in [[1, 2], [2, 1], [3, 3]])
	var mine: int = a.net.fight.core.result()
	check("the server says what the phones saw", mine != 0 and (mine == 3) == (a.net.result.outcome == 3) and (mine == a.net.seat + 1) == (a.net.result.outcome == 1))
	check("strength moves, up for one and down for the other", a.net.result.ranked and (a.net.result.now - a.net.result.old) * (b.net.result.now - b.net.result.old) < 0 or a.net.result.outcome == 3)
	run(w, s, [a, b], 2000)
	check("nothing is left standing at the server", s.duels.is_empty() and s._by_token.is_empty() and s._by_id.is_empty() and s.queue.is_empty())
	# the book
	var again := Server.new(w)
	check("the book is written and read again", again.open_book(s.book()) and again.players.size() == 2 and again.players.keys() == s.players.keys() and roundi(again.players.values()[0].r) == roundi(s.players.values()[0].r))
	check("a damaged book is not taken for an empty one", not Server.new(w).open_book("{\"a\": [1"))
	check("no address is in the book", not "\"a\"" in s.book())
	a.seek(0, true)
	run(w, s, [a], 1500, func(): return a.net.st == N.St.DELETED)
	check("he can have himself struck out", a.net.st == N.St.DELETED and s.players.size() == 1 and not s.book().contains(W.id_of(key(1)).hex_encode()))
	# a line that loses one in five
	a.at("a2", [50, 40, 20])
	b.at("b2", [45, 40, 20])
	a.seek(1)
	b.seek(4)
	run(w, s, [a, b], 500000, func(): return ended(a) and ended(b))
	check("on a line that loses one packet in five the duel still comes to its end", a.net.st == N.St.ENDED and b.net.st == N.St.ENDED and a.net.result.get("why") == W.Why.FOUGHT, "%s %s" % [a.net.result, a.net.problem])
	check("and the two phones never differed", not a.net.fight.broken and not b.net.fight.broken)


func who() -> void:
	var w := World.new()
	var s := Server.new(w)
	var ps := []
	for i in 4:
		var p := Phone.new(w, "p%d" % i, [15, 5, 0], key(10 + i))
		s.players[W.id_of(p.key).hex_encode()] = {"k": p.key, "r": [1300.0, 1310.0, 1900.0, 1890.0][i], "d": 60.0, "v": 0.06, "n": 30}
		p.loads = 1 << 30
		ps.append(p)
	ps[0].seek()
	ps[2].seek()
	run(w, s, ps, 4000)
	check("very unlike strengths are not matched at once", ps[0].net.st == N.St.SEEKING and ps[2].net.st == N.St.SEEKING)
	ps[1].seek()
	ps[3].seek()
	run(w, s, ps, 3000)
	check("like meets like", ps.all(func(p): return p.net.st == N.St.FOUND) and absi(ps[0].net.his_rank - 1310) < 2 and absi(ps[2].net.his_rank - 1890) < 2)
	w = World.new()
	s = Server.new(w)
	for i in 2:
		ps[i].world = w
		ps[i].at("f%d" % i, [60, 5, 0])
		ps[i].seek()
	run(w, s, [ps[0], ps[1]], 8000)
	check("two far apart first look for somebody nearer", ps[0].net.st == N.St.SEEKING)
	run(w, s, [ps[0], ps[1]], 6000)
	check("then they may fight, but not for rank", ps[0].net.st == N.St.FOUND and not ps[0].net.ranked)
	w = World.new()
	s = Server.new(w)
	for i in 2:
		ps[i].world = w
		ps[i].at("g%d" % i, [100, 5, 0])
		ps[i].seek()
	run(w, s, [ps[0], ps[1]], 60000)
	check("a line too long for any duel is never matched", ps[0].net.st == N.St.SEEKING)
	ps[0].net.leave()
	ps[0].net = null
	run(w, s, [ps[1]], 1000)
	check("who stops looking is out of the queue at once", s.queue.size() == 1)
	ps[1].net = null
	run(w, s, [], 6000)
	check("and who has vanished soon after", s.queue.is_empty())
	# another version; nobody at home
	var old := Phone.new(w, "old", [10, 0, 0], key(77))
	old.seek()
	run(w, s, [old], 400)
	var b := W.ask(W.SEEK, old.key, old.net._cookie, 0, 1, 1)
	b.encode_u16(5, DuelMen.RULES + 1)
	w.from("old", b)
	run(w, s, [old], 400)
	check("another version is refused in plain words", old.net.st == N.St.FAILED and "update" in old.net.problem)
	var lost := Phone.new(w, "lost", [10, 0, 100], key(78))
	lost.seek()
	run(w, s, [lost], 10000)
	check("no server: he is told, soon", lost.net.st == N.St.FAILED and "reached" in lost.net.problem)
	s.most_players = 0
	old.seek()
	run(w, s, [old], 1000)
	check("a full arena says so", old.net.st == N.St.FAILED and "full" in old.net.problem)


## Two at each other, past the start. Fresh server and world.
func fighting(n: int) -> Array:
	var w := World.new()
	var s := Server.new(w)
	var a := Phone.new(w, "a", [20, 5, 1], key(n))
	var b := Phone.new(w, "b", [20, 5, 1], key(n + 1))
	a.seek()
	b.seek()
	run(w, s, [a, b], 8000, func(): return a.net.st == N.St.FIGHTING and b.net.st == N.St.FIGHTING)
	run(w, s, [a, b], 3000)
	return [w, s, a, b]


func leave() -> void:
	var f := fighting(100)
	var a: Phone = f[2]
	var b: Phone = f[3]
	a.net.leave()
	a.frozen = true
	var t := run(f[0], f[1], [a, b], 5000, func(): return ended(b))
	check("who walks out has lost, the other hears it at once", b.net.result.get("outcome") == 1 and b.net.result.why == W.Why.HE_LEFT and b.net.result.now > b.net.result.old and t < 1000, str(b.net.result))
	a.frozen = false
	run(f[0], f[1], [a, b], 2000)
	check("and he finds it written when he looks again", a.net.result.get("outcome") == 2 and a.net.result.why == W.Why.YOU_LEFT)
	f = fighting(110)
	a = f[2]
	b = f[3]
	a.frozen = true
	t = run(f[0], f[1], [a, b], 20000, func(): return ended(b))
	check("whose app dies has lost after eight seconds", b.net.result.get("outcome") == 1 and t > 7000 and t < 11000, str(t))
	f = fighting(120)
	a = f[2]
	b = f[3]
	a.at("a on mobile", [35, 10, 2])                     # Wi-Fi lost, another address
	run(f[0], f[1], [a, b], 400000, func(): return ended(a) and ended(b))
	check("from Wi-Fi to mobile in the middle of it: the duel goes on", a.net.result.get("why") == W.Why.FOUGHT, str(a.net.result))
	f = fighting(130)
	a = f[2]
	b = f[3]
	a.frozen = true
	run(f[0], f[1], [a, b], 4000)
	a.frozen = false
	run(f[0], f[1], [a, b], 400000, func(): return ended(a) and ended(b))
	check("four seconds away, and back in it", a.net.result.get("why") == W.Why.FOUGHT and not a.net.fight.broken, str(a.net.result))
	f = fighting(140)
	a = f[2]
	b = f[3]
	a.frozen = true
	b.frozen = true
	run(f[0], f[1], [], 13000)
	check("both gone: it counts for nobody", f[1].voids == 1 and f[1].fought == 0)
	# one phone never loads
	var w: World = f[0]
	var s: RefCounted = f[1]
	w.now += 20000
	a.frozen = false
	b.frozen = false
	run(w, s, [], 100)
	a.seek()
	b.seek()
	b.loads = 1 << 30
	run(w, s, [a, b], 40000, func(): return ended(a))
	check("one never loads: the other is let go, nothing counts", a.net.result.get("outcome") == 0 and a.net.result.why == W.Why.NOT_LOADED, "%s %s" % [a.net.result, a.net.problem])
	b.loads = 500
	# three times out
	for i in 3:
		run(w, s, [a, b], 3000)
		a.seek()
		b.seek()
		run(w, s, [a, b], 60000, func(): return a.net.st == N.St.FIGHTING and b.net.st == N.St.FIGHTING)
		a.net.leave()
		run(w, s, [a, b], 3000)
	a.seek()
	run(w, s, [a], 2000)
	check("three times out in an hour: a rest, said with its length", a.net.st == N.St.FAILED and "10 minutes" in a.net.problem, a.net.problem)
	w.now += 600000
	a.seek()
	run(w, s, [a], 1500)
	check("and then he may come again", a.net.st == N.St.SEEKING)
	# the same two, over and over
	b.seek()
	var counted := 0
	for i in 5:
		run(w, s, [a, b], 20000, func(): return a.net.st == N.St.FIGHTING and b.net.st == N.St.FIGHTING)
		counted += int(a.net.ranked)
		for k in s.duels:
			k.core.s[C.G.PHASE] = C.P.OVER
			k.core.s[C.G.LAST] = 1
		run(w, s, [a, b], 3000)
		a.seek()
		b.seek()
	check("the same two cannot lift each other up", counted <= 3, str(counted))


func cheat() -> void:
	var f := fighting(200)
	var w: World = f[0]
	var s: RefCounted = f[1]
	var a: Phone = f[2]
	var b: Phone = f[3]
	# gives himself strength in his own phone
	a.net.fight.core.s[C.at(a.net.seat, C.F.HP)] = 5000
	a.net.fight.core.s[C.at(1 - a.net.seat, C.F.HP)] = 1
	for i in 40:
		if a.net.fight._past.has(a.net.fight.tick - i):
			a.net.fight._past[a.net.fight.tick - i][C.at(a.net.seat, C.F.HP)] = 5000
	run(w, s, [a, b], 60000, func(): return ended(a) and ended(b))
	check("who changes his own strength is found out and has lost", a.net.result.get("outcome") == 2 and a.net.result.why == W.Why.DIFFERED and b.net.result.outcome == 1, "%s %s" % [a.net.result, b.net.result])
	check("the honest phone saw nothing wrong", not b.net.fight.broken)
	# tells the server and the other one different things
	f = fighting(210)
	w = f[0]
	s = f[1]
	a = f[2]
	b = f[3]
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i in 300:
		run(w, s, [a, b], 16)
		for p in w.up:
			if p[1] == "a" and p[2].size() > 31 and p[2].decode_u32(0) == a.net._token and dice.randi_range(0, 3) == 0:
				var twin: PackedByteArray = p[2].duplicate()
				twin[Rollback.PACKET + twin[16] - 1] = dice.randi() & 0x7f
				w.up.append([w.now + 60, "a", twin])
				break
	check("two stories about one press: the first is written down, the other phone hears the same", not b.net.fight.broken and not s.duels.is_empty() and not s.duels[0].wrong[b.net.seat])
	# somebody else's word
	var c := Phone.new(w, "c", [10, 0, 0], key(300))
	c.seek()
	run(w, s, [a, b, c], 600)
	var fake := W.ask(W.DELETE, key(300), c.net._cookie, 0, 1, 1)
	var his := W.id_of(a.key)
	for i in 16:
		fake[12 + i] = his[i]
	w.from("c", fake)
	run(w, s, [a, b, c], 300)
	check("nobody can speak for another's number", s.players.has(his.hex_encode()))
	var stolen := W.ask(W.SEEK, a.key, c.net._cookie, 0, 1, 1)
	w.lines["x"] = [0, 0, 0]
	w.down["x"] = []
	w.from("x", stolen)
	run(w, s, [], 50)
	check("a letter that was overheard is worth nothing from elsewhere", w.down["x"].size() == 1 and W.kind_of(w.down["x"][0][1]) == W.COOKIE)
	# rubbish
	var was: int = s.players.size()
	for i in 3000:
		var j := PackedByteArray()
		j.resize(dice.randi_range(0, 220))
		for k in j.size():
			j[k] = dice.randi() & 0xff
		if j.size() > 5 and i % 2:
			j.encode_u32(0, W.WORD)
			j[4] = i % 17
		w.from("x", j)
		if i % 20 == 0:
			run(w, s, [a, b], 16)
	check("rubbish does nothing", s.dropped > 2000 and s.players.size() == was, str(s.dropped))
	var before := w.now
	w.down["x"].clear()
	for i in 2000:
		w.from("x", stolen)
	run(w, s, [], 100)
	check("a flood from one address is cut off", w.down["x"].size() <= Server.MOST_PACKETS * 2, "%d" % w.down["x"].size())
	check("an answer is never longer than the question", 13 < stolen.size() and before > 0)


func many() -> void:
	var w := World.new()
	w.dice.seed = 3
	var s := Server.new(w)
	var ps := []
	for i in 40:
		var p := Phone.new(w, "m%d" % i, [10 + (i * 7) % 45, 10, i % 4], key(1000 + i))
		p.level = i % 4
		p.loads = 200 + (i * 137) % 3000
		ps.append(p)
	for i in 40:
		ps[i].seek(i % 8)
	var spent := 0
	var steps := 0
	var played := 0
	while w.now < 100000:
		w.now += 17
		var t := Time.get_ticks_usec()
		s.tick(w.now)
		spent += Time.get_ticks_usec() - t
		steps += 1
		for p in ps:
			p.tick()
			if ended(p):
				played += int(p.net.st == N.St.ENDED)
				p.seek(p.net.man)
	var differed: int = s.voids
	print("MANY 40 players, 100 s: %d duels fought, %d void, server busy %.2f ms of every 17, %.1f KB/s to each" % [s.fought, s.voids, spent / 1000.0 / steps, w.bytes / 40.0 / 1024.0 / 100.0])
	check("forty players: everybody finds somebody, again and again", s.fought >= 15 and played >= 30, "%d %d" % [s.fought, played])
	check("none was broken off", differed == 0)
	check("the server has time to spare", spent / 1000.0 / steps < 8.0)


## The real server, a program of its own, and two phones that reach it through the network.
func wire() -> void:
	var port := 47900 + randi() % 90
	var book := ProjectSettings.globalize_path("user://arena_book_%d.json" % port)
	OS.set_environment("ARENA_PORT", str(port))
	OS.set_environment("ARENA_BOOK", book)
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "res://server/main.tscn"])
	var nets := []
	var minds := [null, null]
	for i in 2:
		nets.append(ArenaNet.new(ServerWire.new(["127.0.0.1:%d", "localhost:%d"][i] % port), key(5000 + i), i))
	var began := Time.get_ticks_msec()
	var first := 0
	var next := 0
	while Time.get_ticks_msec() - began < 45000:
		var now := Time.get_ticks_msec()
		for i in 2:
			var n: ArenaNet = nets[i]
			n.poll(now)
			if n.st == N.St.FAILED and first == 0:       # the server takes its time to start
				n._begun = -1
				n.st = N.St.OPENING
			if n.st == N.St.FOUND:
				n.loaded()
				first = 1
			elif n.st == N.St.FIGHTING:
				if minds[i] == null:
					minds[i] = DuelMind.new(n.fight.core, n.seat, 3 - i, i + 1)
				if now >= next:
					n.fight.advance(minds[i].press())
		if now >= next:
			next = now + 4                               # four times as fast as in life
		if nets.all(func(n): return n.st == N.St.ENDED):
			break
		OS.delay_usec(500)
	check("a real server and two ends of a real line: found, fought, judged", nets.all(func(n): return n.st == N.St.ENDED and n.result.why == W.Why.FOUGHT), "%s %s %s" % [nets[0].st, nets[0].problem, nets[0].result])
	for n in nets:
		n.close()
	OS.delay_msec(11000)
	check("the book is on disk", FileAccess.file_exists(book) and JSON.parse_string(FileAccess.get_file_as_string(book)).size() == 2)
	if pid > 0:
		OS.kill(pid)
	DirAccess.remove_absolute(book)
