extends Control

signal exit_requested

const Station = preload("res://ui/casino/station_button.gd")
const Wallet = preload("res://game/player_wallet.gd")
const CasinoTable = preload("res://ui/casino/casino_table.gd")
const RoulettePlayers = preload("res://game/roulette_players.gd")
const RouletteTable = preload("res://ui/roulette/roulette_table.gd")
const ROULETTE_SCENE := preload("res://ui/roulette/roulette_table.tscn")
const BLACKJACK_SCENE := preload("res://ui/blackjack/blackjack_table.tscn")
const SLOTS_SCENE := preload("res://ui/slots/slots_table.tscn")
const DICE_SCENE := preload("res://ui/dice/dice_table.tscn")
const POKER_SCENE := preload("res://ui/poker/poker_table.tscn")
const TABLE_ART := preload("res://art/casino/tables.png")
const ATLAS_GRID := Vector2i(2, 3)

@export var wallet: Wallet
@onready var artwork: TextureRect = %RoomArtwork
@onready var room: Control = %RoomView
@onready var table: TextureRect = %TableView

var selected_station: Station
var active_game: CasinoTable
var roulette: RouletteTable:
	get:
		return active_game as RouletteTable
var last_roulette_seat := 0
var coins := 0


func _ready() -> void:
	if wallet == null:
		wallet = Wallet.new()
		add_child(wallet)
		wallet.reset()
	wallet.balance_changed.connect(set_balance)
	coins = wallet.balance
	for node in artwork.get_children():
		var station := node as Station
		station.pressed.connect(_enter_table.bind(station))
	%BackButton.pressed.connect(_go_back)
	room.resized.connect(_fit_room)
	visibility_changed.connect(_focus_room_on_entry)
	_fit_room()
	_show_balance(coins)
	_focus_room_on_entry()


func _focus_room_on_entry() -> void:
	if is_visible_in_tree() and room.visible:
		%Blackjack.grab_focus()


func set_balance(balance: int) -> void:
	coins = balance
	if is_node_ready():
		_show_balance(balance)


func _show_balance(amount: int) -> void:
	%Balance.text = str(amount)
	%Currency.text = "moneda" if amount == 1 else "monedas"


func _fit_room() -> void:
	var art_size := artwork.texture.get_size()
	var zoom := minf(room.size.x / art_size.x, room.size.y / art_size.y)
	artwork.size = art_size
	artwork.scale = Vector2.ONE * zoom
	artwork.position = (room.size - art_size * zoom) / 2.0


func _enter_table(station: Station) -> void:
	selected_station = station
	table.show()
	room.hide()
	%Heading.text = station.display_name
	%BackButton.text = "‹  Volver a la sala"
	%BackButton.grab_focus()
	if station == %Roulette:
		active_game = ROULETTE_SCENE.instantiate() as RouletteTable
		roulette.players = RoulettePlayers.new(null, last_roulette_seat)
		last_roulette_seat = roulette.players.human_seat
	elif station == %Blackjack:
		active_game = BLACKJACK_SCENE.instantiate() as CasinoTable
	elif station == %Slots:
		active_game = SLOTS_SCENE.instantiate() as CasinoTable
	elif station == %Dice:
		active_game = DICE_SCENE.instantiate() as CasinoTable
	elif station == %Poker:
		active_game = POKER_SCENE.instantiate() as CasinoTable
	else:
		var cell_size := Vector2i(TABLE_ART.get_size()) / ATLAS_GRID
		var illustration := AtlasTexture.new()
		illustration.atlas = TABLE_ART
		illustration.region = Rect2i(station.atlas_cell * cell_size, cell_size)
		illustration.filter_clip = true
		table.texture = illustration
		return
	table.texture = null
	active_game.wallet = wallet
	active_game.exit_availability_changed.connect(_on_exit_availability_changed)
	active_game.balance_presented.connect(_show_balance)
	table.add_child(active_game)


func _on_exit_availability_changed(can_exit: bool) -> void:
	%BackButton.disabled = not can_exit


func _go_back() -> void:
	if selected_station == null:
		exit_requested.emit()
		return
	if active_game != null:
		if not active_game.try_leave():
			return
		table.remove_child(active_game)
		active_game.queue_free()
		active_game = null
	table.hide()
	room.show()
	_show_balance(coins)
	%Heading.text = "Sala del casino"
	%BackButton.text = "‹  Elegir destino"
	selected_station.grab_focus()
	selected_station = null


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
