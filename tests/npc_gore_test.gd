extends SceneTree
var failures := 0
var checks := 0
var originals: Dictionary = {}
var game
const FILES := ["user://pekan_lama.cfg","user://preferences.cfg"]
class PaintProbe extends RefCounted:
	var district := 0
	var chapter := {"room":""}
	var draws := 0
	func draw_rect(_rect: Rect2, _color: Color) -> void:
		draws += 1
func _initialize() -> void:
	for path in FILES:
		if FileAccess.file_exists(path): originals[path] = FileAccess.get_file_as_bytes(path)
		DirAccess.remove_absolute(path)
	call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)
func fresh():
	var instance = load("res://main.tscn").instantiate()
	root.add_child(instance)
	instance.set_physics_process(false)
	instance.game_audio.enabled = false
	return instance
func key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event
func run() -> void:
	game = fresh()
	var blood = game.crime.blood
	check(blood.enabled,"Gore defaults on when no preference exists")
	check(game.NpcArt.STORY.get_size() == Vector2(256,128),"Named NPC atlas loaded")
	check(game.NpcArt.PEDESTRIANS.get_size() == Vector2(256,192),"Pedestrian atlas loaded")
	var people: Array[int] = []
	for walker in game.town_life.walkers: people.append(walker.person)
	for person in 8: check(person in people,"Each pedestrian design is used")
	# Exercise the real title click route, not just its underlying setting.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.front_menu.BUTTONS[3].get_center()
	game._unhandled_input(click)
	check(not blood.enabled and not game.front_menu.gore_enabled,"Title gore button toggles off")
	var restored = fresh()
	check(not restored.crime.blood.enabled,"Gore choice persists across reload")
	restored.free()
	game.title_open = false
	game.paused = true
	var cash: int = game.cash
	game._unhandled_key_input(key(KEY_G))
	check(blood.enabled,"Pause G toggles on")
	check(game.paused and game.cash == cash and game.crime.robbery == -1,"Pause toggle cannot start a hold-up")
	game.paused = false
	game.p = Vector2(400,220)
	game.facing = Vector2.RIGHT
	var foe = game.Fighter.new(game.Fighter.Kind.BRAWLER,Vector2(420,220),3,3)
	game.foes.assign([foe])
	game.attack()
	check(foe.hp == 2 and not blood.particles.is_empty(),"Melee damage emits blood")
	check(not blood.stains.is_empty(),"Melee leaves pixel stain")
	# Turning off removes all current effects and suppresses subsequent effects.
	game.set_gore(false)
	check(blood.particles.is_empty() and blood.stains.is_empty(),"Off clears bursts and stains immediately")
	game.p = foe.pos-Vector2(20,0)
	game.swing_time = 0
	game.attack()
	check(foe.hp == 1 and blood.particles.is_empty() and blood.stains.is_empty(),"Off preserves combat damage without blood")
	check(not game.crime.effects.is_empty(),"Off keeps normal impact feedback")
	# Guarded and invulnerable hits never produce blood.
	game.set_gore(true)
	blood.clear()
	var heavy = game.Fighter.new(game.Fighter.Kind.HEAVY,Vector2(420,220),5,3)
	heavy.wind_up(Vector2.LEFT)
	game.foes.assign([heavy])
	game.swing_time = 0
	game.attack()
	check(heavy.hp == 5 and blood.particles.is_empty(),"Guard blocks blood as well as damage")
	game.health = 5
	game.invulnerable_time = 1
	game.take_hit(heavy)
	check(game.health == 5 and blood.particles.is_empty(),"Invulnerability prevents false blood")
	game.invulnerable_time = 0
	game.take_hit(heavy)
	check(game.health == 4 and not blood.particles.is_empty(),"Player damage emits blood")
	game.foes.clear()
	game.invulnerable_time = 0
	# Bullet hit behaviour with the effect enabled and disabled.
	game.p = Vector2(400,220)
	game.facing = Vector2.RIGHT
	game.crime.pistol = true
	game.crime.weapon = 2
	game.crime.ammo = 5
	game.current_life().walkers.assign([game.current_life().walkway(Vector2(440,220),Vector2(540,220),20,Color.WHITE,0)])
	var walker: Dictionary = game.current_life().walkers[0]
	blood.clear()
	game.crime.shot_wait = 0
	game.crime.fire(game)
	for i in 10: game.crime.update_bullets(game,1.0/60)
	check(walker.fallen > 0 and not blood.particles.is_empty(),"Bullet casualty emits blood")
	game.set_gore(false)
	walker.fallen = 0
	game.crime.shot_wait = 0
	game.crime.fire(game)
	for i in 10: game.crime.update_bullets(game,1.0/60)
	check(walker.fallen > 0 and blood.particles.is_empty(),"Bullet casualty remains with gore off")
	# Actual high-speed car path records every struck person once.
	game.set_gore(true)
	walker.fallen = 0
	walker.pos = Vector2(420,220)
	game.driving = true
	game.car_p = Vector2(400,220)
	game.p = game.car_p
	game.car_district = 0
	game.car_velocity = Vector2(160,0)
	blood.clear()
	game.drive_car(Vector2.RIGHT,0.1)
	check(walker.fallen > 0 and game.current_life().impact_points.size() == 1,"Car reports struck pedestrian")
	check(not blood.particles.is_empty(),"Car impact emits blood")
	game.current_life().walkers.clear()
	game.car_p = Vector2(235,160)
	game.p = game.car_p
	game.car_velocity = Vector2(0,-180)
	blood.clear()
	game.drive_car(Vector2.UP,0.1)
	check(blood.particles.is_empty(),"Wall collision does not emit human blood")
	# Cosmetic rendering respects district and room boundaries.
	var probe := PaintProbe.new()
	blood.clear()
	blood.emit_hit(probe,Vector2(100,100),Vector2.RIGHT,true)
	blood.paint_stains(probe)
	blood.paint_particles(probe)
	check(probe.draws > 0,"Blood renders in the emitting space")
	probe.draws = 0
	probe.district = 1
	blood.paint_stains(probe)
	blood.paint_particles(probe)
	check(probe.draws == 0,"Blood does not cross district boundaries")
	probe.district = 0
	probe.chapter.room = "council"
	blood.paint_stains(probe)
	blood.paint_particles(probe)
	check(probe.draws == 0,"Outdoor blood cannot leak into an interior")
	for i in 200: blood.emit_hit(game,Vector2(100,100),Vector2.RIGHT,true)
	check(blood.particles.size()<=blood.MAX_PARTICLES and blood.stains.size()<=blood.MAX_STAINS,"Blood effects have bounded memory")
	blood.tick(30)
	check(blood.particles.is_empty() and blood.stains.is_empty(),"Blood fades and expires")
	# Loading/saving campaign state cannot overwrite a visual preference.
	game.set_gore(false)
	game.save_checkpoint()
	var again = fresh()
	check(not again.crime.blood.enabled,"Campaign save retains separate gore preference")
	again.free()
	game.free()
	game = null
	blood = null
	await process_frame
	for path in FILES:
		if originals.has(path):
			var file := FileAccess.open(path,FileAccess.WRITE)
			file.store_buffer(originals[path])
			file.close()
		else:
			DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(path+".tmp")
	print("NPC AND GORE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
