extends "res://ui/blackjack/card_face.gd"

const DURATION := 0.40

var _shoe: Control
var _destination: Control
var _destination_tint := Color.WHITE
var _flight: Tween


func _ready() -> void:
	super()
	z_index = 8
	hide()


func deliver(shoe: Control, destination: Control) -> void:
	if _flight != null:
		_flight.kill()
	_land()
	if destination == null:
		return
	_shoe = shoe
	_destination = destination
	_destination_tint = destination.self_modulate
	destination.self_modulate.a = 0.0
	show()
	_move_card(0.0)
	_flight = create_tween()
	_flight.tween_method(_move_card, 0.0, 1.0, DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight.tween_callback(_land)


func _move_card(progress: float) -> void:
	if not is_instance_valid(_destination):
		return
	var surface := get_parent() as Control
	var to_stage := surface.get_global_transform().affine_inverse()
	var shoe_pose := to_stage * _shoe.get_global_transform()
	var target_pose := to_stage * _destination.get_global_transform()
	var start := shoe_pose * (_shoe.size * 0.5)
	var end := target_pose * (_destination.size * 0.5)
	var arc := sin(PI * progress)
	var center := start.lerp(end, progress) + Vector2.UP * minf(25, start.distance_to(end) * 0.13) * arc
	var start_height := minf(58, _shoe.size.y * shoe_pose.y.length())
	var end_height := _destination.size.y * target_pose.y.length()
	var height := maxf(1.0, lerpf(start_height, end_height, progress))
	size = Vector2(height * DESIGN_SIZE.x / DESIGN_SIZE.y, height)
	pivot_offset = size * 0.5
	position = center - pivot_offset
	rotation = signf(end.x - start.x) * arc * 0.12


func _land() -> void:
	if is_instance_valid(_destination):
		_destination.self_modulate = _destination_tint
	_destination = null
	_flight = null
	hide()
