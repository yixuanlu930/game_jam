extends RefCounted

const RoundRules = preload("res://game/roulette_round.gd")
const Timing = preload("res://game/roulette_timing.gd")
const SEAT_COUNT := 6
const CHIP_VALUES := [1, 5, 10, 25]

class TableEvent:
	var at: float
	var seat: int
	## Una llegada trae un retrato; una apuesta trae una casilla y un importe.
	var portrait_index := -1
	var key: StringName
	var amount: int

	func _init(time: float, npc_seat: int) -> void:
		at = time
		seat = npc_seat

var human_seat: int
var _rng: RandomNumberGenerator
var _seats: Array[int] = []
var _npc_portraits: Dictionary[int, int] = {}
var _npc_bets: Dictionary[int, Dictionary] = {}
var _events: Array[TableEvent] = []
var _results: Array[Dictionary] = []


func _init(rng: RandomNumberGenerator = null, previous_human_seat: int = 0) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	var human_choices := range(1, SEAT_COUNT + 1)
	human_choices.erase(previous_human_seat)
	human_seat = _draw_from(human_choices)
	_prepare_table()


func _draw_from(pool: Array) -> int:
	return pool.pop_at(_rng.randi_range(0, pool.size() - 1))


func _prepare_table() -> void:
	_seats.assign([human_seat])
	_npc_portraits.clear()
	_npc_bets.clear()
	_events.clear()

	var free_seats := range(1, SEAT_COUNT + 1)
	free_seats.erase(human_seat)
	var free_portraits := range(SEAT_COUNT - 1)
	var arriving: Dictionary[int, int] = {}
	var turns: Array[int] = []
	for i in _rng.randi_range(0, free_seats.size()):
		var seat := _draw_from(free_seats)
		arriving[seat] = _draw_from(free_portraits)
		var chip_count := _rng.randi_range(1, 3)
		for turn in 1 + chip_count:
			turns.append(seat)

	# El primer turno de cada rival es su llegada. Los demás se mezclan con las
	# llegadas y apuestas de los otros, con tiempo para distinguir cada acción.
	var count := turns.size()
	var interval := minf(3.5, (Timing.BETTING_SECONDS - 2.0) / maxi(1, count - 1))
	for i in count:
		var at := 1.0 + i * interval + _rng.randf_range(0.0, minf(0.7, interval * 0.25))
		var seat := _draw_from(turns)
		var event := TableEvent.new(at, seat)
		if arriving.has(seat):
			event.portrait_index = arriving[seat]
			arriving.erase(seat)
		else:
			event.key = _choose_bet()
			event.amount = CHIP_VALUES[_rng.randi_range(0, CHIP_VALUES.size() - 1)]
		_events.append(event)


## Devuelve true cuando alguien se sienta o coloca una ficha en el tapete.
func advance_bets(elapsed: float) -> bool:
	var changed := false
	while not _events.is_empty() and _events[0].at <= elapsed:
		var event: TableEvent = _events.pop_front()
		if event.portrait_index >= 0:
			_seats.append(event.seat)
			_seats.sort()
			_npc_portraits[event.seat] = event.portrait_index
			var empty_bets: Dictionary[StringName, int] = {}
			_npc_bets[event.seat] = empty_bets
		else:
			var bets: Dictionary[StringName, int] = _npc_bets[event.seat]
			bets[event.key] = bets.get(event.key, 0) + event.amount
		changed = true
	return changed


func _choose_bet() -> StringName:
	match _rng.randi_range(0, 5):
		0, 1:
			return StringName(str(_rng.randi_range(0, 36)))
		2, 3:
			return RoundRules.EVEN_MONEY[_rng.randi_range(0, RoundRules.EVEN_MONEY.size() - 1)]
		4:
			return RoundRules.DOZENS[_rng.randi_range(0, RoundRules.DOZENS.size() - 1)]
		_:
			return RoundRules.COLUMNS[_rng.randi_range(0, RoundRules.COLUMNS.size() - 1)]


func npc_bets_on(key: StringName) -> Dictionary[int, int]:
	var amounts: Dictionary[int, int] = {}
	for seat in _npc_bets:
		var bets: Dictionary = _npc_bets[seat]
		if bets.has(key):
			amounts[seat] = bets[key]
	return amounts


## Solo el jugador conserva su asiento de una tirada a otra.
func start_next_round() -> void:
	if not _results.is_empty():
		_results.clear()
		_prepare_table()


func finish(pocket: int, player_stake: int, player_payout: int) -> void:
	if _results.is_empty() and pocket >= 0 and pocket <= 36 and player_payout >= 0:
		_events.clear()
		_results = _summarize(player_stake, pocket, player_payout)


## Cada fila identifica al participante y muestra su apuesta y premio bruto (-1 si está pendiente).
func rows(player_stake: int) -> Array[Dictionary]:
	if not _results.is_empty():
		return _results.duplicate(true)
	return _summarize(player_stake, -1, -1)


func _summarize(player_stake: int, pocket: int, player_payout: int) -> Array[Dictionary]:
	var summary: Array[Dictionary] = []
	for seat in _seats:
		var is_human := seat == human_seat
		var stake := player_stake
		var payout := player_payout
		if not is_human:
			stake = 0
			payout = 0 if pocket >= 0 else -1
			var bets: Dictionary[StringName, int] = _npc_bets[seat]
			for key in bets:
				stake += bets[key]
				if pocket >= 0:
					payout += bets[key] * RoundRules.payout_multiplier(key, pocket)
		summary.append({
			"seat": seat, "is_human": is_human, "portrait_index": _npc_portraits.get(seat, -1),
			"stake": stake, "payout": payout,
		})
	return summary
