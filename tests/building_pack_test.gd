extends SceneTree
var checks := 0
var failures := 0
var original := PackedByteArray()
var had_save := false
func _initialize() -> void:
	had_save = FileAccess.file_exists("user://pekan_lama.cfg")
	if had_save: original = FileAccess.get_file_as_bytes("user://pekan_lama.cfg")
	DirAccess.remove_absolute("user://pekan_lama.cfg")
	call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)
func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.game_audio.enabled = false
	var art = game.Town.StreetArt
	var entries := [
		["KASET 97",game.Town.BLOCKS[4]],
		["BENGKEL CHAN",game.Town.BLOCKS[5]],
		["GERAI SALMAH",game.Town.BLOCKS[10]],
		["CHOP SHOP",game.Town.CHOP_BLOCK]
	]
	for entry in entries:
		check(art.BUILDINGS.has(entry[0]),"Building texture registered")
		check(art.BUILDINGS[entry[0]].get_size()==entry[1].size,"Texture fits its existing collision footprint")
		var board: Dictionary = art.SIGN_BOARDS[entry[0]]
		var width := ThemeDB.fallback_font.get_string_size(board.text,HORIZONTAL_ALIGNMENT_LEFT,-1,board.font_size).x
		print(entry[0]," label width ",width," / panel ",board.area.size.x)
		check(width<=board.area.size.x,"Building sign fits its blank panel")
		check(Rect2(Vector2.ZERO,entry[1].size).encloses(board.area),"Sign stays within building")
	for point: Vector2 in [game.Town.KASET,game.Town.WORKSHOP,game.Town.MARKET]:
		check(game.Town.open_at(point,5),"Mission contact remains reachable")
	check(game.Town.open_at(game.Town.WORKSHOP,13),"Workshop accepts a vehicle at its interaction point")
	check(game.Town.open_at(Vector2(859,884),13),"Old chop-shop save location remains safe")
	check(game.crime.CHOP == game.Town.CHOP_POINT,"Chop-shop marker uses the new entrance")
	check(game.Town.CHOP_BLOCK == Rect2(679,906,112,76),"Chop shop reuses an existing block")
	check(not game.Town.open_at(game.Town.CHOP_BLOCK.get_center(),5),"Garage building remains solid")
	for x in range(735,857,4):
		check(game.Town.open_at(Vector2(x,1000),13),"Car route from east road to drop-off is clear")
	var marker_found := false
	for marker in game.crime.map_points(game):
		if marker.label == "Chop" and marker.pos==game.Town.CHOP_POINT: marker_found=true
	check(marker_found,"Map tracks the physical garage entrance")
	# Use normal input handlers to verify vehicle sale and mission services.
	game.title_open = false
	game.driving = true
	game.crime.active_car = 1
	game.p = game.crime.CHOP
	game.car_p = game.p
	game.car_district = 0
	var before: int = game.cash
	game.interact()
	check(game.cash==before+150 and not game.driving,"E sells a stolen car at the new bay")
	check(game.Town.open_at(game.p,5),"Sale exit stays clear of the building")
	game.p = game.Town.WORKSHOP
	game.car_p = game.p
	game.car_district = 0
	game.driving = true
	game.crime.fleet[0].hp = 30
	game.crime.fleet[0].hot = true
	before = game.cash
	game.interact()
	check(game.crime.fleet[0].hp==100 and game.cash==before-45,"E repairs a car outside Chan's generated workshop")
	game.driving = false
	game.p = game.Town.KASET
	game.job = game.Job.BUY_KASET
	game.cash = 1000
	game.dialog.clear()
	game.interact()
	check(game.job==game.Job.BUY_TAPES and game.cash==720,"Kaset purchase still works at the same doorway")
	game.p = game.Town.MARKET
	game.job = game.Job.VISIT_MARKET
	game.dialog.clear()
	game.interact()
	check(game.job==game.Job.STREET_BRAWL and game.foes.size()==3,"Salmah's mission still starts by her food stall")
	game.free()
	await process_frame
	if had_save:
		var file := FileAccess.open("user://pekan_lama.cfg",FileAccess.WRITE)
		file.store_buffer(original)
		file.close()
	else:
		DirAccess.remove_absolute("user://pekan_lama.cfg")
	DirAccess.remove_absolute("user://pekan_lama.cfg.tmp")
	print("BUILDING PACK: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
