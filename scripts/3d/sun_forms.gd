class_name SunForms
extends RefCounted
## The five forms of Pratap's sword, and the last one. His house counts itself
## the children of the sun: each form is an hour of its day. GAMEPLAY -
## FICTIONAL: names, order and movements are the game's own. All of it is work
## with a sword; the light is only how the eye keeps a fast blade.

const FORMS := {
	"sunrise": {"n": "FIRST FORM", "name": "SUNRISE", "how": "DODGE, then ATTACK: up out of the roll with a long cut. If a blow has just gone past him, no guard stops it."},
	"wheel": {"n": "SECOND FORM", "name": "THE SUN'S WHEEL", "how": "JUMP, then ATTACK: over in the air behind his blade. It goes over a raised shield, but not twice running."},
	"noon": {"n": "THIRD FORM", "name": "RING OF NOON", "how": "ATTACK four times: the last cut goes all the way round him."},
	"ray": {"n": "FOURTH FORM", "name": "THE LONG RAY", "how": "Courage full, stick TOWARDS him: through them all, one cut for each."},
	"falcon": {"n": "FIFTH FORM", "name": "THE FALCON'S STOOP", "how": "Courage full, in a JUMP: straight down, sword first."},
	"sunset": {"n": "THE LAST FORM", "name": "SUNSET", "how": "When a commander has less than a tenth of his strength left: the red FINAL BLOW button. It ends the duel."},
}


static func words() -> String:
	var out := ""
	for k in FORMS:
		out += "%s: %s\n%s\n\n" % [FORMS[k].n, FORMS[k].name, FORMS[k].how]
	return out + "Courage, the sun button, fills with every cut that lands. At rest it gives the war cry, stick AWAY the shield of the sun.\nA blow parried or slipped sets his blade alight: it cuts a fifth deeper.\n\nGAMEPLAY - FICTIONAL"
