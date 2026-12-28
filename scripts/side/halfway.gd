class_name Halfway
extends RefCounted
## How far he has come in a chapter, kept on disk: a phone may close the game at
## any moment. One record for each chapter begun and not finished:
##   act   where the level can open again (SideLevel.act)
##   x     the checkpoint in it
##   hp    his health as he reached it, so that closing the game heals nobody
##   fell  how often he was struck down so far
##   lives how often he may still fight the commander
##   before in the duel: the record he goes back to when all three are gone
##   kept  what the level counts for its deed
## It goes when the chapter is finished or begun again from the beginning.

## The acts of each chapter in their order: what is noted never goes back.
const ORDER := {
	"haldighati": ["ride", "foot", "duel", "elephant", "ring", "escape"],
	"hills": ["ambush", "road", "vanish", "duel", "raft", "camp"],
	"dewair": ["gate", "yard", "duel", "road"],
	"kumbhalgarh": ["foot", "climb", "wall", "gate", "elephant", "guns", "gun", "duel"],
	"udaipur": ["boats", "ghat", "roofs", "court", "chase", "duel"],
	"chavand": ["ride", "pass", "ford", "camp", "duel", "after"],
	"heir": ["march", "charge", "spear", "duel"],
}

static var next := ""            ## the chapter that is to open where he left it


static func of(id: String) -> Dictionary:
	var all: Dictionary = Game.progress.get("halfway", {})
	var r: Variant = all.get(id)
	return r if r is Dictionary and r.get("act") is String and r.get("kept") is Dictionary else {}


## The chapter he was last in, if it is not finished.
static func last() -> String:
	var id := String(Game.progress.get("last_in", ""))
	return id if not of(id).is_empty() and MewarCampaign.index_of(id) >= 0 else ""


static func open(s: Dictionary) -> void:
	next = s.id
	Audio.stop_all_loops()
	Game.goto(s.scene)


## He has just come back, and is not yet where he was.
static func behind(id: String, act: String, was: Dictionary) -> bool:
	var o: Array = ORDER.get(id, [])
	return not was.is_empty() and o.find(act) < o.find(was.act)


## Called when a level has been built and before it starts.
static func take(level: SideLevel) -> Dictionary:
	var mine := next == level.level_id and next != ""
	next = ""
	return of(level.level_id).duplicate(true) if mine else {}


## The caller saves.
static func put(id: String, record: Dictionary) -> void:
	var all: Dictionary = Game.progress.get("halfway", {})
	all[id] = record
	Game.progress["halfway"] = all
	Game.progress["last_in"] = id


## The caller saves. True if there was one.
static func clear(id: String) -> bool:
	return (Game.progress.get("halfway", {}) as Dictionary).erase(id)
