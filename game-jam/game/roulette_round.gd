extends RefCounted

const Wallet = preload("res://game/player_wallet.gd")
const RED_NUMBERS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const EVEN_MONEY := [&"red", &"black", &"even", &"odd", &"low", &"high"]
const DOZENS := [&"dozen1", &"dozen2", &"dozen3"]
const COLUMNS := [&"column1", &"column2", &"column3"]
enum Phase { BETTING, CLOSED, RESULTS }

signal changed

class Chip:
	var key: StringName
	var amount: int

	func _init(bet_key: StringName, value: int) -> void:
		key = bet_key
		amount = value


var stake := 0
var phase := Phase.BETTING

var _wallet: Wallet
var _pocket := -1
var _chips: Array[Chip] = []
var _amounts: Dictionary[StringName, int] = {}


func _init(wallet: Wallet) -> void:
	_wallet = wallet


static func is_red(pocket: int) -> bool:
	return pocket in RED_NUMBERS


static func _valid_key(key: StringName) -> bool:
	if key in EVEN_MONEY or key in DOZENS or key in COLUMNS:
		return true
	var text := String(key)
	var number := text.to_int()
	return number >= 0 and number <= 36 and text == str(number)


func amount_on(key: StringName) -> int:
	return _amounts.get(key, 0)


func place_bet(key: StringName, amount: int) -> bool:
	if phase != Phase.BETTING or amount <= 0 or amount > _wallet.balance or not _valid_key(key):
		return false
	_chips.append(Chip.new(key, amount))
	_amounts[key] = amount_on(key) + amount
	stake += amount
	_wallet.change_balance(-amount)
	changed.emit()
	return true


func undo_last() -> bool:
	if phase != Phase.BETTING or _chips.is_empty():
		return false
	var chip: Chip = _chips.pop_back()
	_amounts[chip.key] -= chip.amount
	if _amounts[chip.key] == 0:
		_amounts.erase(chip.key)
	stake -= chip.amount
	_wallet.change_balance(chip.amount)
	changed.emit()
	return true


func clear_bets() -> bool:
	if phase != Phase.BETTING:
		return false
	if stake > 0:
		var refund := stake
		_clear_layout()
		_wallet.change_balance(refund)
		changed.emit()
	return true


## Fija el resultado de la mesa incluso cuando el jugador está de espectador.
func close_betting(rng: RandomNumberGenerator = null) -> int:
	if phase != Phase.BETTING:
		return -1
	phase = Phase.CLOSED
	_pocket = rng.randi_range(0, 36) if rng != null else randi_range(0, 36)
	changed.emit()
	return _pocket


## Abona el premio bruto, incluida la ficha ganadora. Cada giro se liquida una vez.
func settle() -> int:
	if phase != Phase.CLOSED:
		return -1
	var payout := 0
	for key: StringName in _amounts:
		payout += _amounts[key] * payout_multiplier(key, _pocket)
	phase = Phase.RESULTS
	_clear_layout()
	_wallet.change_balance(payout)
	changed.emit()
	return payout


func _clear_layout() -> void:
	_chips.clear()
	_amounts.clear()
	stake = 0


## Número de monedas que devuelve una ficha ganadora, incluida la propia ficha.
static func payout_multiplier(key: StringName, pocket: int) -> int:
	if pocket < 0 or pocket > 36:
		return 0
	if key == StringName(str(pocket)):
		return 36
	if pocket == 0:
		return 0
	@warning_ignore("integer_division")
	var dozen_index := (pocket - 1) / 12
	if key == DOZENS[dozen_index] or key == COLUMNS[(pocket - 1) % 3]:
		return 3
	match key:
		&"red": return 2 if is_red(pocket) else 0
		&"black": return 0 if is_red(pocket) else 2
		&"even": return 2 if pocket % 2 == 0 else 0
		&"odd": return 2 if pocket % 2 == 1 else 0
		&"low": return 2 if pocket <= 18 else 0
		&"high": return 2 if pocket >= 19 else 0
	return 0
