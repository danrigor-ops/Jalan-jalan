extends Node2D
## Open scenes/sprite_gallery.tscn and press F6 for an isolated art preview.
const Art = preload("res://scripts/crime_art.gd")
const Hero = preload("res://scripts/ah_hock_sprite.gd")
var clock := 0.0

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func caption(point: Vector2, content: String) -> void:
	draw_string(ThemeDB.fallback_font,point,content,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#ffedcd"))

func _draw() -> void:
	draw_rect(Rect2(0,0,480,270),Color("#414650"))
	caption(Vector2(12,17),"ERA CARS / INTACT + DAMAGED / ROTATION AND FOOT ALIGNMENT")
	for model in 8:
		var point := Vector2(60+(model%4)*120,62+(model/4)*66)
		Art.paint_car(self,point-Vector2(19,0),Vector2.ZERO,clock*0.6,model,100)
		Art.paint_car(self,point+Vector2(19,0),Vector2.ZERO,clock*0.6,model,15)
		caption(point+Vector2(-26,30),Art.NAMES[model])
	for row in 4:
		var direction: Vector2 = [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT][row]
		var point := Vector2(59+row*120,218)
		var swing := fposmod(clock,0.8)
		Art.paint_person(self,point-Vector2(23,0),Art.WEAPONS,Art.weapon_cell(direction,1,clock*15,true,0.22-swing if swing < 0.22 else 0,0))
		Art.paint_person(self,point,Art.WEAPONS,Art.weapon_cell(direction,2,clock*15,true,0,0.25-fposmod(clock,0.5)))
		Art.paint_person(self,point+Vector2(23,0),Art.OFFICER,Art.officer_cell(direction,clock,true,swing<0.2))
		caption(point+Vector2(-23,16),["SOUTH","NORTH","EAST","WEST"][row])
	Hero.paint(self,Vector2(17,260),Vector2.ZERO,Vector2.DOWN,clock*15,Hero.Action.MOVE)
	caption(Vector2(34,257),"Original Ah Hock / matching 24px body and shared foot baseline")
