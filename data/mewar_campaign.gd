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
	{"id": "haldighati", "name": "Haldighati", "at": Vector2(73.698, 24.892), "holder": "mughal", "when": "18 June 1576",
		"scene": "res://scenes/side/haldighati.tscn", "prize": "khan_tegha", "tag": "HISTORICAL RECORD  (the duel: TRADITIONAL ACCOUNT)",
		"text": "Akbar's army under Man Singh waits at the pass. Ride with Chetak, break the line, and face Bahlol Khan.",
		"won": "The imperial army held the field that day, but it never held the Rana. He got away to the hills, and men gathered to his banner.",
		"army": "With you now: Mewar's swordsmen, Bhil archers, and men who served Bahlol Khan."},
	{"id": "hills", "name": "The Aravalli Hills", "at": Vector2(73.27, 24.60), "holder": "", "when": "After Haldighati", "side": -1,
		"scene": "res://scenes/side/hills.tscn", "prize": "salar_shamshir", "go": "Go up into the hills", "again": "Raid again",
		"tag": "GAMEPLAY - FICTIONAL  (the hunger at Gogunda, and the Bhils: HISTORICAL RECORD)",
		"text": "The army at Gogunda waits for grain that must come by the hill roads. Go with Rana Punja's Bhils, strike the column, and vanish.",
		"won": "The army at Gogunda was short of grain, and went back that autumn. The hills stayed with the Rana.",
		"army": "With you now: Mewar's swordsmen, and Rana Punja's Bhil archers."},
	{"id": "dewair", "name": "Dewair", "at": Vector2(73.804, 25.416), "holder": "mughal", "when": "1582",
		"scene": "res://scenes/side/dewair.tscn", "prize": "kiladar_dhal", "go": "March out", "again": "March again",
		"tag": "HISTORICAL RECORD  (the fort's look, its commander and the duel: GAMEPLAY - FICTIONAL)",
		"text": "Six years on, Mewar comes down from the hills. Lead your men to the Mughal post in the pass, break its gate, and face the commander.",
		"won": "The post at Dewair fell in 1582. Other posts in Mewar were given up after it.",
		"army": "With you now: Mewar's swordsmen, Bhil archers, a ram and its crew, and the men of the garrison."},
	{"id": "kumbhalgarh", "name": "Kumbhalgarh", "at": Vector2(73.580, 25.149), "holder": "mughal", "when": "After Dewair", "side": -1,
		"scene": "res://scenes/side/kumbhalgarh.tscn", "prize": "khan_gurz", "go": "Climb the wall", "again": "Climb again",
		"tag": "HISTORICAL RECORD  (the climb, the guns, the commander's look and the duel: GAMEPLAY - FICTIONAL)",
		"text": "The great fort of Mewar, traditionally linked with Pratap's birth. The Mughals took it in 1578. Go over the wall by night, open the gate, and take it back.",
		"won": "Mewar had its great fort again. Writers differ on the year, and on whether there was a fight at all.",
		"army": "With you now: Mewar's swordsmen under Amar Singh, Bhil archers, Bhamashah's men, and the guns of the fort."},
	{"id": "udaipur", "name": "Udaipur", "at": Vector2(73.680, 24.580), "holder": "mughal", "when": "After Dewair",
		"scene": "res://scenes/side/udaipur.tscn", "prize": "faujdar_dhal", "go": "Cross the lake", "again": "Cross again",
		"tag": "HISTORICAL RECORD  (the crossing, the roofs, the commander and the duel: GAMEPLAY - FICTIONAL)",
		"text": "Gogunda, where Pratap was made Maharana in 1572, is his again. One garrison still sits in Udaipur, his father's city. The way in is across the lake.",
		"won": "Mewar held Gogunda and Udaipur again. When, and how, the writers do not agree.",
		"army": "With you now: Mewar's swordsmen under Amar Singh, Bhil archers, and the boatmen of the lake."},
	{"id": "chavand", "name": "Chavand", "at": Vector2(73.810, 24.188), "holder": "", "when": "To 1597",
		"scene": "", "tag": "HISTORICAL RECORD",
		"text": "The last capital. Pratap ruled from here until his death in 1597."},
]

## On the map, but never won.
const CHITTOR := {"id": "chittor", "name": "Chittor", "at": Vector2(74.640, 24.883), "holder": "mughal", "when": "Lost in 1568",
	"scene": "", "tag": "HISTORICAL RECORD",
	"text": "The old capital fell to Akbar in 1568, before Pratap's reign. He never won it back."}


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


## The farthest stop won, or -1.
static func last_won() -> int:
	var far := -1
	for i in STOPS.size():
		if won(STOPS[i].id):
			far = i
	return far


## Longitude and latitude to 0..1 on the picture.
static func uv(at: Vector2) -> Vector2:
	var m := func(lat: float) -> float: return asinh(tan(deg_to_rad(lat)))
	return Vector2((at.x - LON.x) / (LON.y - LON.x), (m.call(LAT.x) - m.call(at.y)) / (m.call(LAT.x) - m.call(LAT.y)))
