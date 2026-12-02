extends BaseButton

@export var value := 1
@export var color := Color("#d9c397")


func _ready() -> void:
	toggle_mode = true
	accessibility_name = "Ficha de %d %s" % [value, "moneda" if value == 1 else "monedas"]
	tooltip_text = accessibility_name
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	toggled.connect(func(_pressed: bool) -> void: queue_redraw())


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.39
	var edge := Color("#ffdda1")
	if button_pressed:
		draw_circle(center, radius + 5.0, edge, false, 2.5, true)
	if not disabled and (has_focus() or is_hovered()):
		draw_circle(center, radius + 2.5, Color.WHITE, false, 2.0, true)
	draw_circle(center, radius, color, true, -1.0, true)
	for index in 8:
		var angle := index * TAU / 8
		draw_arc(center, radius - 2.5, angle, angle + 0.28, 6, Color("#fff1d0"), 4.0, true)
	draw_circle(center, radius * 0.68, color.darkened(0.57), true, -1.0, true)
	var font := get_theme_font(&"font", &"Label")
	var baseline := center.y + (font.get_ascent(17) - font.get_descent(17)) * 0.5
	draw_string(font, Vector2(0, baseline), str(value), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color.WHITE)
