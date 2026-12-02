extends RefCounted

const Wallet = preload("res://game/player_wallet.gd")

enum Line { PASS, DONT_PASS }

const BETS: Array[int] = [1, 2, 5, 10, 20]
const POINTS: Array[int] = [4, 5, 6, 8, 9, 10]

var rolling := false
var point := 0
var line: int = Line.PASS
var line_stake := 0
var field_stake := 0
var dice := Vector2i.ZERO

## Punto y cobros de la última tirada resuelta. Los cobros incluyen la apuesta devuelta.
var last_point := 0
var last_line_result: StringName = &""
var last_line_paid := 0
var last_field_paid := 0

var _wallet: Wallet
var _rng: RandomNumberGenerator


func _init(wallet: Wallet, rng: RandomNumberGenerator = null) -> void:
	_wallet = wallet
	_rng = rng if rng != null else RandomNumberGenerator.new()


func can_leave() -> bool:
	return not rolling and point == 0


func can_roll(chosen_line: int, line_bet: int, field_bet: int) -> bool:
	if rolling or chosen_line not in [Line.PASS, Line.DONT_PASS] or line_bet not in BETS:
		return false
	if field_bet != 0 and field_bet not in BETS:
		return false
	if point != 0 and (chosen_line != line or line_bet != line_stake):
		return false
	return _new_stake(line_bet, field_bet) <= _wallet.balance


## Con punto establecido la apuesta de línea ya está en la mesa.
func _new_stake(line_bet: int, field_bet: int) -> int:
	return field_bet + (line_bet if point == 0 else 0)


func start_roll(chosen_line: int, line_bet: int, field_bet: int) -> bool:
	if not can_roll(chosen_line, line_bet, field_bet):
		return false
	line = chosen_line
	line_stake = line_bet
	field_stake = field_bet
	dice = Vector2i(_rng.randi_range(1, 6), _rng.randi_range(1, 6))
	rolling = true
	_wallet.change_balance(-_new_stake(line_bet, field_bet))
	return true


## Multiplicador bruto de Campo. La apuesta dura una sola tirada.
static func field_multiplier(total: int) -> int:
	match total:
		2, 12:
			return 3
		3, 4, 9, 10, 11:
			return 2
		_:
			return 0


func _line_result(total: int) -> StringName:
	var pass_wins: bool
	if point == 0:
		if total in POINTS:
			return &"point"
		if total == 12 and line == Line.DONT_PASS:
			return &"push"
		pass_wins = total == 7 or total == 11
	else:
		if total != point and total != 7:
			return &"continues"
		pass_wins = total == point
	return &"win" if pass_wins == (line == Line.PASS) else &"lose"


func finish_roll() -> bool:
	if not rolling:
		return false
	var total := dice.x + dice.y
	last_point = point
	last_line_result = _line_result(total)
	last_line_paid = 0
	match last_line_result:
		&"point":
			point = total
		&"win":
			point = 0
			last_line_paid = line_stake * 2
		&"lose":
			point = 0
		&"push":
			point = 0
			last_line_paid = line_stake
	last_field_paid = field_stake * field_multiplier(total)
	rolling = false
	_wallet.change_balance(last_line_paid + last_field_paid)
	return true
