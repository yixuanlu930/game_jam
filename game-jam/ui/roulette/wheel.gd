extends Control

const RoundRules = preload("res://game/roulette_round.gd")
const Timing = preload("res://game/roulette_timing.gd")
const TICK_SOUND := preload("res://audio/roulette_tick.wav")
## Orden físico de los cajetines, en sentido horario desde el cero.
const POCKETS: Array[int] = [
	0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
	5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26,
]
const STEP := TAU / 37.0
const TOP := -PI / 2.0
const RADIUS := 170.0
const TRACK := 145.0
const POCKET_RADIUS := 102.0
const DISC_SPEED := 0.50 * TAU
const BALL_SPEED := 0.85 * TAU
const BRASS := Color("#c79650")
const PALE_GOLD := Color("#f6d79a")

var disc_angle := 0.0
var ball_angle := -0.78
var ball_radius := TRACK
var spinning := false
var last_divider := -1
var disc_start := 0.0
var ball_start := 0.0
var radius_start := TRACK
@onready var tick := AudioStreamPlayer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.stream = TICK_SOUND
	tick.volume_db = -13.0
	add_child(tick)
	resized.connect(queue_redraw)


func start_spinning() -> void:
	spinning = true
	last_divider = -1
	disc_start = disc_angle
	ball_start = ball_angle
	radius_start = ball_radius


func animate_round(elapsed: float, pocket: int = -1) -> void:
	if not spinning:
		return
	var open_time := clampf(elapsed, 0.0, Timing.BETTING_SECONDS)
	disc_angle = disc_start + DISC_SPEED * open_time
	ball_angle = ball_start - BALL_SPEED * open_time
	ball_radius = lerpf(radius_start, TRACK, smoothstep(0.0, 1.1, open_time))
	if elapsed > Timing.BETTING_SECONDS and pocket >= 0 and pocket <= 36:
		_brake(elapsed - Timing.BETTING_SECONDS, POCKETS.find(pocket))
	queue_redraw()


func _brake(seconds: float, index: int) -> void:
	var duration := Timing.ROUND_SECONDS - Timing.BETTING_SECONDS
	var t := clampf(seconds / duration, 0.0, 1.0)
	var relative_at_close := ball_angle - disc_angle
	disc_angle = _brake_angle(disc_angle, DISC_SPEED * duration, -index * STEP, t)
	# La bola cae en el cajetín y recorre con él el último tramo hasta la marca.
	var catch_time := duration * 0.87
	var ball_progress := clampf(seconds / catch_time, 0.0, 1.0)
	var pocket_angle := TOP + index * STEP
	ball_angle = disc_angle + _brake_angle(relative_at_close,
		-(BALL_SPEED + DISC_SPEED) * catch_time, pocket_angle, ball_progress)
	ball_radius = lerpf(TRACK, POCKET_RADIUS, smoothstep(0.58, 1.0, ball_progress))
	if t >= 1.0:
		disc_angle = fposmod(-index * STEP, TAU)
		ball_angle = TOP
		spinning = false
	elif ball_progress >= 0.68 and ball_progress < 1.0:
		var divider := floori(fposmod(ball_angle - disc_angle - TOP + STEP / 2.0, TAU) / STEP)
		if divider != last_divider and not tick.playing:
			tick.pitch_scale = lerpf(1.15, 0.85, ball_progress)
			tick.play()
		last_divider = divider


## Frena partiendo de la velocidad del giro libre. El ajuste angular al cajetín
## vale cero al principio y no altera la velocidad en ninguno de los extremos.
func _brake_angle(start: float, speed_times_duration: float, target: float, t: float) -> float:
	var travel := speed_times_duration * 0.5
	var adjustment := angle_difference(start + travel, target)
	return start + travel * t * (2.0 - t) + adjustment * smoothstep(0.0, 1.0, t)


func _draw() -> void:
	var zoom := minf(size.x, size.y) / (2.0 * RADIUS + 8.0)
	if zoom <= 0.0:
		return
	var center := size / 2
	var unit := Vector2.ONE * zoom
	draw_set_transform(center, 0.0, unit)
	draw_circle(Vector2(0, 3), RADIUS, Color("#100c0c"), true, -1, true)
	draw_circle(Vector2.ZERO, 167.0, Color("#542d22"), true, -1, true)
	draw_arc(Vector2.ZERO, 164.0, 0, TAU, 128, BRASS, 2, true)
	draw_arc(Vector2.ZERO, 158.0, PI, TAU, 64, Color("#9b6040"), 3, true)
	draw_circle(Vector2.ZERO, 152.0, Color("#2c1a19"), true, -1, true)
	draw_arc(Vector2.ZERO, 151.0, 0, TAU, 128, PALE_GOLD, 1.6, true)
	draw_arc(Vector2.ZERO, 139.0, 0, TAU, 128, BRASS, 2, true)
	var font := get_theme_default_font()
	for i in POCKETS.size():
		var angle := TOP + i * STEP
		var a := Vector2.from_angle(angle - 0.5 * STEP)
		var b := Vector2.from_angle(angle + 0.5 * STEP)
		var number := POCKETS[i]
		var color := Color("#a53038") if RoundRules.is_red(number) else Color("#201b21")
		if number == 0:
			color = Color("#247655")
		draw_set_transform(center, disc_angle, unit)
		draw_colored_polygon(PackedVector2Array([a * 94, a * 137, b * 137, b * 94]), color)
		draw_line(a * 94, a * 137, BRASS, 1.2, true)
		var label_position := center + Vector2.from_angle(angle + disc_angle) * 123.5 * zoom
		draw_set_transform(label_position, angle + disc_angle - TOP, unit)
		draw_string(font, Vector2(-12, 4.5), str(number), HORIZONTAL_ALIGNMENT_CENTER, 24, 13, Color.IVORY)
	draw_set_transform(center, disc_angle, unit)
	draw_arc(Vector2.ZERO, 110.0, 0, TAU, 128, BRASS, 1.3, true)
	draw_circle(Vector2.ZERO, 94.0, Color("#b37b43"), true, -1, true)
	draw_circle(Vector2.ZERO, 91.0, Color("#4b2820"), true, -1, true)
	draw_circle(Vector2.ZERO, 79.0, Color("#6b3926"), true, -1, true)
	draw_circle(Vector2.ZERO, 58.0, Color("#85492d"), true, -1, true)
	draw_arc(Vector2.ZERO, 79.0, 0, TAU, 96, BRASS.darkened(0.3), 1.2, true)
	for i in 4:
		var tip := Vector2.from_angle(i * PI / 2.0 + PI / 4.0) * 41.0
		draw_line(Vector2.ZERO, tip, BRASS, 5, true)
		draw_circle(tip, 5.0, PALE_GOLD, true, -1, true)
	draw_circle(Vector2.ZERO, 15.0, BRASS, true, -1, true)
	draw_circle(Vector2.ZERO, 8.0, PALE_GOLD, true, -1, true)
	draw_set_transform(center, 0.0, unit)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -163), Vector2(5, -163), Vector2(0, -150)]), PALE_GOLD)
	var ball := Vector2.from_angle(ball_angle) * ball_radius
	draw_circle(ball + Vector2(1.5, 2), 5.7, Color("#160e0ec7"), true, -1, true)
	draw_circle(ball, 5.5, Color("#f7e8c9"), true, -1, true)
	draw_circle(ball + Vector2(-1.4, -1.6), 2.1, Color.WHITE, true, -1, true)
