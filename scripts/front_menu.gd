extends RefCounted

const BACKDROP = preload("res://assets/title/pekan_lama_title.webp")
const LOGO = preload("res://assets/title/jalan_jalan_logo.png")
const LOGO_ORIGIN := Vector2(30, 48)
const VIEW := Vector2(480, 270)
const INK := Color("#17262e")
const PAPER := Color("#fff0cf")
const GOLD := Color("#fac97d")
const MINT := Color("#a1d5b5")
const BUTTONS := [Rect2(32, 155, 156, 24), Rect2(32, 185, 156, 24), Rect2(32, 215, 156, 24), Rect2(310, 233, 156, 22)]
const CONTROLS_BACK := Rect2(43, 215, 125, 25)
const KEY_ROWS := [
	["WASD / ARROWS", "Walk or steer"], ["E / ENTER", "Talk, interact, or cross a district"],
	["F / T", "Enter or exit car / roadside repair"], ["SPACE / SHIFT", "Attack / dodge or handbrake"],
	["Q / G / B", "Weapon / hold-up / buy arms"], ["M / V / J", "Map / optional minimap / jobs"],
	["H / N / ESC", "Street guide / cash chase / pause"]
]

var selected := 0
var start_action := "intro"
var controls := false
var gore_enabled := true
var preferences_changed := false

func key(event: InputEventKey) -> bool:
	if controls:
		if event.keycode == KEY_ESCAPE or event.is_action("interact") or event.is_action("attack"):
			controls = false
		return false
	if event.is_action("north") or event.is_action("south"):
		selected = posmod(selected + (-1 if event.is_action("north") else 1), BUTTONS.size())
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
	if selected == 3:
		gore_enabled = not gore_enabled
		preferences_changed = true
		return false
	if selected < 2:
		start_action = "intro" if selected == 0 else "continue"
		return true
	controls = true
	return false

func paint(canvas: Node2D, _has_save: bool, intro_completed: bool = false) -> void:
	canvas.draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, VIEW), false)
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(VIEW.x, 4)), INK)
	canvas.draw_rect(Rect2(0, 261, VIEW.x, 9), INK)
	for i in 12:
		var opacity := lerpf(0.88, 0.025, float(i) / 11.0)
		canvas.draw_rect(Rect2(i * 24, 4, 24, 257), Color(0.05, 0.10, 0.13, opacity))

	type(canvas, Vector2(33, 36), "BANDAR SERI BAYU / 1997", 10, MINT)
	canvas.draw_rect(Rect2(32, 43, 147, 1), GOLD)
	canvas.draw_texture(LOGO, LOGO_ORIGIN)
	button(canvas,BUTTONS[0],"Replay intro" if intro_completed else "Start story",selected == 0)
	button(canvas, BUTTONS[1], "Continue", selected == 1)
	button(canvas, BUTTONS[2], "Controls", selected == 2)
	button(canvas, BUTTONS[3], "Gore: "+("ON" if gore_enabled else "OFF"),selected == 3)
	type(canvas, Vector2(33, 247), "W / S  Select      Enter  Confirm", 9, PAPER)

	if controls:
		paint_controls(canvas)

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
