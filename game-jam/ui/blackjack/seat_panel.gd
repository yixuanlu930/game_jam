extends PanelContainer

const Round = preload("res://game/blackjack_round.gd")
const Face = preload("res://ui/blackjack/card_face.gd")
const Fan = preload("res://ui/blackjack/card_fan.gd")
const STATES := {&"blackjack": "Blackjack", &"bust": "Se pasa", &"surrendered": "Se rinde", &"stood": "Plantado"}
const OUTCOMES := {&"blackjack": "Blackjack", &"win": "Gana", &"lose": "Pierde", &"push": "Empata", &"surrendered": "Se rinde"}
const GOLD := Color("#ffda92")

var _seat: Round.Seat
var _phase: StringName
var _shown_hand := 0

@onready var _fan: Fan = %Fan
@onready var _tabs: HBoxContainer = %HandTabs
@onready var _idle_frame: StyleBoxFlat = get_theme_stylebox("panel")
@onready var _turn_frame: StyleBoxFlat = _idle_frame.duplicate()


func _ready() -> void:
	_turn_frame.border_color = GOLD
	_turn_frame.bg_color = Color("#193e30")
	_turn_frame.set_border_width_all(2)
	var template: Button = _tabs.get_child(0)
	# Duplicar antes de conectar para que cada botón seleccione solo su mano.
	for index in range(1, Round.MAX_HANDS):
		_tabs.add_child(template.duplicate())
	for index in _tabs.get_child_count():
		var button: Button = _tabs.get_child(index)
		button.text = "M%d" % (index + 1)
		button.accessibility_name = "Ver mano %d" % (index + 1)
		button.pressed.connect(_show_hand.bind(index))


func present(seat: Round.Seat, active_hand: int, phase: StringName, portrait: Texture2D, focused_hand := -1) -> void:
	_seat = seat
	_phase = phase
	%Portrait.texture = portrait
	%Identity.text = seat.label()
	%Role.text = "Tú" if seat.is_human else "NPC"
	if active_hand >= 0:
		%Role.text = "Tu turno" if seat.is_human else "En turno"
	%Role.modulate = GOLD if active_hand >= 0 else Color.WHITE
	add_theme_stylebox_override("panel", _turn_frame if active_hand >= 0 else _idle_frame)

	var amount := "Apostado %d" % seat.stake
	if phase == &"results":
		amount += " · Cobrado %d" % seat.payout
	if seat.insurance > 0:
		amount += " · Seguro %d" % seat.insurance
		if phase == &"results":
			amount += "/%d" % seat.insurance_payout
	%Amount.text = amount
	var detail := "%s · Saldo %d\n%s" % [seat.label(), seat.balance, amount]
	if seat.insurance > 0 and phase == &"results":
		detail += "\nSeguro · %d apostado, %d cobrado" % [seat.insurance, seat.insurance_payout]
	_tabs.visible = seat.hands.size() > 1
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.visible = i < seat.hands.size()
		if button.visible:
			button.tooltip_text = _hand_description(seat.hands[i], i)
			detail += "\n" + button.tooltip_text
			button.disabled = phase != &"results"
			button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	tooltip_text = detail
	accessibility_name = detail
	var index := _shown_hand
	if focused_hand >= 0:
		index = focused_hand
	elif active_hand >= 0:
		index = active_hand
	_show_hand(clampi(index, 0, maxi(0, seat.hands.size() - 1)))


func _show_hand(index: int) -> void:
	_shown_hand = index
	var cards: Array[int] = []
	if _seat.hands.is_empty():
		%HandStatus.text = "Sin saldo" if _seat.balance < 2 else ""
	else:
		var hand := _seat.hands[index]
		cards = hand.cards
		%HandStatus.text = _hand_score(hand)
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.set_pressed_no_signal(i == index)
		# Al jugar, las pestañas indican la mano del turno. En resultados se pueden explorar.
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("pressed" if i == index else "normal"))
		button.add_theme_color_override("font_disabled_color", Color("#233427") if i == index else Color("#c6ccbb"))
	_fan.present(cards, "seat%d-hand%d" % [_seat.number, index])


func _hand_score(hand: Round.Hand) -> String:
	if hand.cards.is_empty():
		return ""
	var state: String = OUTCOMES.get(hand.outcome, "") if _phase == &"results" else STATES.get(hand.status, "")
	if state:
		return "%d · %s" % [hand.total(), state]
	return "%d suave" % hand.total() if hand.soft() else "%d puntos" % hand.total()


func _hand_description(hand: Round.Hand, index: int) -> String:
	var cards: PackedStringArray = []
	for card in hand.cards:
		cards.append("%s de %s" % [Face.RANKS[card % 13], Face.SUITS[floori(card / 13.0)]])
	var details := "Mano %d · %s\n%s\nApostado %d" % [index + 1, _hand_score(hand), ", ".join(cards), hand.wager]
	if _phase == &"results":
		details += " · Cobrado %d" % hand.payout
	return details


func get_deal_target(hand_index: int, card_index: int) -> Control:
	if _seat == null or hand_index < 0 or hand_index >= _seat.hands.size():
		return null
	if hand_index != _shown_hand:
		_show_hand(hand_index)
	return _fan.get_card_face(card_index)


func set_reply(words: String) -> void:
	%Reply.text = words
	%Reply.visible = not words.is_empty()
	%Amount.visible = words.is_empty()
