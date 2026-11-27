extends RefCounted

const SIZE := Vector2(960, 552)
const SHOP := Vector2(231, 151)
const MARKET := Vector2(740, 375)
const DRIVEWAY := Vector2(192, 203)
const WORKSHOP := Vector2(874, 152)
const DEPOT := Vector2(616, 439)
const KASET := Vector2(744, 153)
const TAPE_SUPPLIER := Vector2(599, 386)
const GATE := Vector2(927, 220)
const MAIN_ROAD := Rect2(0, 169, 960, 101)
const CROSS_ROAD := Rect2(451, 49, 60, 503)
const INK := Color("#242632")
const LIGHT := Color("#ffe5ad")
const BLOCKS := [
	Rect2(29, 65, 117, 74), Rect2(174, 56, 125, 83), Rect2(327, 80, 105, 59),
	Rect2(530, 56, 132, 83), Rect2(692, 70, 105, 69), Rect2(820, 57, 112, 82),
	Rect2(32, 298, 143, 84), Rect2(216, 309, 122, 73), Rect2(103, 442, 235, 70),
	Rect2(543, 294, 114, 79), Rect2(686, 288, 115, 76), Rect2(835, 312, 95, 91),
	Rect2(551, 453, 125, 67), Rect2(802, 458, 129, 62)
]

static func open_at(position: Vector2, radius: float) -> bool:
	if not Rect2(Vector2(13, 46), SIZE - Vector2(26, 61)).has_point(position):
		return false
	for block: Rect2 in BLOCKS:
		if block.grow(radius).has_point(position):
			return false
	return true

static func paint(canvas: Node2D, upgraded: bool, kaset_open: bool, kopitiam_level: int, kaset_level: int, gate_open: bool) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#61916c"))
	canvas.draw_rect(Rect2(0, 0, 960, 48), Color("#387d86"))
	for x in range(0, 950, 20):
		var y := 10 + (x * 13) % 25
		canvas.draw_rect(Rect2(x, y, 13, 1), Color("#61a6a1"))
	canvas.draw_rect(Rect2(0, 42, 960, 8), Color("#bbb087"))
	for plot: Rect2 in [Rect2(14, 53, 433, 114), Rect2(514, 53, 432, 114),
			Rect2(14, 279, 424, 131), Rect2(518, 279, 428, 151),
			Rect2(14, 426, 424, 106), Rect2(518, 436, 428, 96)]:
		canvas.draw_rect(plot, Color("#b9a980"))
		canvas.draw_rect(plot.grow(-3), Color("#dbbf90"))
		for x in range(int(plot.position.x) + 6, int(plot.end.x) - 4, 16):
			canvas.draw_line(Vector2(x, plot.position.y + 3), Vector2(x, plot.end.y - 3), Color("#d0b485"))
	road(canvas, MAIN_ROAD, false)
	road(canvas, CROSS_ROAD, true)
	for x in [409, 531]:
		for y in range(179, 258, 13):
			canvas.draw_rect(Rect2(x, y, 9, 6), Color("#b3b8a7"))
	for x in range(467, 505, 9):
		canvas.draw_rect(Rect2(x, 149, 4, 12), Color("#b3b8a7"))
		canvas.draw_rect(Rect2(x, 275, 4, 12), Color("#b3b8a7"))
	var roofs := ["#997468", "#367a6c", "#a36449", "#b3874f", "#637a83", "#a26457",
		"#627d68", "#a27866", "#969564", "#81895a", "#ba7052", "#8b776c", "#b08460", "#587879"]
	var signs := ["KEDAI RUNCIT", "KOPITIAM LIM", "DOBI", "KLINIK BAYU", "KASET 97", "BENGKEL CHAN",
		"BORONG", "KEDAI UBAT", "PANGSAPURI", "PASAR BAYU", "GERAI SALMAH", "STOR PASAR",
		"BAS BAYU", "DEWAN"]
	for index in BLOCKS.size():
		var roof := Color(roofs[index])
		if index == 1 and upgraded:
			roof = Color("#478d74")
		if index == 4 and kaset_open:
			roof = Color("#875c82")
		building(canvas, BLOCKS[index], roof, signs[index])
	for point: Vector2 in [Vector2(157, 106), Vector2(311, 127), Vector2(675, 125), Vector2(814, 132),
			Vector2(69, 454), Vector2(390, 347), Vector2(884, 430), Vector2(705, 496), Vector2(923, 270),
			Vector2(40, 417), Vector2(414, 63), Vector2(933, 158)]:
		tree(canvas, point)
	for point: Vector2 in [Vector2(73, 166), Vector2(373, 167), Vector2(561, 166), Vector2(867, 166),
			Vector2(151, 280), Vector2(352, 279), Vector2(626, 279), Vector2(818, 279)]:
		canvas.draw_rect(Rect2(point + Vector2(1, 0), Vector2(8, 2)), Color("#927d64"))
		canvas.draw_rect(Rect2(point - Vector2(1, 13), Vector2(2, 14)), INK)
		canvas.draw_rect(Rect2(point - Vector2(4, 15), Vector2(7, 3)), LIGHT)
	canvas.draw_rect(Rect2(716, 408, 46, 6), Color("#7f5140"))
	crate(canvas, WORKSHOP + Vector2(-25, 5), Color("#8e9da4"))
	for x in range(557, 673, 23):
		canvas.draw_rect(Rect2(x, 435, 12, 1), Color("#f6da99"))
	for point: Vector2 in [Vector2(669, 351), Vector2(823, 373), Vector2(821, 392), Vector2(550, 393)]:
		crate(canvas, point)
	if upgraded:
		for index in range(9):
			canvas.draw_rect(Rect2(178 + index * 13, 127, 10, 5), Color("#f2cc75") if index % 2 == 0 else Color("#b96051"))
		crate(canvas, Vector2(277, 153), Color("#74a870"))

	if kaset_open:
		canvas.draw_rect(Rect2(733, 125, 22, 12), Color("#65465d"))
		canvas.draw_rect(Rect2(735, 127, 18, 8), Color("#daa86b"))
		for x in [708, 770]:
			canvas.draw_rect(Rect2(x, 124, 11, 5), Color("#e1af75"))
		for index in range(3):
			crate(canvas, KASET + Vector2(20 + 6 * index, -7), Color("#a96b7e"))
		canvas.draw_rect(Rect2(719, 146, 10, 3), Color("#e1af75"))

	if kopitiam_level > 0:
		for x in [199, 261]:
			canvas.draw_rect(Rect2(x, 145, 14, 6), Color("#a67453"))
			canvas.draw_rect(Rect2(x + 2, 153, 10, 3), Color("#e2b573"))
	if kaset_level > 0:
		canvas.draw_rect(Rect2(757, 105, 32, 11), Color("#5a415e"))
		canvas.draw_rect(Rect2(757, 105, 32, 11), Color("#f39ca5"), false)
		canvas.draw_string(ThemeDB.fallback_font, Vector2(762, 113), "KASET", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#f5a6c2"))
	gate_sign(canvas, GATE, "PELABUHAN BESAR" if gate_open else "PORT ROAD CLOSED", false)

static func gate_sign(canvas: Node2D, at: Vector2, title: String, left: bool) -> void:
	var x := 14.0 if left else at.x - 85.0
	var y := at.y - 51.0
	canvas.draw_rect(Rect2(x + 7, y + 8, 2, 14), INK)
	canvas.draw_rect(Rect2(x, y, 100, 12), INK)
	canvas.draw_rect(Rect2(x + 1, y + 1, 98, 10), Color("#497355"))
	canvas.draw_string(ThemeDB.fallback_font, Vector2(x + 5, y + 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LIGHT)

static func road(canvas: Node2D, rect: Rect2, vertical: bool) -> void:
	canvas.draw_rect(rect, Color("#5b6062"))
	if vertical:
		for y in range(int(rect.position.y) + 6, int(rect.end.y) - 9, 22):
			if y < 159 or y > 271:
				canvas.draw_rect(Rect2(rect.get_center().x, y, 1, 10), Color("#d6ba74"))
		return
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5)), Color("#a49c87"))
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 5, rect.size.x, 5), Color("#a49c87"))
	for x in range(8, 945, 24):
		if x < 406 or x > 540:
			canvas.draw_rect(Rect2(x, rect.get_center().y + 1, 11, 1), Color("#d6ba74"))

static func building(canvas: Node2D, rect: Rect2, roof: Color, label: String) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(5, 6), rect.size), Color("#8e795f"))
	canvas.draw_rect(rect, INK)
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4)), Color("#e5c49a"))
	var roof_height := int(rect.size.y * 0.58)
	var top := Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, roof_height))
	canvas.draw_rect(top, roof)
	canvas.draw_rect(Rect2(top.position, Vector2(top.size.x, 3)), roof.lightened(0.25))
	for y in range(8, roof_height, 5):
		canvas.draw_line(top.position + Vector2(0, y), top.position + Vector2(top.size.x - 1, y), roof.darkened(0.16))
		for x in range(2 + (y % 2) * 5, int(top.size.x) - 2, 10):
			canvas.draw_rect(Rect2(top.position + Vector2(x, y - 3), Vector2(1, 3)), roof.darkened(0.12))
	var center := rect.get_center().x
	canvas.draw_rect(Rect2(center - 11, rect.end.y - 17, 22, 15), Color("#444f4b"))
	canvas.draw_rect(Rect2(center - 7, rect.end.y - 16, 14, 14), Color("#656e59"))
	for x in [rect.position.x + 9, rect.end.x - 27]:
		canvas.draw_rect(Rect2(x, rect.end.y - 16, 17, 9), Color("#454950"))
		canvas.draw_rect(Rect2(x + 1, rect.end.y - 15, 15, 5), Color("#84a3a0"))
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	canvas.draw_rect(Rect2(center - width / 2 - 4, rect.end.y - 29, width + 8, 11), INK)
	canvas.draw_string(font, Vector2(center - width / 2, rect.end.y - 21), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LIGHT)

static func tree(canvas: Node2D, point: Vector2) -> void:
	canvas.draw_ellipse(point + Vector2(4, 2), 12, 5, Color("#9e9f71"))
	canvas.draw_rect(Rect2(point - Vector2(2, 13), Vector2(4, 15)), Color("#715740"))
	canvas.draw_circle(point - Vector2(0, 17), 10, Color("#3b6955"))
	canvas.draw_circle(point - Vector2(4, 19), 7, Color("#5d8c59"))
	canvas.draw_rect(Rect2(point - Vector2(7, 24), Vector2(7, 3)), Color("#88a563"))

static func crate(canvas: Node2D, point: Vector2, color: Color = Color("#c08d56")) -> void:
	canvas.draw_rect(Rect2(point - Vector2(5, 8), Vector2(11, 9)), INK)
	canvas.draw_rect(Rect2(point - Vector2(4, 7), Vector2(9, 7)), color)
	canvas.draw_line(point - Vector2(3, 1), point + Vector2(4, -6), color.darkened(0.33))

static func person(canvas: Node2D, point: Vector2, shirt: Color, direction: Vector2, stride: float = 0.0) -> void:
	var p := point.round()
	var step := roundf(sin(stride) * 2.0)
	canvas.draw_ellipse(p + Vector2(0, 1), 7, 3, Color("#29272970"))
	canvas.draw_rect(Rect2(p + Vector2(-4, -5 + step), Vector2(3, 6)), INK)
	canvas.draw_rect(Rect2(p + Vector2(1, -5 - step), Vector2(3, 6)), INK)
	canvas.draw_rect(Rect2(p - Vector2(6, 13), Vector2(12, 9)), INK)
	canvas.draw_rect(Rect2(p - Vector2(5, 12), Vector2(10, 6)), shirt)
	canvas.draw_rect(Rect2(p - Vector2(5, 21), Vector2(10, 10)), INK)
	canvas.draw_rect(Rect2(p - Vector2(4, 18), Vector2(8, 6)), Color("#e1a477"))
	canvas.draw_rect(Rect2(p - Vector2(4, 20), Vector2(8, 3)), Color("#42343b"))
	if direction.y >= -0.3:
		canvas.draw_rect(Rect2(p + Vector2(roundf(direction.x * 2.0), -16), Vector2(1, 2)), INK)

static func car(canvas: Node2D, point: Vector2, angle: float, body: Color = Color("#cdae78"), saga: bool = true) -> void:
	canvas.draw_set_transform(point.round(), angle)
	canvas.draw_rect(Rect2(-16, -8, 34, 18), Color("#29272970"))
	for x in [-10, 9]:
		canvas.draw_rect(Rect2(x - 3, -9, 6, 18), INK)
	canvas.draw_rect(Rect2(-17, -7, 34, 14), INK)
	canvas.draw_rect(Rect2(-16, -6, 32, 12), body)
	canvas.draw_rect(Rect2(-8, -5, 15, 10), Color("#526975"))
	canvas.draw_rect(Rect2(-5, -4, 9, 8), body.lightened(0.22))
	if saga:
		canvas.draw_rect(Rect2(7, -4, 6, 2), Color("#9f5c47"))
	canvas.draw_rect(Rect2(-16, 2, 4, 3), Color("#995344"))
	canvas.draw_rect(Rect2(14, -5, 2, 3), LIGHT)
	canvas.draw_rect(Rect2(14, 2, 2, 3), LIGHT)
