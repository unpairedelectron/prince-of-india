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
		"scene": "res://scenes/side/haldighati.tscn", "tag": "HISTORICAL RECORD  (the duel: TRADITIONAL ACCOUNT)",
		"text": "Akbar's army under Man Singh waits at the pass. Ride with Chetak, break the line, and face Bahlol Khan.",
		"won": "The imperial army held the field that day, but it never held the Rana. He got away to the hills, and men gathered to his banner.",
		"army": "With you now: Mewar's swordsmen, Bhil archers, and men who served Bahlol Khan."},
	{"id": "hills", "name": "The Aravalli Hills", "at": Vector2(73.27, 24.60), "holder": "", "when": "After Haldighati", "side": -1,
		"scene": "", "tag": "GAMEPLAY - FICTIONAL",
		"text": "Pratap fights on from the hills, with Bhil archers who know every path. Strike the supply columns and vanish."},
	{"id": "dewair", "name": "Dewair", "at": Vector2(73.804, 25.416), "holder": "mughal", "when": "1582",
		"scene": "", "tag": "HISTORICAL RECORD",
		"text": "Six years on, Mewar comes down from the hills and takes the Mughal post at Dewair."},
	{"id": "kumbhalgarh", "name": "Kumbhalgarh", "at": Vector2(73.580, 25.149), "holder": "mughal", "when": "After Dewair", "side": -1,
		"scene": "", "tag": "HISTORICAL RECORD",
		"text": "The great hill fort of Mewar, traditionally linked with Pratap's birth. The Mughals took it in 1578."},
	{"id": "udaipur", "name": "Udaipur", "at": Vector2(73.680, 24.580), "holder": "mughal", "when": "After Dewair",
		"scene": "", "tag": "HISTORICAL RECORD",
		"text": "His father's city, and Gogunda beside it, where Pratap was made Maharana in 1572."},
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


## The first stop not yet won, or -1 when all are.
static func next_index() -> int:
	for i in STOPS.size():
		if not won(STOPS[i].id):
			return i
	return -1


## Longitude and latitude to 0..1 on the picture.
static func uv(at: Vector2) -> Vector2:
	var m := func(lat: float) -> float: return asinh(tan(deg_to_rad(lat)))
	return Vector2((at.x - LON.x) / (LON.y - LON.x), (m.call(LAT.x) - m.call(at.y)) / (m.call(LAT.x) - m.call(LAT.y)))
