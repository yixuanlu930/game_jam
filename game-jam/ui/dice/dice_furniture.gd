extends Control

const DESIGN_SIZE := Vector2(1180.0, 610.0)
const BRASS := Color("#b8995c")
const EDGE := Color("#67563c")
const CLOTH := Color("#163d33")
const INK := Color("#102823")
const PALE_INK := Color("#dfc89b")

@onready var stage: Control = $"../Stage"


func _ready() -> void:
	resized.connect(_fit_table)
	_fit_table()


func _fit_table() -> void:
	var zoom := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	stage.scale = Vector2.ONE * zoom
	stage.position = (size - DESIGN_SIZE * zoom) * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#18191b"))
	if not is_instance_valid(stage):
		return
	draw_set_transform(stage.position, 0, stage.scale)
	_panel(Rect2(10, 10, 1160, 590), 18, Color("#392829"))
	_panel(Rect2(13, 13, 1154, 584), 16, Color("#775148"))
	_panel(Rect2(16, 16, 1148, 578), 14, Color("#402e30"))
	_panel(Rect2(21, 21, 1138, 568), 12, EDGE)
	_panel(Rect2(23, 23, 1134, 564), 10, CLOTH)

	# Brass edging separates the betting desk from the throwing end.
	_panel(Rect2(765, 24, 390, 562), 8, Color("#344138"))
	_panel(Rect2(768, 26, 385, 558), 7, Color("#1a302b"))
	draw_line(Vector2(763, 32), Vector2(763, 577), BRASS, 1.5)
	for y in [210, 491]:
		draw_line(Vector2(799, y), Vector2(1125, y), EDGE, 1.0)

	# Recessed counters for the two wager amounts.
	for y in [144, 277]:
		_panel(Rect2(856, y, 212, 49), 5, EDGE)
		_panel(Rect2(857, y + 1, 210, 47), 4, INK)

	# The result slip keeps the last total and both payouts together.
	_panel(Rect2(35, 451, 700, 120), 9, EDGE)
	_panel(Rect2(36, 452, 698, 118), 8, INK)
	draw_line(Vector2(300, 466), Vector2(300, 556), EDGE, 1.0)

	# The dealer's point puck has a raised edge and short ivory inlays.
	var puck := Vector2(701, 56)
	draw_circle(puck + Vector2(1, 3), 25, Color("#0c211d"), true, -1, true)
	draw_circle(puck, 25, BRASS, true, -1, true)
	draw_circle(puck, 23, Color("#272729"), true, -1, true)
	draw_arc(puck, 19, 0, TAU, 64, EDGE, 1, true)
	for index in range(8):
		var direction := Vector2.RIGHT.rotated(index * TAU / 8)
		draw_line(puck + direction * 21, puck + direction * 24, PALE_INK, 2, true)

	# The oval markings distinguish the two double-paying field totals.
	_panel(Rect2(794, 346, 336, 46), 7, EDGE)
	_panel(Rect2(795, 347, 334, 44), 6, CLOTH)
	for x in [825, 1099]:
		draw_arc(Vector2(x, 369), 18, 0, TAU, 64, BRASS, 1.3, true)


func _panel(bounds: Rect2, cut: float, color: Color) -> void:
	var x := bounds.position.x
	var y := bounds.position.y
	var right := bounds.end.x
	var bottom := bounds.end.y
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + cut, y), Vector2(right - cut, y), Vector2(right, y + cut),
		Vector2(right, bottom - cut), Vector2(right - cut, bottom),
		Vector2(x + cut, bottom), Vector2(x, bottom - cut), Vector2(x, y + cut),
	]), color)
