extends "res://ui/blackjack/card_face.gd"


func _ready() -> void:
	super()
	accessibility_name = "Mazo de reparto"
	tooltip_text = accessibility_name


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / DESIGN_SIZE)
	for layer in range(3, 0, -1):
		var inset := Vector2(1, 1) + Vector2(1.2, 2.4) * layer
		draw_style_box(front, Rect2(inset, DESIGN_SIZE - Vector2(2, 3)))
	super()
