extends "res://ui/casino/casino_table.gd"

const Round = preload("res://game/poker_round.gd")
const Hand = preload("res://game/poker_hand.gd")
const Strategy = preload("res://game/poker_strategy.gd")
const PayoutSequence = preload("res://ui/poker/poker_payout_sequence.gd")
const GUIDE := preload("res://ui/poker/poker_guide.tscn")
const STREETS := {
	&"idle": "Texas Hold’em", &"preflop": "Preflop", &"flop": "Flop",
	&"turn": "Turn", &"river": "River", &"results": "Fin de la mano",
}
const ACTION_READ_TIME := 2.4
const NPC_DELAY := 1.2
const STREET_DELAY := 1.15
const PRIVATE_CARD_TIME := 0.30
const COMMUNITY_CARD_TIME := 0.40

var model: Round
var _payouts: PayoutSequence
var _strategy_rng := RandomNumberGenerator.new()
var _guide := GUIDE.instantiate()
var _results := AcceptDialog.new()
var _details := RichTextLabel.new()
var _exit_allowed := true
var _private_dealt := 0
var _board_dealt := 0
var _speaker := -1

@onready var _seat_views: Array[Control] = [%Seat0, %Seat1, %Seat2, %Seat3, %Seat4]
@onready var _amount: SpinBox = %RaiseTo
@onready var _timer: Timer = %StepTimer


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	model = Round.new(wallet)
	_payouts = PayoutSequence.new(model)
	add_child(_guide)
	_results.title = "Resultado de la mano"
	_results.ok_button_text = "Volver a la mesa"
	_results.exclusive = true
	_results.min_size = Vector2i(420, 300)
	_details.bbcode_enabled = true
	_details.selection_enabled = true
	_results.add_child(_details)
	add_child(_results)
	_guide.visibility_changed.connect(_pause_for_guide)
	%Rules.pressed.connect(_guide.open_guide)
	%Results.pressed.connect(_show_results)
	%NextHand.pressed.connect(_deal)
	%Fold.pressed.connect(_human_action.bind(&"fold"))
	%CheckCall.pressed.connect(_check_call)
	%Raise.pressed.connect(_raise)
	%AllIn.pressed.connect(_all_in)
	_timer.timeout.connect(_advance)
	%Delivery.arrived.connect(_on_card_arrived)
	%Payout.progress_changed.connect(_on_payout_progress)
	%Payout.landed.connect(_on_payout_landed)
	_present()
	if model.can_start():
		%NextHand.grab_focus()


func try_leave() -> bool:
	return model.can_leave() and not _payouts.is_pending()


func _deal() -> void:
	if not try_leave() or _speaker >= 0 or _guide.visible or _results.visible:
		return
	if model.start_hand():
		_private_dealt = 0
		_board_dealt = 0
		_payouts.reset()
		%Pot.reset_total()
		_present()


func _is_dealing() -> bool:
	if model.phase == &"preflop":
		return _private_dealt < Round.HOLE_CARDS * model.seats.size()
	return _board_dealt < model.community.size()


func _on_card_arrived() -> void:
	if model.phase == &"preflop":
		_private_dealt += 1
	else:
		_board_dealt += 1
	_present()


func _human_action(action: StringName, target := 0) -> void:
	if model.active_seat == 0 and _speaker < 0 and not _is_dealing() and not _guide.visible:
		_take_action(action, target)


func _take_action(action: StringName, target: int) -> void:
	var acting_seat := model.active_seat
	if model.act(action, target):
		_speaker = acting_seat
		_present()


func _check_call() -> void:
	_human_action(&"call" if model.call_cost() > 0 else &"check")


func _raise() -> void:
	_amount.apply()
	_human_action(&"raise", roundi(_amount.value))


func _all_in() -> void:
	if model.active_seat != 0:
		return
	if model.call_cost() == model.seats[0].balance:
		_human_action(&"call")
	else:
		_human_action(&"raise", model.max_raise_to())


func _pause_for_guide() -> void:
	_timer.paused = _guide.visible
	%Delivery.set_paused(_guide.visible)
	%Pot.set_paused(_guide.visible)
	%Payout.set_paused(_guide.visible)


func _schedule_turn() -> void:
	_timer.stop()
	if _speaker >= 0:
		_timer.start(ACTION_READ_TIME)
	elif _is_dealing():
		if not %Delivery.flying:
			_send_next_card()
	elif _payouts.is_pending():
		if not %Payout.flying:
			var target := _seat_views[_payouts.recipient()].get_node("%Stack") as Control
			%Payout.play_to(target, _payouts.amount())
	elif not model.can_leave() and model.active_seat != 0:
		_timer.start(STREET_DELAY if model.active_seat < 0 else NPC_DELAY)


func _send_next_card() -> void:
	if model.phase == &"preflop":
		var recipient := model.receiving_seat(_private_dealt)
		@warning_ignore("integer_division")
		var card_index := _private_dealt / model.seats.size()
		%Delivery.play_to(_seat_views[recipient].deal_target(card_index), PRIVATE_CARD_TIME)
	else:
		%Delivery.play_to(%Board.deal_target(_board_dealt), COMMUNITY_CARD_TIME)


func _on_payout_progress(progress: float) -> void:
	var leaving := roundi(_payouts.amount() * progress)
	%Pot.set_total(_payouts.remaining_pot() - leaving)


func _on_payout_landed() -> void:
	_payouts.land()
	_present()


func _advance() -> void:
	if _is_dealing() or _guide.visible:
		return
	if _speaker >= 0:
		_speaker = -1
		_present()
		return
	if model.can_leave() or model.active_seat == 0:
		return
	if model.active_seat < 0:
		model.advance_street()
		_present()
	else:
		var seat := model.seats[model.active_seat]
		var decision := Strategy.choose(seat.cards, model.community, model.decision_context(), _strategy_rng)
		_take_action(decision.action, decision.amount)


func _present() -> void:
	var reveal := model.phase == &"results" and _speaker < 0
	var can_exit := try_leave()
	var finished := reveal and can_exit
	%Phase.text = STREETS[model.phase]
	%Pot.set_total(_payouts.remaining_pot())
	%Board.present(model.community.slice(0, _board_dealt))
	for i in _seat_views.size():
		_present_seat(i, reveal)
	if model.phase == &"results":
		balance_presented.emit(_payouts.visible_balance(0))
	%Results.visible = finished
	%NextHand.visible = can_exit and _speaker < 0
	%NextHand.disabled = not can_exit or not model.can_start()
	%NextHand.text = "Siguiente mano" if finished else "Repartir"
	%PlayControls.visible = not model.can_leave()
	_present_controls()
	_present_event()
	if can_exit != _exit_allowed:
		_exit_allowed = can_exit
		exit_availability_changed.emit(can_exit)
	if finished and model.can_start():
		%NextHand.grab_focus()
	_schedule_turn()


func _present_seat(index: int, reveal: bool) -> void:
	var seat := model.seats[index]
	var visible_cards: Array[int] = []
	var shown_at_end := reveal and model.showdown and not seat.folded
	var offset := posmod(index - model.small_blind_seat, model.seats.size())
	for card_index in seat.cards.size():
		if card_index * model.seats.size() + offset >= _private_dealt:
			break
		visible_cards.append(seat.cards[card_index] if index == 0 or shown_at_end else -1)
	var role := ""
	if model.phase != &"idle":
		if index == model.dealer:
			role = "Botón"
		elif index == model.small_blind_seat:
			role = "Ciega pequeña"
		elif index == model.big_blind_seat:
			role = "Ciega grande"
	var action := ""
	if seat.folded:
		action = "Se ha retirado"
	elif shown_at_end:
		action = Hand.describe(seat.score)
	var receiving := reveal and _payouts.is_pending() and _payouts.recipient() == index
	if receiving:
		var refund: bool = model.pot_results[_payouts.pot_index].refund
		action = ("Recupera %d" if refund else "Recibe %d") % _payouts.amount()
	elif reveal and not _payouts.is_pending() and seat.payout > seat.refund:
		action = ("%s · " % action if shown_at_end else "") + "Cobra %d" % (seat.payout - seat.refund)
	var view := _seat_views[index]
	var active := _speaker < 0 and not _is_dealing() and model.active_seat == index
	view.present(
		Round.SEAT_NAMES[index], _payouts.visible_balance(index), visible_cards, role, action,
		seat.stake, active, seat.folded, receiving)
	view.set_speech("" if reveal else seat.last_action, _speaker == index)


func _present_controls() -> void:
	var human_turn := _speaker < 0 and not _is_dealing() and model.active_seat == 0
	var legal: Array[StringName] = []
	if human_turn:
		legal = model.legal_actions()
	var cost := model.call_cost() if human_turn else 0
	var can_raise: bool = &"raise" in legal
	%Fold.disabled = &"fold" not in legal
	%CheckCall.disabled = &"call" not in legal and &"check" not in legal
	%CheckCall.text = "Igualar · %d" % cost if cost > 0 else "Pasar"
	%Raise.disabled = not can_raise
	_amount.editable = can_raise
	%AllIn.disabled = not can_raise and not (&"call" in legal and cost == model.seats[0].balance)
	if can_raise:
		_amount.max_value = model.max_raise_to()
		_amount.min_value = model.min_raise_to()
		_amount.value = _amount.min_value
		%Raise.text = "Subir a" if model.current_bet > 0 else "Apostar"
	else:
		%Raise.text = "Subir a"
	if human_turn:
		%CheckCall.grab_focus()


func _present_event() -> void:
	var turn := model.active_seat
	if _speaker >= 0:
		%Status.text = "Tu jugada" if _speaker == 0 else "Jugada de %s" % Round.SEAT_NAMES[_speaker]
		%Event.text = "«%s»" % model.seats[_speaker].last_action
	elif _is_dealing():
		if model.phase == &"preflop":
			%Status.text = "Reparto inicial"
			var lap := "Primera vuelta" if _private_dealt < model.seats.size() else "Segunda vuelta"
			%Event.text = "%s · %s" % [lap, Round.SEAT_NAMES[model.receiving_seat(_private_dealt)]]
		else:
			%Status.text = "Repartiendo las comunitarias"
			%Event.text = "Carta %d de 5" % (_board_dealt + 1)
	elif model.phase == &"idle":
		%Status.text = "Mesa de cinco"
		%Event.text = "Ciegas de 1 y 2 monedas. Pulsa Repartir." if model.can_start() else "Necesitas una moneda para jugar."
	elif _payouts.is_pending():
		var amount := _payouts.amount()
		var index := _payouts.recipient()
		%Status.text = _payouts.title(_payouts.pot_index)
		var quantity := "1 ficha" if amount == 1 else "%d fichas" % amount
		%Event.text = "Recibes %s." % quantity if index == 0 else "%s recibe %s." % [Round.SEAT_NAMES[index], quantity]
	elif model.phase == &"results":
		%Status.text = "Mano resuelta"
		%Event.text = _winner_text()
	elif turn == 0:
		%Status.text = "Tu turno"
		var hint := "Puedes pasar." if model.call_cost() == 0 else "Igualar cuesta %d." % model.call_cost()
		if model.community.size() >= 3:
			hint += " Tu mano · %s" % Hand.describe(Hand.score(model.seats[0].cards + model.community))
		%Event.text = model.message + "\n" + hint
	elif turn > 0:
		%Status.text = "Turno de %s" % Round.SEAT_NAMES[turn]
		%Event.text = model.message
	else:
		%Status.text = "Apuestas cerradas"
		%Event.text = model.message


func _winner_text() -> String:
	for pot: Dictionary in model.pot_results:
		if pot.refund:
			continue
		var names := _winner_names(pot.winners)
		var prize := "Bote principal · %d" % pot.amount
		if pot.winners.size() > 1:
			return "%s\nLo comparten %s." % [prize, names]
		var winner: int = pot.winners[0]
		if model.showdown:
			return "%s · %s\n%s" % [names, Hand.describe(model.seats[winner].score), prize]
		return "%s · %s\nLos demás se han retirado." % [names, prize]
	return model.message


func _winner_names(indices: Array) -> String:
	var names := PackedStringArray()
	for index: int in indices:
		names.append(Round.SEAT_NAMES[index])
	return ", ".join(names)


func _show_results() -> void:
	if model.phase != &"results" or _payouts.is_pending():
		return
	var lines := PackedStringArray(["[b]Reparto del bote[/b]"])
	for index in model.pot_results.size():
		var pot := model.pot_results[index]
		var payees := PackedStringArray()
		for seat_index: int in pot.winners:
			payees.append("%s (%d)" % [Round.SEAT_NAMES[seat_index], pot.shares[seat_index]])
		lines.append("%s · %d → %s" % [_payouts.title(index), pot.amount, ", ".join(payees)])
	lines.append("\n[b]Aportado y cobrado por asiento[/b]")
	for i in model.seats.size():
		var seat := model.seats[i]
		var line := "%s · Aportó %d · Cobró %d" % [Round.SEAT_NAMES[i], seat.stake, seat.payout]
		if seat.refund > 0:
			line += " (incluye %d sin igualar)" % seat.refund
		lines.append(line)
		if model.showdown and not seat.folded:
			lines.append("    %s · %s" % [Hand.describe(seat.score), Hand.describe_five(seat.score)])
	_details.text = "\n".join(lines)
	_details.scroll_to_line(0)
	_results.popup_centered_clamped(Vector2i(565, 410))
