extends RefCounted
## Generated building and prop art. Physics stays owned by PekanLama.
const ROAD = preload("res://assets/environment/road.png")
const PAVEMENT = preload("res://assets/environment/pavement.png")
const BUILDINGS := {
	"KEDAI RUNCIT": preload("res://assets/environment/grocery.png"),
	"KOPITIAM LIM": preload("res://assets/environment/kopitiam.png"),
	"DOBI": preload("res://assets/environment/laundry.png"),
	"KASET 97": preload("res://assets/environment/kaset_97.png"),
	"BENGKEL CHAN": preload("res://assets/environment/bengkel_chan.png"),
	"GERAI SALMAH": preload("res://assets/environment/gerai_salmah.png"),
	"CHOP SHOP": preload("res://assets/environment/chop_shop.png")
}
# Sign rectangles measured on the normalized art, keeping entrances unobscured.
const SIGN_BOARDS := {
	"KASET 97": {"area":Rect2(30,31,45,7),"font_size":7,"text":"KASET 97"},
	"BENGKEL CHAN": {"area":Rect2(32,40,49,7),"font_size":6,"text":"BENGKEL CHAN"},
	"GERAI SALMAH": {"area":Rect2(42,32,31,6),"font_size":6,"text":"SALMAH"},
	"CHOP SHOP": {"area":Rect2(31,35,50,7),"font_size":7,"text":"CHOP SHOP"}
}
const PROPS := {
	"table": preload("res://assets/environment/cafe_table.png"),
	"menu": preload("res://assets/environment/menu.png"),
	"bin": preload("res://assets/environment/bin.png"),
	"plant": preload("res://assets/environment/plant.png"),
	"banana": preload("res://assets/environment/banana.png"),
	"bench": preload("res://assets/environment/bench.png"),
	"drain": preload("res://assets/environment/drain.png"),
	"crates": preload("res://assets/environment/crates.png"),
	"lamp": preload("res://assets/environment/lamp.png"),
	"bicycle": preload("res://assets/environment/bicycle.png"),
	"cat": preload("res://assets/environment/cat.png"),
	"awning": preload("res://assets/environment/awning_red.png")
}
# Prop baselines are outside the clear approach to Lim, the shop and the Saga.
const PLACEMENTS := [
	["plant", Vector2(163, 153)], ["banana", Vector2(309, 153)],
	["bin", Vector2(19, 159)], ["bench", Vector2(116, 155)],
	["menu", Vector2(281, 155)], ["crates", Vector2(46, 151)],
	["bicycle", Vector2(385, 153)], ["cat", Vector2(414, 154)],
	["lamp", Vector2(73, 166)], ["lamp", Vector2(373, 167)],
	["drain", Vector2(153, 175)], ["drain", Vector2(310, 175)],
	["drain", Vector2(399, 175)]
]

static func pavement(canvas: Node2D, rect: Rect2) -> void:
	canvas.draw_texture_rect(PAVEMENT, rect, true)

static func road(canvas: Node2D, rect: Rect2) -> void:
	canvas.draw_texture_rect(ROAD, rect, true)

static func building(canvas: Node2D, rect: Rect2, title: String) -> bool:
	if not BUILDINGS.has(title):
		return false
	canvas.draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color("#362c3748"))
	canvas.draw_texture_rect(BUILDINGS[title], rect, false)
	var font := ThemeDB.fallback_font
	if SIGN_BOARDS.has(title):
		var board: Dictionary = SIGN_BOARDS[title]
		var area: Rect2 = board.area
		area.position += rect.position
		var label: String = board.text
		var label_width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,board.font_size).x
		canvas.draw_string(font,Vector2(area.get_center().x-label_width/2,area.end.y-1).round(),label,HORIZONTAL_ALIGNMENT_LEFT,-1,board.font_size,Color("#ffe5ad"))
		return true
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	# Text is rendered by Godot so location names stay legible.
	var center := rect.get_center().x
	canvas.draw_rect(Rect2(center - width / 2 - 3, rect.end.y - 39, width + 6, 10), Color("#292a35"))
	canvas.draw_string(font, Vector2(center - width / 2, rect.end.y - 31), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe5ad"))
	return true

static func prop(canvas: Node2D, name: String, baseline: Vector2) -> void:
	var texture: Texture2D = PROPS[name]
	canvas.draw_texture(texture, (baseline - Vector2(texture.get_width() / 2.0, texture.get_height())).round())

static func paint_props(canvas: Node2D, upgraded: bool, level: int) -> void:
	for placement: Array in PLACEMENTS:
		prop(canvas, placement[0], placement[1])
	if upgraded:
		canvas.draw_texture_rect(PROPS["awning"], Rect2(179, 113, 115, 18), false)
	if level > 0:
		prop(canvas, "table", Vector2(197, 163))
		prop(canvas, "table", Vector2(264, 163))

static func paint_kaset_state(canvas: Node2D, rect: Rect2, opened: bool, level: int) -> void:
	if opened:
		for offset: Vector2 in [Vector2(6,46),Vector2(75,46)]:
			canvas.draw_rect(Rect2(rect.position+offset,Vector2(22,1)),Color("#e1af75"))
	if level>0:
		var area: Rect2 = SIGN_BOARDS["KASET 97"].area
		area.position += rect.position
		canvas.draw_rect(area.grow(1),Color("#f39ca5"),false,1)
