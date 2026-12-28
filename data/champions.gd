class_name Champions
extends RefCounted
## The men who stand between the hero and a commander, chapter by chapter.
## GAMEPLAY - FICTIONAL: ranks, not names; no such man is claimed by any source.
##
##   ground  the stretch of road he closes (it is level there)
##   look    whose body and coat; dye: the colour his cloth is given
##   trick   the one thing he does that nobody expects (BossTricks)
##   phase   only then (udaipur: he runs over that ground before, after the messengers)
##   men     who comes to him, when he has two thirds and when one third is left
##   door    he stands before the commander: once he is down only the worst of the hero's wounds is bound

const ALL := {
	"haldighati": [
		{"id": "naik", "name": "The Khan's Naik", "words": "First of the commander's guard. The road is shut until he falls.", "ground": Vector2(384.0, 405.0),
			"look": "kiladar", "dye": Color(0.45, 0.34, 0.20), "hp": 190.0, "damage": 8.5, "speed": 2.6, "trick": "feint", "strings": [["slash"], ["cleave"], ["slash", "backcut"]],
			"men": [["minion", "minion"], ["minion", "soldier"]], "door": true}],
	"hills": [
		{"id": "jamadar", "name": "The Jamadar of the Road", "words": "He rallies what is left of the column.", "ground": Vector2(235.0, 256.0),
			"look": "faujdar", "dye": Color(0.26, 0.36, 0.42), "hp": 240.0, "damage": 9.5, "speed": 2.8, "trick": "charge", "strings": [["slash", "backcut"], ["cleave"], ["backcut"]],
			"men": [["minion", "minion", "archer"], ["soldier", "minion", "minion"]]},
		{"id": "sworn", "name": "The Salar's Sworn Man", "words": "Past him stands the captain of the column.", "ground": Vector2(401.5, 424.5),
			"look": "bahlol", "dye": Color(0.42, 0.26, 0.16), "hp": 270.0, "damage": 10.0, "speed": 3.0, "trick": "knife", "strings": [["slash", "backcut"], ["slash~"], ["backcut", "cleave"]],
			"men": [["minion", "minion"], ["minion", "soldier"]], "door": true}],
	"dewair": [
		{"id": "yard", "name": "The Keeper of the Yard", "words": "He holds the court while the gates are barred behind him.", "ground": Vector2(305.0, 327.0),
			"look": "harawal", "dye": Color(0.30, 0.34, 0.22), "hp": 270.0, "damage": 10.5, "speed": 2.7, "trick": "quake", "strings": [["cleave"], ["slash", "backcut"], ["slash", "cleave"]],
			"men": [["minion", "spear", "minion"], ["soldier", "minion", "minion"]]},
		{"id": "shield", "name": "The Kiladar's Shield", "words": "His master watches from the hall. A heavy cut goes through his guard.", "ground": Vector2(337.0, 358.5),
			"look": "faujdar", "dye": Color(0.44, 0.24, 0.20), "hp": 295.0, "damage": 10.5, "speed": 2.6, "trick": "stance", "guards": 4, "strings": [["slash"], ["backcut", "slash"], ["cleave"]],
			"men": [["minion", "minion", "minion"], ["brute"]], "door": true}],
	"kumbhalgarh": [
		{"id": "wall", "name": "The Captain of the Wall", "words": "The stair to the gate is behind him.", "ground": Vector2(239.0, 262.0),
			"look": "salar", "dye": Color(0.24, 0.27, 0.40), "hp": 280.0, "damage": 10.5, "speed": 3.1, "trick": "slip", "strings": [["slash", "backcut", "slash"], ["slash~"], ["cleave"]],
			"men": [["minion", "minion", "spear"], ["soldier", "minion", "archer"]]},
		{"id": "mace", "name": "The Mace-bearer", "words": "Abdullah Khan sends him first. DODGE the great blow, do not block it.", "ground": Vector2(489.5, 511.5),
			"look": "abdulla", "dye": Color(0.40, 0.36, 0.28), "hp": 305.0, "damage": 10.5, "speed": 2.5, "trick": "quake", "weight": 1.5, "strings": [["cleave"], ["slash"], ["slash", "cleave"]],
			"men": [["minion", "minion", "minion"], ["soldier", "minion"]], "door": true}],
	"udaipur": [
		{"id": "roof", "name": "The Guard of the Roofs", "words": "No way round him up here.", "ground": Vector2(156.4, 169.8),
			"look": "salar", "dye": Color(0.40, 0.20, 0.24), "hp": 290.0, "damage": 11.0, "speed": 3.2, "trick": "knife", "strings": [["slash", "backcut"], ["backcut~"], ["slash", "slash", "backcut"]],
			"men": [["minion", "minion"], ["soldier", "minion"]]},
		{"id": "right", "name": "The Faujdar's Right Hand", "words": "The last man between Pratap and the commander of the city.", "ground": Vector2(238.0, 259.5), "phase": "through",
			"look": "kiladar", "dye": Color(0.20, 0.32, 0.30), "hp": 340.0, "damage": 11.5, "speed": 3.0, "trick": "feint", "strings": [["slash", "backcut"], ["slash~", "backcut"], ["cleave"], ["backcut", "cleave"]],
			"men": [["minion", "archer", "minion"], ["soldier", "spear"]], "door": true}],
	"chavand": [
		{"id": "camp", "name": "The Captain of the Camp", "words": "He has got his men into a line at last.", "ground": Vector2(572.5, 594.5),
			"look": "abdulla", "dye": Color(0.42, 0.22, 0.14), "hp": 330.0, "damage": 11.5, "speed": 2.7, "trick": "charge", "weight": 1.3, "strings": [["cleave"], ["slash", "backcut"], ["slash", "cleave"]],
			"men": [["minion", "minion", "spear", "minion"], ["brute", "minion"]]},
		{"id": "outrider", "name": "The Sardar's Banner-man", "words": "While he stands, his master has time to mount.", "ground": Vector2(603.0, 625.5),
			"look": "bahlol", "dye": Color(0.24, 0.24, 0.30), "hp": 355.0, "damage": 12.0, "speed": 3.1, "trick": "stance", "strings": [["slash", "backcut", "slash"], ["cleave~"], ["backcut", "cleave"]],
			"men": [["minion", "archer", "minion"], ["soldier", "minion", "minion"]], "door": true}],
	"heir": [
		{"id": "post", "name": "The Captain of the Post", "words": "The road to the second standard is his.", "ground": Vector2(88.0, 110.0),
			"look": "kiladar", "dye": Color(0.36, 0.30, 0.16), "hp": 325.0, "damage": 11.0, "speed": 2.9, "trick": "slip", "strings": [["slash", "backcut"], ["slash~"], ["cleave"], ["backcut", "slash"]],
			"men": [["minion", "minion", "spear"], ["soldier", "archer", "minion"]]},
		{"id": "horse", "name": "The Master of Horse", "words": "Behind him are the horses, and the way to Sultan Khan.", "ground": Vector2(264.5, 286.5),
			"look": "harawal", "dye": Color(0.22, 0.30, 0.36), "hp": 360.0, "damage": 12.0, "speed": 3.0, "trick": "charge", "strings": [["slash", "cleave"], ["backcut~"], ["slash", "backcut", "slash"]],
			"men": [["minion", "soldier", "minion"], ["brute", "minion", "minion"]], "door": true}],
}


static func of(level: String) -> Array:
	return ALL.get(level, [])
