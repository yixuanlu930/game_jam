extends Control

const RULES = preload("res://game/slots_round.gd")
const EMBLEM_SIZE := 100.0
const INK := Color("#422831")
const VINE := Color("#386c4e")
const BRASS := Color("#e4ad56")
const CREAM := Color("#fff1c4")

var symbol := -1

static var leaf := _path(Vector2(0, 0), [
	Vector2(5, -13), Vector2(19, -15), Vector2(28, -10),
	Vector2(23, -1), Vector2(11, 5), Vector2(0, 0),
])
static var lemon := _path(Vector2(10, 66), [
	Vector2(9, 62), Vector2(13, 57), Vector2(15, 55),
	Vector2(16, 35), Vector2(41, 21), Vector2(65, 26),
	Vector2(73, 28), Vector2(77, 24), Vector2(81, 27),
	Vector2(86, 31), Vector2(82, 36), Vector2(85, 42),
	Vector2(95, 61), Vector2(64, 88), Vector2(38, 82),
	Vector2(25, 82), Vector2(22, 74), Vector2(17, 73),
	Vector2(12, 73), Vector2(9, 70), Vector2(10, 66),
])
static var bell := _path(Vector2(15, 67), [
	Vector2(21, 62), Vector2(27, 56), Vector2(27, 46),
	Vector2(27, 30), Vector2(36, 21), Vector2(49, 21),
	Vector2(64, 20), Vector2(72, 31), Vector2(73, 46),
	Vector2(73, 56), Vector2(79, 63), Vector2(85, 67),
	Vector2(88, 71), Vector2(87, 75), Vector2(83, 76),
	Vector2(61, 82), Vector2(39, 82), Vector2(17, 76),
	Vector2(12, 75), Vector2(12, 70), Vector2(15, 67),
])
static var bar_plate := PackedVector2Array([
	Vector2(5, 35), Vector2(11, 35), Vector2(16, 28), Vector2(84, 28), Vector2(89, 35),
	Vector2(95, 35), Vector2(95, 65), Vector2(89, 65), Vector2(84, 72), Vector2(16, 72),
	Vector2(11, 65), Vector2(5, 65),
])
static var seven := PackedVector2Array([
	Vector2(16, 17), Vector2(26, 20), Vector2(35, 17), Vector2(45, 18),
	Vector2(52, 21), Vector2(81, 18), Vector2(86, 28), Vector2(71, 46),
	Vector2(62, 64), Vector2(60, 85), Vector2(35, 85), Vector2(39, 68),
	Vector2(49, 50), Vector2(62, 36), Vector2(49, 38), Vector2(35, 36),
	Vector2(29, 38), Vector2(24, 48), Vector2(13, 45),
])
static var plum := _path(Vector2(48, 32), [
	Vector2(31, 23), Vector2(16, 35), Vector2(17, 52),
	Vector2(17, 68), Vector2(31, 86), Vector2(48, 88),
	Vector2(65, 90), Vector2(82, 70), Vector2(84, 51),
	Vector2(86, 31), Vector2(64, 20), Vector2(48, 32),
])
static var gem := PackedVector2Array([
	Vector2(8, 41), Vector2(25, 18), Vector2(73, 18), Vector2(92, 41), Vector2(50, 86),
])


static func _path(start: Vector2, handles: Array[Vector2]) -> PackedVector2Array:
	var result := PackedVector2Array([start])
	for i in range(0, handles.size(), 3):
		var from := result[-1]
		for j in range(1, 11):
			result.append(from.bezier_interpolate(handles[i], handles[i + 1], handles[i + 2], j / 10.0))
	if result[0].is_equal_approx(result[-1]):
		result.remove_at(result.size() - 1)
	return result


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func set_symbol(id: int) -> void:
	if symbol == id:
		return
	symbol = id
	accessibility_name = RULES.SYMBOL_NAMES[id] if id >= 0 and id < RULES.SYMBOL_NAMES.size() else ""
	queue_redraw()


func _draw() -> void:
	var diameter := minf(size.x, size.y)
	if diameter <= 0.0:
		return
	var origin := (size - Vector2.ONE * diameter) * 0.5
	draw_set_transform(origin, 0.0, Vector2.ONE * diameter / EMBLEM_SIZE)
	match symbol:
		RULES.Symbol.CHERRY: _draw_cherries()
		RULES.Symbol.LEMON: _draw_lemon()
		RULES.Symbol.BELL: _draw_bell()
		RULES.Symbol.BAR: _draw_bar()
		RULES.Symbol.SEVEN: _draw_seven()
		RULES.Symbol.PLUM: _draw_plum()
		RULES.Symbol.ORANGE: _draw_orange()
		RULES.Symbol.DIAMOND: _draw_diamond()


func _enamel(shape: PackedVector2Array, fill: Color, rim: Color = INK, width := 3.5) -> void:
	draw_colored_polygon(shape, fill)
	var border := shape.duplicate()
	if not border[0].is_equal_approx(border[-1]):
		border.append(border[0])
	draw_polyline(border, rim, width, true)


func _draw_cherries() -> void:
	var stems := _path(Vector2(30, 59), [
		Vector2(32, 41), Vector2(47, 34), Vector2(56, 20),
		Vector2(53, 33), Vector2(62, 41), Vector2(65, 51),
	])
	draw_polyline(stems, INK, 5.0, true)
	draw_polyline(stems, VINE, 2.8, true)
	_enamel(Transform2D(0.0, Vector2(54, 23)) * leaf, Color("#62a56c"), VINE, 2.2)
	draw_line(Vector2(56, 23), Vector2(75, 15), Color("#c0dc87"), 1.8, true)
	_cherry(Vector2(66, 58), Color("#a62642"), Color("#ce2446"))
	_cherry(Vector2(32, 66), Color("#bd2548"), Color("#e83757"))


func _cherry(center: Vector2, shadow: Color, red: Color) -> void:
	draw_circle(center, 19.0, INK, true, -1.0, true)
	draw_circle(center, 16.5, shadow, true, -1.0, true)
	draw_circle(center + Vector2(-1.0, -2.0), 14.5, red, true, -1.0, true)
	draw_arc(center + Vector2(0, -1), 11.0, PI * 1.1, PI * 1.46, 9, Color("#ffb0a3"), 3.2, true)
	draw_circle(center + Vector2(-9, 1), 1.4, CREAM, true, -1.0, true)


func _draw_lemon() -> void:
	_enamel(Transform2D(-0.24, Vector2(63, 31)) * leaf, Color("#58935e"), VINE, 2.5)
	_enamel(lemon, Color("#f8ce48"), Color("#775331"))
	draw_polyline(_path(Vector2(24, 72), [
		Vector2(46, 90), Vector2(78, 67), Vector2(80, 51),
	]), Color("#dc923b"), 3.6, true)
	draw_polyline(_path(Vector2(23, 51), [
		Vector2(28, 39), Vector2(41, 33), Vector2(55, 32),
	]), Color("#fff3ac"), 4.2, true)
	draw_circle(Vector2(64, 65), 1.8, Color("#c88b30"), true, -1.0, true)
	draw_circle(Vector2(69, 59), 1.3, Color("#c88b30"), true, -1.0, true)


func _draw_bell() -> void:
	draw_circle(Vector2(49, 20), 7, INK, true, -1.0, true)
	draw_circle(Vector2(49, 20), 4, BRASS, true, -1.0, true)
	draw_circle(Vector2(50, 76), 10, INK, true, -1.0, true)
	draw_circle(Vector2(50, 76), 7, Color("#d58a49"), true, -1.0, true)
	_enamel(bell, Color("#e9a945"))
	draw_polyline(_path(Vector2(65, 34), [
		Vector2(69, 44), Vector2(62, 57), Vector2(76, 66),
	]), Color("#ba7337"), 5.2, true)
	draw_polyline(_path(Vector2(32, 52), [
		Vector2(34, 38), Vector2(37, 32), Vector2(44, 29),
	]), Color("#fff0ad"), 4.4, true)
	draw_polyline(_path(Vector2(18, 69), [
		Vector2(35, 73), Vector2(64, 75), Vector2(83, 69),
	]), Color("#fff1ba"), 3.5, true)


func _draw_bar() -> void:
	_enamel(bar_plate, Color("#273d42"), INK, 5.0)
	draw_line(Vector2(19, 32), Vector2(81, 32), BRASS, 2.4, true)
	draw_line(Vector2(19, 68), Vector2(81, 68), BRASS, 2.4, true)
	var font := ThemeDB.fallback_font
	var text := "BAR"
	var font_size := 37
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := Vector2((EMBLEM_SIZE - text_width) * 0.5, 63)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, CREAM)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CREAM)


func _draw_seven() -> void:
	_enamel(seven, Color("#c63445"), INK, 5)
	var edge := seven.duplicate()
	edge.append(edge[0])
	draw_polyline(edge, BRASS, 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(20, 39), Vector2(23, 25), Vector2(33, 23),
		Vector2(45, 24), Vector2(52, 27), Vector2(73, 24)]), Color("#ffb795"), 2.9, true)
	draw_polyline(PackedVector2Array([Vector2(77, 33), Vector2(63, 49), Vector2(55, 65),
		Vector2(54, 79), Vector2(42, 79)]), Color("#9e2739"), 3.2, true)


func _draw_plum() -> void:
	var stalk := _path(Vector2(48, 35), [Vector2(49, 23), Vector2(53, 16), Vector2(60, 12)])
	draw_polyline(stalk, INK, 5.0, true)
	_enamel(Transform2D(-0.13, Vector2(51, 24)) * leaf, Color("#72a663"), VINE, 2.6)
	_enamel(plum, Color("#865299"))
	draw_polyline(_path(Vector2(46, 34), [
		Vector2(38, 47), Vector2(46, 72), Vector2(50, 81),
	]), Color("#533568"), 3.8, true)
	draw_polyline(_path(Vector2(25, 50), [
		Vector2(25, 42), Vector2(30, 36), Vector2(37, 35),
	]), Color("#e3b9db"), 4.8, true)
	draw_polyline(_path(Vector2(57, 81), [
		Vector2(69, 75), Vector2(77, 63), Vector2(78, 53),
	]), Color("#643879"), 5.0, true)


func _draw_orange() -> void:
	# Media naranja con cinco gajos. La silueta semicircular sigue siendo legible en la tabla.
	var center := Vector2(49, 37)
	var angle := -0.20
	var radius := 40.0
	var rind := PackedVector2Array()
	for i in 33:
		rind.append(center + Vector2.from_angle(angle + PI * i / 32.0) * radius)
	_enamel(rind, Color("#f19330"), Color("#7e412a"), 3.8)
	draw_arc(center, 34.5, angle, angle + PI, 32, Color("#ffe6a3"), 4.0, true)
	draw_line(rind[0], rind[-1], Color("#ffe6a3"), 3.1, true)
	for slice in 5:
		var direction := angle + PI * (slice + 0.5) / 5.0
		var flesh := PackedVector2Array([center + Vector2.from_angle(direction) * 3.5])
		for i in 7:
			var sample_angle := direction + (i / 6.0 - 0.5) * (PI / 5.0 - 0.055)
			flesh.append(center + Vector2.from_angle(sample_angle) * 32.0)
		draw_colored_polygon(flesh, Color("#fb9a31") if slice % 2 == 0 else Color("#ef6d24"))
		if slice > 0:
			var divider := Vector2.from_angle(angle + PI * slice / 5.0)
			draw_line(center, center + divider * 34, Color("#ffdda2"), 2.0, true)


func _draw_diamond() -> void:
	var lower_left := Vector2(33, 41)
	var lower_right := Vector2(66, 41)
	var table_cut := Vector2(49, 20)
	_enamel(gem, Color("#48becc"), Color("#25475a"), 4.4)
	draw_colored_polygon(PackedVector2Array([gem[0], gem[1], lower_left]), Color("#92e1e4"))
	draw_colored_polygon(PackedVector2Array([gem[1], table_cut, lower_left]), Color("#d6f3ef"))
	draw_colored_polygon(PackedVector2Array([table_cut, lower_right, lower_left]), Color("#78d8e0"))
	draw_colored_polygon(PackedVector2Array([gem[2], gem[3], lower_right]), Color("#499cae"))
	draw_colored_polygon(PackedVector2Array([gem[3], gem[4], lower_right]), Color("#24788f"))
	draw_colored_polygon(PackedVector2Array([gem[0], lower_left, gem[4]]), Color("#469eb7"))
	draw_line(gem[0], gem[3], Color("#def7ed"), 2.2, true)
	draw_polyline(PackedVector2Array([lower_left, gem[4], lower_right]), Color("#b1e8e5"), 2.1, true)
