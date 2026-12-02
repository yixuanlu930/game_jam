extends BaseButton

const LABEL_FONT := preload("res://ui/mono.tres")
const PLAQUE := preload("res://ui/casino/station_plaque.tres")
const FONT_SIZE := 22

@export var display_name: String
@export var atlas_cell: Vector2i
## Puntos de la silueta y centro de la placa en píxeles de la ilustración de la sala.
@export var outline: PackedVector2Array
@export var show_plaque := true
@export var plaque_position: Vector2

var local_outline := PackedVector2Array()
var closed_outline := PackedVector2Array()
var label_center := Vector2.ZERO
var plaque_rect := Rect2()
var keyboard_navigation := false


func _ready() -> void:
	accessibility_name = display_name
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	var bounds := Rect2(outline[0], Vector2.ZERO)
	if show_plaque:
		var text_size := LABEL_FONT.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var plaque_size := Vector2(ceilf(text_size.x) + 38, 39)
		plaque_rect = Rect2(plaque_position - plaque_size / 2, plaque_size)
		bounds = bounds.merge(plaque_rect)
	for point in outline:
		bounds = bounds.expand(point)
	position = bounds.position
	size = bounds.size
	label_center = plaque_position - position
	plaque_rect.position -= position
	for point in outline:
		local_outline.append(point - position)
	closed_outline = local_outline.duplicate()
	closed_outline.append(local_outline[0])
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _has_point(point: Vector2) -> bool:
	return (show_plaque and plaque_rect.has_point(point)) or Geometry2D.is_point_in_polygon(point, local_outline)


func _input(event: InputEvent) -> void:
	var from_keyboard := keyboard_navigation
	if event is InputEventMouse:
		from_keyboard = false
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		from_keyboard = true
	if from_keyboard != keyboard_navigation:
		keyboard_navigation = from_keyboard
		if has_focus() or is_hovered():
			queue_redraw()


func is_highlighted() -> bool:
	return has_focus() if keyboard_navigation else is_hovered()


func _draw() -> void:
	if local_outline.is_empty():
		return
	if is_highlighted():
		draw_colored_polygon(local_outline, Color(1, 1, 1, 0.07))
		draw_polyline(closed_outline, Color("#160d13bf"), 9.0, true)
		draw_polyline(closed_outline, Color.WHITE, 4.5, true)
	if not show_plaque:
		return
	draw_style_box(PLAQUE, plaque_rect)
	var baseline := label_center.y + (LABEL_FONT.get_ascent(FONT_SIZE) - LABEL_FONT.get_descent(FONT_SIZE)) / 2.0
	draw_string(LABEL_FONT, Vector2(plaque_rect.position.x, baseline), display_name,
		HORIZONTAL_ALIGNMENT_CENTER, plaque_rect.size.x, FONT_SIZE, Color("#fff4e0"))
