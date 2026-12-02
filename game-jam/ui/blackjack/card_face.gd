extends Control

const DESIGN_SIZE := Vector2(68, 92)
const INDEX_ORIGIN := Vector2(3, 16)
const INDEX_FONT_SIZE := 15
const INK := Color("#252429")
const RED := Color("#aa3844")
const GOLD := Color("#bc915b")
const SUITS := ["tréboles", "diamantes", "corazones", "picas"]
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
static var heart := PackedVector2Array([
	Vector2(0, 1), Vector2(-0.81, 0.18), Vector2(-0.99, -0.24), Vector2(-0.91, -0.66),
	Vector2(-0.61, -0.88), Vector2(-0.26, -0.82), Vector2(0, -0.53), Vector2(0.26, -0.82),
	Vector2(0.61, -0.88), Vector2(0.91, -0.66), Vector2(0.99, -0.24), Vector2(0.81, 0.18),
])
static var diamond := PackedVector2Array([Vector2.UP, Vector2(0.76, 0), Vector2.DOWN, Vector2(-0.76, 0)])
static var stem := PackedVector2Array([Vector2(0, 0), Vector2(0.48, 1), Vector2(-0.48, 1)])

static var front: StyleBoxFlat = _card_stock(Color("#fff5de"), Color("#ceba94"))
static var back: StyleBoxFlat = _card_stock(Color("#6a2739"), Color("#e0c491"))
var card := -1


static func _card_stock(paper: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = paper
	style.border_color = edge
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.shadow_color = Color("#10100f68")
	style.shadow_size = 2
	style.shadow_offset = Vector2(1, 2)
	return style


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_card(card)


## Los índices 0–51 identifican una carta de la baraja. -1 muestra solo el reverso.
func set_card(card_id: int) -> void:
	card = card_id
	if card < 0:
		accessibility_name = "Carta tapada"
	else:
		accessibility_name = "%s de %s" % [RANKS[card % 13], SUITS[floori(card / 13.0)]]
	tooltip_text = accessibility_name
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var unit := size / DESIGN_SIZE
	draw_set_transform(Vector2.ZERO, 0, unit)
	var face := Rect2(Vector2(1, 1), DESIGN_SIZE - Vector2(2, 3))
	draw_style_box(back if card < 0 else front, face)
	if card < 0:
		_draw_back()
		return

	var rank := card % 13 + 1
	var suit := floori(card / 13.0)
	var ink := RED if suit == 1 or suit == 2 else INK
	_draw_index(rank, suit, ink)
	draw_set_transform(size, PI, unit)
	_draw_index(rank, suit, ink)
	draw_set_transform(Vector2.ZERO, 0, unit)
	if rank > 10:
		_draw_court(rank, suit, ink)
	else:
		_draw_pips(rank, suit, ink)


func _draw_index(rank: int, suit: int, ink: Color) -> void:
	var font := get_theme_default_font()
	draw_string(font, INDEX_ORIGIN, RANKS[rank - 1], HORIZONTAL_ALIGNMENT_LEFT, -1, INDEX_FONT_SIZE, ink)
	_draw_suit(suit, Vector2(INDEX_ORIGIN.x + _rank_width() * 0.5, 22), 3.6, ink)


func _rank_width() -> float:
	return get_theme_default_font().get_string_size(RANKS[card % 13], HORIZONTAL_ALIGNMENT_LEFT, -1, INDEX_FONT_SIZE).x


## Franja que la siguiente carta debe dejar visible, incluido el margen entre cartas.
func index_span() -> float:
	return INDEX_ORIGIN.x + _rank_width() + 2.0 if card >= 0 else 12.0


func _draw_pips(rank: int, suit: int, ink: Color) -> void:
	if rank == 1:
		_draw_suit(suit, DESIGN_SIZE / 2, 15, ink)
		return
	if rank <= 3:
		_draw_suit(suit, Vector2(34, 24), 6.8, ink)
		_draw_suit(suit, Vector2(34, 68), 6.8, ink, true)
		if rank == 3:
			_draw_suit(suit, DESIGN_SIZE / 2, 6.8, ink)
		return
	var rows := [24, 68]
	if rank >= 9:
		rows = [19, 37, 55, 73]
	elif rank >= 6:
		rows = [24, 46, 68]
	for y: int in rows:
		for x in [23, 45]:
			_draw_suit(suit, Vector2(x, y), 5.4, ink, y > 46)
	if rank in [5, 9]:
		_draw_suit(suit, DESIGN_SIZE / 2, 5.4, ink)
	if rank in [7, 8, 10]:
		_draw_suit(suit, Vector2(34, 31), 5.2, ink)
	if rank in [8, 10]:
		_draw_suit(suit, Vector2(34, 61), 5.2, ink, true)


func _draw_suit(suit: int, at: Vector2, radius: float, ink: Color, inverted := false) -> void:
	var basis := Transform2D(PI if inverted else 0.0, Vector2.ONE * radius, 0, at)
	match suit:
		0:
			for lobe in [Vector2(0, -0.44), Vector2(-0.5, 0), Vector2(0.5, 0)]:
				draw_circle(basis * lobe, radius * 0.5, ink, true, -1, true)
			draw_colored_polygon(basis * stem, ink)
		1:
			draw_colored_polygon(basis * diamond, ink)
		2:
			draw_colored_polygon(basis * heart, ink)
		3:
			draw_colored_polygon(basis.rotated_local(PI) * heart, ink)
			draw_colored_polygon(basis * stem, ink)


func _draw_court(rank: int, suit: int, ink: Color) -> void:
	draw_rect(Rect2(19, 23, 30, 46), GOLD, false, 0.9)
	var crown := PackedVector2Array([Vector2(22, 32), Vector2(28, 35), Vector2(34, 27),
		Vector2(40, 35), Vector2(46, 32), Vector2(42, 41), Vector2(26, 41)])
	draw_colored_polygon(crown, GOLD)
	draw_line(Vector2(26, 43), Vector2(42, 43), ink, 1, true)
	draw_string(get_theme_default_font(), Vector2(19, 60), RANKS[rank - 1],
		HORIZONTAL_ALIGNMENT_CENTER, 30, 20, ink)
	_draw_suit(suit, Vector2(34, 65), 2.8, ink)


func _draw_back() -> void:
	draw_rect(Rect2(5, 5, 58, 81), GOLD, false, 1.3)
	draw_rect(Rect2(8, 8, 52, 75), Color("#b5756e"), false, 0.8)
	for row in 7:
		for col in 4:
			var at := Vector2(15 + col * 12, 15 + row * 10)
			draw_polyline(PackedVector2Array([at + Vector2.UP * 4, at + Vector2.RIGHT * 5,
				at + Vector2.DOWN * 4, at + Vector2.LEFT * 5, at + Vector2.UP * 4]), Color("#ad6871"), 0.9, true)
	draw_circle(DESIGN_SIZE / 2, 13, Color("#682236"), true, -1, true)
	draw_arc(DESIGN_SIZE / 2, 13, 0, TAU, 40, GOLD, 1.3, true)
	_draw_suit(3, DESIGN_SIZE / 2, 8, Color("#efd5a3"))
