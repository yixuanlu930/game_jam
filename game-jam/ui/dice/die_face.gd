extends Control

# Las normales se enumeran en orden numérico: las caras opuestas suman siete.
const NORMALS := [
	Vector3.BACK, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.FORWARD,
]
const PIPS := [
	[Vector2(0, 0)],
	[Vector2(-1, -1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(-1, 1), Vector2(0, 0), Vector2(1, -1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)],
]
const EDGE := 0.88
const INK := Color("#501b29")
const DARK := Color("#882237")
const RUBY := Color("#e64e5b")
const LIGHT := Vector3(-0.35, 0.48, 0.804)

var pose := Basis.IDENTITY
var _faces: Array[PackedVector3Array] = []
var _bevels: Array[PackedVector3Array] = []
var _bevel_normals: Array[Vector3] = []
var _vertices := PackedVector3Array()
var _disc := PackedVector2Array()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for n: Vector3 in NORMALS:
		var u := _horizontal(n)
		var v := n.cross(u)
		var face := PackedVector3Array([n - EDGE * (u + v), n + EDGE * (u - v),
				n + EDGE * (u + v), n + EDGE * (v - u)])
		_faces.append(face)
		_vertices.append_array(face)
	for i in NORMALS.size():
		var n: Vector3 = NORMALS[i]
		for j in range(i + 1, NORMALS.size()):
			var m: Vector3 = NORMALS[j]
			if n.dot(m) != 0:
				continue
			var edge := n.cross(m) * EDGE
			_add_bevel(n + m, [n + m * EDGE - edge, n + m * EDGE + edge,
					m + n * EDGE + edge, m + n * EDGE - edge])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				_add_bevel(Vector3(x, y, z), [Vector3(x, y * EDGE, z * EDGE),
						Vector3(x * EDGE, y, z * EDGE), Vector3(x * EDGE, y * EDGE, z)])
	for i in 18:
		_disc.append(Vector2.from_angle(TAU * i / 18.0))
	resized.connect(queue_redraw)


func _add_bevel(normal: Vector3, polygon: PackedVector3Array) -> void:
	_bevel_normals.append(normal.normalized())
	_bevels.append(polygon)


static func _horizontal(normal: Vector3) -> Vector3:
	return Vector3.FORWARD if absf(normal.x) > 0.5 else Vector3.RIGHT


static func resting_pose(value: int, yaw: float, tilt: float) -> Basis:
	var normal: Vector3 = NORMALS[value - 1]
	var up := Basis(Vector3.UP, PI) if normal == Vector3.FORWARD else Basis(Quaternion(normal, Vector3.BACK))
	return Basis(Vector3.BACK, yaw) * Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.UP, tilt) * up


func set_pose(orientation: Basis) -> void:
	pose = orientation
	queue_redraw()


func upper_value() -> int:
	var best := 0
	var depth := -INF
	for i in NORMALS.size():
		var normal: Vector3 = pose * NORMALS[i]
		if normal.z > depth:
			depth = normal.z
			best = i
	return best + 1


func _project(vertex: Vector3) -> Vector2:
	return Vector2(vertex.x, -vertex.y)


func _polygon(points: PackedVector3Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(_project(pose * point))
	return result


func _draw() -> void:
	if _faces.is_empty() or size.x <= 0.0:
		return
	var scale_factor := minf(size.x, size.y) * 0.285
	draw_set_transform(size * 0.5, 0, Vector2.ONE * scale_factor)
	var hull := Geometry2D.convex_hull(_polygon(_vertices))
	hull.remove_at(hull.size() - 1)
	draw_colored_polygon(hull, INK)
	for i in _bevels.size():
		var n := pose * _bevel_normals[i]
		if n.z > 0.008:
			draw_colored_polygon(_polygon(_bevels[i]), DARK.lerp(Color("#ff8b92"), clampf(n.dot(LIGHT), 0, 1)))
	for i in _faces.size():
		var n: Vector3 = pose * NORMALS[i]
		if n.z < 0.008:
			continue
		var light := clampf(n.dot(LIGHT), 0, 1)
		draw_colored_polygon(_polygon(_faces[i]), DARK.lerp(RUBY, light))
		if n.z > 0.08:
			_draw_pips(i, light)
	hull.append(hull[0])
	draw_polyline(hull, INK, 0.035, true)


func _draw_pips(index: int, light: float) -> void:
	var normal: Vector3 = NORMALS[index]
	var side := _horizontal(normal)
	var center := _project(pose * normal)
	var u := _project(pose * side)
	var v := _project(pose * normal.cross(side))
	var radius := 0.27 if index == 0 else 0.177
	var pip_color := Color("#b58d8b").lerp(Color("#fff3d9"), light)
	for spot: Vector2 in PIPS[index]:
		var at := center + (u * spot.x + v * spot.y) * 0.52
		var lip := PackedVector2Array()
		var inlay := PackedVector2Array()
		for xy in _disc:
			var offset := (u * xy.x + v * xy.y) * radius
			lip.append(at + offset * 1.12)
			inlay.append(at + offset)
		draw_colored_polygon(lip, INK)
		draw_colored_polygon(inlay, pip_color)
