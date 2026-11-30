extends RefCounted
const STORY = preload("res://assets/characters/story_npcs.png")
const PEDESTRIANS = preload("res://assets/characters/pedestrians.png")
enum Person { LIM, SALMAH, DEVI, AZMAN, CHAN, RAVI, ELAINE, JABBAR }
const NAMES := ["Uncle Lim","Kak Salmah","Devi","Azman","Mr Chan","Ravi","Elaine Tan","Jabbar"]
const WALK := [0,1,0,2]

static func pose(direction: Vector2, stride: float, moving: bool, fleeing: bool, fallen: bool) -> int:
	if fallen: return 5
	if fleeing: return 4
	if absf(direction.y)>absf(direction.x) and direction.y<0: return 3
	return WALK[posmod(int(stride/1.9),WALK.size())] if moving else 0

static func paint(canvas: Node2D, at: Vector2, origin: Vector2, person: int, direction: Vector2 = Vector2.DOWN, stride: float = 0.0, moving: bool = false, pedestrian: bool = false, fleeing: bool = false, fallen: bool = false) -> void:
	var row := pose(direction,stride,moving,fleeing and pedestrian,fallen and pedestrian)
	var rect := Rect2(at.round()-Vector2(16,29),Vector2(32,32))
	var source := Rect2(posmod(person,8)*32,row*32,32,32)
	canvas.draw_ellipse(at.round()+Vector2(0,1),8,3,Color("#28242a83"))
	# Generated running poses point right; mirror for leftward escape.
	if pedestrian and fleeing and not fallen and direction.x<0:
		canvas.draw_set_transform(at.round()-origin+Vector2(16,-29),0,Vector2(-1,1))
		canvas.draw_texture_rect_region(PEDESTRIANS,Rect2(0,0,32,32),source)
		canvas.draw_set_transform(-origin)
	else:
		canvas.draw_texture_rect_region(PEDESTRIANS if pedestrian else STORY,rect,source)
