extends Control

const DESIGN_SIZE := Vector2(1180, 610)


func _ready() -> void:
	get_parent_control().resized.connect(_fit)
	_fit()


func _fit() -> void:
	var available := get_parent_control().size
	var zoom := minf(available.x / DESIGN_SIZE.x, available.y / DESIGN_SIZE.y)
	scale = Vector2.ONE * zoom
	position = (available - DESIGN_SIZE * zoom) * 0.5
