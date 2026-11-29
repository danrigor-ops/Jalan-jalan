extends RefCounted

const Town = preload("res://scripts/pekan_lama.gd")
const Port = preload("res://scripts/pelabuhan_besar.gd")
const WATER := Color("#304c58")
const LAND := Color("#3b4847")
const ROAD := Color("#636b65")
const BLOCK := Color("#29383e")
const BORDER := Color("#8b998f")
const INK := Color("#1e2830")
const YOU := Color("#a0e1bc")
const SAGA := Color("#f8e8c9")
const GOAL := Color("#ffcd73")
const EXIT := Color("#8cc7ef")

enum Marker { PLAYER, VEHICLE, OBJECTIVE, GATE }

var port := false
var unlocked := false
var player := Vector2.ZERO
var heading := Vector2.DOWN
var vehicle := Vector2.ZERO
var parked_here := false
var target := Vector2.ZERO
var extra_points: Array[Dictionary] = []

func draw(canvas: Node2D, bounds: Rect2, detailed: bool = false) -> void:
	var size := Port.SIZE if port else Town.SIZE
	var fitted := (size * minf(bounds.size.x / size.x, bounds.size.y / size.y)).round()
	bounds = Rect2((bounds.get_center() - fitted / 2.0).round(), fitted)
	canvas.draw_rect(bounds, WATER)
	var land := Port.LAND if port else Rect2(0, 48, Town.SIZE.x, Town.WATERFRONT.position.y - 48)
	canvas.draw_rect(project_rect(land, bounds, size), LAND)
	var roads := [Port.MAIN_ROAD, Port.DOCK_ROAD] if port else Town.ROADS
	for road: Rect2 in roads:
		canvas.draw_rect(project_rect(road, bounds, size), ROAD)
	var blocks := Port.BLOCKS if port else Town.BLOCKS + Town.SOUTH_BLOCKS
	for block: Rect2 in blocks:
		canvas.draw_rect(project_rect(block, bounds, size), BLOCK)
	if port:
		canvas.draw_rect(project_rect(Port.SPARRING_YARD, bounds, size), Color("#655d51"), false)
	else:
		canvas.draw_rect(project_rect(Town.GARDENS, bounds, size), Color("#567458"))
		canvas.draw_rect(project_rect(Town.NIGHT_MARKET, bounds, size), Color("#765c50"), false)
	canvas.draw_rect(bounds, BORDER, false)

	var gate := Port.GATE if port else Town.GATE
	if unlocked:
		var gate_pos := project_point(gate, bounds, size)
		draw_marker(canvas, gate_pos, Marker.GATE, detailed)
	for extra in extra_points:
		var at := project_point(extra.pos,bounds,size)
		canvas.draw_circle(at,2,extra.color)
		if detailed and not String(extra.get("label","")).is_empty():
			canvas.draw_string(ThemeDB.fallback_font,at+Vector2(4,-3),extra.label,HORIZONTAL_ALIGNMENT_LEFT,-1,8,extra.color)
	if target != Vector2.ZERO:
		draw_marker(canvas, project_point(target, bounds, size), Marker.OBJECTIVE, detailed)
	if parked_here:
		draw_marker(canvas, project_point(vehicle, bounds, size), Marker.VEHICLE, detailed)
	draw_marker(canvas, project_point(player, bounds, size), Marker.PLAYER, detailed, heading)

static func project_point(point: Vector2, bounds: Rect2, size: Vector2) -> Vector2:
	return (bounds.position + point / size * bounds.size).round()

static func project_rect(block: Rect2, bounds: Rect2, size: Vector2) -> Rect2:
	var top_left := project_point(block.position, bounds, size)
	return Rect2(top_left, project_point(block.end, bounds, size) - top_left)

static func draw_marker(canvas: Node2D, at: Vector2, marker: Marker, large: bool, direction: Vector2 = Vector2.UP) -> void:
	var size := 5.0 if large else 3.0
	match marker:
		Marker.PLAYER:
			var wing := direction.orthogonal()
			canvas.draw_colored_polygon(PackedVector2Array([
				at + direction * (size + 2.0),
				at - direction * size + wing * (size + 1.0),
				at - direction * size - wing * (size + 1.0)
			]), INK)
			canvas.draw_colored_polygon(PackedVector2Array([
				at + direction * size,
				at - direction * (size - 1.0) + wing * size,
				at - direction * (size - 1.0) - wing * size
			]), YOU)
		Marker.VEHICLE:
			var body := Rect2(at - Vector2(size, 2), Vector2(size * 2.0 + 1.0, 5))
			canvas.draw_rect(body.grow(1), INK)
			canvas.draw_rect(body, SAGA)
			canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), WATER)
		Marker.OBJECTIVE:
			canvas.draw_colored_polygon(diamond(at, size + 2.0), INK)
			canvas.draw_colored_polygon(diamond(at, size), GOAL)
		Marker.GATE:
			var square := Rect2(at - Vector2.ONE * (size + 1.0), Vector2.ONE * (size + 1.0) * 2.0)
			canvas.draw_rect(square, INK)
			canvas.draw_rect(square, EXIT, false)

static func diamond(center: Vector2, size: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2.UP * size, center + Vector2.RIGHT * size,
		center + Vector2.DOWN * size, center + Vector2.LEFT * size
	])
