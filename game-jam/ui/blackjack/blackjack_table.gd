extends "res://ui/casino/casino_table.gd"

const Round = preload("res://game/blackjack_round.gd")
const SeatPanel = preload("res://ui/blackjack/seat_panel.tscn")
const SeatView = preload("res://ui/blackjack/seat_panel.gd")
const Delivery = preload("res://ui/blackjack/card_delivery.gd")
const PORTRAITS: Array[Texture2D] = [
	preload("res://art/player.png"),
	preload("res://art/casino/portraits/j1.png"),
	preload("res://art/casino/portraits/j3.png"),
	preload("res://art/casino/portraits/j6.png"),
]
const REPLIES := {
	&"hit": "Carta, por favor.", &"stand": "Me planto.", &"double": "Doblo la apuesta.",
	&"split": "Separo la pareja.", &"surrender": "Me rindo.",
	&"insurance": "Tomo el seguro.", &"decline_insurance": "Paso del seguro.",
}
const NO_DELIVERY := -2
const DEAL_BEAT := 0.65
const NPC_THINK_TIME := 1.5
const REPLY_TIME := 1.45

var model: Round
var _seat_views: Array[SeatView] = []
var _exit_allowed := true
var _flight := Delivery.new()
var _delivery_seat := NO_DELIVERY
var _delivery_hand := -1
var _delivery_card := -1
var _speaker := -1
var _speaking_hand := -1
var _reply := ""
var _asked := ""

@onready var _wager: SpinBox = %Wager
@onready var _timer: Timer = %StepTimer
@onready var _buttons: Dictionary[StringName, Button] = {
	&"hit": %Hit, &"stand": %Stand, &"double": %Double,
	&"split": %Split, &"surrender": %Surrender,
	&"decline_insurance": %DeclineInsurance, &"insurance": %Insurance,
}


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	model = Round.new(wallet)
	model.card_dealt.connect(_on_card_dealt)
	model.decision_taken.connect(_on_decision_taken)
	for seat in model.seats:
		var panel := SeatPanel.instantiate() as SeatView
		panel.name = "Seat%d" % seat.number
		%Seats.add_child(panel)
		_seat_views.append(panel)
	_flight.name = "CardInFlight"
	%Stage.add_child(_flight)
	for action in _buttons:
		_buttons[action].pressed.connect(_act.bind(action))
	%Deal.pressed.connect(_deal)
	%NextRound.pressed.connect(_next_round)
	_timer.timeout.connect(_on_step_timeout)
	_present()


func try_leave() -> bool:
	return model != null and model.can_leave()


func _deal() -> void:
	_wager.apply()
	if model.start_round(roundi(_wager.value)):
		_present()


func _act(action: StringName) -> void:
	if not _showing_event() and model.act(action):
		_present()


func _next_round() -> void:
	model.reset_for_bets()
	_present()


func _on_card_dealt(seat_index: int, hand_index: int, card_index: int) -> void:
	_delivery_seat = seat_index
	_delivery_hand = hand_index
	_delivery_card = card_index


func _on_decision_taken(seat_index: int, hand_index: int, action: StringName) -> void:
	_speaker = seat_index
	_speaking_hand = hand_index
	_asked = _turn_question()
	_reply = REPLIES[action]


func _showing_event() -> bool:
	return _speaker >= 0 or _delivery_seat != NO_DELIVERY


func _on_step_timeout() -> void:
	var finished_event := _showing_event()
	_speaker = -1
	_delivery_seat = NO_DELIVERY
	# Antes de resolver una decisión, el crupier debe hacer la pregunta al asiento.
	if finished_event and not model.legal_actions().is_empty():
		_present()
	elif not model.can_leave() and not model.waiting_for_human():
		model.step()
		_present()


func _present() -> void:
	var addressed := model.active_seat
	if _delivery_seat != NO_DELIVERY:
		addressed = _delivery_seat
	if _speaker >= 0:
		addressed = _speaker
	%Stage.set_addressee(addressed)
	_present_dealer()
	for i in model.seats.size():
		var active := model.active_hand if i == model.active_seat and not _showing_event() else -1
		var focused := _delivery_hand if i == _delivery_seat else -1
		if i == _speaker:
			active = _speaking_hand
		_seat_views[i].present(model.seats[i], active, model.phase, PORTRAITS[i], focused)
		_seat_views[i].set_reply(_reply if i == _speaker else "")
	if _delivery_seat != NO_DELIVERY:
		var target: Control
		if _delivery_seat < 0:
			target = %DealerFan.get_card_face(_delivery_card)
		else:
			target = _seat_views[_delivery_seat].get_deal_target(_delivery_hand, _delivery_card)
		_flight.deliver(%Shoe, target)
	_present_controls()
	if _speaker >= 0:
		_timer.start(REPLY_TIME)
	elif _delivery_seat != NO_DELIVERY:
		_timer.start(DEAL_BEAT)
	elif model.can_leave() or model.waiting_for_human():
		_timer.stop()
	elif not model.legal_actions().is_empty():
		_timer.start(NPC_THINK_TIME)
	else:
		_timer.start(DEAL_BEAT)
	if _exit_allowed != model.can_leave():
		_exit_allowed = model.can_leave()
		exit_availability_changed.emit(_exit_allowed)


func _turn_question() -> String:
	var seat := model.seats[model.active_seat]
	if model.phase == &"insurance":
		return "%s, ¿quieres seguro?" % seat.label()
	if seat.hands.size() > 1:
		return "%s, ¿qué haces en la mano %d?" % [seat.label(), model.active_hand + 1]
	return "%s, tienes %d. ¿Qué haces?" % [seat.label(), seat.hands[model.active_hand].total()]


func _dealer_words() -> String:
	if _speaker >= 0:
		return _asked
	if _delivery_seat >= 0:
		var seat := model.seats[_delivery_seat]
		if model.phase == &"dealing":
			return "%s, tu %s carta." % [seat.label(), "primera" if _delivery_card == 0 else "segunda"]
		return "%s, una carta para tu mano %d." % [seat.label(), _delivery_hand + 1]
	if _delivery_seat == -1:
		if model.phase == &"dealing":
			return "Esta carta queda tapada." if _delivery_card == 1 else "Esta es mi carta visible."
		return "Pido otra carta."
	if not model.legal_actions().is_empty():
		return _turn_question()
	match model.phase:
		&"betting":
			return "¿Cuánto quieres apostar?" if wallet.balance >= 2 else "La apuesta mínima es de 2 monedas."
		&"dealing":
			return "Apuestas cerradas. Voy a repartir."
		&"players":
			return "Voy a repartir a la mano separada."
		&"dealer":
			return "Ahora juego yo." if not model.dealer_revealed else "Revelo mi carta tapada."
		&"results":
			return "Tengo blackjack." if model.dealer_cards.size() == 2 and _dealer_total() == 21 else "Termino con %d puntos." % _dealer_total()
	return ""


func _dealer_total() -> int:
	var visible_hand := Round.Hand.new()
	for card in model.dealer_cards:
		if card >= 0:
			visible_hand.cards.append(card)
	return visible_hand.total()


func _present_dealer() -> void:
	var public_cards := model.dealer_cards
	%DealerFan.present(public_cards, "dealer")
	%DealerSpeech.text = _dealer_words()
	if public_cards.is_empty():
		%DealerScore.text = ""
	elif model.dealer_revealed:
		%DealerScore.text = "%d puntos" % _dealer_total()
	else:
		%DealerScore.text = "A la vista · %d" % _dealer_total()


func _present_controls() -> void:
	var phase := model.phase
	var waiting := model.waiting_for_human() and not _showing_event()
	var allowed := model.legal_actions()
	%BetControls.visible = phase == &"betting"
	%PlayControls.visible = waiting and phase == &"players"
	%InsuranceControls.visible = waiting and phase == &"insurance"
	%NextRound.visible = phase == &"results"
	for action in _buttons:
		_buttons[action].disabled = not waiting or action not in allowed
	%Event.text = model.message
	var preferred: Button
	if _speaker >= 0:
		%Status.text = "Responde el jugador %d" % model.seats[_speaker].number
	elif phase == &"betting":
		%Status.text = "Apuesta inicial"
		_wager.max_value = maxi(2, wallet.balance - wallet.balance % 2)
		_wager.editable = wallet.balance >= 2
		%Deal.disabled = not _wager.editable
		%Event.text = "Apuesta par desde 2 · Blackjack paga 3 a 2 · La banca se planta en 17 suave." if _wager.editable else "Necesitas al menos 2 monedas para jugar."
		if _wager.editable:
			preferred = %Deal
	elif phase == &"dealing" or _delivery_seat != NO_DELIVERY:
		%Status.text = "Reparto inicial" if phase == &"dealing" else "Repartiendo"
	elif phase == &"insurance" or phase == &"players":
		var seat := model.seats[model.active_seat]
		var turn := "Tu turno" if seat.is_human else "Turno del jugador %d" % seat.number
		if seat.hands.size() > 1:
			turn += " · Mano %d" % (model.active_hand + 1)
		%Status.text = turn
		if phase == &"insurance":
			%Insurance.text = "Seguro · %d" % floori(seat.hands[0].wager / 2.0)
		if waiting:
			%Event.text = "Elige si aseguras tu apuesta." if phase == &"insurance" else "Elige cómo jugar esta mano."
			preferred = %DeclineInsurance if phase == &"insurance" else %Hit
		elif not allowed.is_empty():
			%Event.text = "%s decide su jugada." % seat.label()
	elif phase == &"dealer":
		%Status.text = "Turno del crupier"
	elif phase == &"results":
		%Status.text = "Resultados"
		%Event.text = "Puedes jugar otra ronda o volver a la sala."
		preferred = %NextRound
	if preferred != null:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not focused.is_visible_in_tree() or (focused is Button and focused.disabled):
			preferred.grab_focus()
