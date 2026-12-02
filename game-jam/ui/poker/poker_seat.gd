extends Panel

const PORTRAITS: Array[Texture2D] = [
	preload("res://art/player.png"),
	preload("res://art/casino/portraits/j1.png"),
	preload("res://art/casino/portraits/j3.png"),
	preload("res://art/casino/portraits/j4.png"),
	preload("res://art/casino/portraits/j6.png"),
]

@export_range(0, 4) var seat_index: int
var _frame: StyleBoxFlat
var _active := false


func _ready() -> void:
	_frame = (get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate()
	add_theme_stylebox_override(&"panel", _frame)
	%Portrait.texture = PORTRAITS[seat_index]


func deal_target(index: int) -> Control:
	return %Fan.deal_target(index)


func present(player_name: String, balance: int, cards: Array[int], role: String,
		action: String, stake: int, active: bool, folded: bool, receiving := false) -> void:
	_active = active
	%Identity.text = player_name
	%Stack.text = "%d fichas" % balance if balance != 1 else "1 ficha"
	%Role.text = role
	%Role.tooltip_text = role
	%Action.text = action
	%Stake.text = "Aportado %d" % stake
	%Fan.present(cards)
	var highlighted := active or receiving
	_frame.border_color = Color("#f8d185") if highlighted else Color("#76684e")
	_frame.set_border_width_all(3 if highlighted else 1)
	%Portrait.modulate = Color("#b0aaa4") if folded else Color.WHITE
	%Fan.modulate = Color("#c2bcb1") if folded else Color.WHITE
	%Action.modulate = Color("#f7cb84") if active else Color.WHITE
	_update_description()


func set_speech(text: String, highlighted: bool) -> void:
	%Speech.visible = not text.is_empty()
	%Action.visible = text.is_empty()
	%SpeechText.text = text
	%Bubble.modulate = Color("#f7d99f") if highlighted else Color("#324a43")
	%SpeechText.add_theme_color_override(&"font_color", Color("#30251d") if highlighted else Color("#f1e5d1"))
	_update_description()


func _update_description() -> void:
	var action_text: String = "«%s»" % %SpeechText.text if %Speech.visible else %Action.text
	var descriptions := PackedStringArray([%Identity.text, %Stack.text, %Role.text, action_text, %Stake.text])
	if _active:
		descriptions.append("En su turno")
	var summary := ", ".join(descriptions)
	tooltip_text = summary
	accessibility_name = summary
