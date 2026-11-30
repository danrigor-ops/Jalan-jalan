extends SceneTree
var checks := 0
var failures := 0
var backup := PackedByteArray()
var had_save := false
var game
func _initialize() -> void:
	had_save = FileAccess.file_exists("user://pekan_lama.cfg")
	if had_save: backup = FileAccess.get_file_as_bytes("user://pekan_lama.cfg")
	DirAccess.remove_absolute("user://pekan_lama.cfg")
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
	instance.title_open = false
	return instance
func run() -> void:
	game = fresh()
	var crime = game.crime
	var opening = crime.opening
	# Multiple complete laps must be clear with vehicle-sized collision bounds.
	var visited: Array[int] = []
	var clear_route := true
	for frame in 7200:
		if not opening.waypoint in visited: visited.append(opening.waypoint)
		opening.drive_route(game,1.0/60)
		clear_route = clear_route and game.Town.open_at(opening.van,16)
	check(clear_route,"Entire getaway route remains clear of buildings across several laps")
	check(visited.size()==opening.ROUTE.size(),"Getaway vehicle reaches every waypoint without sticking")
	# A deliberate bad target must stop at a wall, even across a long frame.
	opening.van = Vector2(113,550)
	opening.waypoint = 0
	opening.drive_route(game,2)
	check(game.Town.open_at(opening.van,16),"Long-frame movement cannot tunnel through a building")
	var stopped: Vector2 = opening.van
	opening.drive_route(game,2)
	check(opening.van==stopped,"Blocked route stops rather than phasing through the wall")
	opening.van = Vector2(350,220)
	opening.waypoint = 0
	opening.drive_route(game,35)
	check(game.Town.open_at(opening.van,16),"Large frame follows route corners without cutting buildings")
	check(opening.van.distance_to(Vector2(350,220))>50,"Collision-safe route continues moving")
	# Restore a genuinely wrecked car through the real T input.
	game.car_p = Vector2(480,700)
	game.p = game.car_p
	game.car_district = 0
	game.driving = true
	crime.active_car = 0
	crime.sync_car(game)
	crime.damage_car(game,100)
	var cash: int = game.cash
	var count: int = crime.fleet.size()
	var point: Vector2 = game.car_p
	crime.fleet[0].hot = true
	crime.heat = 3
	check(crime.fleet[0].hp==0 and game.car_velocity==Vector2.ZERO,"Wreck still disables its engine")
	check(game.CompactHud.hint(game).contains("T Chan"),"Wreck displays the recovery control")
	var event := InputEventKey.new()
	event.keycode = KEY_T
	event.physical_keycode = KEY_T
	event.pressed = true
	game._unhandled_key_input(event)
	check(crime.fleet[0].hp==100 and game.cash==cash-45,"T repairs a wreck for the standard RM45")
	check(crime.fleet.size()==count and game.car_p==point,"Repair preserves the same car and its location")
	check(crime.fleet[0].hot and crime.heat==3,"Roadside repair does not clear police or respray")
	game.drive_car(Vector2.DOWN,0.1)
	check(game.p.distance_to(point)>0,"Repaired car drives again")
	var restored = fresh()
	check(restored.crime.fleet[0].hp==100,"Roadside repairs persist through save and reload")
	restored.free()
	crime.clear_police()
	game.driving = false
	game.p = Vector2(480,700)
	game.car_p = game.p
	crime.sync_car(game)
	crime.fleet[0].hp = 0.0
	game.cash = 0
	crime.recover_wreck(game)
	check(crime.fleet[0].hp==0 and game.cash==0,"Insufficient cash cannot produce a partial charge or free sandbox repair")
	game.cash = 100
	game.p = Vector2(600,700)
	crime.recover_wreck(game)
	check(crime.fleet[0].hp==0 and game.cash==100,"Distant wrecks cannot be repaired remotely")
	# A healthy nearer car must not mask a wreck beside the player.
	game.p = game.car_p+Vector2(0,22)
	crime.fleet[1].pos = game.p+Vector2(10,0)
	crime.fleet[1].hp = 100.0
	crime.recover_wreck(game)
	check(crime.fleet[0].hp==100 and game.cash==55,"Roadside recovery selects the nearby wreck rather than a healthy car")
	crime.fleet[0].hp = 0.0
	game.intro.stage = game.GuidedIntro.Stage.ACTION
	game.cash = 0
	crime.recover_wreck(game)
	check(crime.fleet[0].hp==100 and game.cash==0,"Introduction recovery is free so learning cannot consume all cash")
	game.intro.stage = game.GuidedIntro.Stage.DONE
	game.district = 1
	game.car_district = 1
	game.p = Vector2(380,220)
	game.car_p = game.p
	crime.sync_car(game)
	crime.fleet[0].hp = 0.0
	game.cash = 50
	crime.recover_wreck(game)
	check(crime.fleet[0].hp==100 and game.cash==5,"Roadside repair also works in the port district")
	game.free()
	await process_frame
	if had_save:
		var file := FileAccess.open("user://pekan_lama.cfg",FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	else: DirAccess.remove_absolute("user://pekan_lama.cfg")
	DirAccess.remove_absolute("user://pekan_lama.cfg.tmp")
	print("VEHICLE RECOVERY / COLLISION: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
