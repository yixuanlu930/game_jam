extends Control

const Rules = preload("res://game/slots_round.gd")
const GOLD := Color("#ffd57b")
const PREVIEW := Color("#9ee7e0")
const OUTLINE := Color("#271d28e6")

@export var miniature := false

var _line := -1
var _length := Rules.REEL_COUNT
var _preview := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_line(index: int, length := Rules.REEL_COUNT, preview := false) -> void:
	_line = index
	_length = clampi(length, 0, Rules.REEL_COUNT)
	_preview = preview
	queue_redraw()


func _draw() -> void:
	if _line < 0 or _line >= Rules.PAYLINES.size():
		return
	var cell := size / Vector2(Rules.REEL_COUNT, Rules.ROW_COUNT)
	var origin := Vector2.ZERO
	if miniature:
		# La miniatura conserva las cinco filas incluso cuando el botón es ancho.
		var step_size := minf(cell.x, cell.y)
		cell = Vector2.ONE * step_size
		origin = (size - cell * Vector2(Rules.REEL_COUNT, Rules.ROW_COUNT)) * 0.5
	var path := PackedVector2Array()
	for column in _length:
		var row: int = Rules.PAYLINES[_line][column]
		path.append(origin + (Vector2(column, row) + Vector2(0.5, 0.5)) * cell)
	var ink := PREVIEW if _preview else GOLD
	if miniature:
		for column in Rules.REEL_COUNT:
			for row in Rules.ROW_COUNT:
				var dot := origin + (Vector2(column, row) + Vector2(0.5, 0.5)) * cell
				draw_circle(dot, 1.7, Color("#b5aaa3"), true, -1, true)
		draw_polyline(path, ink, 2.2, true)
		for point in path:
			draw_circle(point, 3, ink, true, -1, true)
		return
	# El recorrido deja libre el centro de cada figura para poder leer el premio.
	var frame := cell - Vector2(12, 8)
	for i in range(1, path.size()):
		var start := path[i - 1].lerp(path[i], 0.28)
		var end := path[i - 1].lerp(path[i], 0.72)
		draw_line(start, end, OUTLINE, 5, true)
		draw_line(start, end, ink, 2.5, true)
	for point in path:
		var box := Rect2(point - frame * 0.5, frame)
		draw_rect(box, OUTLINE, false, 5, true)
		draw_rect(box, ink, false, 2, true)
