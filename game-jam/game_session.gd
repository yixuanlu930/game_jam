extends Node

const CAFE_SCENE := preload("res://main.tscn")
const Cafe = preload("res://main.gd")
const MainMenu = preload("res://ui/main_menu.gd")
const DestinationSelect = preload("res://ui/destination_select.gd")
const Wallet = preload("res://game/player_wallet.gd")

@onready var menu: MainMenu = $MainMenu
@onready var destinations: DestinationSelect = $Destinations
@onready var casino: Control = $Casino
@onready var wallet: Wallet = $PlayerWallet
var cafe: Cafe
var last_cafe_focus: Control
var resume_at_cafe := false


func _ready() -> void:
	menu.present(false)


func _start_new_game() -> void:
	last_cafe_focus = null
	if cafe != null:
		remove_child(cafe)
		cafe.queue_free()
		cafe = null
	wallet.reset()
	_show_destinations()


func _show_destinations() -> void:
	resume_at_cafe = false
	menu.hide()
	casino.hide()
	destinations.present(wallet.balance)


func _enter_cafe() -> void:
	destinations.hide()
	menu.hide()
	if cafe == null:
		cafe = CAFE_SCENE.instantiate() as Cafe
		cafe.wallet = wallet
		add_child(cafe)
	else:
		cafe.process_mode = Node.PROCESS_MODE_INHERIT
		cafe.show()
		if is_instance_valid(last_cafe_focus) and last_cafe_focus.is_visible_in_tree():
			last_cafe_focus.grab_focus()


func _enter_casino() -> void:
	destinations.hide()
	casino.show()


func _back_to_menu() -> void:
	destinations.hide()
	menu.present(true)


func _unhandled_input(event: InputEvent) -> void:
	if cafe == null or not cafe.visible or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	last_cafe_focus = get_viewport().gui_get_focus_owner()
	cafe.process_mode = Node.PROCESS_MODE_DISABLED
	cafe.hide()
	resume_at_cafe = true
	menu.present(true, true)


func _resume_game() -> void:
	if resume_at_cafe:
		_enter_cafe()
	else:
		_show_destinations()
