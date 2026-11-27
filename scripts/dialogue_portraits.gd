extends RefCounted

const SHEET = preload("res://assets/portraits/dialogue_atlas.png")
const CELL := 64
const PORTRAITS := {
	"AH HOCK": Vector2i(0, 0),
	"UNCLE LIM": Vector2i(1, 0),
	"KAK SALMAH": Vector2i(2, 0),
	"DEVI": Vector2i(0, 1),
	"AZMAN": Vector2i(1, 1),
	"MR CHAN": Vector2i(2, 1),
	"RAVI": Vector2i(0, 2),
	"ELAINE TAN": Vector2i(1, 2),
	"JABBAR": Vector2i(2, 2)
}

static func has_portrait(speaker: String) -> bool:
	return PORTRAITS.has(speaker)

static func portrait_region(speaker: String) -> Rect2:
	return Rect2(Vector2(PORTRAITS[speaker]) * CELL, Vector2.ONE * CELL)

static func draw_face(canvas: Node2D, speaker: String, area: Rect2, flip: bool = false) -> void:
	canvas.draw_rect(area.grow(1), Color("#a19577"))
	var source := portrait_region(speaker)
	if flip:
		canvas.draw_set_transform(Vector2(area.end.x, area.position.y), 0.0, Vector2(-1, 1))
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, area.size), source)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect_region(SHEET, area, source)

static func make_paragraph(message: String, width: float) -> TextParagraph:
	var result := TextParagraph.new()
	result.width = width
	result.add_string(message, ThemeDB.fallback_font, 12)
	return result
