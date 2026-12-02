extends Control

signal new_game_requested
signal continue_requested
signal destinations_requested

@onready var master_bus := AudioServer.get_bus_index(&"Master")


func _ready() -> void:
	%NewGameButton.pressed.connect(new_game_requested.emit)
	%Continuar.pressed.connect(continue_requested.emit)
	%Destinations.pressed.connect(destinations_requested.emit)
	%Ajuste.pressed.connect(_open_settings)
	%Salir.pressed.connect(get_tree().quit)
	%HowToPlay.pressed.connect(_open_help)
	%MuteAudio.toggled.connect(_set_muted)


func present(can_continue: bool, can_travel: bool = false) -> void:
	show()
	%Destinations.visible = can_travel
	var panel_half_height := 262.0 if can_travel else 234.0
	$Cartel.offset_top = -panel_half_height
	$Cartel.offset_bottom = panel_half_height
	%Continuar.disabled = not can_continue
	%Continuar.focus_mode = Control.FOCUS_ALL if can_continue else Control.FOCUS_NONE
	if can_continue:
		%Continuar.grab_focus()
	else:
		%NewGameButton.grab_focus()


func _open_help() -> void:
	$HowToPlayDialog.popup_centered(Vector2i(680, 600))


func _open_settings() -> void:
	%MuteAudio.set_pressed_no_signal(AudioServer.is_bus_mute(master_bus))
	$SettingsDialog.popup_centered(Vector2i(320, 140))
	%MuteAudio.grab_focus()


func _set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(master_bus, muted)
