class_name StormForms
extends RefCounted
## The forms of the bhala. From the second chapter on Pratap carries it beside
## his sword and changes when he likes. Each chapter opens one more form, so there
## is something new to try from the hills to the last battle. GAMEPLAY - FICTIONAL:
## names, order and movements are the game's own. That he fought with a spear is
## told of him; these forms are not.

## chapter: which one opens it, counted from 1.
const FORMS := {
	"s_step": {"n": "FIRST FORM", "name": "THE FIRST GUST", "chapter": 2, "how": "DODGE, then ATTACK: up out of the roll behind the point. If a blow has just gone past him, no guard stops it."},
	"s_hail": {"n": "SECOND FORM", "name": "FALLING HAIL", "chapter": 3, "how": "JUMP, then ATTACK: down with the point first. It goes over a raised shield, but not twice running."},
	"s_ring": {"n": "THIRD FORM", "name": "THE WHIRLWIND", "chapter": 4, "how": "ATTACK four times: the last goes all the way round, and the lighter men fall."},
	"s_gale": {"n": "FOURTH FORM", "name": "PIERCING GALE", "chapter": 5, "how": "Heart full, stick TOWARDS him: the spear levelled, through them all."},
	"s_sky": {"n": "FIFTH FORM", "name": "THE SKY SPEAR", "chapter": 6, "how": "Heart full, in a JUMP: straight down on the point, and the ground breaks."},
	"s_eye": {"n": "SIXTH FORM", "name": "EYE OF THE STORM", "chapter": 7, "how": "Heart full, at rest: the spear goes round over his head, and nobody stands near him."},
	"ruin": {"n": "THE LAST FORM", "name": "SPEAR OF DESTRUCTION", "chapter": 2, "how": "When a commander has less than a tenth of his strength left: the HEART button. It ends the duel."},
}


## How far the story has come for this: the chapter he is in, or the one after
## the last he has won. 1 is Haldighati.
static func reached(level_id: String) -> int:
	return maxi(MewarCampaign.index_of(level_id) + 1, mini(MewarCampaign.last_won() + 2, MewarCampaign.STOPS.size()))


static func bhala_open(level_id: String) -> bool:
	return reached(level_id) >= 2


static func open(level_id: String) -> Array:
	var far := reached(level_id)
	return FORMS.keys().filter(func(k): return FORMS[k].chapter <= far)


## A form of any of his weapons.
static func of(which: String) -> Dictionary:
	for all in [FORMS, StarForms.FORMS]:
		if all.has(which):
			return all[which]
	return SunForms.FORMS[which]


## What has to be said once: the bhala itself ("bhala"), then the newest of the
## forms he has not been told of. "" when there is nothing.
static func news(level_id: String) -> String:
	if not bhala_open(level_id):
		return ""
	var told: Array = Game.progress.get("forms_told", [])
	if not "bhala" in told:
		return "bhala"
	for k in open(level_id):
		if not k in told and k != "ruin":
			return k
	if StarForms.bow_open(level_id):
		if not "bow" in told:
			return "bow"
		for k in StarForms.open(level_id):
			if not k in told and k != "pole":
				return k
	return ""


static func say(which: String) -> String:
	if which == "bhala":
		return "You have the BHALA.  %s to change weapon" % ("Touch the SPEAR" if Game.touch_controls_enabled() else "Press Q")
	if which == "bow":
		return "You have the BOW.  %s twice from the sword" % ("Touch the weapon button" if Game.touch_controls_enabled() else "Press Q")
	var f: Dictionary = of(which)
	return "With the %s:  %s.   %s" % ["bow" if StarForms.FORMS.has(which) else "bhala", f.name, String(f.how).get_slice(":", 0)]


static func mark(which: String) -> void:
	var told: Array = Game.progress.get("forms_told", [])
	if not which in told:
		told.append(which)
	Game.progress["forms_told"] = told
	Game.save_game()
