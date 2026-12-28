class_name ArenaNet
extends RefCounted
## The phone's side of the arena's server: looks for an opponent, waits until both
## have loaded, then is the line that Rollback sends its presses over. The wire is
## anything with send(bytes) and packets(); time comes from outside (milliseconds).

enum St {OPENING, SEEKING, FOUND, FIGHTING, ENDED, FAILED, DELETED}

const ASK_EVERY := 400
const PATIENCE := 9000           ## no word from the server for so long: it cannot be reached
const PLACING := 5               ## duels before a rank is spoken of
const SETTING := "ajeya/arena_server"

var st := St.OPENING
var problem := ""                ## in words for the player
var man := 0
var his_man := 0
var his_rank := -1               ## strength; -1: he is new
var seat := 0
var ranked := true
var here := 0                    ## how many are in the arena now, himself with them
var trip := 0                    ## ms to the server and back
var waited := 0                  ## ms he has been looking
var result := {}                 ## outcome (0 void, 1 won, 2 lost, 3 nobody), why, ranked, old, now, duels
var fight: Rollback
var _wire: Object
var _secret: PackedByteArray
var _cookie := PackedByteArray()
var _join := false
var _kind := ArenaWords.SEEK
var _now := 0
var _begun := -1
var _asked := -100000
var _heard := 0
var _echo := 0
var _echo_at := 0
var _token := 0
var _delay := 2
var _loaded := false
var _duel: Array = []


## The server's address, "" while there is none: then nothing in the game speaks of other players.
static func address() -> String:
	var a := str(ProjectSettings.get_setting(SETTING, ""))
	if OS.is_debug_build() and OS.has_environment("ARENA_SERVER"):
		a = OS.get_environment("ARENA_SERVER")
	return a


static func standing(strength: int, duels: int) -> String:
	if duels == 0:
		return "You have no rank yet: %d duels will find it." % PLACING
	if duels < PLACING:
		return "%d more duel%s will find your rank." % [PLACING - duels, "" if PLACING - duels == 1 else "s"]
	return "Your rank: %s" % ArenaRank.words(strength)


## His number in the arena: made by the phone when he first looks for an opponent, kept in the save.
static func secret(make := true) -> PackedByteArray:
	var s := str(Game.progress.get("arena_key", "")).hex_decode()
	if s.size() != 32 and make:
		s = Crypto.new().generate_random_bytes(32)
		Game.progress["arena_key"] = s.hex_encode()
		Game.save_game()
	return s if s.size() == 32 else PackedByteArray()


func _init(wire: Object, key: PackedByteArray, fighter: int, erase := false) -> void:
	_wire = wire
	_secret = key
	man = fighter
	_cookie.resize(8)
	if erase:
		_kind = ArenaWords.DELETE


## Once a picture, in every state.
func poll(now: int) -> void:
	if _begun < 0:
		_begun = now
		_heard = now
	_now = now
	for b: PackedByteArray in _wire.packets():
		_read(b)
	if st in [St.OPENING, St.SEEKING]:
		waited = now - _begun
		if now - _asked >= ASK_EVERY:
			_ask()
	elif st == St.FOUND and _loaded and now - _asked >= ASK_EVERY / 2:
		_asked = now
		_say(ArenaWords.LOADED)
	if st in [St.OPENING, St.SEEKING, St.FOUND, St.FIGHTING] and now - _heard > PATIENCE + (25000 if st == St.FOUND else 4000 if st == St.FIGHTING else 0):
		_fail(_wire.get("why") if _wire.get("why") else "The arena cannot be reached. Is the phone online?")


## The server's own time of before, without what it lay here: what is left is the way there and back.
func _answer() -> int:
	return _echo + _now - _echo_at if _echo > 0 else 0


func _ask() -> void:
	_asked = _now
	_wire.send(ArenaWords.ask(ArenaWords.JOIN if _join else _kind, _secret, _cookie, man, _now, _answer()))


func _say(kind: int) -> void:
	var b := ArenaWords.begin(kind)
	b.put_u32(_token)
	_wire.send(b.data_array)


func _fail(words: String) -> void:
	st = St.FAILED
	problem = words


## The scene stands and can begin.
func loaded() -> void:
	_loaded = true


## Away from the queue, or out of the duel: then it is lost.
func leave() -> void:
	for i in 3:                                          # nobody waits for an answer: say it so that it arrives
		if st in [St.OPENING, St.SEEKING]:
			_wire.send(ArenaWords.ask(ArenaWords.LEAVE, _secret, _cookie, man, _now, _answer()))
		elif st in [St.FOUND, St.FIGHTING]:
			_say(ArenaWords.QUIT)


func close() -> void:
	if _wire and _wire.has_method("close"):
		_wire.close()


# ------------------------------------------------------------------ what Rollback sees of it

func send(b: PackedByteArray) -> void:
	if st == St.FIGHTING:
		_wire.send(b)


## Presses that came since; poll() has taken them out of the wire.
func packets() -> Array:
	var d := _duel
	_duel = []
	return d


# ------------------------------------------------------------------

func _read(b: PackedByteArray) -> void:
	var kind := ArenaWords.kind_of(b)
	if kind == 0:
		if st == St.FIGHTING and b.size() > 4 and b.decode_u32(0) == _token and _duel.size() < 200:
			_heard = _now
			_duel.append(b)
		return
	var r := ArenaWords.reader(b)
	match kind:
		ArenaWords.COOKIE:
			if b.size() == 13 and st in [St.OPENING, St.SEEKING]:
				var c := b.slice(5, 13)
				if c != _cookie:
					_cookie = c
					_ask()
		ArenaWords.UNKNOWN:
			if b.size() != 5 or not st in [St.OPENING, St.SEEKING]:
				return
			if _kind == ArenaWords.DELETE:
				st = St.DELETED                          # nothing is kept there: as wanted
			elif not _join:
				_join = true
				_ask()
		ArenaWords.WAITING:
			if b.size() != 15 or not st in [St.OPENING, St.SEEKING]:
				return
			_heard = _now
			_join = false
			var first := st == St.OPENING
			st = St.SEEKING
			trip = clampi(_now - r.get_u32(), 0, 5000)
			_echo = r.get_u32()
			_echo_at = _now
			here = r.get_u16()
			if first:
				_ask()                                   # so that the line is measured at once
		ArenaWords.MATCH:
			if b.size() != 15 or not st in [St.OPENING, St.SEEKING]:
				return
			_heard = _now
			_token = r.get_u32()
			seat = r.get_u8() & 1
			his_man = mini(r.get_u8(), DuelMen.ORDER.size() - 1)
			_delay = r.get_u8()
			ranked = r.get_u8() == 1
			his_rank = r.get_16()
			st = St.FOUND
			_asked = -100000
			fight = Rollback.new(DuelCore.new(man if seat == 0 else his_man, his_man if seat == 0 else man), seat, self, _delay, _token)
		ArenaWords.GO:
			if b.size() == 9 and st == St.FOUND and r.get_u32() == _token:
				_heard = _now
				st = St.FIGHTING
		ArenaWords.RESULT:
			if b.size() != 18 or r.get_u32() != _token or _token == 0:
				return
			_heard = _now
			_say(ArenaWords.ACK)
			if st != St.ENDED:
				st = St.ENDED
				result = {"outcome": r.get_u8(), "why": r.get_u8(), "ranked": r.get_u8() == 1, "old": r.get_16(), "now": r.get_16(), "duels": r.get_u16()}
		ArenaWords.REFUSE:
			if b.size() != 8 or not st in [St.OPENING, St.SEEKING]:
				return
			match r.get_u8():
				ArenaWords.No.VERSION:
					_fail("The arena has newer rules than this game. Please update it.")
				ArenaWords.No.FULL:
					_fail("The arena is full just now. Please try again in a few minutes.")
				ArenaWords.No.REST:
					_fail("You have left several duels. The arena is open to you again in %d minutes." % maxi(1, ceili(r.get_u16() / 60.0)))
		ArenaWords.DELETED:
			if b.size() == 5 and _kind == ArenaWords.DELETE:
				st = St.DELETED
