extends RefCounted

const Wallet = preload("res://game/player_wallet.gd")

enum Symbol { CHERRY, LEMON, BELL, BAR, SEVEN, PLUM, ORANGE, DIAMOND }

const REEL_COUNT := 5
const ROW_COUNT := 5
@warning_ignore("integer_division")
const CENTER_ROW := ROW_COUNT / 2
const BETS: Array[int] = [1, 2, 5, 10, 20]
const SYMBOL_NAMES: Array[String] = ["Cerezas", "Limón", "Campana", "BAR", "Siete", "Ciruela", "Naranja", "Diamante"]
const MIN_MATCH := 3
## Premio bruto por 3, 4 o 5 figuras iguales desde el primer rodillo.
const PAYOUTS: Array[Array] = [
	[2, 4, 10], # Cerezas
	[2, 5, 12], # Limón
	[4, 9, 30], # Campana
	[5, 16, 60], # BAR
	[10, 40, 150], # Siete
	[3, 7, 20], # Ciruela
	[2, 6, 15], # Naranja
	[12, 50, 250], # Diamante
]

## Cada recorrido indica una fila por rodillo. La fila superior es la 0.
const PAYLINES: Array[Array] = [
	[0, 0, 0, 0, 0],
	[1, 1, 1, 1, 1],
	[2, 2, 2, 2, 2],
	[3, 3, 3, 3, 3],
	[4, 4, 4, 4, 4],
	[0, 1, 2, 3, 4],
	[4, 3, 2, 1, 0],
	[1, 2, 3, 2, 1],
	[3, 2, 1, 2, 3],
	[1, 2, 1, 2, 1],
	[3, 2, 3, 2, 3],
]
const LINE_NAMES: Array[String] = [
	"Fila superior", "Segunda fila", "Fila central", "Cuarta fila", "Fila inferior",
	"Diagonal descendente", "Diagonal ascendente", "V", "V invertida",
	"Zigzag superior", "Zigzag inferior",
]

## Cada parada es equiprobable. La figura que ocupa la fila central fija toda la columna.
const STRIP_1: Array[int] = [0, 5, 1, 0, 6, 5, 3, 2, 3, 2, 4, 0, 1, 0, 7, 6, 2, 6, 5, 1]
const STRIP_2: Array[int] = [1, 4, 2, 0, 5, 6, 7, 3, 0, 6, 1, 5, 0, 5, 1, 2, 0, 6, 2, 3]
const STRIP_3: Array[int] = [2, 0, 1, 6, 3, 5, 2, 4, 2, 0, 5, 1, 5, 7, 0, 3, 6, 1, 6, 0]
const STRIP_4: Array[int] = [3, 0, 2, 0, 3, 0, 1, 5, 1, 0, 2, 5, 2, 6, 7, 4, 6, 5, 1, 6]
const STRIP_5: Array[int] = [4, 0, 3, 7, 2, 5, 0, 6, 2, 5, 0, 5, 1, 2, 0, 6, 1, 3, 6, 1]
const STRIPS := [STRIP_1, STRIP_2, STRIP_3, STRIP_4, STRIP_5]
const RESTING_STOPS: Array[int] = [0, 0, 0, 0, 0]

var spinning := false
var stake := 0
var payout := 0
var wins: Array[Dictionary] = []
var stops: Array[int]:
	get:
		return _stops

var _wallet: Wallet
var _rng: RandomNumberGenerator
var _stops: Array[int] = RESTING_STOPS


func _init(wallet: Wallet, rng: RandomNumberGenerator = null) -> void:
	_wallet = wallet
	_rng = rng if rng != null else RandomNumberGenerator.new()


static func strip_for(reel_index: int) -> Array[int]:
	if reel_index < 0 or reel_index >= REEL_COUNT:
		return []
	return STRIPS[reel_index]


## El índice de parada corresponde al símbolo central de la ventana.
static func window_for(reel_index: int, stop_index: int) -> Array[int]:
	var strip := strip_for(reel_index)
	var column: Array[int] = []
	if strip.is_empty():
		return column
	for row in ROW_COUNT:
		column.append(strip[posmod(stop_index + row - CENTER_ROW, strip.size())])
	return column


func grid() -> Array[Array]:
	var columns: Array[Array] = []
	for reel in REEL_COUNT:
		columns.append(window_for(reel, _stops[reel]))
	return columns


func start_spin(amount: int) -> bool:
	if spinning or amount not in BETS or amount > _wallet.balance:
		return false
	var next_stops: Array[int] = []
	for reel in REEL_COUNT:
		next_stops.append(_rng.randi_range(0, strip_for(reel).size() - 1))
	next_stops.make_read_only()
	_stops = next_stops
	stake = amount
	payout = 0
	wins = []
	spinning = true
	_wallet.change_balance(-amount)
	return true


## Cada línea paga una vez, por su coincidencia más larga desde la izquierda.
static func wins_for(columns: Array[Array]) -> Array[Dictionary]:
	var awarded: Array[Dictionary] = []
	if columns.size() != REEL_COUNT:
		return awarded
	for column in columns:
		if column.size() != ROW_COUNT:
			return awarded
	for line_index in PAYLINES.size():
		var path := PAYLINES[line_index]
		var symbol: int = columns[0][path[0]]
		if symbol < 0 or symbol >= PAYOUTS.size():
			continue
		var length := 1
		while length < REEL_COUNT and columns[length][path[length]] == symbol:
			length += 1
		if length >= MIN_MATCH:
			awarded.append({
				"line_index": line_index, "symbol": symbol, "length": length,
				"multiplier": PAYOUTS[symbol][length - MIN_MATCH],
			})
	return awarded


func settle() -> int:
	if not spinning:
		return 0
	wins = wins_for(grid())
	var multiplier := 0
	for win in wins:
		multiplier += int(win.multiplier)
	var paid := stake * multiplier
	payout = paid
	spinning = false
	_wallet.change_balance(paid)
	return paid
