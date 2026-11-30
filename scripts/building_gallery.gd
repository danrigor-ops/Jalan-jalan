extends Node2D
## Open this scene and press F6 to review buildings at their world size.
const Art = preload("res://scripts/kopitiam_street.gd")
const People = preload("res://scripts/npc_art.gd")
const Cars = preload("res://scripts/crime_art.gd")
var clock := 0.0
func _process(dt: float) -> void:
	clock += dt
	queue_redraw()
func caption(point: Vector2, content: String) -> void:
	draw_string(ThemeDB.fallback_font,point,content,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#ffedcd"))
func _draw() -> void:
	draw_rect(Rect2(0,0,480,270),Color("#617961"))
	caption(Vector2(10,17),"BUILDING PACK / NATIVE WORLD SCALE / SOUTH-FACING ENTRANCES")
	Art.building(self,Rect2(10,40,105,69),"KASET 97")
	Art.building(self,Rect2(160,40,112,82),"BENGKEL CHAN")
	Art.building(self,Rect2(315,40,125,83),"KOPITIAM LIM")
	People.paint(self,Vector2(63,133),Vector2.ZERO,People.Person.DEVI)
	People.paint(self,Vector2(216,137),Vector2.ZERO,People.Person.CHAN)
	People.paint(self,Vector2(377,137),Vector2.ZERO,People.Person.LIM)
	Art.building(self,Rect2(10,158,115,76),"GERAI SALMAH")
	Art.building(self,Rect2(160,158,112,76),"CHOP SHOP")
	Art.building(self,Rect2(315,158,105,69),"KASET 97")
	Art.paint_kaset_state(self,Rect2(315,158,105,69),true,1)
	People.paint(self,Vector2(67,250),Vector2.ZERO,People.Person.SALMAH)
	Cars.paint_car(self,Vector2(216,249),Vector2.ZERO,0,4)
	caption(Vector2(313,248),"Neon business upgrade")
	caption(Vector2(10,266),"Original kopitiam is shown for scale and style comparison")
