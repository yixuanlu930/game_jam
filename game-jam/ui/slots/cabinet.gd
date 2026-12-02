extends Control

const DESIGN_SIZE := Vector2(1180, 612)
const Rules = preload("res://game/slots_round.gd")
const BRASS := Color("#c49558")
const PALE_BRASS := Color("#f3d59b")
const DARK_BRASS := Color("#7d573c")
const INK := Color("#1b1720")
const WINE := Color("#672a43")
const ENAMEL := Color("#803650")

@onready var _stage: Control = $Stage
@onready var _lever_button: Button = %LeverButton
@onready var _reel_window: Control = %PaylineOverlay
@onready var _reels: Array[Control] = [%Reel1, %Reel2, %Reel3, %Reel4, %Reel5]

var _pull := 0.0
var _pull_tween: Tween
var _spinning := false
var _winner := false
var _light_time := 0.0


func _ready() -> void:
	resized.connect(_fit_stage)
	_lever_button.mouse_entered.connect(queue_redraw)
	_lever_button.mouse_exited.connect(queue_redraw)
	_lever_button.focus_entered.connect(queue_redraw)
	_lever_button.focus_exited.connect(queue_redraw)
	set_process(false)
	_fit_stage()


func _fit_stage() -> void:
	var zoom := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_stage.scale = Vector2.ONE * zoom
	_stage.position = (size - DESIGN_SIZE * zoom) * 0.5
	queue_redraw()


func set_spinning(value: bool) -> void:
	if _spinning == value:
		return
	_spinning = value
	set_process(value)
	if value:
		_light_time = 0.0
		if _pull_tween != null:
			_pull_tween.kill()
		_pull_tween = create_tween()
		_pull_tween.tween_method(_move_lever, _pull, 1.0, 0.15).set_trans(Tween.TRANS_SINE)
		_pull_tween.tween_method(_move_lever, 1.0, 0.0, 0.43).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func set_winner(value: bool) -> void:
	_winner = value
	queue_redraw()


func _move_lever(value: float) -> void:
	_pull = value
	queue_redraw()


func _process(delta: float) -> void:
	var previous_lamp := floori(_light_time * 7)
	_light_time += delta
	if previous_lamp != floori(_light_time * 7):
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1b1520"))
	if not is_node_ready():
		return
	draw_set_transform(_stage.position, 0.0, _stage.scale)
	_draw_wall()
	_draw_machine()
	_draw_marquee()
	_draw_window()
	_draw_deck()
	_draw_lever()
	_draw_paytable()


func _draw_wall() -> void:
	# Paneles de nogal del salón, visibles alrededor del mueble.
	for x in range(-80, 1260, 86):
		draw_rect(Rect2(x, -10, 2, 632), Color("#30232d"))
		draw_rect(Rect2(x + 3, -10, 1, 632), Color("#241c26"))
	draw_rect(Rect2(-14, 589, 1208, 5), Color("#382835"))
	draw_rect(Rect2(-14, 596, 1208, 3), Color("#110f17"))


func _draw_machine() -> void:
	_plate(Rect2(52, 94, 679, 494), 30, Color("#110e16"))
	_plate(Rect2(43, 85, 681, 496), 30, DARK_BRASS)
	_plate(Rect2(45, 85, 677, 489), 28, PALE_BRASS)
	_plate(Rect2(49, 90, 669, 480), 25, Color("#4a2036"))
	_plate(Rect2(54, 95, 659, 470), 22, WINE)
	_plate(Rect2(62, 100, 643, 460), 17, ENAMEL)
	# Bordes fresados a ambos lados de la carcasa.
	for x: int in [57, 703]:
		draw_line(Vector2(x, 155), Vector2(x, 519), Color("#512239"), 4)
		draw_line(Vector2(x + 2, 155), Vector2(x + 2, 519), Color("#a85669"), 1)
	_plate(Rect2(68, 570, 630, 28), 10, Color("#3e2e31"))
	_plate(Rect2(65, 570, 638, 16), 6, DARK_BRASS)
	draw_line(Vector2(80, 573), Vector2(687, 573), PALE_BRASS, 2)
	draw_line(Vector2(80, 581), Vector2(687, 581), Color("#604134"), 2)

func _draw_marquee() -> void:
	# Remate escalonado y tres aletas de latón a cada lado del letrero.
	_plate(Rect2(102, 24, 562, 94), 30, DARK_BRASS)
	_plate(Rect2(133, 12, 500, 101), 25, BRASS)
	_plate(Rect2(169, 4, 428, 105), 22, PALE_BRASS)
	_plate(Rect2(173, 7, 420, 102), 20, DARK_BRASS)
	_plate(Rect2(141, 16, 484, 97), 22, Color("#58283a"))
	_plate(Rect2(114, 29, 537, 83), 23, BRASS)
	_plate(Rect2(119, 33, 527, 74), 20, INK)
	_plate(Rect2(123, 36, 519, 67), 18, Color("#3c202e"))
	for i in 3:
		var y := 53.0 + i * 10
		var reach := 42.0 - i * 9
		draw_line(Vector2(143, y), Vector2(143 + reach, y), BRASS, 2)
		draw_line(Vector2(622 - reach, y), Vector2(622, y), BRASS, 2)
	_diamond(Vector2(383, 16), 12, BRASS)
	_diamond(Vector2(383, 16), 6, Color("#efe0ab"))
	for i in 19:
		var center := Vector2(97 + i * 32, 111)
		var lit := _winner or (i + floori(_light_time * 7)) % 3 != 0
		draw_circle(center, 5.4, Color("#4b3630"), true, -1, true)
		draw_circle(center, 3.6, Color("#ffde9b") if lit else Color("#b58256"), true, -1, true)
		draw_circle(center - Vector2(0.7, 0.8), 1.2, Color("#fff2ca") if lit else BRASS, true, -1, true)


func _draw_window() -> void:
	var window := _reel_window.get_rect()
	_plate(window.grow_individual(12, 12, 12, 7), 15, Color("#422332"))
	_plate(window.grow_individual(10, 10, 10, 6), 13, PALE_BRASS if _winner else BRASS)
	_plate(window.grow_individual(7, 7, 7, 4), 10, DARK_BRASS)
	_plate(window.grow_individual(4, 4, 4, 3), 7, INK)
	for reel in _reels:
		var drum := reel.get_rect()
		_plate(drum.grow(2), 3, Color("#a78459"))
		_plate(drum.grow(1), 2, Color("#211b23"))
	for row in Rules.ROW_COUNT:
		var y := window.position.y + (row + 0.5) * window.size.y / Rules.ROW_COUNT
		draw_line(Vector2(window.position.x - 9, y), Vector2(window.position.x - 2, y), PALE_BRASS, 1.4, true)
		draw_line(Vector2(window.end.x + 2, y), Vector2(window.end.x + 9, y), PALE_BRASS, 1.4, true)

func _draw_deck() -> void:
	_plate(Rect2(475, 118, 212, 390), 14, DARK_BRASS)
	_plate(Rect2(476, 117, 210, 389), 13, BRASS)
	_plate(Rect2(480, 121, 202, 381), 10, Color("#362530"))
	_plate(Rect2(484, 125, 194, 373), 8, Color("#472d37"))
	var bet_display: Rect2 = %BetValue.get_rect()
	var prize_display: Rect2 = %Paid.get_rect()
	_plate(bet_display.grow(2), 6, Color("#bc9967"))
	_plate(bet_display, 5, Color("#201e25"))
	_plate(prize_display.grow(2), 7, Color("#a88054"))
	_plate(prize_display, 5, Color("#201e25"))
	for y: int in [139, 367, 483]:
		draw_line(Vector2(494, y), Vector2(573, y), DARK_BRASS, 1.25)
		draw_line(Vector2(589, y), Vector2(668, y), DARK_BRASS, 1.25)
		_diamond(Vector2(581, y), 3.5, BRASS)
	# El historial de la tirada y sus flechas ocupan toda la base.
	_plate(Rect2(80, 511, 607, 55), 8, Color("#ba895e"))
	_plate(Rect2(82, 513, 603, 51), 6, Color("#31212b"))

func _draw_lever() -> void:
	var axle := Vector2(719, 347)
	var knob := Vector2(756 + sin(_pull * PI) * 9, 206 + _pull * 114)
	var rim := PALE_BRASS if _winner or (not _lever_button.disabled and (_lever_button.is_hovered() or _lever_button.has_focus())) else BRASS
	draw_line(axle, knob + Vector2(2, 7), Color("#37232c"), 14, true)
	draw_line(axle, knob, DARK_BRASS, 10, true)
	draw_line(axle - Vector2(2, 0), knob - Vector2(2, 0), PALE_BRASS, 4, true)
	draw_circle(axle, 19, Color("#38232d"), true, -1, true)
	draw_circle(axle, 15.5, BRASS, true, -1, true)
	draw_circle(axle, 11, Color("#704954"), true, -1, true)
	draw_circle(axle, 6, PALE_BRASS, true, -1, true)
	draw_circle(knob + Vector2(2, 3), 20.5, Color("#33212b"), true, -1, true)
	draw_circle(knob, 20, rim, true, -1, true)
	draw_circle(knob, 17.5, Color("#71243a"), true, -1, true)
	draw_circle(knob - Vector2(2, 3), 13.5, Color("#bb4a60"), true, -1, true)
	draw_circle(knob - Vector2(6, 7), 4.5, Color("#f29b96"), true, -1, true)
	if _lever_button.has_focus() and not _lever_button.disabled:
		draw_arc(knob, 24, 0, TAU, 40, Color("#fff1cf"), 2.5, true)


func _draw_paytable() -> void:
	_plate(Rect2(795, 46, 360, 538), 24, Color("#15121a"))
	_plate(Rect2(792, 41, 360, 538), 24, DARK_BRASS)
	_plate(Rect2(794, 43, 356, 534), 22, BRASS)
	_plate(Rect2(798, 47, 348, 526), 19, Color("#362a2f"))
	_plate(Rect2(803, 52, 338, 516), 16, Color("#273833"))
	_plate(Rect2(806, 55, 332, 510), 14, Color("#202e2b"))
	for y: int in [116, 458]:
		draw_line(Vector2(821, y), Vector2(963, y), DARK_BRASS, 1.5)
		draw_line(Vector2(981, y), Vector2(1123, y), DARK_BRASS, 1.5)
		_diamond(Vector2(972, y), 4, BRASS)
	for x: int in [813, 1131]:
		for y: int in [64, 556]:
			draw_circle(Vector2(x, y), 2.3, BRASS, true, -1, true)

func _plate(rect: Rect2, cut: float, fill: Color) -> void:
	var a := rect.position
	var b := rect.end
	draw_colored_polygon(PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y),
		Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
		Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)
	]), fill)


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
		center + Vector2.DOWN * radius, center + Vector2.LEFT * radius
	]), color)
