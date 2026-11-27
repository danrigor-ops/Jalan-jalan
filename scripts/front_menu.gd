extends RefCounted

const BACKDROP = preload("res://assets/title/pekan_lama_title.webp")
const VIEW := Vector2(480, 270)
const INK := Color("#17262e")
const PAPER := Color("#fff0cf")
const GOLD := Color("#fac97d")
const MINT := Color("#a1d5b5")
const BUTTONS := [Rect2(32, 166, 156, 26), Rect2(32, 197, 156, 26)]
const CONTROLS_BACK := Rect2(43, 215, 125, 25)
const WORDMARK := [
	["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
	["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	["10001", "11001", "11001", "10101", "10011", "10011", "10001"]
]
const WORD := [0, 1, 2, 1, 3]
const KEY_ROWS := [
	["WASD / ARROWS", "Walk or steer"], ["E / ENTER", "Talk, interact, or cross a district"],
	["F", "Enter or exit the Saga"], ["SPACE / SHIFT", "Punch / dodge"],
	["R / U", "Collect takings / upgrade business"], ["M / TAB", "District map / business ledger"],
	["ESC", "Pause or close a panel"]
]

var selected := 0
var controls := false

func key(event: InputEventKey) -> bool:
	if controls:
		if event.keycode == KEY_ESCAPE or event.is_action("interact") or event.is_action("attack"):
			controls = false
		return false
	if event.is_action("north") or event.is_action("south"):
		selected = 1 - selected
	elif event.is_action("interact") or event.is_action("attack"):
		return activate()
	return false

func point(event: InputEvent) -> bool:
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if controls:
		if clicked and CONTROLS_BACK.has_point(event.position):
			controls = false
		return false
	for index in BUTTONS.size():
		if BUTTONS[index].has_point(event.position):
			selected = index
			if clicked:
				return activate()
			break
	return false

func activate() -> bool:
	if selected == 0:
		return true
	controls = true
	return false

func paint(canvas: Node2D, has_save: bool) -> void:
	canvas.draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, VIEW), false)
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(VIEW.x, 4)), INK)
	canvas.draw_rect(Rect2(0, 261, VIEW.x, 9), INK)
	for i in 12:
		var opacity := lerpf(0.88, 0.025, float(i) / 11.0)
		canvas.draw_rect(Rect2(i * 24, 4, 24, 257), Color(0.05, 0.10, 0.13, opacity))

	type(canvas, Vector2(33, 36), "BANDAR SERI BAYU / 1997", 10, MINT)
	canvas.draw_rect(Rect2(32, 43, 147, 1), GOLD)
	word(canvas, Vector2(32, 52), PAPER)
	word(canvas, Vector2(49, 97), GOLD)
	type(canvas, Vector2(33, 150), "E M P I R E   O F   C H A O S", 11, PAPER)
	button(canvas, BUTTONS[0], "Continue" if has_save else "Start game", selected == 0)
	button(canvas, BUTTONS[1], "Controls", selected == 1)
	type(canvas, Vector2(33, 247), "W / S  Select      Enter  Confirm", 9, PAPER)

	if controls:
		paint_controls(canvas)

static func word(canvas: Node2D, origin: Vector2, color: Color) -> void:
	const PIXEL := 5
	for index in WORD.size():
		var glyph: Array = WORDMARK[WORD[index]]
		for y in glyph.size():
			for x in 5:
				if glyph[y][x] == "1":
					var at := origin + Vector2(index * 30 + x * PIXEL, y * PIXEL)
					canvas.draw_rect(Rect2(at + Vector2(2, 3), Vector2.ONE * PIXEL), INK)
					canvas.draw_rect(Rect2(at, Vector2.ONE * PIXEL), color)

static func button(canvas: Node2D, area: Rect2, caption: String, active: bool) -> void:
	canvas.draw_rect(area, GOLD if active else INK)
	canvas.draw_rect(area, GOLD if active else Color("#90a297"), false)
	canvas.draw_rect(Rect2(area.position, Vector2(3, area.size.y)), MINT if active else Color("#54746b"))
	type(canvas, area.position + Vector2(14, 18), caption, 13, INK if active else PAPER)

static func paint_controls(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#122229a8"))
	canvas.draw_rect(Rect2(31, 24, 418, 222), INK)
	canvas.draw_rect(Rect2(31, 24, 418, 222), GOLD, false)
	type(canvas, Vector2(44, 53), "CONTROLS", 24, GOLD)
	for i in KEY_ROWS.size():
		var y := 76.0 + 20.0 * i
		type(canvas, Vector2(45, y), KEY_ROWS[i][0], 10, MINT)
		type(canvas, Vector2(166, y), KEY_ROWS[i][1], 11, PAPER)
	button(canvas, CONTROLS_BACK, "Back", true)
	type(canvas, Vector2(179, 232), "Esc or Enter", 10, PAPER)

static func type(canvas: Node2D, at: Vector2, content: String, size: int, color: Color) -> void:
	canvas.draw_string(ThemeDB.fallback_font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
