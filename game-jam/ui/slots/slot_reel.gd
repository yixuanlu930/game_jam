extends Control

signal stopped

const SymbolFace = preload("res://ui/slots/slot_symbol.gd")
const Rules = preload("res://game/slots_round.gd")
## Una figura adicional por extremo cubre la fracción de fila que entra al girar.
const NEIGHBORS := Rules.CENTER_ROW + 1

var spinning := false
var stop_index := 0
var _strip: Array[int] = []
var _cursor := 0.0
var _motion: Tween
var _faces: Array[SymbolFace] = []

static var drum := _vertical_gradient(
	PackedFloat32Array([0.0, 0.21, 0.43, 0.60, 0.82, 1.0]),
	PackedColorArray([Color("#b29b7f"), Color("#e7cfaa"), Color("#fff3d7"),
		Color("#fff7e5"), Color("#e7d0ac"), Color("#bba385")]))
static var glass := _vertical_gradient(
	PackedFloat32Array([0.0, 0.08, 0.25, 0.75, 0.92, 1.0]),
	PackedColorArray([Color("#331d2248"), Color("#49313212"), Color("#ffebcf00"),
		Color("#ffebcf00"), Color("#422d3114"), Color("#331d224b")]))


static func _vertical_gradient(stops: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = stops
	ramp.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 4
	texture.height = 240
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2.DOWN
	return texture


func _ready() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in (2 * NEIGHBORS + 1):
		var face := SymbolFace.new()
		_faces.append(face)
		add_child(face)
	var cover := TextureRect.new()
	cover.mouse_filter = MOUSE_FILTER_IGNORE
	cover.texture = glass
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_arrange)
	_arrange()


func configure(strip: Array[int], initial_stop: int) -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
	spinning = false
	_strip = strip
	stop_index = posmod(initial_stop, strip.size()) if not strip.is_empty() else 0
	_set_cursor(float(stop_index))
	_describe_stop()


func spin_to(stop: int, duration: float, extra_turns: int) -> void:
	if spinning or _strip.is_empty():
		return
	spinning = true
	accessibility_name = "Rodillo en movimiento"
	var target := posmod(stop, _strip.size())
	var travel := maxi(0, extra_turns) * _strip.size() + posmod(target - stop_index, _strip.size())
	if duration <= 0.0 or travel == 0:
		_finish(target)
		return
	_motion = create_tween()
	_motion.tween_method(_set_cursor, _cursor, _cursor + travel, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_callback(_finish.bind(target))


func center_symbol() -> int:
	if _strip.is_empty():
		return -1
	return _strip[posmod(roundi(_cursor), _strip.size())]


## Símbolos más próximos a los centros de las filas, de arriba abajo.
func visible_symbols() -> Array[int]:
	var symbols: Array[int] = []
	if _strip.is_empty():
		return symbols
	var top := roundi(_cursor) - Rules.CENTER_ROW
	for row in Rules.ROW_COUNT:
		symbols.append(_strip[posmod(top + row, _strip.size())])
	return symbols


func _finish(target: int) -> void:
	stop_index = target
	_set_cursor(float(target))
	spinning = false
	_motion = null
	_describe_stop()
	stopped.emit()


func _describe_stop() -> void:
	var names := PackedStringArray()
	for id in visible_symbols():
		names.append(Rules.SYMBOL_NAMES[id])
	accessibility_name = "Rodillo · " + " · ".join(names) if not names.is_empty() else "Rodillo"


func _set_cursor(value: float) -> void:
	_cursor = value
	_arrange()


func _arrange() -> void:
	var center := roundi(_cursor)
	var pitch := size.y / Rules.ROW_COUNT
	var diameter := minf(size.x * 0.94, pitch * 0.96)
	for i in _faces.size():
		var face := _faces[i]
		var index := center + i - NEIGHBORS
		var distance := index - _cursor
		face.visible = not _strip.is_empty() and absf(distance) < NEIGHBORS and diameter > 0.0
		if face.visible:
			face.set_symbol(_strip[posmod(index, _strip.size())])
			face.size = Vector2.ONE * diameter
			face.pivot_offset = face.size * 0.5
			face.position = size * 0.5 + Vector2.DOWN * (distance * pitch) - face.pivot_offset
			# La altura aparente disminuye donde la tira se curva hacia la carcasa.
			var bend := distance / float(Rules.CENTER_ROW)
			face.scale = Vector2(1.0, 1.0 - 0.12 * minf(bend * bend, 1.5))


func _draw() -> void:
	draw_texture_rect(drum, Rect2(Vector2.ZERO, size), false)
	draw_line(Vector2.ZERO, Vector2(0, size.y), Color("#5e4139"), 1.4)
	draw_line(Vector2(size.x - 1, 0), size - Vector2.RIGHT, Color("#715441"), 1.4)
	for row in range(1, Rules.ROW_COUNT):
		var y := size.y * row / Rules.ROW_COUNT
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#8d694a55"), 1.0)
