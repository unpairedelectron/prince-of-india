class_name Poster
extends Control
## A moment from a chapter as a moving picture: the people stand on their own
## layer before the place, both drift slowly, and the weather of the scene goes
## over them. The pictures are taken in the game itself (tools/ui/make_posters.py).

const SIZE := Vector2(1600, 740)
const DIR := "res://assets/ui/posters/"

## Where the people lie on the picture, where the hero stands across it (0..1),
## and what is in the air.
const ALL := {
	"haldighati": {"men": Rect2(0, 177, 1158, 508), "hero": 0.385, "air": "dust"},
	"elephant": {"men": Rect2(200, 0, 1400, 671), "hero": 0.21, "air": "dust"},
	"ring": {"men": Rect2(0, 179, 1539, 404), "hero": 0.36, "air": "dust"},
	"gift": {"men": Rect2(11, 221, 1014, 366), "hero": 0.245, "air": "embers"},
	"hills": {"men": Rect2(0, 224, 958, 434), "hero": 0.34, "air": "rain"},
	"dewair": {"men": Rect2(0, 0, 1308, 592), "hero": 0.38, "air": "dust"},
	"ride": {"men": Rect2(0, 90, 889, 589), "hero": 0.32, "air": "dust"},
	"kumbhalgarh": {"men": Rect2(401, 114, 1199, 527), "hero": 0.36, "air": "embers"},
	"climb": {"men": Rect2(0, 220, 1155, 520), "hero": 0.355, "air": "motes"},
	"duel": {"men": Rect2(142, 200, 796, 462), "hero": 0.33, "air": "embers"},
	"udaipur": {"men": Rect2(75, 143, 1286, 465), "hero": 0.28, "air": "motes"},
	"chavand": {"men": Rect2(496, 193, 845, 547), "hero": 0.46, "air": "embers"},
	"joust": {"men": Rect2(0, 122, 1237, 453), "hero": 0.315, "air": "dust"},
	"home": {"men": Rect2(51, 306, 553, 147), "hero": 0.35, "air": "motes"},
	"faujdar": {"men": Rect2(340, 249, 763, 415), "hero": 0.34, "air": "embers"},
}

var id := ""
var stand := 0.38               ## where on the screen the hero should come, 0..1
var _set: Texture2D
var _men: Texture2D
var _t := 0.0
var _bits: Array[Vector4] = []   ## x, y (0..1), size, phase


static func files(which: String) -> PackedStringArray:
	return [DIR + which + "_set.webp", DIR + which + "_men.webp"]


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
	_men = _take(files(id)[1])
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
	# slowly closer, and a little to the side; the men faster than the place
	var near := 1.0 - exp(-_t * 0.07)
	_layer(_set, Rect2(Vector2.ZERO, SIZE), k * (1.05 + 0.04 * near), hero, -10.0 * near)
	_layer(_men, ALL[id].men, k * (1.05 + 0.075 * near), hero, 16.0 * near)
	call("_" + str(ALL[id].air))


## Draw a piece of the picture so that the hero comes to his place and the edges stay covered.
func _layer(tex: Texture2D, part: Rect2, k: float, hero: float, push: float) -> void:
	var whole := SIZE * k
	var at := Vector2(size.x * stand - hero * whole.x, (size.y - whole.y) * 0.62)
	at.x = clampf(at.x, size.x - whole.x, 0.0)
	at.x = clampf(at.x + push * k, size.x - whole.x, 0.0) if tex == _set else at.x + push * k
	draw_texture_rect(tex, Rect2(at + part.position * k, part.size * k), false)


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
