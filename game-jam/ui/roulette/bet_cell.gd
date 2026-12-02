extends BaseButton

const INK := Color("#142522")
const EDGE := Color("#d3b87d")
const GOLD := Color("#ffd885")
const NPC_RED := Color("#a81030")
const NPC_RIM := Color("#ff929e")

var caption: String
var description: String
var felt_color: Color
var is_number := false
var stake := 0
var player_tag := "Tú"
var npc_bets: Dictionary[int, int] = {}
var is_winner := false


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func show_bet(amount: int, winning: bool, locked: bool, other_bets: Dictionary[int, int], human_seat: int = 0) -> void:
	stake = amount
	player_tag = "J%d" % human_seat if human_seat > 0 else "Tú"
	npc_bets = other_bets
	is_winner = winning
	disabled = locked
	var details := PackedStringArray()
	if stake > 0:
		var attribution := "%s (tú)" % player_tag if human_seat > 0 else player_tag
		details.append("%s · %d" % [attribution, stake])
	for seat in npc_bets:
		details.append("J%d (NPC) · %d" % [seat, npc_bets[seat]])
	accessibility_description = "\n".join(details)
	tooltip_text = description if details.is_empty() else description + "\n" + accessibility_description
	queue_redraw()


func _draw() -> void:
	var face := Rect2(Vector2.ONE, size - Vector2(2, 2))
	var highlighted := not disabled and (is_hovered() or has_focus())
	draw_rect(face, felt_color.lightened(0.14) if highlighted else felt_color)
	draw_rect(face, EDGE.darkened(0.32), false, 1.0)
	if highlighted or is_winner:
		draw_rect(face.grow(-1.5), GOLD if is_winner else Color.WHITE, false, 3.0)

	var font := get_theme_font(&"font", &"Label")
	var npc_font := 12 if npc_bets.size() <= 1 else 11
	var npc_rows := _npc_rows(font, npc_font)
	var row_count := npc_rows.size() + int(stake > 0)
	var row_height := 12.0 if row_count >= 3 else 16.0
	var bottom := size.y - 3
	for index in range(npc_rows.size() - 1, -1, -1):
		_draw_badge(npc_rows[index], font, npc_font, bottom, row_height, NPC_RED)
		bottom -= row_height
	if stake > 0:
		var own_label := "%s·%d" % [player_tag, stake]
		var own_font := 11 if row_count >= 3 else 13
		while own_font > 8 and font.get_string_size(own_label, HORIZONTAL_ALIGNMENT_LEFT, -1, own_font).x > size.x - 8:
			own_font -= 1
		_draw_badge(own_label, font, own_font, bottom, row_height, GOLD)
		bottom -= row_height
	var font_size := 23 if is_number else 17
	if row_count >= 3:
		font_size = 16 if is_number else 14
	_draw_text_centered(caption, font, font_size, (bottom + 3) * 0.5, Color("#fff2d9"))


func _npc_rows(font: Font, font_size: int) -> PackedStringArray:
	var amounts := PackedStringArray()
	var seats := PackedStringArray()
	for seat in npc_bets:
		amounts.append("J%d·%d" % [seat, npc_bets[seat]])
		seats.append("J%d" % seat)
	var lines := _wrap_labels(amounts, font, font_size)
	if lines.size() > 2:
		return _wrap_labels(seats, font, font_size)
	return lines


func _wrap_labels(labels: PackedStringArray, font: Font, font_size: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var current := ""
	for label in labels:
		var next := label if current.is_empty() else current + " " + label
		if not current.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > size.x - 9:
			lines.append(current)
			current = label
		else:
			current = next
	if not current.is_empty():
		lines.append(current)
	return lines


func _draw_badge(value: String, font: Font, font_size: int, bottom: float, height: float, fill: Color) -> void:
	var text_width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width := minf(size.x - 5, maxf(23, ceilf(text_width) + 7))
	var badge := Rect2((size.x - width) * 0.5, bottom - height + 1, width, height - 1)
	draw_rect(badge, fill)
	if fill == NPC_RED:
		draw_rect(badge, NPC_RIM, false, 1.0)
	_draw_text_centered(value, font, font_size, badge.get_center().y, Color.WHITE if fill == NPC_RED else INK)


func _draw_text_centered(value: String, font: Font, font_size: int, center_y: float, color: Color) -> void:
	var baseline := center_y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(0, baseline), value, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
