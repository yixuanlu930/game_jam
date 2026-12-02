extends Label

const Chip = preload("res://ui/poker/poker_chip.gd")
const STACK_BASES := [Vector2(46, 31), Vector2(31, 35), Vector2(62, 36)]
const GOLD := Color("#ffe09b")

var _total := 0
var _displayed := 0
var _intensity := 0.0
var _chip_travel := 1.0
var _tween: Tween
var _paused := false
var _frame: StyleBoxFlat
var _resting_border: Color
var _gain_y: float

@onready var _gain: Label = $Added


func _ready() -> void:
	_frame = get_theme_stylebox(&"normal").duplicate()
	_resting_border = _frame.border_color
	add_theme_stylebox_override(&"normal", _frame)
	pivot_offset = size * 0.5
	_gain_y = _gain.position.y
	reset_total()


func reset_total(total := 0) -> void:
	if _tween:
		_tween.kill()
		_tween = null
	_total = total
	_set_displayed(total)
	accessibility_name = "Bote de %d monedas" % total
	_clear_effect()


func set_total(total: int) -> void:
	if total == _total:
		return
	if total < _total:
		reset_total(total)
		return
	var added := total - _total
	_total = total
	if _tween:
		_tween.kill()
	# Tanto una gran aportación como un bote ya crecido hacen el pulso más intenso.
	_intensity = clampf((log(1.0 + added) + log(1.0 + total)) / 10.0, 0.0, 1.0)
	accessibility_name = "Bote de %d monedas. Se han añadido %d." % [total, added]
	_gain.text = "+%d" % added
	_gain.show()
	var from := _displayed
	_animate(0.0, from)
	_tween = create_tween()
	_tween.tween_method(_animate.bind(from), 0.0, 1.0, 1.15 + 0.4 * _intensity)
	_tween.tween_callback(_clear_effect)
	if _paused:
		_tween.pause()


func set_paused(paused: bool) -> void:
	_paused = paused
	if _tween and _tween.is_valid():
		if paused:
			_tween.pause()
		else:
			_tween.play()


func _animate(progress: float, from: int) -> void:
	var count_progress := ease(minf(progress / 0.55, 1.0), 0.55)
	_chip_travel = minf(progress / 0.42, 1.0)
	_set_displayed(_total if count_progress == 1.0 else roundi(lerpf(from, _total, count_progress)))
	var pulse := sin(PI * minf(progress / 0.58, 1.0))
	scale = Vector2.ONE * (1.0 + pulse * (0.025 + 0.065 * _intensity))
	_frame.border_color = _resting_border.lerp(GOLD, pulse * (0.45 + 0.55 * _intensity))
	_gain.position.y = _gain_y + 7.0 * (1.0 - count_progress) - pulse * 3.0
	_gain.modulate.a = 1.0 - smoothstep(0.72, 1.0, progress)


func _clear_effect() -> void:
	_tween = null
	_chip_travel = 1.0
	scale = Vector2.ONE
	_frame.border_color = _resting_border
	_gain.hide()


func _set_displayed(amount: int) -> void:
	_displayed = amount
	text = "Bote · %d" % amount
	queue_redraw()


func _chip_count(amount: int) -> int:
	# Cada duplicación añade altura sin que las pilas invadan las cartas.
	return mini(12, 1 + floori(log(amount) / log(2.0))) if amount > 0 else 0


func _draw() -> void:
	var chips := _chip_count(_displayed)
	for pile in STACK_BASES.size():
		var height := clampi(chips - 4 * pile, 0, 4)
		for layer in height:
			Chip.draw(self, STACK_BASES[pile] + Vector2.UP * layer * 3.7, Chip.COLORS[pile])
	if _chip_travel < 1.0:
		var last := _chip_count(_total) - 1
		@warning_ignore("integer_division")
		var pile := last / 4
		var target: Vector2 = STACK_BASES[pile] + Vector2.UP * (last % 4) * 3.7
		var center := Vector2(16, 34).lerp(target, _chip_travel)
		center.y -= sin(PI * _chip_travel) * (6.0 + 8.0 * _intensity)
		Chip.draw(self, center, Chip.COLORS[pile])
