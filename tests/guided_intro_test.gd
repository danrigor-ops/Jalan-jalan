extends SceneTree
var checks := 0
var failures := 0
var originals: Dictionary = {}
var game
func _initialize() -> void:
	for path in ["user://pekan_lama.cfg","user://preferences.cfg"]:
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
func release_movement() -> void:
	for action in ["north","south","east","west"]: Input.action_release(action)
func go_to(point: Vector2, radius: float, max_frames: int = 600) -> void:
	for frame in max_frames:
		if game.p.distance_to(point)<radius: break
		var direction: Vector2 = game.p.direction_to(point)
		release_movement()
		Input.action_press("east",maxf(0,direction.x))
		Input.action_press("west",maxf(0,-direction.x))
		Input.action_press("south",maxf(0,direction.y))
		Input.action_press("north",maxf(0,-direction.y))
		game._physics_process(1.0/60)
	release_movement()
func run() -> void:
	game = fresh()
	check(not game.minimap_visible() and not game.minimap_enabled,"Minimap is hidden by default")
	check(game.front_menu.start_action=="intro","Primary title choice is the guided story")
	game._unhandled_key_input(key(KEY_ENTER))
	check(game.intro.stage==game.GuidedIntro.Stage.ARRIVAL,"Start story opens narrative introduction")
	check(game.foes.is_empty() and game.crime.heat==0,"No combat or police before controls are taught")
	var before: Vector2 = game.p
	Input.action_press("east")
	game._physics_process(1)
	release_movement()
	check(game.p==before,"Story card pauses gameplay")
	game._unhandled_key_input(key(KEY_E))
	check(game.intro.stage==game.GuidedIntro.Stage.WALK,"First objective teaches walking")
	check(game.objective_position()==game.intro.LIM,"One marker points to Lim")
	game._unhandled_key_input(key(KEY_G))
	game._unhandled_key_input(key(KEY_J))
	game._unhandled_key_input(key(KEY_H))
	game._unhandled_key_input(key(KEY_TAB))
	check(game.crime.robbery==-1 and not game.chapter.modal() and not game.crime.help_open and not game.ledger_open,"Advanced panels and crime actions wait until after introduction")
	game.attack()
	check(game.swing_time==0,"Walk lesson cannot accidentally start a fight")
	go_to(game.intro.LIM,20)
	check(game.p.distance_to(game.intro.LIM)<20,"Lim can be reached through normal movement")
	game._unhandled_key_input(key(KEY_E))
	check(game.intro.stage==game.GuidedIntro.Stage.TALK,"Interaction opens Lim's briefing")
	game._unhandled_key_input(key(KEY_E))
	check(game.intro.stage==game.GuidedIntro.Stage.CAR,"Briefing advances to car lesson")
	go_to(game.car_p,27)
	game._unhandled_key_input(key(KEY_F))
	game._physics_process(1.0/60)
	check(game.driving and game.intro.stage==game.GuidedIntro.Stage.DRIVE,"F enters the marked Saga")
	check(game.crime.active_car==0,"Car lesson cannot choose an unrelated stolen vehicle")
	go_to(game.intro.PRACTICE_STOP,18)
	check(game.intro.stage==game.GuidedIntro.Stage.EXIT,"Driving to marker advances lesson")
	release_movement()
	for frame in 25: game._physics_process(1.0/60)
	game._unhandled_key_input(key(KEY_F))
	game._physics_process(1.0/60)
	check(not game.driving and game.intro.stage==game.GuidedIntro.Stage.RETURN_LIM,"F exit is taught separately")
	# A saved driving lesson resumes at a safe point rather than skipping learning.
	game.save_checkpoint()
	var restored = fresh()
	restored.front_menu.start_action = "continue"
	restored.enter_game()
	check(restored.intro.stage==restored.GuidedIntro.Stage.RETURN_LIM,"Continue resumes tutorial progress")
	check(not restored.minimap_visible(),"Resume does not open a map overlay")
	restored.free()
	go_to(Vector2(245,245),8)
	go_to(Vector2(237,187),8)
	go_to(game.intro.LIM,21)
	check(game.p.distance_to(game.intro.LIM)<21,"Return route walks around the parked car")
	game._unhandled_key_input(key(KEY_E))
	check(game.intro.stage==game.GuidedIntro.Stage.BRIEF,"Returning to Lim sets up the conflict")
	game._unhandled_key_input(key(KEY_E))
	check(game.crime.opening.stage==game.crime.Opening.Stage.FIGHT and game.foes.size()==2,"Combat begins after movement and driving lessons")
	game.crime.report(game,3,"Test early crime",true)
	check(game.crime.pending_heat==0,"Police lesson is not triggered early")
	for round in 2:
		for foe in game.foes.duplicate():
			game.p = foe.pos-Vector2(18,0)
			game.facing = Vector2.RIGHT
			game.swing_time = 0
			game.attack()
	check(game.crime.opening.stage==game.crime.Opening.Stage.CHASE,"Combat still leads into chase")
	for hit in 3:
		game.crime.opening.impact_wait = 0
		game.crime.opening.strike_van(game,1)
	game.driving = false
	game.p = game.crime.opening.bag
	game._unhandled_key_input(key(KEY_E))
	check(game.crime.pending_heat>0 and game.crime.opening.stage==game.crime.Opening.Stage.ESCAPE,"Recovering money introduces police")
	game.crime.clear_police()
	game.crime.opening.tick(game,0.1)
	game.p = game.SHOP
	var cash: int = game.cash
	game._unhandled_key_input(key(KEY_E))
	check(game.intro.completed and not game.intro.running(),"Returning money completes the introduction immediately")
	check(game.cash==cash+180,"Introduction pays its first-clear reward")
	game.save_checkpoint()
	var complete = fresh()
	complete.front_menu.start_action = "continue"
	complete.enter_game()
	check(complete.intro.completed and not complete.intro.running(),"Completed introduction does not repeat on Continue")
	check(not complete.minimap_visible(),"Normal resumed play also keeps map off by default")
	complete._unhandled_key_input(key(KEY_V))
	check(complete.minimap_enabled and complete.minimap_visible(),"Minimap is an explicit V toggle")
	complete._unhandled_key_input(key(KEY_M))
	check(complete.map_open and not complete.minimap_visible(),"Full map is deliberate and does not stack with minimap")
	check(complete.CompactHud.blocked(complete),"Full map suppresses ordinary HUD panels")
	complete._unhandled_key_input(key(KEY_ESCAPE))
	check(not complete.map_open,"Escape closes map")
	complete._unhandled_key_input(key(KEY_ESCAPE))
	check(complete.paused,"Escape opens pause menu")
	complete._unhandled_key_input(key(KEY_I))
	check(not complete.paused and complete.intro.stage==complete.GuidedIntro.Stage.ARRIVAL,"Pause I restarts guided introduction")
	check(complete.cash==game.cash,"Replaying does not reset earned money")
	complete.free()
	# Tutorial defeat returns to a readable retry briefing, with no cash penalty.
	game.intro.stage = game.GuidedIntro.Stage.ACTION
	game.crime.opening.stage = game.crime.Opening.Stage.FIGHT
	cash = game.cash
	game.crime.busted(game,"WASTED")
	game.intro.tick(game)
	check(game.cash==cash and game.intro.stage==game.GuidedIntro.Stage.BRIEF,"Tutorial failure has a safe retry and no financial penalty")
	# Ordinary HUD surfaces keep the central play space unobstructed.
	var playfield := Rect2(104,45,276,190)
	check(not game.CompactHud.TOP.intersects(playfield),"Objective/status bar stays outside central playfield")
	check(not game.MINIMAP_PANEL.intersects(playfield),"Optional minimap stays outside central playfield")
	check(game.CompactHud.BOTTOM_Y>playfield.end.y,"Single hint stays below central playfield")
	var long_text := "A very long objective or notification ".repeat(8)
	check(ThemeDB.fallback_font.get_string_size(game.CompactHud.fit(long_text,304,9),HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=304,"Long objectives cannot overflow status strip")
	game.free()
	game = null
	await process_frame
	for path in ["user://pekan_lama.cfg","user://preferences.cfg"]:
		if originals.has(path):
			var file := FileAccess.open(path,FileAccess.WRITE)
			file.store_buffer(originals[path])
			file.close()
		else: DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(path+".tmp")
	print("GUIDED INTRO / HUD: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
