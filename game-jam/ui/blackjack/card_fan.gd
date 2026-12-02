extends Control

const CardFace = preload("res://ui/blackjack/card_face.gd")

var cards: Array[int] = []
var faces: Array[CardFace] = []
var hand_key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_arrange)


func get_card_face(index: int) -> Control:
	return faces[index] if index >= 0 and index < cards.size() else null


func present(new_cards: Array[int], key: String) -> void:
	if key == hand_key and cards == new_cards:
		return
	hand_key = key
	cards = new_cards.duplicate()
	while faces.size() < cards.size():
		var face := CardFace.new()
		faces.append(face)
		add_child(face)
	for i in faces.size():
		var face := faces[i]
		face.visible = i < cards.size()
		if face.visible:
			face.set_card(cards[i])
	_arrange()


func _arrange() -> void:
	if cards.is_empty() or size.x <= 0 or size.y <= 0:
		return
	var available := size.x - 8.0
	var spans: Array[float] = []
	var total_span := 0.0
	for i in range(cards.size() - 1):
		var span := faces[i].index_span()
		spans.append(span)
		total_span += span
	var zoom := minf(minf(size.y - 8, 136) / CardFace.DESIGN_SIZE.y, available / (CardFace.DESIGN_SIZE.x + total_span))
	if zoom <= 0:
		return
	var card_size := CardFace.DESIGN_SIZE * zoom
	var narrow_width := card_size.x + total_span * zoom
	var full_step := card_size.x + 7.0
	var full_width := card_size.x + spans.size() * full_step
	var spread := clampf((available - narrow_width) / maxf(full_width - narrow_width, 1.0), 0.0, 1.0)
	var x := (size.x - lerpf(narrow_width, full_width, spread)) * 0.5
	for i in cards.size():
		faces[i].size = card_size
		faces[i].position = Vector2(x, (size.y - card_size.y) * 0.5).round()
		if i < spans.size():
			x += lerpf(spans[i] * zoom, full_step, spread)
