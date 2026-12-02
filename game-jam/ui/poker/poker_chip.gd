extends RefCounted

const COLORS := [Color("#cc813b"), Color("#a84c5a"), Color("#409280")]


static func draw(canvas: CanvasItem, center: Vector2, tint: Color, zoom := 1.0, angle := 0.0) -> void:
	var ellipse := Vector2(1.0, 0.53) * zoom
	canvas.draw_set_transform(center + Vector2.DOWN * 2.5 * zoom, angle, ellipse)
	canvas.draw_circle(Vector2.ZERO, 12, tint.darkened(0.45), true, -1.0, true)
	canvas.draw_set_transform(center, angle, ellipse)
	canvas.draw_circle(Vector2.ZERO, 12, tint, true, -1.0, true)
	for i in 6:
		var start := i * TAU / 6
		canvas.draw_arc(Vector2.ZERO, 10.6, start, start + 0.37, 6, Color("#fff0cb"), 2.3, true)
	canvas.draw_arc(Vector2.ZERO, 7.2, 0.0, TAU, 24, tint.lightened(0.35), 1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
