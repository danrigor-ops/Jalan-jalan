extends RefCounted

const NpcArt = preload("res://scripts/npc_art.gd")
const Art = preload("res://scripts/crime_art.gd")
const Town = preload("res://scripts/pekan_lama.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Registry = preload("res://scripts/mission_registry.gd")

const COUNCIL := Vector2(866, 535)
const YARD := Vector2(241, 1018)
const VAN_START := Vector2(274, 1129)
const MARKET_STORE := Vector2(203, 760)
const CHAN_STORE := Vector2(859, 160)
const KIOSK_DESK := Vector2(240, 112)
const ROOM_EXIT := Vector2(240, 216)
const ROOM_FLOOR := Rect2(27, 58, 426, 168)
const ESCORT_PATH := [
	Vector2(740, 438), Vector2(480, 438), Vector2(480, 157), Vector2(231, 157)
]
const REWARDS := {"M04": 90, "M05": 160, "M06": 220}
const NAMES := {"M04": "Licence to Stall", "M05": "Somebody Else's Van", "M06": "Closing Time"}

enum Licence { BRIEF, KIOSK, RETURN_RECEIPT, BROKER_CHOICE }
enum Van { BRIEF, OFFICE, RECOVER, ESCAPE, STORE_CHOICE, DELIVER }
enum Closing { BRIEF, CLEAR_LANE, OPEN_ALLEY, MEET_SALMAH, ESCORT, ACCOUNTS }

var registry := Registry.new()
var active := ""
var stages := {"M04": 0, "M05": 0, "M06": 0}
var broker_reported := false
var storage_at_market := true
var room := ""
var outside_position := Vector2.ZERO
var panel := ""
var board_open := false

var van_in_use := false
var van_position := VAN_START
var saga_position := Town.DRIVEWAY
var saga_district := 0
var saga_angle := 0.0
var chase_left := 0.0
var rival_position := Vector2.ZERO
var rival_cooldown := 0.0
var van_integrity := 4
var last_bump := 0.0

var escort_direction := Vector2.DOWN
var escort_stride := 0.0
var escort_moving := false
var escort_position := Vector2(740, 390)
var escort_index := 0
var escort_health := 4
var escort_hit_wait := 0.0
var escort_ambush := false

func speak(game, who: String, lines: Array[String]) -> void:
	game.say(who, lines)

func unlocked(game) -> bool:
	return game.job >= game.Job.COMPLETE

func running() -> bool:
	return not active.is_empty()

func modal() -> bool:
	return board_open or not panel.is_empty()

func chapter_complete() -> bool:
	return "M06" in registry.completed

func stage() -> int:
	return int(stages.get(active, 0))

func suggested() -> String:
	for id in ["M04", "M05", "M06"]:
		if registry.available(id):
			return id
	return ""

func tracking(game) -> bool:
	return running() or (game.job == game.Job.COMPLETE and not chapter_complete())

func target_for(id: String) -> Vector2:
	match id:
		"M04":
			match int(stages[id]):
				Licence.KIOSK:
					return KIOSK_DESK if room == "council" else COUNCIL
				Licence.RETURN_RECEIPT, Licence.BROKER_CHOICE:
					return Town.MARKET
			return Town.MARKET
		"M05":
			match int(stages[id]):
				Van.OFFICE:
					return KIOSK_DESK if room == "yard" else YARD
				Van.RECOVER:
					return van_position
				Van.ESCAPE:
					return Vector2.ZERO
				Van.STORE_CHOICE:
					return van_position
				Van.DELIVER:
					return MARKET_STORE if storage_at_market else CHAN_STORE
			return Town.KASET
		"M06":
			match int(stages[id]):
				Closing.CLEAR_LANE:
					return Vector2(260, 786)
				Closing.OPEN_ALLEY:
					return Vector2(436, 787)
				Closing.MEET_SALMAH:
					return Town.MARKET + Vector2(0, 15)
				Closing.ESCORT:
					return ESCORT_PATH[mini(escort_index, ESCORT_PATH.size() - 1)]
				Closing.ACCOUNTS:
					return Town.SHOP
			return Town.SHOP
	return Vector2.ZERO

func target(game) -> Vector2:
	if game.district != game.District.TOWN:
		return game.Port.GATE
	return target_for(active if running() else suggested())

func text() -> String:
	match active:
		"M04":
			match stage():
				Licence.KIOSK:
					return "Compare Salmah's receipt at the council kiosk"
				Licence.RETURN_RECEIPT:
					return "Bring receipt 17 back to Salmah"
				Licence.BROKER_CHOICE:
					return "Tell Salmah what to do about the broker"
			return "Meet Salmah about her stall licence"
		"M05":
			match stage():
				Van.OFFICE:
					return "Enter the impound office for the release"
				Van.RECOVER:
					return "F  Take the released delivery van"
				Van.ESCAPE:
					return "Lose the rival  %ds  /  Van %d" % [ceili(chase_left), van_integrity]
				Van.STORE_CHOICE:
					return "E  Decide where to store the cargo"
				Van.DELIVER:
					return "Deliver the van to the market" if storage_at_market else "Deliver the van to Chan's workshop"
			return "Ask Devi about the impounded van"
		"M06":
			match stage():
				Closing.CLEAR_LANE:
					return "Clear the closing market lane"
				Closing.OPEN_ALLEY:
					return "Open the side gate for the traders"
				Closing.MEET_SALMAH:
					return "Meet Salmah by Gerai Salmah"
				Closing.ESCORT:
					return "Escort Salmah home  /  %d hearts" % escort_health
				Closing.ACCOUNTS:
					return "Bring Salmah's collection book to Lim"
			return "Talk to Lim about closing the market"
	return "J  Coming Home mission board"

func select(game, id: String) -> void:
	if game.crime.opening.running() or game.crime.smuggling or game.crime.turf_fight or game.crime.robbery >= 0:
		game.show_notice("Finish your street encounter first.")
		return
	registry.sync_legacy(game)
	if not registry.available(id):
		game.show_notice("Complete the earlier jobs first.")
		return
	if game.job == game.Job.RUN_TO_DEPOT or game.storm.running() or game.dock_brawl_active or game.dock_shift != game.DockShift.IDLE:
		game.show_notice("Finish your current timed job or dock work first.")
		return
	if not game.foes.is_empty():
		game.show_notice("Finish the encounter first.")
		return
	if running() and active != id:
		game.show_notice("Finish or leave this job before changing missions.")
		return
	if active == id:
		board_open = false
		return
	active = id
	board_open = false
	resume(game)
	game.save_checkpoint()

func resume(game) -> void:
	# Recreate temporary encounters from their saved stage.
	if active == "M05" and stage() == Van.ESCAPE:
		retry_van(game)
	elif active == "M06":
		if stage() == Closing.CLEAR_LANE:
			game.district = game.District.TOWN
			game.driving = false
			game.p = Vector2(333, 790)
			spawn_lane_fighters(game)
		elif stage() == Closing.ESCORT:
			reset_escort()
			game.district = game.District.TOWN
			game.driving = false
			game.p = Town.MARKET + Vector2(25, 15)

func set_stage(game, value: int) -> void:
	stages[active] = value
	game.save_checkpoint()

func finish(game) -> void:
	var id := active
	if registry.record(id):
		game.receive_cash(REWARDS[id])
	active = ""
	panel = ""
	game.save_checkpoint()

func interact(game) -> bool:
	if not room.is_empty():
		return room_interaction(game)
	if not running():
		if not unlocked(game) or game.district != game.District.TOWN:
			return false
		var next := suggested()
		if game.job == game.Job.COMPLETE and not next.is_empty() and game.p.distance_to(target_for(next)) < 28:
			select(game, next)
		else:
			return false
	if game.district != game.District.TOWN:
		return false
	match active:
		"M04":
			return licence_interaction(game)
		"M05":
			return van_interaction(game)
		"M06":
			return closing_interaction(game)
	return false

func licence_interaction(game) -> bool:
	if game.driving:
		return false
	if stage() == Licence.BRIEF and game.p.distance_to(Town.MARKET) < 28:
		set_stage(game, Licence.KIOSK)
		speak(game, "KAK SALMAH", [
			"I paid for stall seventeen. The broker says my receipt is wrong.",
			"He's offering a replacement for fifty ringgit. Very generous of him.",
			"Go to the council kiosk by the dewan. Ask for the stamped original."
		])
		return true
	if stage() == Licence.KIOSK and game.p.distance_to(COUNCIL) < 27:
		enter_room(game, "council", COUNCIL)
		return true
	if stage() >= Licence.RETURN_RECEIPT and game.p.distance_to(Town.MARKET) < 28:
		stages[active] = Licence.BROKER_CHOICE
		panel = "broker"
		speak(game, "KAK SALMAH", [
			"The council stamp is right here. He wanted me to pay twice.",
			"Shall we report him, or put a copy where every stallholder can see it?"
		])
		game.save_checkpoint()
		return true
	return false

func enter_room(game, id: String, outside: Vector2) -> void:
	room = id
	outside_position = outside
	game.p = ROOM_EXIT - Vector2(0, 12)
	game.camera = Vector2.ZERO
	game.driving = false

func room_interaction(game) -> bool:
	if game.p.distance_to(ROOM_EXIT) < 21:
		game.p = outside_position
		game.camera = game.camera_target()
		room = ""
		game.save_checkpoint()
		return true
	if game.p.distance_to(KIOSK_DESK) >= 27:
		return true
	if room == "council":
		if stage() == Licence.KIOSK:
			panel = "receipt"
	else:
		if stage() == Van.OFFICE:
			set_stage(game, Van.RECOVER)
			speak(game, "IMPOUND CLERK", [
				"The release is signed. The green van outside is yours to collect.",
				"Don't ask me about the cartons. The paperwork says empty."
			])
	return true

func van_interaction(game) -> bool:
	match stage():
		Van.BRIEF:
			if not game.driving and game.p.distance_to(Town.KASET) < 28:
				set_stage(game, Van.OFFICE)
				speak(game, "DEVI", [
					"Azman's van is in the south impound yard. Release fee's paid.",
					"Bring it back. And check what's inside before you promise anything."
				])
				return true
		Van.OFFICE:
			if not game.driving and game.p.distance_to(YARD) < 28:
				enter_room(game, "yard", YARD)
				return true
		Van.STORE_CHOICE:
			if game.p.distance_to(van_position) < 32 or van_in_use:
				panel = "storage"
				return true
		Van.DELIVER:
			if van_in_use and game.driving and game.p.distance_to(target_for(active)) < 31:
				var destination := "market store" if storage_at_market else "Chan's workshop"
				leave_van(game)
				speak(game, "DEVI", [
					"These are the market traders' cartons. Somebody changed the address.",
					"We'll keep them at the %s until Azman sorts the claims." % destination
				])
				finish(game)
				return true
	return false

func toggle_vehicle(game) -> bool:
	if not room.is_empty():
		return true
	if van_in_use:
		var exit: Vector2 = game.car_p + Vector2(0, 24)
		if not Town.open_at(exit, 5):
			exit = game.car_p - Vector2(24, 0)
		if not Town.open_at(exit, 5):
			game.show_notice("No room to leave the van.")
			return true
		van_position = game.car_p
		leave_van(game)
		game.p = exit
		return true
	if active == "M05" and stage() >= Van.RECOVER and not game.driving and game.p.distance_to(van_position) < 31 and game.district == game.District.TOWN:
		saga_position = game.car_p
		saga_district = game.car_district
		saga_angle = game.car_angle
		van_in_use = true
		game.car_p = van_position
		game.car_district = game.District.TOWN
		game.car_angle = 0.0
		game.car_velocity = Vector2.ZERO
		game.p = van_position
		game.driving = true
		game.game_audio.play_effect(game.GameAudio.Effect.IGNITION)
		if stage() == Van.RECOVER:
			stages[active] = Van.ESCAPE
			chase_left = 26.0
			van_integrity = 4
			rival_position = van_position - Vector2(85, 0)
			speak(game, "DEVI", [
				"A rival crew has spotted the cartons. Keep moving for twenty-six seconds.",
				"Four hard impacts will wreck the van. Watch the corners."
			])
		return true
	return false

func leave_van(game) -> void:
	if not van_in_use:
		return
	van_position = game.car_p
	game.driving = false
	game.car_p = saga_position
	game.car_district = saga_district
	game.car_angle = saga_angle
	game.car_velocity = Vector2.ZERO
	van_in_use = false

func retry_van(game) -> void:
	leave_van(game)
	van_position = VAN_START
	stages["M05"] = Van.RECOVER
	chase_left = 0.0
	van_integrity = 4
	rival_cooldown = 0.0
	last_bump = 0.0
	game.district = game.District.TOWN
	game.p = VAN_START - Vector2(23, 0)
	game.reset_fight_controls()
	game.show_notice("Van recovered at the yard. Press F to retry.")
	game.save_checkpoint()

func closing_interaction(game) -> bool:
	if game.driving:
		return false
	var destination := target_for(active)
	if game.p.distance_to(destination) >= 29:
		return false
	match stage():
		Closing.BRIEF:
			set_stage(game, Closing.CLEAR_LANE)
			spawn_lane_fighters(game)
			speak(game, "UNCLE LIM", [
				"The market's closing. Salmah says that crew is back.",
				"Clear the lane, open the side gate, and bring her collection book home."
			])
		Closing.OPEN_ALLEY:
			set_stage(game, Closing.MEET_SALMAH)
			game.show_notice("Side gate open. The traders can get out.")
		Closing.MEET_SALMAH:
			reset_escort()
			set_stage(game, Closing.ESCORT)
			speak(game, "KAK SALMAH", [
				"I've got the book. Walk with me to Lim's, through the middle street.",
				"If you go too far ahead I'll wait. Keep that crew away from me."
			])
		Closing.ACCOUNTS:
			speak(game, "UNCLE LIM", [
				"Look at these bills. Different suppliers, same collection reference.",
				"Someone's collecting from the whole street. Azman may know who.",
				"You've done enough for tonight, Ah Hock. Sit down. The kopi's hot."
			])
			finish(game)
	return true

func spawn_lane_fighters(game) -> void:
	game.foes.assign([
		Fighter.new(Fighter.Kind.BRAWLER, Vector2(246, 781), 2, 0.7),
		Fighter.new(Fighter.Kind.RUNNER, Vector2(303, 786), 2, 1.3)
	])

func fight_finished(game) -> bool:
	if active != "M06":
		return false
	if stage() == Closing.CLEAR_LANE:
		set_stage(game, Closing.OPEN_ALLEY)
		game.show_notice("Lane clear. Open the side gate.")
		return true
	return stage() == Closing.ESCORT

func reset_escort() -> void:
	escort_position = Town.MARKET + Vector2(0, 15)
	escort_index = 0
	escort_health = 4
	escort_hit_wait = 0.0
	escort_ambush = false

func retry_closing(game) -> void:
	game.foes.clear()
	game.reset_fight_controls()
	game.driving = false
	if stage() == Closing.CLEAR_LANE:
		game.p = Vector2(333, 790)
		spawn_lane_fighters(game)
	else:
		stages[active] = Closing.MEET_SALMAH
		reset_escort()
		game.p = Town.MARKET + Vector2(0, 28)
	speak(game, "KAK SALMAH", ["Let's try that again. Stay close when we walk back."])
	game.save_checkpoint()

func tick(game, dt: float) -> void:
	if active == "M05" and stage() == Van.ESCAPE:
		tick_chase(game, dt)
	elif active == "M06" and stage() == Closing.ESCORT:
		tick_escort(game, dt)

func tick_chase(game, dt: float) -> void:
	chase_left = maxf(0.0, chase_left - dt)
	var target: Vector2 = game.p
	var proposed: Vector2 = game.slide(rival_position, rival_position.direction_to(target) * 115.0 * dt, 12)
	rival_position = proposed
	rival_cooldown = maxf(0.0, rival_cooldown - dt)
	var new_bump: bool = game.bump_remaining > 0.0 and last_bump <= 0.0
	last_bump = game.bump_remaining
	if rival_cooldown <= 0.0 and (new_bump or rival_position.distance_to(game.p) < 29):
		van_integrity -= 1
		rival_cooldown = 1.4
		game.game_audio.play_effect(game.GameAudio.Effect.BUMP)
		if van_integrity <= 0:
			retry_van(game)
			return
	if chase_left <= 0:
		stages[active] = Van.STORE_CHOICE
		panel = "storage"
		game.show_notice("You've lost them. Decide where to leave the cartons.")
		game.save_checkpoint()

func tick_escort(game, dt: float) -> void:
	escort_moving = false
	escort_hit_wait = maxf(0.0, escort_hit_wait - dt)
	if not escort_ambush and escort_index >= 2:
		escort_ambush = true
		game.foes.assign([
			Fighter.new(Fighter.Kind.BRAWLER, Vector2(444, 351), 2, 0.7),
			Fighter.new(Fighter.Kind.RUNNER, Vector2(522, 352), 2, 1.25)
		])
	for foe in game.foes:
		if escort_hit_wait <= 0.0 and foe.pos.distance_to(escort_position) < 23:
			escort_health -= 1
			game.crime.blood.emit_hit(game,escort_position,foe.pos.direction_to(escort_position))
			escort_hit_wait = 1.2
			if escort_health <= 0:
				retry_closing(game)
				return
	if game.driving or not game.foes.is_empty() or escort_position.distance_to(game.p) > 100:
		return
	var destination: Vector2 = ESCORT_PATH[escort_index]
	escort_direction = escort_position.direction_to(destination)
	escort_moving = true
	escort_stride += dt*14
	escort_position = escort_position.move_toward(destination, 62.0 * dt)
	if escort_position.distance_to(destination) < 1:
		escort_index += 1
		if escort_index == ESCORT_PATH.size():
			set_stage(game, Closing.ACCOUNTS)
			game.show_notice("Salmah's safe. Give the book to Lim.")

func choice(game, number: int) -> void:
	match panel:
		"receipt":
			if number != 1:
				game.show_notice("That slip is for another stall. Salmah paid for stall 17.")
				return
			stages["M04"] = Licence.RETURN_RECEIPT
			panel = ""
			game.show_notice("Evidence found: stamped receipt 17.")
		"broker":
			if number != 1 and number != 2:
				return
			broker_reported = number == 1
			var response := "I'll make the complaint. He won't like seeing my original receipt."
			if not broker_reported:
				response = "A copy on every stall. Let him try the next customer."
			speak(game, "KAK SALMAH", [response])
			finish(game)
		"storage":
			if number != 1 and number != 2:
				return
			storage_at_market = number == 1
			stages["M05"] = Van.DELIVER
			panel = ""
	game.save_checkpoint()

func abandon(game) -> void:
	if not running():
		board_open = false
		return
	if not room.is_empty():
		game.p = outside_position
		room = ""
	if active == "M05":
		leave_van(game)
		if stage() == Van.ESCAPE:
			stages[active] = Van.RECOVER
			van_position = VAN_START
	if active == "M06" and stage() == Closing.ESCORT:
		stages[active] = Closing.MEET_SALMAH
	game.foes.clear()
	active = ""
	panel = ""
	board_open = false
	game.save_checkpoint()

func save_to(save: ConfigFile) -> void:
	registry.save_to(save)
	save.set_value("chapter_one", "active", active)
	save.set_value("chapter_one", "stages", stages)
	save.set_value("chapter_one", "broker_reported", broker_reported)
	save.set_value("chapter_one", "storage_at_market", storage_at_market)
	save.set_value("chapter_one", "van_position", van_position)
	# Interiors reload at their entrance. The van chase reloads at the yard.
	save.set_value("chapter_one", "room", room)

func load_from(game, save: ConfigFile) -> void:
	registry.restore(save)
	registry.sync_legacy(game)
	var stored: Variant = save.get_value("chapter_one", "stages", {})
	if stored is Dictionary:
		for id in stages:
			var maximum := 3 if id == "M04" else 5
			stages[id] = clampi(int(stored.get(id, 0)), 0, maximum)
	broker_reported = bool(save.get_value("chapter_one", "broker_reported", false))
	storage_at_market = bool(save.get_value("chapter_one", "storage_at_market", true))
	var candidate := String(save.get_value("chapter_one", "active", ""))
	if candidate not in stages or not registry.available(candidate):
		return
	active = candidate
	var stored_van: Variant = save.get_value("chapter_one", "van_position", VAN_START)
	if stored_van is Vector2 and Town.open_at(stored_van, 13):
		van_position = stored_van
	var saved_room := String(save.get_value("chapter_one", "room", ""))
	if saved_room in ["council", "yard"]:
		game.district = game.District.TOWN
		game.driving = false
		game.p = COUNCIL if saved_room == "council" else YARD
	if active == "M04" and stage() == Licence.BROKER_CHOICE:
		stages[active] = Licence.RETURN_RECEIPT
	resume(game)

func paint_room(game) -> void:
	game.draw_rect(Rect2(0, 0, 480, 270), Color("#23343b"))
	game.draw_rect(ROOM_FLOOR, Color("#a38b70"))
	for x in range(29, 453, 20):
		game.draw_line(Vector2(x, 58), Vector2(x, 226), Color("#b59c7d"))
	game.draw_rect(Rect2(80, 72, 322, 16), Color("#5d665c"))
	game.draw_rect(Rect2(210, 78, 61, 13), Color("#dfbf83"))
	game.draw_rect(Rect2(196, 87, 88, 22), Color("#675346"))
	game.draw_rect(Rect2(203, 91, 71, 9), Color("#d8bd89"))
	game.draw_rect(Rect2(231, 92, 14, 6), Color("#f5e7bd"))
	game.draw_rect(Rect2(218, 223, 44, 4), game.GOLD)
	game.label(Vector2(203, 242), "E  Exit", 11)
	var name := "COUNCIL RECORDS" if room == "council" else "IMPOUND OFFICE"
	game.label(Vector2(40, 52), name, 13, game.GOLD)
	game.draw_ah_hock(game.p, Vector2.ZERO)

func paint_sites(game) -> void:
	if game.district != game.District.TOWN:
		return
	Town.area_sign(game, COUNCIL - Vector2(47, 5), "KAUNTER MAJLIS")
	game.draw_rect(Rect2(172, 1006, 247, 30), Color("#a09981"))
	for x in range(180, 407, 40):
		game.draw_line(Vector2(x, 1010), Vector2(x, 1032), Color("#d5c295"))
	Town.area_sign(game, YARD - Vector2(50, 10), "IMPOUND")
	Town.area_sign(game, MARKET_STORE - Vector2(38, 0), "STOR PASAR")
	if active == "M06":
		var color := Color("#7b866a") if stage() >= Closing.MEET_SALMAH else Color("#ac7853")
		game.draw_rect(Rect2(431, 772, 7, 29), color)
	if active == "M05" and stage() >= Van.RECOVER and not van_in_use:
		draw_van(game, van_position, 0, game.camera.round())
	if active == "M06" and stage() >= Closing.MEET_SALMAH:
		NpcArt.paint(game,escort_position,game.camera.round(),NpcArt.Person.SALMAH,escort_direction,escort_stride,escort_moving and stage()==Closing.ESCORT)

func draw_van(game, at: Vector2, angle: float, origin: Vector2) -> void:
	Art.paint_car(game,at,origin,angle,2,float(van_integrity)*25 if van_in_use else 100.0)

func paint_chase(game, origin: Vector2) -> void:
	if active == "M05" and stage() == Van.ESCAPE:
		Art.paint_car(game,rival_position,origin,rival_position.direction_to(game.p).angle(),4)
		game.draw_set_transform(-origin)
	if van_in_use and saga_district == game.district:
		Art.paint_car(game,saga_position,origin,saga_angle,game.crime.fleet[game.crime.active_car].model,game.crime.fleet[game.crime.active_car].hp)
		game.draw_set_transform(-origin)

func draw_panel(game) -> void:
	game.draw_rect(Rect2(0, 0, 480, 270), Color("#122229db"))
	game.panel(Rect2(32, 30, 416, 210))
	if board_open:
		registry.sync_legacy(game)
		game.label(Vector2(49, 58), "COMING HOME", 23, game.GOLD)
		game.label(Vector2(49, 77), "J  Close  /  1, 2, 3 select an available mission", 10)
		for index in 3:
			var entry: Dictionary = Registry.ENTRIES[index]
			var state := "Done" if entry.id in registry.completed else "Pending"
			game.label(Vector2(49, 93 + index * 14), "%s  %s" % [entry.id, entry.name], 10)
			game.label(Vector2(360, 93 + index * 14), state, 9, game.MINT)
		for index in 3:
			var id: String = ["M04", "M05", "M06"][index]
			var state := "Done" if id in registry.completed else ("Available" if registry.available(id) else "Locked")
			game.label(Vector2(49, 145 + index * 21), "%d  %s" % [index + 1, NAMES[id]], 13)
			game.label(Vector2(360, 145 + index * 21), state, 10, game.MINT)
		game.label(Vector2(49, 211), "4  Leave this job and follow the main story" if game.job > game.Job.COMPLETE else "4  Leave this job", 11, game.MINT)
		var record := "Stages save automatically. Completed jobs keep their rewards."
		if "M04" in registry.completed:
			record = "Receipt 17 found / Broker " + ("reported" if broker_reported else "exposed at the market")
		if "M05" in registry.completed:
			record += " / Cargo at " + ("market" if storage_at_market else "Chan's")
		game.label(Vector2(49, 229), record, 8)
		return
	match panel:
		"receipt":
			game.label(Vector2(49, 59), "STALL RECEIPTS", 22, game.GOLD)
			game.label(Vector2(49, 85), "Salmah's stall  17  /  Paid  RM30", 13)
			game.label(Vector2(49, 119), "1  Stall 17  /  RM30  /  Council stamp", 12)
			game.label(Vector2(49, 146), "2  Stall 71  /  RM30  /  Council stamp", 12)
			game.label(Vector2(49, 173), "3  Stall 17  /  RM50  /  Broker copy", 12)
			game.label(Vector2(49, 213), game.notice if game.notice_time > 0.0 else "Pick the matching original. Esc closes the file.", 10, game.MINT)
		"broker":
			game.label(Vector2(49, 62), "THE BROKER'S EXTRA FEE", 21, game.GOLD)
			game.label(Vector2(49, 103), "1  Ask Salmah to report the broker", 13)
			game.label(Vector2(49, 138), "2  Share the receipt with every stall", 13)
			game.label(Vector2(49, 201), "Both choices settle the licence and pay RM90.", 11, game.MINT)
		"storage":
			game.label(Vector2(49, 62), "SOMEBODY ELSE'S CARTONS", 21, game.GOLD)
			game.label(Vector2(49, 103), "1  Store them with the market traders", 13)
			game.label(Vector2(49, 138), "2  Keep them at Chan's workshop", 13)
			game.label(Vector2(49, 201), "Choose a destination, then deliver the van.", 11, game.MINT)
