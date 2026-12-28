class_name DuelMen
extends RefCounted
## Who can fight in the arena, in whole numbers only. GAMEPLAY - FICTIONAL: these
## men never met like this, and what they can do here is invented.
##
## Everybody has the same worth: who reaches further is slower, who hits harder
## tires sooner. Nothing that is bought or earned changes a number in here.
##
## A blow is [wind-up, bite, recovery, harm, reach, step, wind it costs]:
## ticks (60 a second), ticks, ticks, of 1000 health, millimetres, mm a tick, of 1000 wind.

## Changes whenever a rule or a number does: two phones only fight if it is the same.
const RULES := 1

const ORDER := ["pratap", "amar", "jhala", "punja", "bahlol", "faujdar", "salar", "harawal"]
const MEN := {
	"pratap": {"name": "Maharana Pratap", "style": "Balanced", "walk": 42, "parry": 10,
		"blows": [[14, 4, 16, 62, 1850, 14, 55], [12, 4, 17, 62, 1850, 14, 55], [18, 4, 26, 96, 1950, 18, 80], [34, 5, 30, 150, 2050, 22, 150], [20, 6, 34, 220, 2500, 60, 0]]},
	"amar": {"name": "Amar Singh", "style": "Quick, lighter blows", "walk": 48, "parry": 9,
		"blows": [[13, 4, 15, 57, 1800, 15, 51], [11, 4, 16, 57, 1800, 15, 51], [17, 4, 25, 86, 1850, 19, 78], [32, 5, 30, 134, 1950, 23, 148], [18, 6, 32, 205, 2500, 66, 0]]},
	"jhala": {"name": "Jhala Man", "style": "The surest shield", "walk": 41, "parry": 13,
		"blows": [[14, 4, 16, 62, 1850, 14, 52], [12, 4, 17, 62, 1850, 14, 52], [18, 4, 26, 98, 1950, 17, 76], [34, 5, 30, 150, 2050, 22, 145], [21, 6, 34, 214, 2450, 56, 0]]},
	"punja": {"name": "Rana Punja", "style": "Light on his feet", "walk": 50, "parry": 9,
		"blows": [[13, 4, 16, 53, 1720, 18, 47], [12, 4, 16, 53, 1720, 18, 47], [16, 4, 25, 84, 1820, 22, 72], [33, 5, 30, 132, 1900, 25, 140], [18, 6, 32, 205, 2450, 68, 0]]},
	"bahlol": {"name": "Bahlol Khan", "style": "Heavy blows", "walk": 37, "parry": 9,
		"blows": [[16, 4, 18, 72, 1900, 12, 65], [14, 4, 19, 72, 1900, 12, 65], [21, 4, 28, 112, 2000, 16, 95], [38, 5, 32, 178, 2100, 20, 175], [23, 6, 36, 244, 2500, 54, 0]]},
	"faujdar": {"name": "The Faujdar", "style": "Steady, hard to tire", "walk": 40, "parry": 10,
		"blows": [[14, 4, 17, 63, 1850, 13, 48], [13, 4, 17, 63, 1850, 13, 48], [19, 4, 26, 99, 1950, 16, 65], [35, 5, 30, 152, 2050, 21, 125], [21, 6, 34, 220, 2500, 56, 0]]},
	"salar": {"name": "The Qafila-Salar", "style": "Long reach", "walk": 42, "parry": 9,
		"blows": [[15, 4, 17, 61, 2100, 13, 55], [13, 4, 18, 61, 2100, 13, 55], [19, 4, 28, 92, 2150, 15, 80], [36, 5, 32, 146, 2250, 19, 150], [21, 6, 35, 214, 2650, 55, 0]]},
	"harawal": {"name": "The Harawal-Sardar", "style": "Slow and terrible", "walk": 36, "parry": 9,
		"blows": [[17, 4, 18, 74, 2000, 12, 70], [15, 4, 20, 74, 2000, 12, 70], [22, 4, 29, 116, 2100, 15, 100], [39, 5, 33, 184, 2200, 19, 185], [24, 6, 36, 250, 2550, 52, 0]]},
}


static func at(i: int) -> Dictionary:
	return MEN[ORDER[clampi(i, 0, ORDER.size() - 1)]]
