class_name DayDuel
extends RefCounted
## One duel for every day of the calendar, the same on every phone: a man of Mewar
## against one of the commanders, all sixteen pairs in turn. Nothing is paid for it,
## as for nothing in the arena; the days he has won it are counted, and seven of them
## open a robe. GAMEPLAY - FICTIONAL: these men never met like this.

const OURS := ["pratap", "amar", "jhala", "punja"]
const THEIRS := ["bahlol", "faujdar", "salar", "harawal"]
const DAYS := 7


## Days since 1970 by the phone's own calendar: a new one begins at midnight.
static func today() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system())) / 86400


## Who, against whom, how good he is (ArenaPage.LEVELS). Hard at the week's end.
static func pair(day: int) -> Array:
	var week := (day + 4) % 7                 # 0 is a Sunday
	return [OURS[day % 4], THEIRS[(day + day / 4) % 4], 2 if week in [0, 6] else 1]


static func wins() -> int:
	return int(Game.progress.get("day_wins", 0))


## Waiting to be fought. A calendar that is turned back brings no old day again.
static func waits(day := today()) -> bool:
	return day > int(Game.progress.get("day_duel", 0))


## Won: true if the day counts.
static func won(day := today()) -> bool:
	if not waits(day):
		return false
	Game.progress["day_duel"] = day
	Game.progress["day_wins"] = wins() + 1
	Game.save_game()
	return true


static func open() -> void:
	var p := pair(today())
	Arena.open(p[0], p[1], p[2])
	Arena.day = today()                       # it stays the day's duel if midnight passes over it
