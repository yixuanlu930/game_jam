extends "res://ui/casino/casino_table.gd"

const Round = preload("res://game/roulette_round.gd")
const Players = preload("res://game/roulette_players.gd")
const Chip = preload("res://ui/roulette/chip_button.gd")
const Timing = preload("res://game/roulette_timing.gd")
const CYCLE_SECONDS := Timing.ROUND_SECONDS + Timing.RESULT_DISPLAY_SECONDS

var round: Round
var players: Players
var pocket := -1
var elapsed := 0.0
var selected_chip: Chip


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	if players == null:
		players = Players.new()
	selected_chip = %Chip1
	for chip: Chip in %Chips.get_children():
		chip.pressed.connect(_select_chip.bind(chip))
	%Board.bet_selected.connect(_place_bet)
	%Undo.pressed.connect(_undo)
	%Clear.pressed.connect(_clear)
	_open_round()
	selected_chip.grab_focus()


func _process(delta: float) -> void:
	var target := elapsed + delta
	# Si un fotograma cruza varios plazos, liquida cada ronda antes de abrir otra.
	while target >= CYCLE_SECONDS:
		_advance_to(CYCLE_SECONDS)
		target -= CYCLE_SECONDS
		_open_round()
	_advance_to(target)


func _open_round() -> void:
	round = Round.new(wallet)
	players.start_next_round()
	pocket = -1
	elapsed = 0.0
	%Wheel.start_spinning()
	%StatusTitle.text = "Apuestas abiertas"
	%StatusDetail.text = "Coloca tus fichas en el tapete antes del cierre."
	exit_availability_changed.emit(true)
	_refresh()
	_update_countdown()
	if get_viewport().gui_get_focus_owner() == null:
		selected_chip.grab_focus()


func _advance_to(seconds: float) -> void:
	elapsed = seconds
	if round.phase == Round.Phase.BETTING:
		var participants_changed := players.advance_bets(minf(elapsed, Timing.BETTING_SECONDS))
		if elapsed >= Timing.BETTING_SECONDS:
			_close_betting()
		elif participants_changed:
			_refresh()
	if round.phase != Round.Phase.RESULTS:
		%Wheel.animate_round(minf(elapsed, Timing.ROUND_SECONDS), pocket)
		if elapsed >= Timing.ROUND_SECONDS:
			_show_result()
	_update_countdown()


func _close_betting() -> void:
	pocket = round.close_betting()
	%StatusTitle.text = "Apuestas cerradas"
	if round.stake > 0:
		%StatusDetail.text = "Tu apuesta queda fijada hasta que se detenga la bola."
	else:
		%StatusDetail.text = "Puedes ver el resultado o volver a la sala."
	exit_availability_changed.emit(round.stake == 0)
	_refresh()


func _update_countdown() -> void:
	match round.phase:
		Round.Phase.BETTING:
			%Countdown.text = "Cierre de apuestas en %d s" % ceili(Timing.BETTING_SECONDS - elapsed)
		Round.Phase.CLOSED:
			%Countdown.text = "Resultado en %d s" % ceili(Timing.ROUND_SECONDS - elapsed)
		Round.Phase.RESULTS:
			%Countdown.text = "Nueva tirada en %d s" % ceili(CYCLE_SECONDS - elapsed)


func _select_chip(chip: Chip) -> void:
	selected_chip = chip


func _place_bet(key: StringName) -> void:
	if round.phase != Round.Phase.BETTING:
		return
	if round.place_bet(key, selected_chip.value):
		%StatusDetail.text = "Puedes añadir o retirar fichas hasta el cierre."
		_refresh()
	else:
		%StatusDetail.text = "Saldo insuficiente para una ficha de %s." % _coins(selected_chip.value)


func _undo() -> void:
	if round.undo_last():
		%StatusDetail.text = "Has recuperado la última ficha que pusiste en el tapete."
		_refresh()


func _clear() -> void:
	if round.clear_bets():
		%StatusDetail.text = "Has recuperado todas tus fichas."
		_refresh()


func _show_result() -> void:
	var wager := round.stake
	var payout := round.settle()
	players.finish(pocket, wager, payout)
	_refresh()
	var color_name := "verde" if pocket == 0 else ("rojo" if Round.is_red(pocket) else "negro")
	%StatusTitle.text = "%d · %s" % [pocket, color_name.capitalize()]
	%StatusDetail.text = "El premio incluye las fichas ganadoras."
	exit_availability_changed.emit(true)


func _refresh() -> void:
	%Stake.text = _coins(round.stake)
	%Board.refresh(round, pocket if round.phase == Round.Phase.RESULTS else -1, players)
	%Participants.present(players.rows(round.stake))
	var bets_open := round.phase == Round.Phase.BETTING
	%Undo.disabled = not bets_open or round.stake == 0
	%Clear.disabled = %Undo.disabled
	for chip: Chip in %Chips.get_children():
		chip.disabled = not bets_open
		chip.queue_redraw()


func try_leave() -> bool:
	if round.phase == Round.Phase.BETTING:
		round.clear_bets()
	return round.stake == 0


func _coins(amount: int) -> String:
	return "1 moneda" if amount == 1 else "%d monedas" % amount
