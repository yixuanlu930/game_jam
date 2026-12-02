extends Control

const FELT := preload("res://ui/blackjack/felt.gdshader")

var _finish := ShaderMaterial.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish.shader = FELT
	material = _finish
	resized.connect(_fit_table)
	_fit_table()


func _fit_table() -> void:
	_finish.set_shader_parameter(&"table_size", size.max(Vector2.ONE))
	queue_redraw()


func set_board_scale(zoom: float) -> void:
	_finish.set_shader_parameter(&"board_scale", maxf(zoom, 0.001))


func point_toward(direction: Vector2) -> void:
	_finish.set_shader_parameter(&"addressee", direction)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
