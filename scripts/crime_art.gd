extends RefCounted
## Fixed-cell runtime atlases derived from the approved generated source sheets.
const CARS = preload("res://assets/vehicles/era_cars.png")
const POLICE_CAR = preload("res://assets/vehicles/police_car.png")
const OFFICER = preload("res://assets/characters/police_officer.png")
const WEAPONS = preload("res://assets/characters/ah_hock_weapons.png")
# Preserve old model IDs 0 Saga, 1 hatchback and 2 panel van.
const NAMES := ["Saga", "Satria", "Panel van", "Iswara", "Wira", "Perdana", "Kancil", "Pickup"]
const SPEEDS := [220.0,270.0,175.0,225.0,245.0,255.0,205.0,195.0]
const COLORS := [Color("#cdae78"),Color("#659d92"),Color("#ddd0a8"),Color("#b8b9c0"),Color("#943d57"),Color("#414b76"),Color("#acc574"),Color("#d8d8d4")]
const WALK := [0,1,0,2]

static func direction_row(direction: Vector2) -> int:
	if absf(direction.x) > absf(direction.y):
		return 3 if direction.x < 0 else 2
	return 1 if direction.y < 0 else 0

static func car_region(model: int, hp: float) -> Rect2:
	return Rect2(clampi(model,0,NAMES.size()-1)*64,64 if hp < 45.0 else 0,64,64)

static func paint_car(canvas: Node2D, point: Vector2, origin: Vector2, angle: float, model: int, hp: float = 100.0, police: bool = false, flash: bool = false) -> void:
	# Source noses face down; the driving controller defines angle zero as right.
	canvas.draw_set_transform((point-origin).round(),angle-PI/2.0)
	canvas.draw_ellipse(Vector2(1,2),10,17,Color("#191b2650"))
	var source := Rect2(64 if hp < 45 else 0,0,64,64) if police else car_region(model,hp)
	canvas.draw_texture_rect_region(POLICE_CAR if police else CARS,Rect2(-32,-32,64,64),source)
	if police:
		canvas.draw_rect(Rect2(-5,-2,5,3),Color("#ff5656") if flash else Color("#678cff"))
		canvas.draw_rect(Rect2(0,-2,5,3),Color("#678cff") if flash else Color("#ff5656"))
	canvas.draw_set_transform(-origin)

static func weapon_cell(direction: Vector2, weapon: int, stride: float, walking: bool, swing: float, shot: float) -> Vector2i:
	var col := 0
	if weapon == 1:
		if swing > 0:
			col = 3 if swing > 0.12 else 4
		elif walking:
			col = WALK[int(stride/1.9)%WALK.size()]
	else:
		col = 6 if shot > 0.16 else (7 if walking and int(stride/1.9)%2 == 1 else 5)
	return Vector2i(col,direction_row(direction))

static func officer_cell(direction: Vector2, clock: float, moving: bool, attacking: bool, fallen: bool = false) -> Vector2i:
	var col := 7 if fallen else (6 if attacking else 0)
	if moving and not attacking and not fallen:
		col = 3 if int(clock*9)%2 == 0 else 4
	return Vector2i(col,direction_row(direction))

static func paint_person(canvas: Node2D, point: Vector2, sheet: Texture2D, cell: Vector2i) -> void:
	canvas.draw_ellipse(point.round()+Vector2(0,1),8,3,Color("#28242a83"))
	canvas.draw_texture_rect_region(sheet,Rect2(point.round()-Vector2(16,29),Vector2(32,32)),Rect2(Vector2(cell)*32,Vector2(32,32)))
