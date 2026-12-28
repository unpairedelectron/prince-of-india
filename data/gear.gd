class_name Gear
extends RefCounted
## What makes Pratap (and Amar Singh after him) stronger. GAMEPLAY - FICTIONAL,
## the names too: none of it stands for a thing that is kept in a museum.
##
## One piece for each place on him. A better piece takes the place of the one
## before; nothing adds up. A commander beaten for the first time leaves a piece
## (`chapter`): it is his as long as that chapter is won, so it can neither be
## lost nor given twice, and whoever won before there was any gear has it too.
## The others are bought in the armoury (`price`, in gold) and are his for good.
## No piece touches a blow that cannot be blocked: those are still dodged.

## cut: his cuts, times this. taken: what a blow does to him, times this.
## block: what a caught blow costs his stamina, times this.
## timing: how long a fresh block still turns the blow aside, times this.
## health: his strength, times this.
## tire: what a cut costs his stamina, times this.
## chakram: what the thrown ring does, times this.
## sun: how fast courage fills, times this.
## drink: once in each try at a commander, this much strength when he is badly hurt.
const ALL := {
	"sandstorm": {"place": "blade", "name": "Sandstorm Blade", "line": "15% more damage", "chapter": "haldighati", "cut": 1.15},
	"nightrain": {"place": "mail", "name": "Nightrain Mail", "line": "15% less damage taken", "chapter": "hills", "taken": 0.85},
	"embergate": {"place": "shield", "name": "Embergate Shield", "line": "Blocks cost 30% less, 25% more time to turn a blow", "chapter": "dewair", "block": 0.7, "timing": 1.25},
	"mountain": {"place": "heart", "name": "Mountain Heart", "line": "20% more health", "chapter": "kumbhalgarh", "health": 1.2},
	"mistlight": {"place": "blade", "name": "Mistlight Blade", "line": "30% more damage in all", "chapter": "udaipur", "cut": 1.30},
	"thunderhide": {"place": "mail", "name": "Thunderhide Mail", "line": "25% less damage taken in all", "chapter": "chavand", "taken": 0.75},
	"regalia": {"place": "regalia", "name": "Regalia of the Sun", "line": "Gold in the ring. It adds no strength", "chapter": "heir"},
	"quilted": {"place": "mail", "name": "Desert Quilt", "line": "8% less damage taken", "price": 150, "taken": 0.92},
	"weighted": {"place": "ring", "name": "Thunder Wheel", "line": "The chakram strikes 40% harder", "price": 200, "chakram": 1.4},
	"longbreath": {"place": "sash", "name": "Sash of the Long Breath", "line": "Cuts tire him 15% less", "price": 250, "tire": 0.85},
	"flask": {"place": "flask", "name": "Last Well Flask", "line": "Badly hurt by a commander, he drinks once: 25 health", "price": 350, "drink": 25.0},
	"drum": {"place": "drum", "name": "Heart of the Nagara", "line": "Courage fills 20% faster", "price": 400, "sun": 1.2},
	"folded": {"place": "blade", "name": "Blade of Seven Folds", "line": "22% more damage", "price": 600, "cut": 1.22},
	"riveted": {"place": "mail", "name": "Iron-Rain Mail", "line": "20% less damage taken", "price": 650, "taken": 0.80},
}
## What the pieces change, in the words of the reward page: [key, words, more is better].
const EFFECTS := [["cut", "Damage of his cuts", true], ["taken", "Damage he takes", false], ["block", "What a block costs", false],
	["timing", "Time to turn a blow", true], ["health", "Health", true]]


static func owned(id: String) -> bool:
	if not ALL.has(id):
		return false
	return MewarCampaign.won(ALL[id].chapter) if ALL[id].has("chapter") else id in Game.progress.get("bought", [])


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
	return float(a.get("cut", 1.0)) * float(a.get("health", 1.0)) * float(a.get("timing", 1.0)) * float(a.get("chakram", 1.0)) * float(a.get("sun", 1.0)) \
			/ (float(a.get("taken", 1.0)) * float(a.get("block", 1.0)) * float(a.get("tire", 1.0)))


# ------------------------------------------------------------------ gold

## What men and deeds are worth. A fight in the ring or a duel fought again pays
## nothing: neither can be worked for gold. How the numbers were found, and what
## they lead to: documentation/GOLD.md. gold_test holds them to it.
const PAY := {"minion": 1, "soldier": 2, "archer": 2, "spear": 2, "brute": 5, "second": 10, "boss": 25}
## What the small men of a chapter carry in all, however often it is marched
## through: a little more than was counted in one careful march.
const HELD := {"haldighati": 70, "hills": 50, "dewair": 60, "kumbhalgarh": 55, "udaipur": 85, "chavand": 85, "heir": 75}
const PAY_CHAPTER := 60          ## for a chapter won, once
const PAY_SUN := 20              ## for each of its suns, once


static func left_in(chapter: String) -> int:
	var found: Variant = Game.progress.get("gold_found", {})
	return maxi(0, int(HELD.get(chapter, 0)) - (int(found.get(chapter, 0)) if found is Dictionary else 0))


static func note_found(chapter: String, n: int) -> void:
	if n <= 0:
		return
	var found: Variant = Game.progress.get("gold_found", {})
	if not found is Dictionary:
		found = {}
	found[chapter] = int(found.get(chapter, 0)) + n
	Game.progress["gold_found"] = found


static func gold() -> int:
	return maxi(int(Game.progress.get("gold", 0)), 0)


## Pays what a chapter and its suns are worth and have not brought yet. What was
## paid is noted next to the gold, so it may be called as often as one likes; and
## whoever won chapters before there was gold gets theirs. The caller saves.
static func settle() -> void:
	var paid: Dictionary = Game.progress.get("paid", {})
	for s in MewarCampaign.STOPS:
		if not MewarCampaign.won(s.id):
			continue
		var had: Array = paid[s.id] if paid.get(s.id) is Array and paid[s.id].size() == 4 else [false, false, false, false]
		var now: Array = [true] + MewarCampaign.suns(s.id)
		for i in 4:
			if now[i] and not had[i]:
				Game.progress["gold"] = gold() + (PAY_CHAPTER if i == 0 else PAY_SUN)
				had[i] = true
		paid[s.id] = had
	Game.progress["paid"] = paid


## He has something at least as good for the same place.
static func beaten(id: String) -> bool:
	return ALL.keys().any(func(o): return o != id and ALL[o].place == ALL[id].place and owned(o) and worth(o) >= worth(id))


## Paid, his, and on him if it is better than what he wears: all in one writing
## to disk, so there is no moment with the gold gone and nothing for it.
static func buy(id: String) -> bool:
	if not ALL.has(id) or not ALL[id].has("price") or owned(id) or beaten(id) or gold() < ALL[id].price:
		return false
	Game.save_together(func():
		var mine: Array = Game.progress.get("bought", [])
		mine.append(id)
		Game.progress["bought"] = mine
		Game.progress["gold"] = gold() - int(ALL[id].price)
		if worth(id) >= worth(worn(ALL[id].place)):
			wear(id))
	return true


## What helps most against a commander, first. The first of these he can pay for
## and has nothing better than is what the game suggests.
const ADVICE := ["riveted", "folded", "flask", "quilted", "longbreath", "drum", "weighted"]

static func advice() -> String:
	for id in ADVICE:
		if not owned(id) and not beaten(id) and gold() >= ALL[id].price:
			return id
	return ""


## "15%" as the page shows it.
static func percent(k: float) -> String:
	return "%d%%" % roundi(k * 100.0)
