class_name Poster
extends Control
## A moment from a chapter as a picture that comes slowly closer, with the
## weather of the scene over it. The pictures are art, not scenes of the game
## (documentation/store/realistic_art.md).

const SIZE := Vector2(2080, 879)
const DIR := "res://assets/ui/art/"

## Where the hero stands across the picture (0..1), and what is in the air.
const ALL := {
	"haldighati": {"hero": 0.49, "air": "dust"},
	"elephant": {"hero": 0.40, "air": "dust"},
	"ring": {"hero": 0.50, "air": "dust"},
	"gift": {"hero": 0.38, "air": "embers"},
	"hills": {"hero": 0.43, "air": "rain"},
	"dewair": {"hero": 0.40, "air": "dust"},
	"ride": {"hero": 0.47, "air": "dust"},
	"kumbhalgarh": {"hero": 0.40, "air": "motes"},
	"climb": {"hero": 0.40, "air": "motes"},
	"duel": {"hero": 0.38, "air": "embers"},
	"udaipur": {"hero": 0.37, "air": "motes"},
	"chavand": {"hero": 0.43, "air": "embers"},
	"joust": {"hero": 0.38, "air": "dust"},
	"home": {"hero": 0.38, "air": "motes"},
	"next": {"hero": 0.40, "air": "embers"},
	"faujdar": {"hero": 0.40, "air": "embers"},
}

var id := ""
var stand := 0.38               ## where on the screen the hero should come, 0..1
var _set: Texture2D
var _t := 0.0
var _bits: Array[Vector4] = []   ## x, y (0..1), size, phase


static func files(which: String) -> PackedStringArray:
	return [DIR + which + ".webp"]


## Ask for the picture ahead of time, so that it is there when its turn comes.
static func here(which: String) -> bool:
	return which == "" or ResourceLoader.exists(files(which)[0])


static func fetch(which: String) -> void:
	if not here(which):
		return
	for f in files(which):
		if not ResourceLoader.has_cached(f):
			ResourceLoader.load_threaded_request(f)


static func fetched(which: String) -> bool:
	for f in files(which):
		if not ResourceLoader.has_cached(f) and ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


static func _take(f: String) -> Texture2D:
	if ResourceLoader.load_threaded_get_status(f) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(f)
	return load(f)


func _init(which := "") -> void:
	id = which
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	if not ALL.has(id):
		return
	_set = _take(files(id)[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for i in {"rain": 90, "embers": 34, "dust": 40, "motes": 30}[ALL[id].air]:
		_bits.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.5, 1.0), rng.randf() * TAU))


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if _set == null:
		return
	var k := maxf(size.x / SIZE.x, size.y / SIZE.y)
	var hero: float = ALL[id].hero
	# slowly closer, and a little to the side
	var near := 1.0 - exp(-_t * 0.07)
	k *= 1.02 + 0.09 * near
	var whole := SIZE * k
	var at := Vector2(size.x * stand - hero * whole.x + 14.0 * near * k, (size.y - whole.y) * 0.22)      # nothing off the turban
	at.x = clampf(at.x, size.x - whole.x, 0.0)
	draw_texture_rect(_set, Rect2(at, whole), false)
	call("_" + str(ALL[id].air))


func _rain() -> void:
	for b in _bits:
		var fall := fposmod(b.y + _t * (1.5 + b.z), 1.25) - 0.12
		var p := Vector2(fposmod(b.x - fall * 0.12, 1.0), fall) * size
		draw_line(p, p + Vector2(-0.10, 1.0) * (26.0 + 34.0 * b.z), Color(0.80, 0.88, 0.92, 0.16 + 0.16 * b.z), 1.0 + b.z * 0.7, true)


func _embers() -> void:
	for b in _bits:
		var f := fposmod(b.y + _t * 0.055 * (0.6 + b.z), 1.0)
		var p := Vector2(b.x + sin(_t * 0.7 + b.w) * 0.012 + f * 0.10, 1.05 - f * 1.1) * size
		var c := Color(1.0, 0.62, 0.24, 0.8 * sin(f * PI) * (0.55 + 0.45 * sin(_t * 5.0 + b.w)))
		draw_circle(p, 5.0 * b.z, Color(c, c.a * 0.16))
		draw_circle(p, 1.7 * b.z, c)


func _dust() -> void:
	for b in _bits:
		var f := fposmod(b.x + _t * 0.035 * (0.5 + b.z), 1.1) - 0.05
		var p := Vector2(f, 0.45 + 0.55 * b.y + sin(_t * 0.5 + b.w) * 0.015) * size
		draw_circle(p, 2.6 * b.z, Color(1.0, 0.86, 0.62, 0.20 + 0.14 * sin(_t * 1.3 + b.w)))


func _motes() -> void:
	for b in _bits:
		var p := Vector2(fposmod(b.x + _t * 0.012 * b.z, 1.0), fposmod(b.y - _t * 0.010, 1.0)) * size
		draw_circle(p, 2.2 * b.z, Color(1.0, 0.93, 0.78, 0.22 + 0.18 * sin(_t * 1.1 + b.w)))
