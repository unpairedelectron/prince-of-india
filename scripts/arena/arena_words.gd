class_name ArenaWords
extends RefCounted
## What a phone and the arena's server say to each other besides the duel itself.
## Every such packet begins with WORD and one byte that says which it is; a packet
## of the duel (Rollback) begins with the number the server gave that phone for it.

const WORD := 0x31564a41          ## "AJV1"
enum {SEEK = 1, JOIN, COOKIE, UNKNOWN, WAITING, MATCH, LOADED, GO, RESULT, ACK, REFUSE, LEAVE, DELETE, DELETED, QUIT}

# why a duel ended, and why nobody is let in
enum Why {FOUGHT, HE_LEFT, YOU_LEFT, NOT_LOADED, DIFFERED, TOO_LONG}
enum No {VERSION, FULL, REST}

const ASK := 56                  ## bytes of SEEK, LEAVE and DELETE; JOIN has the 32 of the secret after it


static func begin(kind: int) -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.put_u32(WORD)
	b.put_u8(kind)
	return b


static func kind_of(b: PackedByteArray) -> int:
	return b[4] if b.size() >= 5 and b.decode_u32(0) == WORD else 0


static func reader(b: PackedByteArray) -> StreamPeerBuffer:
	var r := StreamPeerBuffer.new()
	r.data_array = b
	r.seek(5)
	return r


## Only a number: nobody can say whose it is, and it cannot be turned back into the secret.
static func id_of(secret: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(secret)
	return h.finish().slice(0, 16)


static func proof(secret: PackedByteArray, id: PackedByteArray, cookie: PackedByteArray, kind: int, man: int) -> PackedByteArray:
	var m := id + cookie
	m.append(SEEK if kind == JOIN else kind)
	m.append(man)
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, secret, m).slice(0, 16)


## SEEK, JOIN, LEAVE or DELETE. `stamp` comes back at once, `echo` is the server's own of before:
## so each of them measures the line for itself.
static func ask(kind: int, secret: PackedByteArray, cookie: PackedByteArray, man: int, stamp: int, echo: int) -> PackedByteArray:
	var id := id_of(secret)
	var b := begin(kind)
	b.put_u16(DuelMen.RULES)
	b.put_u8(man)
	b.put_u32(stamp & 0xffffffff)
	b.put_data(id)
	b.put_data(cookie)
	b.put_data(proof(secret, id, cookie, kind, man))
	b.put_u32(echo & 0xffffffff)
	if kind == JOIN:
		b.put_data(secret)
	return b.data_array
