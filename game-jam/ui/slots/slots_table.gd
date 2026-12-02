extends "res://ui/casino/casino_table.gd"

const Round = preload("res://game/slots_round.gd")
const Reel = preload("res://ui/slots/slot_reel.gd")
const PayRow = preload("res://ui/slots/paytable_row.gd")
const PAY_ROW := preload("res://ui/slots/paytable_row.tscn")
const LINE_BUTTON := preload("res://ui/slots/payline_button.tscn")

var round: Round
var _bet_index := 0
var _stopped: Array[int] = []
var _pay_rows: Dictionary[int, PayRow] = {}
var _selected_win := 0
var _preview_line := -1

@onready var _reels: Array[Reel] = [%Reel1, %Reel2, %Reel3, %Reel4, %Reel5]


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	round = Round.new(wallet)
	for i in _reels.size():
		_reels[i].configure(Round.strip_for(i), round.stops[i])
		_reels[i].stopped.connect(_on_reel_stopped.bind(i))
	_fill_guide()
	%ShowPayouts.pressed.connect(_show_guide.bind(false))
	%ShowLines.pressed.connect(_show_guide.bind(true))
	%PrevWin.pressed.connect(_browse_win.bind(-1))
	%NextWin.pressed.connect(_browse_win.bind(1))
	%BetDown.pressed.connect(_change_bet.bind(-1))
	%BetUp.pressed.connect(_change_bet.bind(1))
	%Spin.pressed.connect(_spin)
	%LeverButton.pressed.connect(_spin)
	wallet.balance_changed.connect(_refresh)
	_show_guide(false)
	if not %Spin.disabled:
		%Spin.grab_focus()


func try_leave() -> bool:
	return not round.spinning


func _fill_guide() -> void:
	var symbols := range(Round.SYMBOL_NAMES.size())
	symbols.sort_custom(func(a: int, b: int) -> bool: return Round.PAYOUTS[a][-1] > Round.PAYOUTS[b][-1])
	for symbol: int in symbols:
		var row := PAY_ROW.instantiate() as PayRow
		%Paytable.add_child(row)
		row.configure(symbol)
		_pay_rows[symbol] = row
	for i in Round.PAYLINES.size():
		var button := LINE_BUTTON.instantiate() as Button
		%LineList.add_child(button)
		button.get_node("%Diagram").show_line(i)
		button.get_node("%Caption").text = "Línea %d" % (i + 1)
		button.tooltip_text = "Ver línea %d · %s" % [i + 1, Round.LINE_NAMES[i]]
		button.accessibility_name = button.tooltip_text
		button.pressed.connect(_preview.bind(i))


func _show_guide(lines: bool) -> void:
	%ShowPayouts.set_pressed_no_signal(not lines)
	%ShowLines.set_pressed_no_signal(lines)
	%PayoutView.visible = not lines
	%LinesView.visible = lines
	_preview_line = -1
	_refresh(wallet.balance)


func _preview(line_index: int) -> void:
	if round.spinning:
		return
	_preview_line = -1 if _preview_line == line_index else line_index
	_refresh(wallet.balance)


func _browse_win(direction: int) -> void:
	if round.spinning or round.wins.size() < 2:
		return
	_preview_line = -1
	_selected_win = posmod(_selected_win + direction, round.wins.size())
	_refresh(wallet.balance)


func _change_bet(direction: int) -> void:
	var next := _bet_index + direction
	if round.spinning or next < 0 or next >= Round.BETS.size():
		return
	if direction > 0 and Round.BETS[next] > wallet.balance:
		return
	_bet_index = next
	_refresh(wallet.balance)


func _spin() -> void:
	if not round.start_spin(Round.BETS[_bet_index]):
		return
	_preview_line = -1
	_selected_win = 0
	_stopped.clear()
	%Cabinet.set_winner(false)
	%Cabinet.set_spinning(true)
	exit_availability_changed.emit(false)
	%Clack.pitch_scale = 0.75
	%Clack.play()
	for i in _reels.size():
		_reels[i].spin_to(round.stops[i], 1.15 + 0.32 * i, 1 + floori(i / 2.0))


func _on_reel_stopped(index: int) -> void:
	if not round.spinning or index in _stopped:
		return
	_stopped.append(index)
	%Clack.pitch_scale = 0.84 + index * 0.09
	%Clack.play()
	if _stopped.size() < _reels.size():
		return
	var paid := round.settle()
	%Cabinet.set_spinning(false)
	%Cabinet.set_winner(paid > 0)
	if paid > 0:
		%WinChime.play()
	_refresh(wallet.balance)
	exit_availability_changed.emit(true)
	if not %Spin.disabled:
		%Spin.grab_focus()
	elif not %BetDown.disabled:
		%BetDown.grab_focus()


func _refresh(balance: int) -> void:
	var bet := Round.BETS[_bet_index]
	var can_spin := not round.spinning and bet <= balance
	%Spin.disabled = not can_spin
	%LeverButton.disabled = not can_spin
	%BetDown.disabled = round.spinning or _bet_index == 0 or balance == 0
	%BetUp.disabled = round.spinning or _bet_index + 1 == Round.BETS.size() or Round.BETS[_bet_index + 1] > balance
	%BetValue.text = str(bet)
	%BetValue.accessibility_name = "Apuesta de %s por las %d líneas" % [_coins(bet), Round.PAYLINES.size()]
	%PrevWin.visible = not round.spinning and round.wins.size() > 1
	%NextWin.visible = %PrevWin.visible
	%Paid.text = _coins(round.payout) if round.stake > 0 and not round.spinning else "—"
	var win: Dictionary = {}
	if not round.spinning and _preview_line == -1 and not round.wins.is_empty():
		win = round.wins[_selected_win]
	_present_line(win)
	if round.spinning:
		%Result.text = "Rodillos en marcha · Apuesta de %s" % _coins(round.stake)
	elif _preview_line >= 0:
		%Result.text = "Vista de la línea %d · %s\nLas %d líneas participan en cada tirada." % [_preview_line + 1, Round.LINE_NAMES[_preview_line], Round.PAYLINES.size()]
	elif not win.is_empty():
		var line_index: int = win.line_index
		var title := "Línea %d · %s · %d × %s" % [line_index + 1, Round.LINE_NAMES[line_index], win.length, Round.SYMBOL_NAMES[win.symbol]]
		var detail := "Esta línea paga %s · Apuesta %d" % [_coins(round.stake * int(win.multiplier)), round.stake]
		if round.wins.size() > 1:
			detail += " · Premio %d de %d" % [_selected_win + 1, round.wins.size()]
		%Result.text = title + "\n" + detail
	else:
		var hint := ""
		if balance == 0:
			hint = "Saldo insuficiente para girar."
		elif bet > balance:
			hint = "Reduce la apuesta para girar."
		if round.stake > 0:
			%Result.text = ("Sin premio · Apostaste %s\n%s" % [_coins(round.stake), hint]).strip_edges()
		else:
			%Result.text = hint if not hint.is_empty() else "Elige tu apuesta y gira los rodillos."


func _present_line(win: Dictionary) -> void:
	var line := _preview_line if not round.spinning else -1
	var symbol := -1
	var length := Round.REEL_COUNT
	if not win.is_empty():
		line = win.line_index
		symbol = win.symbol
		length = win.length
	%PaylineOverlay.show_line(line, length, _preview_line >= 0)
	for i in %LineList.get_child_count():
		var button: Button = %LineList.get_child(i)
		button.disabled = round.spinning
		button.set_pressed_no_signal(i == line)
	for id in _pay_rows:
		_pay_rows[id].highlight(length if id == symbol else 0)


func _coins(amount: int) -> String:
	return "1 moneda" if amount == 1 else "%d monedas" % amount
