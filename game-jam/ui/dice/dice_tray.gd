extends Control

signal impact(strength: float)
signal settled

const Die = preload("res://ui/dice/die_face.gd")
const FIRST_LANDING := 0.51
const SECOND_LANDING := 0.79
const GOLD := Color("#ba9258")
const BAIZE := Color("#18504a")
const STITCH := Color("#76a38a5e")

class Throw:
	var from: Vector2
	var to: Vector2
	var initial: Quaternion
	var final: Quaternion
	var axis: Vector3
	var delay: float
	var duration: float
	var turns: float
	var previous_progress := 0.0

var rolling := false
var _dice: Array[Die] = []
var _throws: Array[Throw] = []
var _positions: Array[Vector2] = [Vector2(0.19, 0.66), Vector2(0.35, 0.64)]
var _lifts: Array[float] = [0.0, 0.0]
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _rail: StyleBoxFlat
var _cushion: StyleBoxFlat
var _cloth: StyleBoxFlat


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_rail = _rim(Color("#48312f"), GOLD, 15, 2)
	_cushion = _rim(Color("#193d39"), Color("#735b45"), 12, 2)
	_cloth = _rim(BAIZE, Color("#102e2b"), 9, 2)
	for i in 2:
		var die := Die.new()
		die.name = "Dado%d" % (i + 1)
		add_child(die)
		_dice.append(die)
		die.set_pose(Die.resting_pose(3 + i, -0.24 + 0.36 * i, -0.26 + 0.55 * i))
	accessibility_name = "Tapete de dados"
	resized.connect(_arrange)
	_arrange()
	set_process(false)


static func _rim(fill: Color, outline: Color, corner: int, border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_corner_radius_all(corner)
	style.set_border_width_all(border)
	return style


func launch(values: Vector2i) -> void:
	if rolling or mini(values.x, values.y) < 1 or maxi(values.x, values.y) > 6:
		return
	rolling = true
	accessibility_name = "Dados en movimiento"
	_elapsed = 0.0
	_throws.clear()
	for i in 2:
		var toss := Throw.new()
		toss.from = _positions[i]
		toss.to = Vector2(_rng.randf_range(0.37, 0.43) + i * 0.24, _rng.randf_range(0.49, 0.64))
		toss.initial = _dice[i].pose.get_rotation_quaternion()
		var tilt := _rng.randf_range(0.22, 0.32) * (-1.0 if i == 0 else 1.0)
		toss.final = Die.resting_pose(values[i], _rng.randf_range(-0.22, 0.22), tilt).get_rotation_quaternion()
		toss.axis = Vector3(_rng.randf_range(0.7, 1.0), _rng.randf_range(-0.9, 0.9), 0.25).normalized()
		toss.delay = 0.065 * i
		toss.duration = _rng.randf_range(1.20, 1.29) + 0.22 * i
		toss.turns = _rng.randi_range(1, 2) * (-1.0 if i == 0 else 1.0)
		_throws.append(toss)
	set_process(true)


func _process(delta: float) -> void:
	if not rolling:
		return
	_elapsed += delta
	var finished := true
	for i in _throws.size():
		var toss := _throws[i]
		var t := clampf((_elapsed - toss.delay) / toss.duration, 0.0, 1.0)
		if t < 1.0:
			finished = false
		if t <= toss.previous_progress:
			continue
		var progress := 1.0 - pow(1.0 - t, 1.45)
		var drift := Vector2(-0.085 if i == 0 else 0.095, -0.15)
		_positions[i] = toss.from.lerp(toss.to, progress) + drift * sin(PI * progress)
		_lifts[i] = _bounce(t)
		var angular := Basis(toss.axis, TAU * toss.turns * progress)
		_dice[i].set_pose(angular * Basis(toss.initial.slerp(toss.final, progress)))
		if toss.previous_progress < FIRST_LANDING and t >= FIRST_LANDING:
			impact.emit(0.85 - 0.10 * i)
		if toss.previous_progress < SECOND_LANDING and t >= SECOND_LANDING:
			impact.emit(0.45 - 0.10 * i)
		toss.previous_progress = t
	_arrange()
	if finished:
		rolling = false
		set_process(false)
		var values := visible_values()
		accessibility_name = "Han salido %d y %d" % [values.x, values.y]
		settled.emit()


func visible_values() -> Vector2i:
	if _dice.size() < 2:
		return Vector2i.ZERO
	return Vector2i(_dice[0].upper_value(), _dice[1].upper_value())


func _bounce(t: float) -> float:
	if t < FIRST_LANDING:
		return 0.21 * sin(PI * t / FIRST_LANDING)
	if t < SECOND_LANDING:
		return 0.085 * sin(PI * (t - FIRST_LANDING) / (SECOND_LANDING - FIRST_LANDING))
	return 0.025 * sin(PI * (t - SECOND_LANDING) / (1.0 - SECOND_LANDING))


func _arrange() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var side := minf(size.x * 0.202, size.y * 0.48)
	var inset := minf(12, size.y * 0.045)
	for i in _dice.size():
		var center := _positions[i] * size - Vector2.DOWN * _lifts[i] * size.y
		var margin := side * 0.5 + inset
		center = center.clamp(Vector2.ONE * margin, size - Vector2.ONE * margin)
		_dice[i].size = Vector2.ONE * side
		_dice[i].position = center - _dice[i].size * 0.5
	queue_redraw()


func _draw() -> void:
	if _rail == null or minf(size.x, size.y) < 35.0:
		return
	var rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_rail, rect)
	draw_style_box(_cushion, rect.grow(-4))
	draw_style_box(_cloth, rect.grow(-13))
	# Costuras hendidas y rombos en el canto delimitan el área de lanzamiento.
	var inset := 26.0
	var seam := rect.grow(-inset)
	for top in [true, false]:
		var y := seam.position.y if top else seam.end.y
		draw_line(Vector2(seam.position.x + 15, y), Vector2(seam.end.x - 15, y), STITCH, 1, true)
		for fraction in [0.25, 0.5, 0.75]:
			var at := Vector2(size.x * fraction, 8.8 if top else size.y - 8.8)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(0, -2.1),
					at + Vector2(4, 0), at + Vector2(0, 2.1)]), GOLD)
	for left in [true, false]:
		var x := seam.position.x if left else seam.end.x
		var dx := 15.0 if left else -15.0
		draw_polyline(PackedVector2Array([Vector2(x + dx, seam.position.y),
				Vector2(x, seam.position.y + 15), Vector2(x, seam.end.y - 15), Vector2(x + dx, seam.end.y)]), STITCH, 1, true)
	_draw_crest()
	for i in _dice.size():
		var lift := _lifts[i]
		var softness := clampf(lift / 0.21, 0.0, 1.0)
		var side := _dice[i].size.x
		var shadow_position := _positions[i] * size + Vector2(0.10 + lift * 0.3, 0.18 + lift * 0.2) * side
		draw_set_transform(shadow_position, -0.09, Vector2(1, 0.40))
		draw_circle(Vector2.ZERO, side * (0.35 + 0.10 * softness), Color(0.015, 0.07, 0.065, 0.15 - softness * 0.05), true, -1, true)
		draw_circle(Vector2.ZERO, side * (0.29 + 0.10 * softness), Color(0.015, 0.07, 0.065, 0.22 - softness * 0.16), true, -1, true)


func _draw_crest() -> void:
	var center := size * Vector2(0.50, 0.50)
	var radius := minf(size.x, size.y) * 0.20
	var thread := Color("#85b19b27")
	draw_arc(center, radius, 0, TAU, 60, thread, 1, true)
	draw_arc(center, radius * 0.90, 0, TAU, 60, thread, 1, true)
	var motif := PackedVector2Array([center + Vector2.UP * radius * 0.68,
			center + Vector2.RIGHT * radius * 0.41, center + Vector2.DOWN * radius * 0.68,
			center + Vector2.LEFT * radius * 0.41, center + Vector2.UP * radius * 0.68])
	draw_polyline(motif, thread, 1.2, true)
