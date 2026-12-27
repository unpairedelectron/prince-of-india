class_name Gear
extends RefCounted
## What makes Pratap (and Amar Singh after him) stronger. GAMEPLAY - FICTIONAL,
## the names too: none of it stands for a thing that is kept in a museum.
##
## One piece for each place on him. A better piece takes the place of the one
## before; nothing adds up. A commander beaten for the first time leaves a piece
## (`chapter`): it is his as long as that chapter is won, so it can neither be
## lost nor given twice, and whoever won before there was any gear has it too.
## No piece touches a blow that cannot be blocked: those are still dodged.

## cut: his cuts, times this. taken: what a blow does to him, times this.
## block: what a caught blow costs his stamina, times this.
## timing: how long a fresh block still turns the blow aside, times this.
## health: his strength, times this.
const ALL := {
	"sandstorm": {"place": "blade", "name": "Sandstorm Blade", "line": "15% more damage", "chapter": "haldighati", "cut": 1.15},
	"nightrain": {"place": "mail", "name": "Nightrain Mail", "line": "15% less damage taken", "chapter": "hills", "taken": 0.85},
	"embergate": {"place": "shield", "name": "Embergate Shield", "line": "Blocks cost 30% less, 25% more time to turn a blow", "chapter": "dewair", "block": 0.7, "timing": 1.25},
	"mountain": {"place": "heart", "name": "Mountain Heart", "line": "20% more health", "chapter": "kumbhalgarh", "health": 1.2},
	"mistlight": {"place": "blade", "name": "Mistlight Blade", "line": "30% more damage in all", "chapter": "udaipur", "cut": 1.30},
	"thunderhide": {"place": "mail", "name": "Thunderhide Mail", "line": "25% less damage taken in all", "chapter": "chavand", "taken": 0.75},
	"regalia": {"place": "regalia", "name": "Regalia of the Sun", "line": "Gold in the ring. It adds no strength", "chapter": "heir"},
}
## What the pieces change, in the words of the reward page: [key, words, more is better].
const EFFECTS := [["cut", "Damage of his cuts", true], ["taken", "Damage he takes", false], ["block", "What a block costs", false],
	["timing", "Time to turn a blow", true], ["health", "Health", true]]


static func owned(id: String) -> bool:
	return ALL.has(id) and MewarCampaign.won(ALL[id].get("chapter", ""))


## The piece he wears in a place, "" for none.
static func worn(place: String) -> String:
	var w: Variant = (Game.progress.get("gear", {}) as Dictionary).get(place, "")
	return w if w is String and owned(w) and ALL[w].place == place else ""


static func wears(id: String) -> bool:
	return ALL.has(id) and worn(ALL[id].place) == id


## Puts a piece on, or takes it off if he wears it. On disk at once.
static func wear(id: String, on := true) -> void:
	if not owned(id):
		return
	var g: Dictionary = Game.progress.get("gear", {})
	g[ALL[id].place] = id if on else ""
	Game.progress["gear"] = g
	Game.save_game()


## All he wears, taken together. `trying`: as if he had that piece on.
static func sum(effect: String, trying := "") -> float:
	var k := 1.0
	var places := {}
	for id in ALL:
		places[ALL[id].place] = true
	for p in places:
		var id: String = trying if trying != "" and ALL[trying].place == p else worn(p)
		if id != "":
			k *= float(ALL[id].get(effect, 1.0))
	return k


static func reward_of(chapter: String) -> String:
	for id in ALL:
		if ALL[id].get("chapter", "") == chapter:
			return id
	return ""


## Rewards he has and has not been shown: one after a chapter, or several for
## somebody who won his chapters before there were any.
static func unseen() -> Array:
	var seen: Array = Game.progress.get("gear_seen", [])
	return ALL.keys().filter(func(id): return ALL[id].has("chapter") and owned(id) and not id in seen)


static func mark_seen(ids: Array) -> void:
	var seen: Array = Game.progress.get("gear_seen", [])
	for id in ids:
		if not id in seen:
			seen.append(id)
	Game.progress["gear_seen"] = seen
	Game.save_game()


## Of several, the one worth wearing in each place.
static func best_of(ids: Array) -> Array:
	var best := {}
	for id in ids:
		var p: String = ALL[id].place
		if not best.has(p) or worth(id) > worth(best[p]):
			best[p] = id
	return best.values()


## How much a piece does, to compare two for the same place.
static func worth(id: String) -> float:
	if not ALL.has(id):
		return 0.0
	var a: Dictionary = ALL[id]
	return float(a.get("cut", 1.0)) * float(a.get("health", 1.0)) * float(a.get("timing", 1.0)) / (float(a.get("taken", 1.0)) * float(a.get("block", 1.0)))


## "15%" as the page shows it.
static func percent(k: float) -> String:
	return "%d%%" % roundi(k * 100.0)
