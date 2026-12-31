class_name Picture
extends Node
## How finely the 3D picture is drawn. Buttons and words always stay sharp.
## Every phone starts with everything: relief in the cloth, reflections in the steel,
## smooth outlines. "Automatic" steps down when it cannot keep up; if two steps in a row
## do not help they are taken back, because then the picture is not the reason. The next
## start goes on from one step above where it ended.

const STEPS := [1.0, 1.0, 0.85, 0.85, 0.7, 0.58]            ## of the full number of points
const SMOOTH := [4, 2, 2, 0, 0, 0]                          ## samples for the outlines
const RICH := 4                                             ## before this step the men are drawn with everything
const CHOICES := {"auto": "Automatic", "sharp": "Sharp", "medium": "Medium", "light": "Light (faster)"}
const FIXED := {"sharp": 1.0, "medium": 0.85, "light": 0.58}
const LOOKS := {"auto": "Automatic", "high": "Rich", "low": "Plain (faster)"}
const TALL := 1080.0             ## more lines than this nobody sees on a phone
const SLOW := 50.0               ## frames a second below which it does something
const WINDOW := 3.0              ## seconds it watches before it decides
const GAIN := 1.08               ## what a step must bring to be kept

var step := 0
var settled := false             ## a step did not help: leave it alone until the next chapter
var forced := false              ## tests: watch on a computer too
var _t := 0.0
var _n := 0
var _before := 0.0               ## the rate before the last step, 0 when it was accepted
var _from := 0                   ## the step it had then
var _hero: Node = null
var _last := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile"):
		step = clampi(maxi(int(Game.settings.get("picture_step", 0)) - 1, first_step(OS.get_memory_info().get("physical", -1), OS.get_processor_count())), 0, STEPS.size() - 1)
	apply()


## A phone that is plainly a small one need not stutter first to be believed.
static func first_step(memory: int, cores: int) -> int:
	var gb := memory / 1073741824.0
	if memory > 0 and gb < 3.2 or cores < 8 and memory > 0 and gb < 4.2:
		return 4
	return 1 if memory > 0 and gb < 6.2 else 0


func apply() -> void:
	var vp := get_viewport()
	var fine: float = FIXED.get(Game.settings.get("picture", "auto"), STEPS[step])
	var tall := float(DisplayServer.window_get_size().y) if OS.has_feature("mobile") else 0.0
	vp.scaling_3d_scale = fine * (TALL / tall if tall > TALL else 1.0)
	var n := 0
	match Game.settings.get("effects", "auto"):
		"high": n = 4
		"low": n = 0
		_: n = SMOOTH[step] if rich() else 0
	vp.msaa_3d = {4: Viewport.MSAA_4X, 2: Viewport.MSAA_2X}.get(n, Viewport.MSAA_DISABLED)
	LeafEdge.turn(soft_leaves())
	if PaintedLook.live != rich() and PaintedLook.wanted:
		PaintedLook.turn(rich(), get_tree())


## Relief, reflections, the light round a stroke, the dust in the air.
func rich() -> bool:
	match Game.settings.get("effects", "auto"):
		"high": return true
		"low": return false
	return step < RICH and not CrashGuard.safe_mode()


## The soft rim of every leaf is a second drawing of all plants: it goes one step sooner.
func soft_leaves() -> bool:
	return rich() and (step < RICH - 1 or Game.settings.get("effects", "auto") == "high")


func choose(key: String) -> void:
	step = 0
	_fresh()
	Game.set_setting("picture", key)          # which applies it


func _fresh() -> void:
	settled = false
	_before = 0.0
	_t = 0.0
	_n = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000000.0
	_last = now
	if (Game.settings.get("picture", "auto") != "auto" and Game.settings.get("effects", "auto") != "auto") or not (forced or OS.has_feature("mobile")):
		return
	var hero := get_tree().get_first_node_in_group("hero3d")
	if hero != _hero:                # another chapter, another chance
		_hero = hero
		_fresh()
		_t = -4.0                    # the first seconds are spent loading
	if hero == null or get_tree().paused:
		return
	watch(took)


## One frame that took this many real seconds.
func watch(seconds: float) -> void:
	if settled or seconds > 0.5:     # a pause of the whole phone says nothing
		return
	_t += seconds
	if _t <= 0.0:
		return
	_n += 1
	if _t < WINDOW:
		return
	var rate := _n / _t
	_t = 0.0
	_n = 0
	if _before > 0.0 and rate >= _before * GAIN:
		_before = 0.0
	if _before > 0.0 and (step - _from >= 2 or step == STEPS.size() - 1):
		step = _from
		settled = true
		CrashGuard.crumb("picture back to %d, %.0f fps" % [step, rate])
		_keep()
		return
	if (rate < SLOW or _before > 0.0) and step < STEPS.size() - 1:
		if _before == 0.0:
			_before = rate
			_from = step
		step += 1
		CrashGuard.crumb("picture %d, was %.0f fps" % [step, rate])
		_keep()


func _keep() -> void:
	apply()
	Game.settings["picture_step"] = step          # saved with the next thing that is
