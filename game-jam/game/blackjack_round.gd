extends RefCounted

## -1 identifica al crupier. La señal comunica el destino, también para cartas tapadas.
signal card_dealt(seat_index: int, hand_index: int, card_index: int)
signal decision_taken(seat_index: int, hand_index: int, action: StringName)

const Wallet = preload("res://game/player_wallet.gd")
const Strategy = preload("res://game/blackjack_strategy.gd")
const DECKS := 6
const MAX_HANDS := 4
const NPC_WAGERS := [2, 4, 6, 8, 10, 20]

## Cada carta se codifica por palo (0–3) y rango (0 = as, 12 = rey).
class Hand:
	var cards: Array[int] = []
	var wager: int
	var from_split := false
	var split_aces := false
	var status: StringName = &"playing"
	var outcome: StringName = &""
	var payout := 0

	func _init(bet := 0) -> void:
		wager = bet

	static func card_value(card: int) -> int:
		var rank := card % 13 + 1
		return 11 if rank == 1 else mini(rank, 10)

	func _low_total() -> int:
		var points := 0
		for card in cards:
			points += mini(card % 13 + 1, 10)
		return points

	func soft() -> bool:
		if _low_total() > 11:
			return false
		for card in cards:
			if card % 13 == 0:
				return true
		return false

	func total() -> int:
		return _low_total() + (10 if soft() else 0)

	func pair_value() -> int:
		if cards.size() == 2 and card_value(cards[0]) == card_value(cards[1]):
			return card_value(cards[0])
		return 0

	func natural() -> bool:
		return not from_split and cards.size() == 2 and total() == 21


class Seat:
	var number: int
	var is_human: bool
	var hands: Array[Hand] = []
	var stake := 0
	var payout := 0
	var insurance := 0
	var insurance_payout := 0
	var balance: int:
		get:
			return _wallet.balance if is_human else _bankroll
	var _wallet: Wallet
	var _bankroll := 100

	func _init(seat_number: int, wallet: Wallet = null) -> void:
		number = seat_number
		_wallet = wallet
		is_human = wallet != null

	func clear_table() -> void:
		hands.clear()
		stake = 0
		payout = 0
		insurance = 0
		insurance_payout = 0

	func commit(amount: int) -> void:
		stake += amount
		if is_human:
			_wallet.change_balance(-amount)
		else:
			_bankroll -= amount

	func collect(amount: int) -> void:
		payout = amount
		if is_human:
			_wallet.change_balance(amount)
		else:
			_bankroll += amount

	func label() -> String:
		return "Jugador %d" % number


var phase: StringName = &"betting"
var seats: Array[Seat] = []
var active_seat := -1
var active_hand := -1
## Último jugador servido en el reparto inicial. El crupier conserva ese foco.
var last_dealt_seat: int:
	get:
		if _dealt == 0:
			return -1
		var index := (_dealt - 1) % _deal_order.size()
		if _deal_order[index] == -1:
			index -= 1
		return _deal_order[index]
var dealer_revealed := false
var dealer_cards: Array[int]:
	get:
		var visible_cards := _dealer.cards.duplicate()
		if not dealer_revealed and visible_cards.size() > 1:
			visible_cards[1] = -1
		return visible_cards
var message := "Elige tu apuesta para empezar."

var _dealer := Hand.new()
var _rng: RandomNumberGenerator
var _shoe: Array[int] = []
## Índices de los participantes que han puesto apuesta, más -1 para el crupier.
var _deal_order: Array[int] = []
var _dealt := 0


func _init(wallet: Wallet, rng: RandomNumberGenerator = null, npc_count := -1) -> void:
	_rng = rng if rng != null else RandomNumberGenerator.new()
	seats.append(Seat.new(1, wallet))
	var rivals := _rng.randi_range(0, 3) if npc_count < 0 else clampi(npc_count, 0, 3)
	for i in rivals:
		seats.append(Seat.new(i + 2))
	_shuffle_shoe()


func _shuffle_shoe() -> void:
	_shoe.clear()
	for deck in DECKS:
		_shoe.append_array(range(52))
	for i in range(_shoe.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var card := _shoe[i]
		_shoe[i] = _shoe[j]
		_shoe[j] = card


func _draw_card() -> int:
	return _shoe.pop_back()


func _deal_to(hand: Hand, seat_index: int, hand_index: int) -> void:
	hand.cards.append(_draw_card())
	card_dealt.emit(seat_index, hand_index, hand.cards.size() - 1)


func can_leave() -> bool:
	return phase == &"betting" or phase == &"results"


func reset_for_bets() -> void:
	if phase != &"results":
		return
	for seat in seats:
		seat.clear_table()
	_dealt = 0
	_dealer = Hand.new()
	dealer_revealed = false
	phase = &"betting"
	message = "Elige tu apuesta para empezar."


## Importes pares para pagar exactamente el blackjack, el seguro y la rendición.
func start_round(wager: int) -> bool:
	if phase != &"betting" or wager < 2 or wager % 2 != 0 or seats[0].balance < wager:
		return false
	# La carta de corte se aplica entre rondas, jamás durante un reparto.
	if _shoe.size() < DECKS * 26:
		_shuffle_shoe()
	phase = &"dealing"
	_deal_order.clear()
	_dealt = 0
	for i in seats.size():
		var seat := seats[i]
		if seat.balance < 2:
			continue
		var bet := wager
		if not seat.is_human:
			var choices: Array[int] = []
			for value: int in NPC_WAGERS:
				if value <= seat.balance:
					choices.append(value)
			bet = choices[_rng.randi_range(0, choices.size() - 1)]
		seat.hands.append(Hand.new(bet))
		seat.commit(bet)
		_deal_order.append(i)
	_deal_order.append(-1)
	message = "Apuestas cerradas. El crupier reparte."
	return true


func waiting_for_human() -> bool:
	if active_seat < 0 or not seats[active_seat].is_human:
		return false
	return not legal_actions().is_empty()


func legal_actions() -> Array[StringName]:
	var actions: Array[StringName] = []
	if active_seat < 0:
		return actions
	var seat := seats[active_seat]
	if phase == &"insurance":
		actions.append(&"decline_insurance")
		if seat.balance >= _insurance_cost(seat):
			actions.append(&"insurance")
		return actions
	if phase != &"players":
		return actions
	var hand := seat.hands[active_hand]
	if hand.status != &"playing" or hand.cards.size() < 2:
		return actions
	actions.assign([&"hit", &"stand"])
	if hand.cards.size() == 2:
		if seat.balance >= hand.wager:
			actions.append(&"double")
			if hand.pair_value() > 0 and seat.hands.size() < MAX_HANDS:
				actions.append(&"split")
		if not hand.from_split:
			actions.append(&"surrender")
	return actions


func act(action: StringName) -> bool:
	if active_seat < 0 or not seats[active_seat].is_human or action not in legal_actions():
		return false
	_apply_action(action)
	return true


func step() -> void:
	match phase:
		&"dealing":
			_deal_initial()
		&"insurance", &"players":
			var hand := seats[active_seat].hands[active_hand]
			if phase == &"players" and hand.cards.size() == 1:
				_give_card(hand)
				message = "%s recibe carta en su mano dividida." % seats[active_seat].label()
				_choose_next_hand()
			elif not seats[active_seat].is_human:
				var action := Strategy.choose(hand.total(), hand.soft(), hand.pair_value(),
					Hand.card_value(_dealer.cards[0]), legal_actions())
				_apply_action(action)
		&"dealer":
			_dealer_turn()


func _deal_initial() -> void:
	if _dealt == _deal_order.size() * 2:
		for seat in seats:
			if not seat.hands.is_empty() and seat.hands[0].natural():
				seat.hands[0].status = &"blackjack"
		if Hand.card_value(_dealer.cards[0]) == 11:
			phase = &"insurance"
			active_seat = 0
			active_hand = 0
			message = "El crupier muestra un as y ofrece seguro."
			_next_insurance_seat()
		else:
			_after_peek()
		return
	var recipient := _deal_order[_dealt % _deal_order.size()]
	_dealt += 1
	if recipient < 0:
		_deal_to(_dealer, -1, 0)
		message = "El crupier recibe su carta visible." if _dealer.cards.size() == 1 else "El crupier recibe la carta tapada."
	else:
		_deal_to(seats[recipient].hands[0], recipient, 0)
		message = "%s recibe una carta." % seats[recipient].label()


func _after_peek() -> void:
	if _dealer.natural():
		_begin_dealer()
		return
	phase = &"players"
	active_seat = 0
	active_hand = 0
	_choose_next_hand()


@warning_ignore("integer_division")
func _insurance_cost(seat: Seat) -> int:
	return seat.hands[0].wager / 2


func _next_insurance_seat() -> void:
	while active_seat < seats.size():
		var seat := seats[active_seat]
		if not seat.hands.is_empty() and seat.balance >= _insurance_cost(seat):
			return
		active_seat += 1
	_after_peek()


func _choose_next_hand() -> void:
	while active_seat < seats.size():
		var seat := seats[active_seat]
		while active_hand < seat.hands.size():
			if seat.hands[active_hand].status == &"playing":
				return
			active_hand += 1
		active_seat += 1
		active_hand = 0
	_begin_dealer()


func _apply_action(action: StringName) -> void:
	var seat := seats[active_seat]
	var hand := seat.hands[active_hand]
	decision_taken.emit(active_seat, active_hand, action)
	if phase == &"insurance":
		if action == &"insurance":
			seat.insurance = _insurance_cost(seat)
			seat.commit(seat.insurance)
			var premium := "1 moneda" if seat.insurance == 1 else "%d monedas" % seat.insurance
			message = "%s toma el seguro por %s." % [seat.label(), premium]
		else:
			message = "%s rechaza el seguro." % seat.label()
		active_seat += 1
		_next_insurance_seat()
		return
	match action:
		&"hit":
			_give_card(hand)
			message = "%s pide carta." % seat.label()
			if hand.status == &"bust":
				message = "%s se pasa con %d." % [seat.label(), hand.total()]
		&"stand":
			hand.status = &"stood"
			message = "%s se planta con %d." % [seat.label(), hand.total()]
		&"double":
			seat.commit(hand.wager)
			hand.wager *= 2
			_give_card(hand)
			if hand.status == &"playing":
				hand.status = &"stood"
			message = "%s dobla y recibe su última carta." % seat.label()
		&"split":
			var second := Hand.new(hand.wager)
			second.cards.append(hand.cards.pop_back())
			second.from_split = true
			hand.from_split = true
			hand.split_aces = Hand.card_value(hand.cards[0]) == 11
			second.split_aces = hand.split_aces
			seat.hands.insert(active_hand + 1, second)
			seat.commit(hand.wager)
			message = "%s divide su pareja." % seat.label()
		&"surrender":
			hand.status = &"surrendered"
			message = "%s se rinde y recuperará media apuesta." % seat.label()
	_choose_next_hand()


func _give_card(hand: Hand) -> void:
	_deal_to(hand, active_seat, active_hand)
	var points := hand.total()
	if points > 21:
		hand.status = &"bust"
	elif points == 21 or hand.split_aces:
		hand.status = &"stood"


func _begin_dealer() -> void:
	phase = &"dealer"
	active_seat = -1
	active_hand = -1


func _dealer_turn() -> void:
	if not dealer_revealed:
		dealer_revealed = true
		message = "El crupier revela su carta tapada."
		return
	if _dealer.total() < 17 and _dealer_needs_total():
		_deal_to(_dealer, -1, 0)
		message = "El crupier pide carta y suma %d." % _dealer.total()
		return
	_settle()


func _dealer_needs_total() -> bool:
	for seat in seats:
		for hand in seat.hands:
			if hand.status == &"stood":
				return true
	return false


func _settle() -> void:
	phase = &"results"
	var dealer_total := _dealer.total()
	var dealer_blackjack := _dealer.natural()
	for seat in seats:
		seat.insurance_payout = seat.insurance * 3 if dealer_blackjack else 0
		var payout := seat.insurance_payout
		for hand in seat.hands:
			_score(hand, dealer_total, dealer_blackjack)
			payout += hand.payout
		seat.collect(payout)
	message = "El crupier tiene blackjack." if dealer_blackjack else "El crupier termina con %d." % dealer_total


@warning_ignore("integer_division")
func _score(hand: Hand, dealer_total: int, dealer_blackjack: bool) -> void:
	if hand.status == &"surrendered":
		hand.outcome = &"surrendered"
		hand.payout = hand.wager / 2
	elif hand.status == &"bust" or (dealer_blackjack and not hand.natural()):
		hand.outcome = &"lose"
	elif hand.natural() and not dealer_blackjack:
		hand.outcome = &"blackjack"
		hand.payout = hand.wager * 5 / 2
	elif dealer_total > 21 or hand.total() > dealer_total:
		hand.outcome = &"win"
		hand.payout = hand.wager * 2
	elif hand.total() == dealer_total:
		hand.outcome = &"push"
		hand.payout = hand.wager
	else:
		hand.outcome = &"lose"
