extends Node2D
## F6 this scene to review NPC states and the cosmetic-only gore switch.
const Art = preload("res://scripts/npc_art.gd")
const Blood = preload("res://scripts/pixel_blood.gd")
var blood := Blood.new()
var district := 0
var chapter := {"room":""}
var clock := 0.0
var next_hit := 0.0
func _ready() -> void:
	blood.load_settings()
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode==KEY_G:
		blood.set_enabled(not blood.enabled)
func _process(dt: float) -> void:
	clock += dt
	blood.tick(dt)
	next_hit -= dt
	if next_hit<=0:
		next_hit = 1.2
		blood.emit_hit(self,Vector2(450,233),Vector2.RIGHT,true)
	queue_redraw()
func caption(point: Vector2, content: String) -> void:
	draw_string(ThemeDB.fallback_font,point,content,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#ffedcd"))
func _draw() -> void:
	draw_rect(Rect2(0,0,480,270),Color("#414650"))
	blood.paint_stains(self)
	caption(Vector2(12,16),"NPC SPRITES / G TOGGLE GORE: "+("ON" if blood.enabled else "OFF"))
	for person in 8:
		var x := 30+person*60
		Art.paint(self,Vector2(x,59),Vector2.ZERO,person,Vector2.DOWN,clock*14,true)
		caption(Vector2(x-25,76),Art.NAMES[person])
		Art.paint(self,Vector2(x,121),Vector2.ZERO,person,Vector2.DOWN,clock*14,true,true)
		Art.paint(self,Vector2(x,177),Vector2.ZERO,person,Vector2.LEFT,clock*14,true,true,true)
		Art.paint(self,Vector2(x,233),Vector2.ZERO,person,Vector2.DOWN,0,false,true,false,true)
	blood.paint_particles(self)
	caption(Vector2(12,260),"Story contacts / walking pedestrians / fleeing / fallen + pixel blood")
