class_name Picture
extends Node
## How finely the 3D picture is drawn. Buttons and words always stay sharp.
## "Automatic" starts at full and steps down when a phone cannot keep up; a step
## that does not help is taken back, because then the picture is not the reason.

const STEPS := [1.0, 0.85, 0.7, 0.58]
const CHOICES := {"auto": "Automatic", "sharp": "Sharp", "medium": "Medium", "light": "Light (faster)"}
const SLOW := 44.0               ## frames a second below which it does something
const WINDOW := 3.0              ## seconds it watches before it decides
const GAIN := 1.08               ## what a step must bring to be kept

var step := 0
var settled := false             ## a step did not help: leave it alone until the next chapter
var forced := false              ## tests: watch on a computer too
var _t := 0.0
var _n := 0
var _before := 0.0               ## the rate before the last step, 0 when it was accepted
var _hero: Node = null
var _last := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply()


func apply() -> void:
	match Game.settings.get("picture", "auto"):
		"sharp": step = 0
		"medium": step = 1
		"light": step = 3
	get_viewport().scaling_3d_scale = STEPS[step]


func choose(key: String) -> void:
	step = 0
	_fresh()
	Game.set_setting("picture", key)
	apply()


func _fresh() -> void:
	settled = false
	_before = 0.0
	_t = 0.0
	_n = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000000.0
	_last = now
	if Game.settings.get("picture", "auto") != "auto" or not (forced or OS.has_feature("mobile")):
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
	if _before > 0.0:
		if rate < _before * GAIN:
			step -= 1
			settled = true
			apply()
			CrashGuard.crumb("picture back to %.2f, %.0f fps" % [STEPS[step], rate])
			return
		_before = 0.0
	if rate < SLOW and step < STEPS.size() - 1:
		_before = rate
		step += 1
		apply()
		CrashGuard.crumb("picture %.2f, was %.0f fps" % [STEPS[step], rate])
