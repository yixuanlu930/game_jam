extends "res://ui/casino/casino_table.gd"

const Round = preload("res://game/dice_round.gd")
const LINE_NAMES := ["Pase", "No pase"]
const RULES_TEXT := """Lanza dos dados y suma sus caras. En la primera tirada, Pase gana con 7 u 11 y pierde con 2, 3 o 12. No pase gana con 2 o 3, pierde con 7 u 11 y devuelve tu apuesta con 12.

Si sale 4, 5, 6, 8, 9 o 10, ese número se convierte en el punto. Sigue lanzando con la misma apuesta. Pase gana si repites el punto antes del 7. No pase gana si el 7 sale primero. Los demás números mantienen la ronda abierta.

Una victoria en la línea devuelve el doble de lo apostado, incluida tu apuesta. Puedes volver a la sala cuando la línea se resuelva.

Campo es opcional y dura una sola tirada. Con 3, 4, 9, 10 u 11 cobras el doble de lo apostado. Con 2 o 12 cobras el triple. Con 5, 6, 7 u 8 pierdes Campo."""

var round: Round
var _chosen_line := Round.Line.PASS
var _line_index := 0
var _field_index := -1
var _exit_allowed := true


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	round = Round.new(wallet)
	%Pass.pressed.connect(_select_line.bind(Round.Line.PASS))
	%DontPass.pressed.connect(_select_line.bind(Round.Line.DONT_PASS))
	%LineDown.pressed.connect(_change_wager.bind(false, -1))
	%LineUp.pressed.connect(_change_wager.bind(false, 1))
	%FieldDown.pressed.connect(_change_wager.bind(true, -1))
	%FieldUp.pressed.connect(_change_wager.bind(true, 1))
	%Roll.pressed.connect(_launch)
	%Tray.impact.connect(_on_impact)
	%Tray.settled.connect(_landed)
	%RulesDialog.dialog_text = RULES_TEXT
	%Rules.pressed.connect(_open_rules)
	wallet.balance_changed.connect(_refresh)
	_refresh(wallet.balance)
	if not %Roll.disabled:
		%Roll.grab_focus()


func try_leave() -> bool:
	return round.can_leave()


func _open_rules() -> void:
	%RulesDialog.popup_centered(Vector2i(560, 420))


func _select_line(choice: Round.Line) -> void:
	if round.can_leave():
		_chosen_line = choice
		_refresh(wallet.balance)


func _field_amount(index: int) -> int:
	return 0 if index < 0 else Round.BETS[index]


func _can_adjust(field: bool, step: int) -> bool:
	if round.rolling or (not field and round.point != 0):
		return false
	var next := (_field_index if field else _line_index) + step
	if next < (-1 if field else 0) or next >= Round.BETS.size():
		return false
	if step < 0:
		return true
	var line_bet := Round.BETS[_line_index if field else next]
	var field_bet := _field_amount(next if field else _field_index)
	return round.can_roll(_chosen_line, line_bet, field_bet)


func _change_wager(field: bool, step: int) -> void:
	if not _can_adjust(field, step):
		return
	if field:
		_field_index += step
	else:
		_line_index += step
	_refresh(wallet.balance)


func _launch() -> void:
	if round.start_roll(_chosen_line, Round.BETS[_line_index], _field_amount(_field_index)):
		_refresh(wallet.balance)
		%Tray.launch(round.dice)


func _on_impact(strength: float) -> void:
	%DiceSound.pitch_scale = lerpf(0.92, 1.14, strength)
	%DiceSound.volume_db = lerpf(-15.0, -6.0, strength)
	%DiceSound.play()


func _landed() -> void:
	if not round.rolling:
		return
	_field_index = -1
	round.finish_roll()
	if round.last_line_result == &"win" or round.last_field_paid > 0:
		%WinSound.play()
	_refresh(wallet.balance)
	if %RulesDialog.visible:
		return
	if not %Roll.disabled:
		%Roll.grab_focus()
	elif not %LineDown.disabled:
		%LineDown.grab_focus()


func _refresh(balance: int) -> void:
	var line_bet := Round.BETS[_line_index]
	var field_bet := _field_amount(_field_index)
	var can_leave := round.can_leave()
	%Pass.set_pressed_no_signal(_chosen_line == Round.Line.PASS)
	%DontPass.set_pressed_no_signal(_chosen_line == Round.Line.DONT_PASS)
	%Pass.disabled = not can_leave
	%DontPass.disabled = not can_leave
	%LineDown.disabled = not _can_adjust(false, -1)
	%LineUp.disabled = not _can_adjust(false, 1)
	%FieldDown.disabled = not _can_adjust(true, -1)
	%FieldUp.disabled = not _can_adjust(true, 1)
	%LineValue.text = _coins(line_bet)
	%FieldValue.text = _coins(field_bet)
	%Roll.disabled = not round.can_roll(_chosen_line, line_bet, field_bet)
	%Point.text = str(round.point) if round.point else "—"
	%LastRoll.text = "—"
	if not round.rolling and round.last_line_result != &"":
		%LastRoll.text = "%d + %d = %d" % [round.dice.x, round.dice.y, round.dice.x + round.dice.y]
	%Status.text = _status()
	%Guide.text = _guide(balance)
	%Receipt.text = _receipt()
	if _exit_allowed != can_leave:
		_exit_allowed = can_leave
		exit_availability_changed.emit(can_leave)


func _status() -> String:
	if round.rolling:
		return "Los dados están rodando"
	match round.last_line_result:
		&"point":
			return "Punto establecido · %d" % round.point
		&"continues":
			return "Sigue el punto %d" % round.point
		&"win":
			return "Has ganado en %s" % LINE_NAMES[round.line]
		&"lose":
			return "Has perdido en %s" % LINE_NAMES[round.line]
		&"push":
			return "Empate en No pase"
		_:
			return "Tirada de salida"


func _coins(amount: int) -> String:
	return "1 moneda" if amount == 1 else "%d monedas" % amount


func _guide(balance: int) -> String:
	if round.point != 0:
		if round.line == Round.Line.PASS:
			return "Pase gana si repites el %d antes de que salga un 7." % round.point
		return "No pase gana si sale un 7 antes de repetir el %d." % round.point
	if not round.rolling and %Roll.disabled:
		if balance == 0:
			return "Necesitas al menos una moneda para abrir la ronda."
		return "Reduce la apuesta para abrir la ronda con tu saldo."
	if _chosen_line == Round.Line.PASS:
		return "Pase gana con 7 u 11 y pierde con 2, 3 o 12. Otro total fija el punto."
	return "No pase gana con 2 o 3, empata con 12 y pierde con 7 u 11. Otro total fija el punto."


func _receipt() -> String:
	if round.line_stake == 0:
		return "Las fichas se colocan al lanzar."
	var line_name: String = LINE_NAMES[round.line]
	var line_text := "%s · %d en juego" % [line_name, round.line_stake]
	if not round.rolling and round.point == 0:
		var payment := "Devuelto" if round.last_line_result == &"push" else "Cobrado"
		line_text = "%s · Apostado %d · %s %d" % [line_name, round.line_stake, payment, round.last_line_paid]
	var field_text := "Campo · Sin apuesta"
	if round.field_stake > 0:
		if round.rolling:
			field_text = "Campo · %d en juego" % round.field_stake
		else:
			field_text = "Campo · Apostado %d · Cobrado %d" % [round.field_stake, round.last_field_paid]
	return line_text + "\n" + field_text
