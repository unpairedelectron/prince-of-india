class_name StarForms
extends RefCounted
## The forms of the bow. He has it with him from the third chapter on, after the
## summer among the Bhil archers. GAMEPLAY - FICTIONAL, all of them, like the
## forms of the sword and the spear.

const FORMS := {
	"b_step": {"n": "FIRST FORM", "name": "SHOOTING STAR", "chapter": 3, "how": "DODGE, then ATTACK: a full arrow straight out of the roll. If a blow has just gone past him, no guard stops it."},
	"b_rain": {"n": "SECOND FORM", "name": "RAIN OF STARS", "chapter": 3, "how": "Courage full, at rest: his arrows go up, and come down on them."},
	"b_fall": {"n": "THIRD FORM", "name": "FALLING STARS", "chapter": 4, "how": "JUMP, then ATTACK: three arrows down from above. The first goes over a raised shield, but not twice running."},
	"b_line": {"n": "FOURTH FORM", "name": "STARS IN A ROW", "chapter": 5, "how": "HOLD ATTACK until the bow is full: the arrow goes on through one man to the next."},
	"b_comet": {"n": "FIFTH FORM", "name": "THE COMET", "chapter": 6, "how": "Courage full, stick TOWARDS him: one arrow through them all."},
	"b_crown": {"n": "SIXTH FORM", "name": "CROWN OF STARS", "chapter": 7, "how": "Courage full, in a JUMP: arrows to every side."},
	"pole": {"n": "THE LAST FORM", "name": "THE POLE STAR", "chapter": 3, "how": "When a commander has less than a tenth of his strength left: the red FINAL BLOW button. It ends the duel."},
}


static func bow_open(level_id: String) -> bool:
	return StormForms.reached(level_id) >= 3 and Premium.owns("bow")


static func open(level_id: String) -> Array:
	var far := StormForms.reached(level_id)
	return FORMS.keys().filter(func(k): return FORMS[k].chapter <= far)
