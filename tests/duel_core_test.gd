extends Node
## The duel for two as pure arithmetic: its rules, its fairness, and two phones
## that play it over good, bad and broken lines.

var ok := 0
var fails := 0
const C := preload("res://scripts/arena/duel_core.gd")


func check(what: String, yes: bool, note := "") -> void:
	if yes:
		ok += 1
	else:
		fails += 1
		print("FAIL ", what, "  ", note)


## Two men in the ring at this distance, past the greeting.
func ring(gap := 1500, a := 0, b := 0) -> DuelCore:
	var c := C.new(a, b)
	while c.s[C.G.PHASE] == C.P.READY:
		c.step(0, 0)
	c.s[C.at(0, C.F.X)] = -gap / 2
	c.s[C.at(1, C.F.X)] = gap - gap / 2
	return c


## Plays presses given as {tick: [a, b]}, held until the next entry. Returns everything told.
func run(c: DuelCore, plan: Dictionary, ticks: int) -> Array:
	var now := [0, 0]
	var out := []
	for t in ticks:
		now = plan.get(t, now)
		c.step(now[0], now[1])
		out.append_array(c.told.duplicate(true))
	return out


func names(told: Array) -> Array:
	return told.map(func(e): return e[0])


func _ready() -> void:
	rules()
	fair()
	balance()
	lines()
	lies()
	meet()
	wire()
	speed()
	print("RESULT %d/%d passed" % [ok, ok + fails])
	get_tree().quit(1 if fails else 0)


func rules() -> void:
	var c := C.new()
	run(c, {0: [C.CUT, C.RIGHT]}, 60)
	check("before the word nobody moves or strikes", c.of(0, C.F.X) == -C.START and c.of(1, C.F.X) == C.START and c.of(1, C.F.HP) == C.FULL)
	c = ring()
	var told := run(c, {0: [C.CUT, 0], 2: [0, 0]}, 40)
	check("a cut lands and hurts", "hit" in names(told) and c.of(1, C.F.HP) == C.FULL - 62, str(told))
	c = ring()
	told = run(c, {0: [C.CUT, 0]}, 200)
	check("a button held down is one cut", names(told).count("swing") == 1)
	c = ring(4000)
	told = run(c, {0: [C.CUT, 0], 2: [0, 0]}, 60)
	check("out of reach nothing lands", not "hit" in names(told))
	c = ring()
	told = run(c, {0: [C.CUT, 0], 2: [0, 0], 10: [C.CUT, 0], 12: [0, 0], 30: [C.CUT, 0], 32: [0, 0]}, 90)
	check("three cuts in a row, each later one weaker for its row", names(told).count("hit") == 3 and c.of(1, C.F.HP) > C.FULL - 62 - 62 - 96, str(c.of(1, C.F.HP)))
	c = ring()
	told = run(c, {0: [C.CUT, C.BLOCK], 2: [0, C.BLOCK]}, 40)
	check("a shield held long only catches it", "block" in names(told) and c.of(1, C.F.HP) == C.FULL and c.of(1, C.F.WIND) < C.FULL)
	c = ring()
	told = run(c, {0: [C.CUT, 0], 2: [0, 0], 9: [0, C.BLOCK]}, 30)
	check("raised in time it throws him back", "parry" in names(told) and c.of(0, C.F.ST) == C.S.OPEN, str(told))
	told = run(c, {0: [0, 0], 1: [0, C.CUT], 3: [0, 0]}, 30)
	check("and he pays for it before he can raise his own", "hit" in names(told), str(told))
	c = ring()
	told = run(c, {0: [C.GREAT, C.BLOCK], 2: [0, C.BLOCK]}, 50)
	check("a great blow goes through the shield", "hit" in names(told) and c.of(1, C.F.HP) == C.FULL - 150)
	c = ring()
	told = run(c, {0: [C.GREAT, 0], 2: [0, 0], 8: [0, C.CUT], 10: [0, 0]}, 60)
	check("a quick cut stops a great blow", "early" in names(told) and c.of(1, C.F.HP) == C.FULL and c.of(0, C.F.HP) < C.FULL - 62)
	c = ring()
	told = run(c, {0: [C.GREAT, 0], 2: [0, 0], 27: [0, C.DODGE | C.RIGHT], 29: [0, 0]}, 60)
	check("a dodge slips it", c.of(1, C.F.HP) == C.FULL, str(told))
	c = ring()
	told = run(c, {0: [0, C.DODGE | C.LEFT], 2: [0, 0]}, 40)
	check("a dodge forward goes through him to the other side", c.of(1, C.F.X) < c.of(0, C.F.X))
	c = ring()
	told = run(c, {0: [C.CUT, C.CUT], 2: [0, 0]}, 40)
	check("two cuts at once: steel on steel, no harm", "clash" in names(told) and c.of(0, C.F.HP) == C.FULL and c.of(1, C.F.HP) == C.FULL)
	c = ring()
	run(c, {0: [C.SUN, 0], 2: [0, 0]}, 40)
	check("no blow of courage without courage", c.of(1, C.F.HP) == C.FULL)
	c.s[C.at(0, C.F.HEART)] = C.FULL
	run(c, {0: [C.SUN, 0], 2: [0, 0]}, 40)
	check("with it: 220, and it is spent", c.of(1, C.F.HP) == C.FULL - 220 and c.of(0, C.F.HEART) < 200)
	c = ring()
	c.s[C.at(1, C.F.WIND)] = 60
	told = run(c, {0: [C.CUT, C.BLOCK], 2: [0, C.BLOCK]}, 40)
	check("who hides behind his shield too long is worn out", "worn" in names(told))
	c = ring()
	var n := 0
	for t in 900:                                        # only cuts, against one who never answers
		c.step(C.CUT if t % 6 < 3 else 0, 0)
		n = maxi(n, c.of(1, C.F.ROW))
	check("nobody is held in one row for ever", n <= 6, str(n))
	c = ring(1500)
	c.s[C.at(0, C.F.X)] = C.EDGE - 900
	c.s[C.at(1, C.F.X)] = C.EDGE
	run(c, {0: [C.RIGHT, 0]}, 120)
	check("against the edge they stay apart and inside", absi(c.of(1, C.F.X) - c.of(0, C.F.X)) >= C.APART - 2 and c.of(1, C.F.X) <= C.EDGE)
	c = ring()
	c.s[C.G.CLOCK] = 2
	c.s[C.at(0, C.F.HP)] = 900
	told = run(c, {}, 5)
	check("time over: the healthier one has the round", c.s[C.G.WON_B] == 1 and c.s[C.G.WON_A] == 0)
	run(c, {}, C.PAUSE_TICKS + 5)
	check("the next round begins with full strength for both", c.s[C.G.ROUND] == 1 and c.of(0, C.F.HP) == C.FULL and c.of(1, C.F.HP) == C.FULL)
	run(c, {}, C.READY_TICKS)
	c.s[C.at(0, C.F.HP)] = 0
	run(c, {}, C.PAUSE_TICKS + 5)
	check("two rounds are the duel", c.result() == 2)
	var end := c.checksum()
	c.step(C.CUT, C.CUT)
	check("after it nothing changes but the time", c.result() == 2 and c.checksum() != end and c.of(0, C.F.HP) == 0)
	c = ring()
	c.s[C.at(0, C.F.HP)] = 1
	c.s[C.at(1, C.F.HP)] = 1
	c.s[C.G.WON_A] = 1
	c.s[C.G.WON_B] = 1
	c.s[C.G.CLOCK] = 1
	run(c, {}, C.PAUSE_TICKS + 5)
	check("both down in the last round: nobody has won", c.result() == 3)


## The same duel seen in a mirror must end mirrored: no seat is better.
func fair() -> void:
	var worst := 0
	for k in 40:
		var dice := RandomNumberGenerator.new()
		dice.seed = k
		var x := C.new(k % 8, (k / 8 + k) % 8)
		var y := C.new((k / 8 + k) % 8, k % 8)
		var a := 0
		var b := 0
		for t in 2400:
			if t % 5 == 0:
				a = dice.randi() & 0x7f
				b = dice.randi() & 0x7f
			x.step(a, b)
			y.step(turned(b), turned(a))
			for f in C.F.SIZE:
				if f in [C.F.HELD, C.F.WANT]:
					continue
				var u := x.of(0, f)
				var v := y.of(1, f)
				if f in [C.F.X, C.F.VX, C.F.FACE]:
					v = -v
				worst = maxi(worst, absi(u - v))
	check("either seat gives the same duel", worst == 0, str(worst))


func turned(p: int) -> int:
	return (p & ~3) | ((p & 1) << 1) | ((p & 2) >> 1)


## Plays one whole duel between two minds. 1, 2 or 3.
func bout(a: int, b: int, la: int, lb: int, dice: int) -> int:
	var c := C.new(a, b)
	var m := DuelMind.new(c, 0, la, dice * 2 + 1)
	var n := DuelMind.new(c, 1, lb, dice * 2 + 2)
	for t in 60 * 60 * 7:
		c.step(m.press(), n.press())
		if c.result():
			_long += t
			return c.result()
	return 0


var _long := 0


func balance() -> void:
	var men := DuelMen.ORDER.size()
	var won := []
	var played := []
	won.resize(men)
	won.fill(0.0)
	played.resize(men)
	played.fill(0)
	var unfinished := 0
	var bouts := 0
	var each := int(OS.get_environment("EACH")) if OS.has_environment("EACH") else 6
	var left := 0.0
	for a in men:
		for b in men:
			if a == b:
				continue
			for k in each:
				var r := bout(a, b, 2, 2, a * 1000 + b * 100 + k)
				bouts += 1
				unfinished += int(r == 0)
				played[a] += 1
				played[b] += 1
				won[a] += 1.0 if r == 1 else 0.5 if r == 3 else 0.0
				won[b] += 1.0 if r == 2 else 0.5 if r == 3 else 0.0
				left += 1.0 if r == 1 else 0.5 if r == 3 else 0.0
	var line := ""
	var low := 1.0
	var high := 0.0
	for i in men:
		var p: float = won[i] / played[i]
		low = minf(low, p)
		high = maxf(high, p)
		line += "%s %d%%  " % [DuelMen.ORDER[i], roundi(p * 100)]
	print("BALANCE %d duels, %.0f s each: %s left seat %d%%" % [bouts, _long / 60.0 / bouts, line, roundi(left / bouts * 100)])
	check("every duel comes to an end", unfinished == 0)
	check("no man is far better than the others", low > 0.33 and high < 0.67, line)
	var up := 0
	for k in 24:
		up += int(bout(k % men, (k + 3) % men, 3, 1, 900 + k) == 1)
	check("who sees sooner and errs less wins", up >= 18, "%d of 24" % up)


## Two phones. Returns [core a, core b, rollback a, rollback b, line].
func phones(line: BadLine, seconds: int, delay := 2, drift := 0, dice := 5) -> Array:
	var cores := [C.new(0, 4), C.new(0, 4)]
	var rs := []
	var minds := []
	for i in 2:
		rs.append(Rollback.new(cores[i], i, line.ends[i], delay, 77))
		minds.append(DuelMind.new(cores[i], i, 2, dice + i))
	for t in seconds * 60:
		line.now += 1
		rs[0].advance(minds[0].press())
		if drift == 0 or t % drift != 0:                 # his clock runs slower
			rs[1].advance(minds[1].press())
	return [cores[0], cores[1], rs[0], rs[1], line]


## Lets both know everything, then compares them moment for moment.
func same(p: Array) -> bool:
	var a: Rollback = p[2]
	var b: Rollback = p[3]
	p[4].loss = 0
	p[4].cut = false
	for t in 200:
		p[4].now += 1
		a.advance(0)
		b.advance(0)
	var end := mini(mini(a.known, b.known), mini(a.tick, b.tick) - 1)
	return not a.broken and not b.broken and a._past[end] == b._past[end] and end > 100


func lines() -> void:
	# [what, one way, scatter, loss %, doubles %, clock drift]
	for l in [["same room", 0, 0, 0, 0, 0], ["good 4G, 60 ms there and back", 2, 1, 1, 0, 0], ["ordinary, 120 ms", 3, 2, 3, 2, 0], ["far away, 200 ms", 5, 3, 3, 2, 0],
			["bad evening, 200 ms, scatter 100 ms, one in five lost", 5, 6, 20, 5, 0], ["one phone runs 2% slow", 3, 2, 3, 0, 50]]:
		var line := BadLine.new(l[1], l[2], l[3], l[4], 11)
		var p := phones(line, 40, 2, l[5])
		var a: Rollback = p[2]
		print("LINE %-54s taken back %d times, %d ticks at most, waited %d and %d of 2400, %.1f KB/s each" % [l[0], a.turned_back, a.most_back, a.waited, p[3].waited, line.sent_bytes / 40.0 / 2048.0])
		check(l[0] + ": both saw the same duel", same(p))
		check(l[0] + ": it hardly ever stands still", a.waited < (260 if l[3] >= 20 else 130), str(a.waited))
		line.close()
	# gone for three seconds, and back
	var line := BadLine.new(3, 1, 2, 0, 3)
	var p := phones(line, 10)
	line.cut = true
	for t in 180:
		line.now += 1
		p[2].advance(0)
		p[3].advance(0)
	check("a hole in the line: both wait, nobody fights a shadow", p[2].tick - p[2].known <= Rollback.WINDOW + 1 and not p[2].gone)
	check("and go on together", same(p))
	line.cut = true
	for t in Rollback.SILENT + 5:
		p[2].advance(0)
	check("eight seconds of silence: he is gone", p[2].gone)
	line.close()


func lies() -> void:
	var line := BadLine.new(2, 0, 0, 0, 4)
	var cores := [C.new(), C.new()]
	var a := Rollback.new(cores[0], 0, line.ends[0], 2, 9)
	var b := Rollback.new(cores[1], 1, line.ends[1], 2, 9)
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	for t in 900:
		line.now += 1
		a.advance(dice.randi() & 0x7f if t % 4 == 0 else 0)
		b.advance(0)
		var junk := PackedByteArray()
		junk.resize(dice.randi_range(0, 70))
		for i in junk.size():
			junk[i] = dice.randi() & 0xff
		if t % 2 and junk.size() > 40:                   # looks right at first sight
			junk.encode_u32(0, 9)
			junk.encode_u8(16, junk.size() - Rollback.PACKET - 8)
		line.ends[1].send(junk)
	check("rubbish on the line is thrown away", a.bad > 700, str(a.bad))
	check("and does no harm", same([cores[0], cores[1], a, b, line]))
	# somebody gives himself strength
	cores[1].s[C.at(1, C.F.HP)] = 5000
	for t in 200:
		line.now += 1
		a.advance(0)
		b.advance(0)
	check("a duel somebody has tampered with is found out", a.broken and b.broken)
	line.close()


## Hello over a bad line; other rules; nobody there.
func meet() -> void:
	for k in 6:
		var line := BadLine.new(3, 3, 25, 5, 60 + k)
		var a := Meeting.new(0, 2, line.ends[0])
		var b := Meeting.new(1, 6, line.ends[1])
		var x: Rollback
		var y: Rollback
		for t in 600:
			line.now += 1
			if x == null: x = a.ready()
			else: x.advance(C.CUT if t % 40 < 3 else 0)
			if y == null: y = b.ready()
			else: y.advance(C.RIGHT if t % 90 < 30 else 0)
		if k == 0:
			check("both have chosen, each knows whom", x != null and y != null and x.core.of(0, C.F.WHO) == 2 and x.core.of(1, C.F.WHO) == 6)
			check("the delay suits the line", x.delay >= 1 and x.delay <= 4 and a.trip >= 5, "%d %d" % [x.delay, a.trip])
		if x == null or y == null or not same([x.core, y.core, x, y, line]):
			check("one in four lost: they meet and fight all the same", false, str(k))
		line.close()
	check("six meetings over a line that loses one in four", true)
	var line := BadLine.new()
	var a := Meeting.new(0, 0, line.ends[0])
	var old := PackedByteArray()
	old.resize(Meeting.SIZE)
	old.encode_u32(0, Meeting.WORD)
	old.encode_u16(4, DuelMen.RULES + 1)
	old.encode_u8(6, 1)
	line.ends[1].send(old)
	check("another version is refused, in words", a.ready() == null and "versions" in a.problem)
	a = Meeting.new(0, 0, line.ends[0])
	for t in Meeting.PATIENCE + 2:
		a.ready()
	check("nobody there: he is told", a.problem == "Nobody has answered.")
	line.close()


## The real thing, through the network of this machine.
func wire() -> void:
	var host := UdpLink.new()
	var port := 47810
	while not host.wait_at(port, "127.0.0.1") and port < 47840:
		port += 1
	var guest := UdpLink.new()
	var third := UdpLink.new()
	check("a line is open", guest.reach("127.0.0.1", port) and third.reach("127.0.0.1", port))
	third.send("rubbish from somebody else".to_utf8_buffer())
	OS.delay_msec(5)
	host.packets()
	var a := Meeting.new(0, 0, host)
	var b := Meeting.new(1, 1, guest)
	var x: Rollback
	var y: Rollback
	var m: DuelMind
	var n: DuelMind
	for t in 900:
		if x == null:
			x = a.ready()
			if x: m = DuelMind.new(x.core, 0, 2, 5)
		else:
			x.advance(m.press())
		if y == null:
			y = b.ready()
			if y: n = DuelMind.new(y.core, 1, 2, 6)
		else:
			y.advance(n.press())
		third.send(PackedByteArray([1, 2, 3]))
		if t % 20 == 0:
			OS.delay_msec(1)
	check("two ends of a real UDP line meet", x != null and y != null)
	for t in 300:
		x.advance(0)
		y.advance(0)
		OS.delay_usec(300)
	var end := mini(mini(x.known, y.known), mini(x.tick, y.tick) - 1)
	check("and see the same duel", end > 600 and x._past[end] == y._past[end] and not x.broken, str(end))
	check("a third voice is not listened to", host.strangers > 100, str(host.strangers))
	for l in [host, guest, third]:
		l.close()


func speed() -> void:
	var c := C.new(0, 1)
	var t0 := Time.get_ticks_usec()
	for t in 6000:
		c.step(C.CUT if t % 9 == 0 else 0, C.CUT if t % 11 == 0 else 0)
	var each := (Time.get_ticks_usec() - t0) / 6000.0
	print("SPEED %.1f millionths of a second for a step" % each)
	check("ten steps again fit well into a frame", each * 10 < 4000.0, str(each))
