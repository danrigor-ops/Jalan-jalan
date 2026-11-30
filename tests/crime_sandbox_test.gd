extends SceneTree
## Run: godot --headless --path . --script tests/crime_sandbox_test.gd
var failures := 0
var checks := 0
var backup := PackedByteArray()
var had_save := false
var game
func _initialize() -> void:
	var path := "user://pekan_lama.cfg"
	had_save = FileAccess.file_exists(path)
	if had_save: backup = FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	call_deferred("run")
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
func fresh():
	var instance = load("res://main.tscn").instantiate()
	root.add_child(instance)
	instance.set_physics_process(false)
	instance.game_audio.enabled = false
	return instance
func run() -> void:
	game = fresh()
	var crime = game.crime
	check(crime.fleet.size() == 10,"Fresh fleet")
	var models: Array[int] = []
	for vehicle in crime.fleet:
		models.append(vehicle.model)
		check(game.Town.open_at(vehicle.pos,7),"Seeded parking spot must be drivable")
	for model in 8:
		check(model in models,"Every era model is available in the world")
	var traffic_models: Array[int] = []
	for vehicle in game.town_life.traffic: traffic_models.append(vehicle.model)
	for model in 8: check(model in traffic_models,"Every era model appears in traffic")
	check(crime.Art.CARS.get_size() == Vector2(512,128),"Vehicle atlas uses fixed cells")
	check(crime.Art.WEAPONS.get_size() == Vector2(256,128),"Weapon atlas uses fixed cells")
	check(crime.Art.OFFICER.get_size() == Vector2(256,128),"Officer atlas uses fixed cells")
	check(crime.Art.weapon_cell(Vector2.LEFT,1,0,false,0.2,0) == Vector2i(3,3),"Bat windup faces left")
	check(crime.Art.weapon_cell(Vector2.UP,2,0,false,0,0.2) == Vector2i(6,1),"Pistol recoil faces up")
	check(crime.Art.car_region(7,10) == Rect2(448,64,64,64),"Damaged pickup selects its own frame")
	game.title_open = false
	crime.opening.start(game)
	check(crime.opening.stage == crime.Opening.Stage.FIGHT,"Cash-chase encounter starts with action")
	check(game.foes.size() == 2 and game.dialog.is_empty(),"Opening playable without dialogue gate")
	# Real melee kills the opening opponents, with directional positioning.
	for round in 2:
		for foe in game.foes.duplicate():
			game.p = foe.pos-Vector2(18,0)
			game.facing = Vector2.RIGHT
			game.swing_time = 0
			game.attack()
	check(crime.opening.stage == crime.Opening.Stage.CHASE,"Fight advances into chase")
	game.p = Vector2(314,237)
	check(crime.toggle_vehicle(game),"Can steal parked car")
	check(game.driving and crime.active_car == 1,"Hatchback becomes controlled vehicle")
	check(crime.pending_heat > 0,"Witness reports vehicle theft")
	check(crime.fleet[0].pos == game.Town.DRIVEWAY,"Saga remains parked")
	for hit in 3:
		crime.opening.impact_wait = 0
		crime.opening.van = Vector2(360,220)
		game.p = Vector2(340,220)
		game.car_p = game.p
		game.car_velocity = Vector2(170,0)
		crime.opening.tick(game,0.01)
	check(crime.opening.stage == crime.Opening.Stage.BAG,"Ramming drops cash bag")
	game.driving = false
	game.p = crime.opening.bag
	crime.opening.interact(game)
	check(crime.opening.stage == crime.Opening.Stage.ESCAPE,"Recovering cash starts police escape")
	crime.tick(game,1.6)
	check(crime.heat > 0 and crime.police.size() > 0,"Crime report dispatches police")
	crime.clear_police()
	crime.opening.tick(game,0.1)
	check(crime.opening.stage == crime.Opening.Stage.RETURN,"Escape advances return stage")
	game.p = game.SHOP
	var before: int = game.cash
	crime.opening.interact(game)
	check(crime.opening.done and game.cash == before+180,"Opening pays once")
	check(game.job == game.Job.BUY_AWNING,"New opening joins legacy campaign")
	# Shop robbery requires held input, awards once and applies a cooldown.
	game.p = crime.STORES[0]
	crime.hold_up(game)
	check(crime.robbery == 0,"Store robbery starts")
	Input.action_press("hold_up")
	before = game.cash
	for i in 31: crime.tick(game,0.1)
	Input.action_release("hold_up")
	check(game.cash == before+85 and crime.robbery == -1,"Held robbery pays exactly once")
	crime.hold_up(game)
	check(crime.robbery == -1 and crime.store_wait[0] > 110,"Cashbox cooldown blocks farming")
	crime.clear_police()
	# Stolen vehicles sell after escape, but never the player's Saga.
	game.driving = true
	crime.active_car = 1
	game.car_p = crime.CHOP
	game.p = crime.CHOP
	game.car_district = 0
	before = game.cash
	crime.interact(game)
	check(game.cash > before and crime.fleet.size() == 9 and not game.driving,"Chop shop pays and removes stolen vehicle")
	check(crime.active_car == 0 and not crime.fleet[0].stolen,"Sale restores Saga")
	# Guns consume ammo and cannot shoot through a solid building.
	game.p = crime.DEALER
	game.cash = 1000
	crime.buy(game)
	crime.buy(game)
	check(crime.bat and crime.pistol and crime.ammo == 12,"Equipment purchases")
	game.p = Vector2(230,153)
	game.facing = Vector2.UP
	crime.fire(game)
	check(crime.ammo == 11,"Shot consumes ammo")
	for i in 12: crime.update_bullets(game,0.02)
	check(crime.bullets.is_empty(),"Building blocks bullets")
	crime.clear_police()
	# Line-of-sight uses real building geometry and navigation detours.
	check(not crime.visible(game,Vector2(231,153),Vector2(231,50)),"Building hides player from police")
	check(crime.visible(game,Vector2(180,220),Vector2(410,220)),"Road sight remains open")
	var grid = crime.grid(game,0)
	var a: Vector2i = crime.nearest_cell(grid,Vector2(160,106))
	var b: Vector2i = crime.nearest_cell(grid,Vector2(311,106))
	var path: PackedVector2Array = grid.get_point_path(a,b)
	check(path.size() > 5,"Police can route around shophouses")
	for point in path:
		check(game.Town.open_at(point,6),"Police path crosses solid geometry")
	# Search expires out of district; no new patrol magically spawns there.
	crime.heat = 6
	crime.last_district = 0
	game.district = 1
	game.p = Vector2(400,220)
	for i in 181: crime.update_police(game,0.1)
	check(crime.heat == 0 and crime.police.is_empty(),"Unseen search expires")
	# Safehouse does not erase a visible chase.
	game.district = 0
	game.p = game.SHOP
	crime.heat = 3
	crime.spotted = true
	crime.unseen = 7
	crime.hide(game)
	check(crime.heat == 3,"Cannot hide while observed")
	crime.spotted = false
	crime.hide(game)
	check(crime.heat == 0,"Can hide after losing sight")
	# Arrest consequences, persistence, and compatible old mission state.
	game.job = game.Job.PORT_STORY_DONE
	crime.heat = 6
	crime.ammo = 11
	game.cash = 1000
	crime.busted(game,"BUSTED")
	check(game.cash == 850 and crime.ammo == 0 and game.health == 5,"Arrest charges cash and confiscates ammo")
	check(game.job == game.Job.PORT_STORY_DONE,"Arrest preserves story milestones")
	crime.heat = 3
	crime.last_seen = game.p
	crime.last_district = 0
	game.save_checkpoint()
	var restored = fresh()
	check(restored.job == game.Job.PORT_STORY_DONE and restored.crime.opening.done,"Campaign and intro survive reload")
	check(restored.crime.bat and restored.crime.pistol and restored.crime.heat == 3,"Equipment and wanted survive reload")
	check(restored.crime.fleet.size() == 9,"Fleet survives reload")
	var restored_models: Array[int] = []
	for vehicle in restored.crime.fleet: restored_models.append(vehicle.model)
	for model in range(3,8): check(model in restored_models,"Additional model ID survives saving")
	check(restored.crime.collection_seeded,"Collection seeding survives reload")
	restored.crime.seed_collection(restored)
	check(restored.crime.fleet.size() == 9,"Reload does not respawn sold cars")
	restored.free()
	# Reload a save with no crime section to exercise migration.
	var legacy := ConfigFile.new()
	legacy.set_value("progress","job",13)
	legacy.set_value("progress","cash",632)
	legacy.save("user://pekan_lama.cfg")
	var old = fresh()
	check(old.cash == 632 and old.job == old.Job.COMPLETE,"Old save retains cash and progress")
	check(old.crime.fleet.size() == 10 and not old.crime.opening.done,"Old save gains sandbox defaults")
	old.free()
	# The mission van temporarily replaces the active car without consuming it.
	crime.clear_police()
	game.foes.clear()
	game.district = 0
	game.driving = false
	game.chapter.active = "M05"
	game.chapter.stages["M05"] = game.ComingHome.Van.RECOVER
	game.p = game.chapter.van_position
	var parked: Vector2 = game.car_p
	game.toggle_car()
	check(game.chapter.van_in_use and game.driving,"Legacy mission van still enters")
	crime.damage_car(game,50)
	check(crime.fleet[0].hp > 0,"Mission van uses its own integrity")
	game.toggle_car()
	check(not game.chapter.van_in_use and not game.driving and game.car_p == parked,"Mission van restores active car")
	game.chapter.active = ""
	game.dialog.clear()
	game.foes.clear()
	# Racket ownership only pays once and then accrues a capped collection.
	game.p = crime.TURF
	crime.hold_up(game)
	check(crime.turf_fight and game.foes.size() == 2,"Crew challenge spawns encounter")
	game.foes.clear()
	game.finish_brawl_if_clear()
	check(crime.turf_owned and not crime.turf_fight,"Crew defeated claims racket")
	crime.clear_police()
	crime.tick(game,45.1)
	before = game.cash
	game.p = crime.TURF
	crime.interact(game)
	check(game.cash == before+15 and crime.turf_cash == 0,"Racket accrues and collects cash")
	# Contraband has both a payout route and a timeout, no duplicate payout.
	game.p = crime.SMUGGLE
	crime.job_wait = 0
	crime.interact(game)
	check(crime.smuggling and crime.cargo_time == 65,"Jetty starts timed contract")
	crime.clear_police()
	game.p = crime.DROP
	before = game.cash
	crime.interact(game)
	check(not crime.smuggling and game.cash == before+180,"Smuggling delivery pays")
	crime.interact(game)
	check(game.cash == before+180,"Delivery cannot pay twice")
	crime.job_wait = 0
	game.p = crime.SMUGGLE
	crime.interact(game)
	crime.tick(game,65.1)
	check(not crime.smuggling and crime.job_wait > 0,"Expired cargo fails and cools down")
	crime.clear_police()
	# Workshop repair, wreck prevention and traffic stealing.
	game.p = crime.WORKSHOP
	game.car_p = game.p
	game.car_district = 0
	game.driving = true
	crime.damage_car(game,110)
	check(crime.fleet[0].hp == 0,"Vehicle can be wrecked")
	game.drive_car(Vector2.RIGHT,0.1)
	check(game.car_velocity.is_zero_approx(),"Wreck cannot drive")
	before = game.cash
	crime.interact(game)
	check(crime.fleet[0].hp == 100 and game.cash == before-45,"Workshop repairs vehicle for money")
	game.driving = false
	game.p = Vector2(700,220)
	var traffic_count: int = game.town_life.traffic.size()
	game.town_life.traffic[0].pos = game.p
	game.town_life.traffic[0].model = 6
	crime.toggle_vehicle(game)
	check(game.driving and game.town_life.traffic.size() == traffic_count-1,"Traffic vehicle stolen out of simulation")
	check(crime.fleet[crime.active_car].model == 6,"Stolen Kancil keeps its sprite and handling class")
	crime.clear_police()
	game.driving = false
	# Render/update all new states with the real game frame pipeline.
	game.title_open = false
	game.chapter.active = ""
	game.p = Vector2(237,187)
	game._physics_process(1.0/60)
	game.queue_redraw()
	await process_frame
	crime.help_open = true
	game.queue_redraw()
	await process_frame
	crime.help_open = false
	# Replay is available but never re-awards the first-clear reward.
	crime.clear_police()
	game.foes.clear()
	game.driving = false
	game.p = game.SHOP
	crime.opening.start(game)
	game.foes.clear()
	crime.opening.stage = crime.Opening.Stage.RETURN
	before = game.cash
	crime.opening.interact(game)
	check(game.cash == before,"Opening replay does not duplicate reward")
	# A five-minute simulation exercises spawning, traffic, paths, arrest and saves.
	var destinations := [Vector2(410,220),Vector2(480,220),Vector2(480,601),Vector2(855,601),Vector2(855,842),Vector2(480,842),Vector2(480,601),Vector2(113,601),Vector2(113,220)]
	var goal := 0
	var greatest_police := 0
	game.cash = 5000
	crime.active_car = 0
	game.car_district = 0
	game.car_p = Vector2(237,220)
	game.p = game.car_p
	game.driving = true
	crime.fleet[0].hp = 100
	for frame in 18000:
		if frame%1800 == 0:
			crime.heat = 9
			crime.last_district = game.district
			crime.last_seen = game.p
			crime.spawn_wait = 0
		if game.p.distance_to(destinations[goal]) < 18:
			goal = (goal+1)%destinations.size()
		var direction: Vector2 = game.p.direction_to(destinations[goal])
		for action in ["north","south","east","west"]: Input.action_release(action)
		Input.action_press("east",maxf(0,direction.x))
		Input.action_press("west",maxf(0,-direction.x))
		Input.action_press("south",maxf(0,direction.y))
		Input.action_press("north",maxf(0,-direction.y))
		game._physics_process(1.0/60)
		greatest_police = maxi(greatest_police,crime.police.size())
	for action in ["north","south","east","west"]: Input.action_release(action)
	check(greatest_police > 0 and greatest_police <= 4,"Five-minute simulation respects reinforcement cap")
	check(game.health > 0 and game.cash >= 0,"Long simulation returns a playable state")
	game.free()
	game = null
	crime = null
	grid = null
	await create_timer(0.15).timeout
	if had_save:
		var file := FileAccess.open("user://pekan_lama.cfg",FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	else:
		DirAccess.remove_absolute("user://pekan_lama.cfg")
	DirAccess.remove_absolute("user://pekan_lama.cfg.tmp")
	print("CRIME SANDBOX: %d checks, %d failures" % [checks,failures])
	quit(1 if failures > 0 else 0)
