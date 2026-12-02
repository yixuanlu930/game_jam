extends Control

signal cafe_requested
signal casino_requested
signal back_requested

@onready var street: Control = %Street
@onready var artwork: TextureRect = %Artwork


func _ready() -> void:
	%Cafe.pressed.connect(cafe_requested.emit)
	%Casino.pressed.connect(casino_requested.emit)
	%Back.pressed.connect(back_requested.emit)
	street.resized.connect(_fit_artwork)
	_fit_artwork()


func _fit_artwork() -> void:
	var image_size := artwork.texture.get_size()
	var zoom := minf(street.size.x / image_size.x, street.size.y / image_size.y)
	artwork.size = image_size
	artwork.scale = Vector2.ONE * zoom
	artwork.position = (street.size - image_size * zoom) * 0.5


func present(balance: int) -> void:
	%Balance.text = "%d moneda" % balance if balance == 1 else "%d monedas" % balance
	show()
	%Cafe.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()
