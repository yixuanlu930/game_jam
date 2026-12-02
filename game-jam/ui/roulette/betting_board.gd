extends Control

signal bet_selected(key: StringName)

const Round = preload("res://game/roulette_round.gd")
const Players = preload("res://game/roulette_players.gd")
const Cell = preload("res://ui/roulette/bet_cell.gd")
const RED := Color("#963f43")
const BLACK := Color("#202c32")
const GREEN := Color("#226852")
const OUTSIDE := Color("#235346")
const GRID := Vector2(14, 5)

var cells: Dictionary[StringName, Cell] = {}
@onready var keyboard_hint := Label.new()
var using_keyboard := false


func _ready() -> void:
	_add(&"0", "0", "Pleno al 0 · paga 35 a 1", Rect2(0, 0, 1, 3), GREEN, true)
	for row in 3:
		for col in 12:
			var pocket := (col + 1) * 3 - row
			var label := str(pocket)
			var color := RED if Round.is_red(pocket) else BLACK
			_add(StringName(label), label, "Pleno al %d · paga 35 a 1" % pocket, Rect2(col + 1, row, 1, 1), color, true)
		var column := 3 - row
		_add(StringName("column%d" % column), "2 a 1", "Columna del %d · paga 2 a 1" % column, Rect2(13, row, 1, 1), OUTSIDE)
	for dozen in 3:
		var label := "%d – %d" % [dozen * 12 + 1, dozen * 12 + 12]
		_add(StringName("dozen%d" % (dozen + 1)), label, "Docena %s · paga 2 a 1" % label, Rect2(1 + 4 * dozen, 3, 4, 1), OUTSIDE)
	var keys: Array[StringName] = [&"low", &"even", &"red", &"black", &"odd", &"high"]
	var labels := ["1 – 18", "Par", "Rojo", "Negro", "Impar", "19 – 36"]
	for index in keys.size():
		var color := OUTSIDE
		if keys[index] == &"red":
			color = RED
		elif keys[index] == &"black":
			color = BLACK
		_add(keys[index], labels[index], "%s · paga 1 a 1" % labels[index], Rect2(1 + 2 * index, 4, 2, 1), color)
	keyboard_hint.hide()
	keyboard_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keyboard_hint.z_index = 1
	keyboard_hint.add_theme_stylebox_override(&"normal", get_theme_stylebox(&"panel", &"TooltipPanel"))
	keyboard_hint.add_theme_font_size_override(&"font_size", 15)
	add_child(keyboard_hint)


func _add(key: StringName, caption: String, description: String, area: Rect2, color: Color, is_number := false) -> void:
	var cell := Cell.new()
	cell.name = "Bet_" + String(key)
	cell.caption = caption
	cell.description = description
	cell.felt_color = color
	cell.is_number = is_number
	cell.tooltip_text = description
	cell.accessibility_name = description
	add_child(cell)
	cell.set_anchor(SIDE_LEFT, area.position.x / GRID.x, true)
	cell.set_anchor(SIDE_TOP, area.position.y / GRID.y, true)
	cell.set_anchor(SIDE_RIGHT, area.end.x / GRID.x, true)
	cell.set_anchor(SIDE_BOTTOM, area.end.y / GRID.y, true)
	cell.set_offset(SIDE_LEFT, 0)
	cell.set_offset(SIDE_TOP, 0)
	cell.set_offset(SIDE_RIGHT, 0)
	cell.set_offset(SIDE_BOTTOM, 0)
	cell.pressed.connect(bet_selected.emit.bind(key))
	cell.focus_entered.connect(_refresh_hint)
	cell.focus_exited.connect(keyboard_hint.hide)
	cells[key] = cell


func refresh(round: Round, winning_pocket: int, players: Players = null) -> void:
	var winning_key := StringName(str(winning_pocket))
	var no_bets: Dictionary[int, int] = {}
	var player_seat := players.human_seat if players != null else 0
	for key in cells:
		var bets := no_bets if players == null or winning_pocket >= 0 else players.npc_bets_on(key)
		cells[key].show_bet(round.amount_on(key), key == winning_key, round.phase != Round.Phase.BETTING, bets, player_seat)
	_refresh_hint()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouse:
		using_keyboard = false
		keyboard_hint.hide()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		using_keyboard = true
		_refresh_hint()


func _refresh_hint() -> void:
	var cell := get_viewport().gui_get_focus_owner() as Cell
	if not using_keyboard or cell == null or cell.get_parent() != self or cell.npc_bets.size() < 2:
		keyboard_hint.hide()
		return
	keyboard_hint.text = cell.tooltip_text
	keyboard_hint.reset_size()
	var x := clampf(cell.position.x, 0, maxf(0, size.x - keyboard_hint.size.x))
	var y := cell.position.y - keyboard_hint.size.y - 3
	if y < 0:
		y = cell.position.y + cell.size.y + 3
	keyboard_hint.position = Vector2(x, y)
	keyboard_hint.show()
