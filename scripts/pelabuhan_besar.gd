extends RefCounted

const Town = preload("res://scripts/pekan_lama.gd")
const SIZE := Vector2(960, 552)
const GATE := Vector2(31, 219)
const LAND := Rect2(0, 45, 915, 507)
const MAIN_ROAD := Rect2(0, 169, 914, 101)
const DOCK_ROAD := Rect2(0, 415, 907, 42)
const COOP := Vector2(203, 155)
const WAREHOUSE := Vector2(613, 407)
const OFFICE := Vector2(742, 156)
const CANTEEN := Vector2(383, 407)
const SPARRING_YARD := Rect2(708, 446, 183, 79)
const JABBAR := Vector2(723, 460)
const BLOCKS := [
	Rect2(92, 68, 229, 72), Rect2(395, 75, 154, 67), Rect2(670, 61, 157, 82),
	Rect2(108, 309, 135, 70), Rect2(314, 310, 144, 83), Rect2(527, 299, 171, 95),
	Rect2(767, 297, 112, 100), Rect2(193, 468, 168, 58), Rect2(420, 468, 139, 58),
	Rect2(580, 468, 113, 58)
]

static func open_at(position: Vector2, radius: float) -> bool:
	if not Rect2(13, 49, 894, 486).has_point(position):
		return false
	for block: Rect2 in BLOCKS:
		if block.grow(radius).has_point(position):
			return false
	return true

static func paint(canvas: Node2D, canteen_open: bool, upgrade: bool, sparring_open: bool, berth_sign: String) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#367486"))
	canvas.draw_rect(LAND, Color("#a09a87"))
	canvas.draw_rect(Rect2(0, 45, 915, 6), Color("#d7bd89"))
	canvas.draw_rect(Rect2(908, 49, 7, 503), Color("#bfb095"))
	for x in range(13, 930, 26):
		var y := 8 + (x * 11) % 30
		canvas.draw_rect(Rect2(x, y, 11, 1), Color("#609996"))
	for y in range(56, 552, 19):
		canvas.draw_rect(Rect2(926 + y % 12, y, 17, 1), Color("#609996"))
	Town.road(canvas, MAIN_ROAD, false)
	canvas.draw_rect(DOCK_ROAD, Color("#878577"))
	for x in range(33, 886, 23):
		canvas.draw_rect(Rect2(x, 437, 13, 1), Color("#d9b66d"))
	for x in [71, 270, 493, 722, 896]:
		for y in range(279, 415, 16):
			canvas.draw_rect(Rect2(x, y, 2, 9), Color("#c1b18b"))
	var signs := [
		"KOPERASI BAYU", "BENGKEL MARIN", "PEJABAT PELABUHAN", "POS KAWALAN",
		"KANTIN DOK", "GUDANG 3", "STOR ALAT", "KARGO A", "KARGO B", "KARGO C"
	]
	var roofs := [
		Color("#5b8783"), Color("#86705d"), Color("#757287"), Color("#8d8263"),
		Color("#73665e"), Color("#a57258"), Color("#677580"), Color("#797b63"),
		Color("#66777b"), Color("#98785a")
	]
	if canteen_open:
		roofs[4] = Color("#a35e54")
	for index in BLOCKS.size():
		Town.building(canvas, BLOCKS[index], roofs[index], signs[index])
	if not berth_sign.is_empty():
		canvas.draw_rect(Rect2(688, 80, 91, 14), Town.INK)
		canvas.draw_rect(Rect2(690, 82, 87, 10), Color("#816e59"))
		canvas.draw_string(ThemeDB.fallback_font, Vector2(694, 90), berth_sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Town.LIGHT)
	for point: Vector2 in [Vector2(144, 291), Vector2(509, 383), Vector2(721, 403), Vector2(753, 338), Vector2(856, 410)]:
		for i in range(3):
			Town.crate(canvas, point + Vector2(i * 13, i % 2 * 9), Color("#ba8b59"))
	Town.gate_sign(canvas, GATE, "PEKAN LAMA", true)
	for y in [114, 335, 478]:
		canvas.draw_rect(Rect2(898, y, 51, 12), Color("#9b7654"))
		canvas.draw_rect(Rect2(906, y + 2, 4, 14), Town.INK)
		canvas.draw_rect(Rect2(942, y + 2, 4, 14), Town.INK)
	draw_boat(canvas, Vector2(333, 25))
	draw_boat(canvas, Vector2(564, 20))
	if canteen_open:
		for x in range(340, 430, 10):
			canvas.draw_rect(Rect2(x, 380, 7, 5), Color("#e9b86e"))
	if upgrade:
		for x in [340, 410]:
			canvas.draw_rect(Rect2(x, 400, 17, 6), Color("#e4b576"))
			canvas.draw_rect(Rect2(x + 2, 407, 13, 3), Color("#795548"))

	if sparring_open:
		canvas.draw_rect(SPARRING_YARD, Color("#a98b71"))
		canvas.draw_rect(SPARRING_YARD.grow(-3), Color("#e6bd80"), false)
		for point in [SPARRING_YARD.position, SPARRING_YARD.end, Vector2(708, 525), Vector2(891, 446)]:
			canvas.draw_rect(Rect2(point - Vector2(2, 2), Vector2(5, 5)), Town.INK)
		canvas.draw_string(ThemeDB.fallback_font, Vector2(738, 518), "GELANGGANG DOK", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6f5348"))

static func draw_boat(canvas: Node2D, p: Vector2) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		p + Vector2(-27, -7), p + Vector2(24, -7), p + Vector2(33, 0),
		p + Vector2(23, 7), p + Vector2(-27, 7)
	]), Color("#d8b07a"))
	canvas.draw_rect(Rect2(p + Vector2(-20, -5), Vector2(15, 10)), Color("#855b51"))
	canvas.draw_rect(Rect2(p + Vector2(3, -4), Vector2(13, 8)), Color("#7d8b81"))
