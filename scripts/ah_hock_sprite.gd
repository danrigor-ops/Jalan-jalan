extends RefCounted

const SHEET = preload("res://assets/characters/ah_hock.png")
const CELL := 32
const WALK_FRAMES := [0, 1, 0, 2]

enum Action { MOVE, PUNCH, DODGE, HURT }

static func row_for(direction: Vector2) -> int:
	if absf(direction.x) > absf(direction.y):
		return 2
	return 1 if direction.y < 0.0 else 0

static func cell_for(direction: Vector2, stride: float, action: Action) -> Vector2i:
	var row := row_for(direction)
	match action:
		Action.PUNCH:
			return Vector2i(3, row)
		Action.DODGE:
			return Vector2i(row, 3)
		Action.HURT:
			return Vector2i(3, 3)
		_:
			var frame := int(stride / 1.9) % WALK_FRAMES.size()
			return Vector2i(WALK_FRAMES[frame], row)

static func paint(canvas: Node2D, point: Vector2, origin: Vector2, direction: Vector2, stride: float, action: Action) -> void:
	var cell := cell_for(direction, stride, action)
	var size := Vector2.ONE * CELL
	var source := Rect2(Vector2(cell) * CELL, size)
	var foot := point.round()
	canvas.draw_ellipse(foot + Vector2(0, 1), 8, 3, Color("#28242a83"))
	var offset := Vector2(-16, -29)
	if row_for(direction) == 2 and direction.x < 0.0 and action != Action.HURT:
		canvas.draw_set_transform(foot - origin + Vector2(16, -29), 0.0, Vector2(-1, 1))
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, size), source)
		canvas.draw_set_transform(-origin)
	else:
		canvas.draw_texture_rect_region(SHEET, Rect2(foot + offset, size), source)
