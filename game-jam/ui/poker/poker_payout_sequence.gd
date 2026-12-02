extends RefCounted

const Round = preload("res://game/poker_round.gd")

var pot_index := 0
var _winner_index := 0
var _received := PackedInt64Array()
var _round: Round


func _init(model: Round) -> void:
	_round = model
	_received.resize(model.seats.size())


func reset() -> void:
	pot_index = 0
	_winner_index = 0
	_received.fill(0)


func is_pending() -> bool:
	return _round.phase == &"results" and pot_index < _round.pot_results.size()


func recipient() -> int:
	return _round.pot_results[pot_index].winners[_winner_index]


func amount() -> int:
	return _round.pot_results[pot_index].shares[recipient()]


func title(index: int) -> String:
	if _round.pot_results[index].refund:
		return "Devolución sin igualar"
	return "Bote principal" if index == 0 else "Bote lateral %d" % index


func remaining_pot() -> int:
	var remaining := _round.pot
	for received in _received:
		remaining -= received
	return remaining


func visible_balance(index: int) -> int:
	var seat := _round.seats[index]
	# El motor ya ha abonado el cobro. En el tapete se descubre al llegar cada envío.
	return seat.balance - seat.payout + _received[index]


func land() -> void:
	_received[recipient()] += amount()
	_winner_index += 1
	if _winner_index == _round.pot_results[pot_index].winners.size():
		_winner_index = 0
		pot_index += 1
