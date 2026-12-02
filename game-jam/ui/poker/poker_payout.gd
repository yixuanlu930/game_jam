extends Control

signal landed
signal progress_changed(progress: float)

const Chip = preload("res://ui/poker/poker_chip.gd")
const Pot = preload("res://ui/poker/poker_pot.gd")
const CHIP_INTERVAL := 0.085
const MAX_CHIPS := 7

var flying: bool:
	get:
		return _flight != null

var _flight: Tween
var _target: Control
var _paused := false
var _chip_count := 0
var _travel_time := 0.0
var _duration := 0.0
var _elapsed := 0.0


func play_to(target: Control, amount: int) -> void:
	if flying or not is_instance_valid(target) or amount <= 0:
		return
	_target = target
	_chip_count = mini(MAX_CHIPS, 1 + floori(log(amount) / log(2.0)))
	_travel_time = clampf(0.61 + _origin().distance_to(_destination()) / 2200.0, 0.65, 0.95)
	_duration = _travel_time + (_chip_count - 1) * CHIP_INTERVAL
	_elapsed = 0.0
	show()
	queue_redraw()
	_flight = create_tween()
	_flight.tween_method(_move, 0.0, 1.0, _duration)
	_flight.tween_callback(_finish)
	if _paused:
		_flight.pause()
	progress_changed.emit(0.0)


func set_paused(paused: bool) -> void:
	_paused = paused
	if not flying:
		return
	if paused:
		_flight.pause()
	else:
		_flight.play()


func _move(progress: float) -> void:
	_elapsed = progress * _duration
	queue_redraw()
	progress_changed.emit(progress)


func _finish() -> void:
	_flight = null
	_target = null
	hide()
	landed.emit()


func _origin() -> Vector2:
	var pot: Control = %Pot
	return get_global_transform().affine_inverse() * (pot.get_global_transform() * Pot.STACK_BASES[0])


func _destination() -> Vector2:
	return get_global_transform().affine_inverse() * (_target.get_global_transform() * (_target.size * 0.5))


func _draw() -> void:
	if not is_instance_valid(_target):
		return
	var start := _origin()
	var end := _destination()
	var side := start.direction_to(end).orthogonal()
	var height := minf(60.0, start.distance_to(end) * 0.20)
	for i in _chip_count:
		var t := (_elapsed - i * CHIP_INTERVAL) / _travel_time
		if t < 0.0 or t > 1.0:
			continue
		var arc := sin(PI * t)
		var progress := smoothstep(0.0, 1.0, t)
		var spread := side * (i % 3 - 1) * 8.0 if _chip_count > 1 else Vector2.ZERO
		var position_on_arc := start.lerp(end, progress) + (Vector2.UP * height + spread) * arc
		var tilt := signf(end.x - start.x) * 0.16 * arc
		Chip.draw(self, position_on_arc, Chip.COLORS[i % Chip.COLORS.size()], 1.0 + 0.22 * arc, tilt)
