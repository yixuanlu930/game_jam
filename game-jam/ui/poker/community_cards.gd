extends Control

const CardFace = preload("res://ui/blackjack/card_face.gd")

@export_range(1, 5) var slot_count := 5
@export var card_size := Vector2(65, 88)
@export var gap := 11.0
@export var show_slots := true

var cards: Array[int] = []
var _faces: Array[CardFace] = []
var _slot := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_slot.bg_color = Color("#163e3770")
	_slot.border_color = Color("#bbbd885f")
	_slot.set_corner_radius_all(5)
	_slot.set_border_width_all(1)
	for i in slot_count:
		var face := CardFace.new()
		face.name = ("Community%d" if show_slots else "Hole%d") % (i + 1)
		face.size = card_size
		face.hide()
		add_child(face)
		_faces.append(face)
	resized.connect(_arrange)
	_arrange()


func _arrange() -> void:
	var width := card_size.x * slot_count + gap * (slot_count - 1)
	var start := (size - Vector2(width, card_size.y)) * 0.5
	for i in _faces.size():
		_faces[i].position = (start + Vector2.RIGHT * i * (card_size.x + gap)).round()
	queue_redraw()


func deal_target(index: int) -> Control:
	return _faces[index] if index >= 0 and index < _faces.size() else null


func present(dealt: Array[int]) -> void:
	if cards == dealt:
		return
	cards = dealt.duplicate()
	for i in _faces.size():
		var face := _faces[i]
		var value := cards[i] if i < cards.size() else -1
		if face.card != value:
			face.set_card(value)
		face.visible = i < cards.size()


func _draw() -> void:
	if show_slots:
		for face in _faces:
			draw_style_box(_slot, face.get_rect())
