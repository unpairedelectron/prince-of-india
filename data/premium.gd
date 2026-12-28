class_name Premium
extends RefCounted
## What will be sold for money: the Spear and the Bow, together, once, for good.
## NOTHING IS SOLD YET. There is no billing in the game, so there is no button
## that pretends to be a shop, and whoever plays now has both.
## documentation/BILLING_DESIGN.md says what has to be there before `selling`
## may be true. The story can be won with the sword alone.

const PACK := "spear_and_bow"
const HOLDS := ["bhala", "bow"]

static var selling := false


static func owns(what: String) -> bool:
	return not selling or not what in HOLDS or PACK in Game.progress.get("owned_iap", [])
