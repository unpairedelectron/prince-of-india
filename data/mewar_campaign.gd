class_name MewarCampaign
extends RefCounted
## "Winning Back Mewar": the stops on the campaign map, in story order.
## See documentation/CAMPAIGN_PLAN.md and HISTORICAL_REFERENCES.md. A stop with
## no scene is not built yet, and the map says so instead of offering a button.

## What assets/map/mewar.jpg shows (tools/map/paint_mewar.py), Web Mercator.
const LON := Vector2(71.75, 76.95)
const LAT := Vector2(25.80, 23.70)

## holder: whose banner flies before you win it ("mughal", or "" for nobody's).
const STOPS := [
	{"id": "haldighati", "line": "Ride with Chetak against an empire", "name": "Haldighati", "at": Vector2(73.698, 24.892), "holder": "mughal", "when": "18 June 1576",
		"scene": "res://scenes/side/haldighati.tscn", "go": "Ride out", "prize": "khan_tegha", "deed": "Break a commander's guard", "tag": "INSPIRED BY HISTORY  (the duel, the elephant, the umbrella: TRADITIONAL ACCOUNT)",
		"text": "Akbar's army under Man Singh waits at the pass. Ride with Chetak, break the line, face Bahlol Khan, then Man Singh on his war elephant, and stand under the royal umbrella when they close in.",
		"won": "Who had the better of that day is argued over to this day. The Rana was not captured, and he did not give up.",
		"army": "With you now: Mewar's swordsmen, Bhil archers, and men who served Bahlol Khan.",
		"tale": [
			["INSPIRED BY HISTORY", "Chittor fell to Akbar in 1568. Four years later Pratap was made Maharana of Mewar, in the hill town of Gogunda."],
			["INSPIRED BY HISTORY", "Most of the great houses of Rajputana made their peace with the emperor. Four times his envoys came to Pratap. He would not go to court."],
			["INSPIRED BY HISTORY", "In June 1576 an imperial army under Man Singh of Amber marched on Mewar. The Rana waited for it at a narrow pass of yellow earth: Haldighati.", "elephant"],
		]},
	{"id": "hills", "line": "The raid in the rains", "name": "The Aravalli Hills", "at": Vector2(73.27, 24.60), "holder": "", "when": "After Haldighati", "side": -1,
		"scene": "res://scenes/side/hills.tscn", "prize": "salar_shamshir", "go": "Go up into the hills", "again": "Raid again",
		"deed": "Take the high path unseen", "tag": "GAMEPLAY - FICTIONAL  (the hunger at Gogunda, and the Bhils: INSPIRED BY HISTORY)",
		"text": "The army at Gogunda waits for grain that must come by the hill roads. Go with Rana Punja's Bhils, strike the column, and vanish.",
		"won": "The army at Gogunda was short of grain, and went back that autumn. The hills stayed with the Rana.",
		"army": "With you now: Mewar's swordsmen, and Rana Punja's Bhil archers.",
		"tale": [
			["INSPIRED BY HISTORY", "Haldighati: who had the better of that day is argued over to this day. The Rana was not captured, and he did not give up.", "ring"],
			["TRADITIONAL ACCOUNT", "Chetak carried him out of the battle, wounded, and died when he was safe.", "haldighati"],
			["INSPIRED BY HISTORY", "The army lay at Gogunda through the rains, waiting for grain that had to come over the hill roads. Little came. And the Bhils, who knew those hills, stood with Pratap.", "hills"],
		]},
	{"id": "dewair", "line": "Break the gate, take the pass", "name": "Dewair", "at": Vector2(73.804, 25.416), "holder": "mughal", "when": "1582",
		"scene": "res://scenes/side/dewair.tscn", "prize": "kiladar_dhal", "go": "March out", "again": "March again",
		"deed": "Turn aside eight blows at the last moment", "tag": "INSPIRED BY HISTORY  (the fort's look, its commander, the duel and the ride: GAMEPLAY - FICTIONAL)",
		"text": "Six years on, Mewar comes down from the hills. Lead your men to the Mughal post in the pass, break its gate, and face the commander. Then ride: his messengers must not get through.",
		"won": "The post at Dewair fell in 1582. Other posts in Mewar were given up after it.",
		"army": "With you now: Mewar's swordsmen, Bhil archers, a ram and its crew, and the men of the garrison.",
		"tale": [
			["INSPIRED BY HISTORY", "The next armies came in the years that followed. In April 1578 Kumbhalgarh fell to Shahbaz Khan, and Pratap went back to the hills.", "hills"],
			["TRADITIONAL ACCOUNT", "When there was nothing to pay an army with, the minister Bhamashah laid his own fortune at the Rana's feet.", "gift"],
			["INSPIRED BY HISTORY", "In 1582 Mewar came down from the hills. The attack fell on the Mughal post in the pass of Dewair.", "dewair"],
		]},
	{"id": "kumbhalgarh", "line": "Over the great wall by night", "name": "Kumbhalgarh", "at": Vector2(73.580, 25.149), "holder": "mughal", "when": "After Dewair", "side": -1,
		"scene": "res://scenes/side/kumbhalgarh.tscn", "prize": "khan_gurz", "go": "Climb the wall", "again": "Climb again",
		"deed": "Take the wall and wake nobody", "tag": "INSPIRED BY HISTORY  (the climb, the guns, the commander's look and the duel: GAMEPLAY - FICTIONAL)",
		"text": "The great fort of Mewar, traditionally linked with Pratap's birth. The Mughals took it in 1578. Go over the wall by night, open the gate, and take it back.",
		"won": "Mewar had its great fort again. Writers differ on the year, and on whether there was a fight at all.",
		"army": "With you now: Mewar's swordsmen under Amar Singh, Bhil archers, Bhamashah's men, and the guns of the fort.",
		"tale": [
			["INSPIRED BY HISTORY", "Dewair fell, and other imperial posts in Mewar were given up after it.", "dewair"],
			["TRADITIONAL ACCOUNT", "To the south stands the great fort of Rana Kumbha, among the clouds. Tradition says that Pratap was born there.", "kumbhalgarh"],
			["GAMEPLAY - FICTIONAL", "No army breaks that wall by day, with the guns on the gate. So he goes by night, with ladders, and over the top.", "climb"],
		]},
	{"id": "udaipur", "film": "kumbhalgarh", "line": "Across the lake to his father's city", "name": "Udaipur", "at": Vector2(73.680, 24.580), "holder": "mughal", "when": "After Dewair",
		"scene": "res://scenes/side/udaipur.tscn", "prize": "faujdar_dhal", "go": "Cross the lake", "again": "Cross again",
		"deed": "Throw four men into the lake", "tag": "INSPIRED BY HISTORY  (the crossing, the roofs, the commander and the duel: GAMEPLAY - FICTIONAL)",
		"text": "Gogunda, where Pratap was made Maharana in 1572, is his again. One garrison still sits in Udaipur, his father's city. The way in is across the lake.",
		"won": "Mewar held Gogunda and Udaipur again. When, and how, the writers do not agree.",
		"army": "With you now: Mewar's swordsmen under Amar Singh, Bhil archers, and the boatmen of the lake.",
		"tale": [
			["INSPIRED BY HISTORY", "Mewar had Kumbhalgarh again, and Gogunda, the town where Pratap was made Maharana.", "duel"],
			["INSPIRED BY HISTORY", "South of them lay Udaipur, beside the lake. His father, Udai Singh, had founded the city; Mewar lost it after Haldighati.", "udaipur"],
			["GAMEPLAY - FICTIONAL", "The streets are watched. The water is not. At first light the boats push off."],
		]},
	{"id": "chavand", "line": "The last capital", "name": "Chavand", "at": Vector2(73.810, 24.188), "holder": "", "when": "December 1584",
		"scene": "res://scenes/side/chavand.tscn", "prize": "sardar_tabar", "go": "Ride by night", "again": "Ride again",
		"deed": "Let no fire reach the gate", "tag": "INSPIRED BY HISTORY  (the ride, the pass and the duel: FICTIONAL)",
		"text": "Akbar has sent Jagannath Kachhwaha to take Pratap at last. Light the beacons, bring the villages in, and hold the pass.",
		"won": "The army that came for him went home without him. Chavand was his capital until he died there in January 1597.",
		"army": "With you to the end: Amar Singh, the Bhil archers, and all who have marched here from Haldighati.",
		"tale": [
			["INSPIRED BY HISTORY", "In December 1584 Akbar sent one more army into Mewar. Jagannath Kachhwaha of Amber led it. For about a year it hunted the Rana through the hills."],
			["INSPIRED BY HISTORY", "In those years Pratap took Chavand, far in the south, among the wooded hills of Chappan, and made it his capital.", "home"],
			["GAMEPLAY - FICTIONAL", "The vanguard comes by night, ahead of the rest. On the ridge stand three beacons, and nobody has lit them yet.", "chavand"],
		]},
	{"id": "heir", "poster": "next", "legend": "The next legend", "line": "Amar Singh takes up the shield", "name": "The Son's Battle", "at": Vector2(74.10, 25.56), "holder": "mughal", "when": "Dewair, 1606",
		"scene": "res://scenes/side/heir.tscn", "go": "Go out to meet them", "again": "Ride again",
		"deed": "Unhorse the commander in two rides", "tag": "INSPIRED BY HISTORY  (Sultan Khan and the spear: TRADITIONAL ACCOUNT; the standards, the charge and the duel: GAMEPLAY - FICTIONAL)",
		"text": "Pratap is nine years dead. Jahangir's army under his son Parviz stands in the pass of Dewair. You are Amar Singh: take the ground under three standards, ride at their van, and meet its commander.",
		"won": "Both armies said that they had won. The war went on for nine more years.",
		"tale": [
			["INSPIRED BY HISTORY", "Akbar died in 1605. The next year the new emperor, Jahangir, sent an army into Mewar under his son Parviz."],
			["INSPIRED BY HISTORY", "Pratap had been dead for nine years. His son Amar Singh, who had fought beside him since he was a boy, was Maharana now. He met them at Dewair, in the pass that his father had taken in 1582."],
			["GAMEPLAY - FICTIONAL", "He carries his father's shield, and his father taught him the forms of the sun. Three enemy standards stand in the pass."],
		]},
]

## The page after Pratap's last chapter; the story of his son follows it.
const EPILOGUE := {"id": "epilogue", "name": "He never bowed", "when": "Mewar, 1572 - 1597", "poster": "home", "go": "Turn the page", "then": "heir", "tale": [
	["INSPIRED BY HISTORY", "Pratap died at Chavand in January 1597, fifty-six years old. Most of Mewar was his again; Chittor was not. In some twenty-five years as Maharana he never once went to the emperor's court."],
	["INSPIRED BY HISTORY", "His son Amar Singh was Maharana after him, and the war was not over."],
	["INSPIRED BY HISTORY", "In 1605 a painter at Chavand finished a set of pictures of music, the Chavand Ragamala. It has outlived the palace."],
]}

## After the son's battle: what is to come.
const NEXT := {"id": "next", "name": "The legends go on", "when": "Coming soon", "poster": "home", "go": "Main menu", "tale": [
	["INSPIRED BY HISTORY", "Amar Singh fought until 1615. Then he made a peace that left the Maharana free of ever going to court himself."],
	["COMING SOON", "More of Amar Singh's war. And after him, other kings and queens who never bowed."],
]}

## On the map, but never won.
const CHITTOR := {"id": "chittor", "name": "Chittor", "at": Vector2(74.640, 24.883), "holder": "mughal", "when": "Lost in 1568",
	"scene": "", "tag": "INSPIRED BY HISTORY",
	"text": "The old capital fell to Akbar in 1568, before Pratap's reign. He never won it back."}


static func index_of(id: String) -> int:
	for i in STOPS.size():
		if STOPS[i].id == id:
			return i
	return -1


static func stop_of(id: String) -> Dictionary:
	var i := index_of(id)
	return STOPS[i] if i >= 0 else {}


## The suns a chapter has brought so far: won, never fell, the deed.
static func suns(id: String) -> Array:
	var had: Array = (Game.progress.get("suns", {}) as Dictionary).get(id, [false, false, false])
	return [won(id), bool(had[1]), bool(had[2])]


static func sun_words(s: Dictionary) -> Array:
	return ["The chapter is won", "He never fell", s.deed]


static func suns_in_all() -> int:
	var n := 0
	for s in STOPS:
		for one in suns(s.id):
			n += int(one)
	return n


static func won(id: String) -> bool:
	return bool((Game.progress.get("side_done", {}) as Dictionary).get(id, false))


## The first stop not yet won that can be played; if there is none, the
## next place on the road. -1 when there is nothing left.
static func next_index() -> int:
	var ahead := -1
	for i in STOPS.size():
		if won(STOPS[i].id):
			ahead = -1                # the march goes on from the last place won
		elif STOPS[i].scene != "":
			return i
		elif ahead < 0:
			ahead = i
	return ahead


## Every chapter is won: the last page can be read.
static func finished() -> bool:
	return STOPS.all(func(s): return won(s.id))


## The farthest stop won, or -1.
static func last_won() -> int:
	var far := -1
	for i in STOPS.size():
		if won(STOPS[i].id):
			far = i
	return far


## The chapter that the march goes on to from a place that is won: the next one
## in the order that is still to be won, or -1.
static func after(i: int) -> int:
	for k in range(i + 1, STOPS.size()):
		if not won(STOPS[k].id):
			return k if STOPS[k].scene != "" else -1
	return ahead()


## Where the story stands, for the menu: the stop that Play leads to, or -1.
static func ahead() -> int:
	var i := next_index()
	return i if i >= 0 and STOPS[i].scene != "" else -1


## Longitude and latitude to 0..1 on the picture.
static func uv(at: Vector2) -> Vector2:
	var m := func(lat: float) -> float: return asinh(tan(deg_to_rad(lat)))
	return Vector2((at.x - LON.x) / (LON.y - LON.x), (m.call(LAT.x) - m.call(at.y)) / (m.call(LAT.x) - m.call(LAT.y)))
