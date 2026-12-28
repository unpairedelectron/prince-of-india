class_name ArmSkills
extends RefCounted
## What a master can teach him about each blade and each shield he carries: one
## skill for every piece, bought with gold on the page of his arms, his for good.
## GAMEPLAY - FICTIONAL, the names too.
##
## The rules, and skills_test holds them:
## - A skill works only while its own piece is in his hand, so the choice of arms
##   is a choice of how to fight.
## - Each one answers something he does well: a blow turned, a dodge, a row of cuts
##   kept up. None works for somebody who only strikes away, and none touches a blow
##   that cannot be blocked.
## - Every one can be bought with gold from playing.
const ALL := {
	"talwar": {"name": "Old Companion", "line": "After a blow turned aside, his next cut strikes 40% harder", "price": 200},
	"khan_tegha": {"name": "Gathering Storm", "line": "Each cut of a row strikes 8% harder than the one before it", "price": 250},
	"salar_shamshir": {"name": "Second Fang", "line": "The passing cut out of a dodge bites twice: half as hard the second time", "price": 250},
	"khan_gurz": {"name": "Thunder on the Shield", "line": "A great blow wears a commander's guard down even when he catches it", "price": 300},
	"sardar_tabar": {"name": "The Last Harvest", "line": "Against anyone below a third of his health, blows strike 25% harder", "price": 350},
	"dhal": {"name": "Sentinel's Breath", "line": "A blow turned aside gives him 25 stamina back", "price": 200},
	"kiladar_dhal": {"name": "Sun in Their Eyes", "line": "A blow turned aside dazzles: small fry near him reel, and a commander's guard suffers", "price": 300},
	"faujdar_dhal": {"name": "Unbroken Wall", "line": "Every eight seconds one caught blow costs him nothing", "price": 350},
}
const COMPANION := 1.4
const COMPANION_FOR := 2.0       ## seconds
const STORM := 0.08
const FANG := 0.5
const FANG_AFTER := 0.16
const THUNDER := 8.0             ## of a commander's guard, POSTURE_MAX being all of it
const HARVEST := 1.25
const HARVEST_FROM := 0.33
const BREATH := 25.0
const DAZZLE := 10.0
const DAZZLE_FAR := 3.2
const WALL_EVERY := 8.0


static func learnt(id: String) -> bool:
	var had: Variant = Game.progress.get("skills", [])
	return ALL.has(id) and had is Array and id in had


## Paid and his, in one writing to disk.
static func learn(id: String) -> bool:
	if not can_learn(id) or Gear.gold() < int(ALL[id].price):
		return false
	Game.save_together(func():
		var had: Array = Game.progress.get("skills", [])
		had.append(id)
		Game.progress["skills"] = had
		Game.progress["gold"] = Gear.gold() - int(ALL[id].price))
	return true


## He can only be taught about what he has.
static func can_learn(id: String) -> bool:
	return ALL.has(id) and WarPrizes.owned(id) and not learnt(id)
