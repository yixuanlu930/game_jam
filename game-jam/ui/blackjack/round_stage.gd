extends Control

const BOARD_SIZE := Vector2(1180, 520)
const SEAT_SIZE := Vector2(280, 120)
const SEAT_RADIUS := Vector2(344, 194)

@onready var _board: Control = $Board
@onready var _seats: Control = %Seats
@onready var _pointer: Polygon2D = $Board/DealerPointer
@onready var _felt = %Felt


func _ready() -> void:
	resized.connect(_fit_board)
	_seats.child_order_changed.connect(_place_seats)
	_fit_board()
	_place_seats()


func _fit_board() -> void:
	var zoom := minf(size.x / BOARD_SIZE.x, size.y / BOARD_SIZE.y)
	_board.scale = Vector2.ONE * zoom
	_board.position = (size - BOARD_SIZE * zoom) * 0.5
	_felt.set_board_scale(zoom)


func _seat_direction(index: int, count: int) -> Vector2:
	if index == 0:
		return Vector2.DOWN
	if count == 2 or (count == 4 and index == 2):
		return Vector2.UP
	return Vector2.LEFT if index == 1 else Vector2.RIGHT


func _place_seats() -> void:
	var count := _seats.get_child_count()
	for index in count:
		var panel := _seats.get_child(index) as Control
		panel.size = SEAT_SIZE
		panel.position = (BOARD_SIZE - SEAT_SIZE) * 0.5 + _seat_direction(index, count) * SEAT_RADIUS


func set_addressee(index: int) -> void:
	var count := _seats.get_child_count()
	_pointer.visible = index >= 0 and index < count
	var direction := Vector2.ZERO
	if _pointer.visible:
		direction = _seat_direction(index, count)
		_pointer.rotation = direction.angle()
	_felt.point_toward(direction)
