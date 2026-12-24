extends Node
## Google Play Games Services bridge. Autoloaded as "PlayGames".
## Achievements and leaderboards (Endless, Daily Raid) mirror the game's own
## systems once Play Games is set up; until then every call is a quiet no-op.
##
## Setup (documentation/PLAY_STORE.md, "Play Games Services"):
##  1. Create the Play Games project in Play Console, with achievements and
##     leaderboards matching the ids below; paste their Play ids into PLAY_IDS.
##  2. Move tools/play_games_addon/GodotPlayGameServices to addons/, enable it,
##     and set Project > Export > Android > godot_play_game_services/game_id.
## The plugin (MIT, godot-sdk-integrations/godot-play-game-services) was built
## from source for Godot 4.5.1. NOT VERIFIED ON A DEVICE.

## our id -> Play Console id ("" = not configured yet)
const PLAY_IDS := {
	# leaderboards
	"endless": "", "daily_raid": "",
	# achievements (ids from Meta.ACHIEVEMENTS)
	"first_blood": "", "hundred": "", "thousand": "", "executioner": "", "veer": "", "trapper": "",
	"wall": "", "chakra": "", "giant_slayer": "", "commanders": "", "combo_30": "",
	"legend_pratap": "", "legend_shivaji": "", "legend_lakshmibai": "", "legend_lachit": "",
	"ajeya": "", "stars_30": "", "stars_all": "", "streak_7": "", "quests_30": "",
	"endless_10": "", "armoury": "", "mastery_10": "",
}

var _plugin: Object


func _ready() -> void:
	if Engine.has_singleton("GodotPlayGameServices"):
		_plugin = Engine.get_singleton("GodotPlayGameServices")
		_plugin.initialize()   # Play Games v2 signs the player in automatically


func available() -> bool:
	return _plugin != null


func _pid(id: String) -> String:
	return PLAY_IDS.get(id, "")


func unlock(id: String) -> void:
	if _plugin and _pid(id) != "":
		_plugin.unlockAchievement(_pid(id))


func submit_score(board: String, score: int) -> void:
	if _plugin and _pid(board) != "":
		_plugin.submitScore(_pid(board), score)


func show_leaderboard(board: String) -> void:
	if _plugin and _pid(board) != "":
		_plugin.showLeaderboard(_pid(board))


func show_achievements() -> void:
	if _plugin:
		_plugin.showAchievements()
