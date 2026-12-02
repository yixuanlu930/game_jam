extends "res://ui/blackjack/card_delivery.gd"

signal arrived

var flying: bool:
	get:
		return _flight != null


func play_to(target: Control, duration: float) -> void:
	if flying or not is_instance_valid(target):
		return
	deliver(%Shoe, target)
	_flight.set_speed_scale(DURATION / maxf(duration, 0.001))
	_flight.finished.connect(arrived.emit, CONNECT_ONE_SHOT)


func set_paused(paused: bool) -> void:
	if flying:
		if paused:
			_flight.pause()
		else:
			_flight.play()
