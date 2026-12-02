extends RefCounted

const Wallet = preload("res://game/player_wallet.gd")
const PokerHand = preload("res://game/poker_hand.gd")
const SEAT_NAMES := ["Tú", "Alma", "Bruno", "Inés", "Leo"]
const SMALL_BLIND := 1
const BIG_BLIND := 2
const NPC_BUY_IN := 100
const HOLE_CARDS := 2


class Seat:
	var number: int
	var cards: Array[int] = []
	var folded := false
	var street_bet := 0
	var stake := 0
	var payout := 0
	var refund := 0
	var score := -1
	var last_action := ""
	## Nivel de la apuesta al actuar por última vez en esta calle.
	var acted_at := -1
	var balance: int:
		get:
			return _wallet.balance if _wallet != null else _stack
	var all_in: bool:
		get:
			return not folded and not cards.is_empty() and balance == 0
	var _stack := NPC_BUY_IN
	var _wallet: Wallet

	func _init(index: int, wallet: Wallet = null) -> void:
		number = index
		_wallet = wallet

	func label() -> String:
		return SEAT_NAMES[number]

	func begin_hand() -> void:
		cards.clear()
		folded = false
		street_bet = 0
		stake = 0
		payout = 0
		refund = 0
		score = -1
		last_action = ""
		acted_at = -1
		if _wallet == null and _stack == 0:
			_stack = NPC_BUY_IN

	func commit(amount: int) -> void:
		street_bet += amount
		stake += amount
		if _wallet != null:
			_wallet.change_balance(-amount)
		else:
			_stack -= amount

	func collect() -> void:
		if _wallet != null:
			_wallet.change_balance(payout)
		else:
			_stack += payout


var phase: StringName = &"idle"
var seats: Array[Seat] = []
var community: Array[int] = []
var dealer := -1
var small_blind_seat := -1
var big_blind_seat := -1
var active_seat := -1
var current_bet := 0
var last_raise := BIG_BLIND
var last_aggressor := -1
var showdown := false
var message := "Reparte para empezar una mano."
## shares guarda el importe exacto por asiento, incluida la posible moneda impar.
## refund identifica los tramos no igualados devueltos a un único asiento.
var pot_results: Array[Dictionary] = []
var pot: int:
	get:
		var total := 0
		for seat in seats:
			total += seat.stake
		return total

var _rng: RandomNumberGenerator
var _deck: Array[int] = []
var _changing := false


func _init(wallet: Wallet, rng: RandomNumberGenerator = null) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	seats.append(Seat.new(0, wallet))
	for index in range(1, SEAT_NAMES.size()):
		seats.append(Seat.new(index))


func can_leave() -> bool:
	return phase == &"idle" or phase == &"results"


func can_start() -> bool:
	return not _changing and can_leave() and seats[0].balance > 0


func start_hand() -> bool:
	if not can_start():
		return false
	_changing = true
	phase = &"preflop"
	showdown = false
	community.clear()
	pot_results.clear()
	for seat in seats:
		seat.begin_hand()
	if dealer == -1:
		dealer = _rng.randi_range(0, seats.size() - 1)
	else:
		dealer = (dealer + 1) % seats.size()
	small_blind_seat = (dealer + 1) % seats.size()
	big_blind_seat = (dealer + 2) % seats.size()
	current_bet = BIG_BLIND
	last_raise = BIG_BLIND
	last_aggressor = -1
	_deck.assign(range(52))
	for i in range(_deck.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var saved := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = saved
	for deal_index in HOLE_CARDS * seats.size():
		seats[receiving_seat(deal_index)].cards.append(_deck.pop_back())
	_post_blind(small_blind_seat, SMALL_BLIND)
	_post_blind(big_blind_seat, BIG_BLIND)
	message = "Ciegas de 1 y 2 monedas. Empieza la primera ronda de apuestas."
	_select_next(big_blind_seat)
	_changing = false
	return true


func receiving_seat(deal_index: int) -> int:
	return (small_blind_seat + deal_index) % seats.size()


func _post_blind(index: int, amount: int) -> void:
	var seat := seats[index]
	var posted := mini(amount, seat.balance)
	seat.commit(posted)
	seat.last_action = "Pongo %d de ciega." % posted
	if seat.all_in:
		seat.last_action += " ¡Voy con todo!"


func _owes_action(seat: Seat) -> bool:
	return not seat.folded and not seat.all_in and (seat.acted_at < 0 or seat.street_bet < current_bet)


func _select_next(after: int) -> void:
	active_seat = -1
	var live := 0
	var solvent := 0
	var highest_live_bet := 0
	for seat in seats:
		if not seat.folded:
			live += 1
			highest_live_bet = maxi(highest_live_bet, seat.street_bet)
			if not seat.all_in:
				solvent += 1
	if live == 1:
		_settle(false)
		return
	for offset in range(1, seats.size() + 1):
		var index := (after + offset) % seats.size()
		var seat := seats[index]
		if _owes_action(seat) and (solvent > 1 or seat.street_bet < highest_live_bet):
			active_seat = index
			return


func call_cost() -> int:
	if active_seat < 0:
		return 0
	var seat := seats[active_seat]
	return mini(seat.balance, maxi(0, current_bet - seat.street_bet))


func max_raise_to() -> int:
	if active_seat < 0:
		return 0
	var seat := seats[active_seat]
	return seat.street_bet + seat.balance


func min_raise_to() -> int:
	return mini(current_bet + last_raise, max_raise_to())


func _can_raise() -> bool:
	var seat := seats[active_seat]
	if max_raise_to() <= current_bet:
		return false
	# Varias subidas cortas pueden sumar una subida completa y reabrir la acción.
	if seat.acted_at >= 0 and current_bet - seat.acted_at < last_raise:
		return false
	for opponent in seats:
		if opponent != seat and not opponent.folded and not opponent.all_in:
			return true
	return false


func legal_actions() -> Array[StringName]:
	var actions: Array[StringName] = []
	if active_seat < 0 or _changing:
		return actions
	actions.append(&"fold")
	actions.append(&"check" if call_cost() == 0 else &"call")
	if _can_raise():
		actions.append(&"raise")
	return actions


## Datos públicos para decidir. El bote disputable excluye fichas que el actor
## no podría cobrar aunque igualase con todo su saldo.
func decision_context() -> Dictionary:
	if active_seat < 0:
		return {}
	var actor := seats[active_seat]
	var cost := call_cost()
	var eligible_stake := actor.stake + cost
	var contestable_pot := 0
	var opponents := 0
	var foldable_opponents := 0
	var pending_behind := 0
	for seat in seats:
		contestable_pot += mini(seat.stake, eligible_stake)
		if seat != actor and not seat.folded:
			opponents += 1
			if not seat.all_in:
				foldable_opponents += 1
			if _owes_action(seat):
				pending_behind += 1
	return {
		"legal": legal_actions(), "opponents": opponents, "to_call": cost,
		"foldable_opponents": foldable_opponents, "has_initiative": last_aggressor == active_seat,
		"pot": contestable_pot, "players_behind": pending_behind,
		"current_bet": current_bet, "street_bet": actor.street_bet,
		"min_raise_to": min_raise_to(), "max_raise_to": max_raise_to(),
		"stack": actor.balance, "big_blind": BIG_BLIND,
	}


func act(action: StringName, raise_to: int = 0) -> bool:
	if action not in legal_actions():
		return false
	if action == &"raise" and (raise_to < min_raise_to() or raise_to > max_raise_to()):
		return false
	_changing = true
	var index := active_seat
	var seat := seats[index]
	match action:
		&"fold":
			seat.folded = true
			seat.last_action = "Me retiro."
		&"check":
			seat.last_action = "Paso."
		&"call":
			var cost := call_cost()
			seat.commit(cost)
			seat.last_action = ("Pongo %d." if seat.street_bet < current_bet else "Igualo %d.") % cost
		&"raise":
			var increase := raise_to - current_bet
			last_aggressor = index
			seat.last_action = ("Apuesto %d." if current_bet == 0 else "Subo a %d.") % raise_to
			current_bet = raise_to
			if increase >= last_raise:
				last_raise = increase
			seat.commit(raise_to - seat.street_bet)
	if seat.all_in:
		seat.last_action += " ¡Voy con todo!"
	seat.acted_at = current_bet
	message = "%s · «%s»" % [seat.label(), seat.last_action]
	_select_next(index)
	_changing = false
	return true


## El controlador avanza una calle por paso para que también se vea el reparto
## cuando nadie conserva fichas para seguir apostando.
func advance_street() -> bool:
	if _changing or can_leave() or active_seat >= 0:
		return false
	_changing = true
	if phase == &"river":
		_settle(true)
	else:
		_deck.pop_back() # Carta quemada antes de cada calle.
		match phase:
			&"preflop":
				phase = &"flop"
				for i in 3:
					community.append(_deck.pop_back())
				message = "Flop · Se descubren tres cartas comunes."
			&"flop":
				phase = &"turn"
				community.append(_deck.pop_back())
				message = "Turn · Cuarta carta común."
			&"turn":
				phase = &"river"
				community.append(_deck.pop_back())
				message = "River · Última carta común."
		current_bet = 0
		last_raise = BIG_BLIND
		for seat in seats:
			seat.street_bet = 0
			seat.acted_at = -1
		_select_next(dealer)
	_changing = false
	return true


func _settle(reveal: bool) -> void:
	active_seat = -1
	phase = &"results"
	showdown = reveal
	var levels: Array[int] = []
	for seat in seats:
		if reveal and not seat.folded:
			seat.score = PokerHand.score(seat.cards + community)
		if seat.stake > 0 and seat.stake not in levels:
			levels.append(seat.stake)
	levels.sort()
	var previous := 0
	var contest_amount := 0
	var contest_eligible: Array[int] = []
	for level in levels:
		var contributors: Array[int] = []
		var eligible: Array[int] = []
		for index in seats.size():
			var seat := seats[index]
			if seat.stake >= level:
				contributors.append(index)
				if not seat.folded:
					eligible.append(index)
		var amount := (level - previous) * contributors.size()
		previous = level
		if contest_amount > 0 and (eligible != contest_eligible or contributors.size() == 1):
			_award_pot(contest_amount, contest_eligible)
			contest_amount = 0
		if contributors.size() == 1:
			var owner := seats[contributors[0]]
			owner.refund += amount
			owner.payout += amount
			var shares: Dictionary[int, int] = {owner.number: amount}
			pot_results.append({"amount": amount, "winners": contributors, "shares": shares, "refund": true})
		else:
			contest_eligible = eligible
			contest_amount += amount
	if contest_amount > 0:
		_award_pot(contest_amount, contest_eligible)
	for seat in seats:
		seat.collect()
	message = "Se comparan las mejores cinco cartas." if reveal else "Todos los demás se han retirado."


@warning_ignore("integer_division")
func _award_pot(amount: int, eligible: Array[int]) -> void:
	var best := -1
	var winners: Array[int] = []
	# Las monedas indivisibles corresponden al primer ganador a la izquierda del botón.
	for offset in range(1, seats.size() + 1):
		var index := (dealer + offset) % seats.size()
		if index not in eligible:
			continue
		var value := seats[index].score
		if value > best:
			winners.clear()
			best = value
		if value == best:
			winners.append(index)
	var share := amount / winners.size()
	var odd := amount % winners.size()
	var shares: Dictionary[int, int] = {}
	for i in winners.size():
		var winner := winners[i]
		shares[winner] = share + (1 if i < odd else 0)
		seats[winner].payout += shares[winner]
	pot_results.append({"amount": amount, "winners": winners, "shares": shares, "refund": false})
