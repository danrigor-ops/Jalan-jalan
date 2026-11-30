extends Node2D

const GuidedIntro = preload("res://scripts/guided_intro.gd")
const CompactHud = preload("res://scripts/compact_hud.gd")
const NpcArt = preload("res://scripts/npc_art.gd")
const CrimeArt = preload("res://scripts/crime_art.gd")
const CrimeWorld = preload("res://scripts/crime_world.gd")
const ComingHome = preload("res://scripts/coming_home.gd")
const Town = preload("res://scripts/pekan_lama.gd")
const Port = preload("res://scripts/pelabuhan_besar.gd")
const DialoguePortraits = preload("res://scripts/dialogue_portraits.gd")
const FrontMenu = preload("res://scripts/front_menu.gd")
const AhHockSprite = preload("res://scripts/ah_hock_sprite.gd")
const HighWater = preload("res://scripts/high_water.gd")
const Terms = preload("res://scripts/terms_of_trade.gd")
const GameAudio = preload("res://scripts/game_audio.gd")
const Fighter = preload("res://scripts/fighter.gd")
const NavigationMap = preload("res://scripts/navigation_map.gd")
const StreetLife = preload("res://scripts/street_life.gd")
const AWAY := Vector2(-999, -999)
const VIEW := Vector2(480, 270)
const MINIMAP_PANEL := Rect2(6,178,90,61)
const SHOP := Town.SHOP
const MARKET := Town.MARKET
const SAVE_PATH := "user://pekan_lama.cfg"
const DELIVERY_PAY := 180
const AWNING_PRICE := 120
const DEPOT_PAY := 150
const ROUTE_LIMIT := 18.0
const KASET_PRICE := 280
const TAPES_PRICE := 45
const MANIFEST_PAY := 220
const CANTEEN_PRICE := 180
const DOCK_SHIFT_PAY := 65
const MAX_HEALTH := 5
const LETHAL_CAR_SPEED := 115.0
const DODGE_DURATION := 0.18
const DODGE_COOLDOWN := 0.66
const DODGE_SPEED := 245.0
const DOCK_BRAWL_PAY := 140
const CREAM := Color("#fff1ce")
const GOLD := Color("#f3ca78")
const DARK := Color("#1e2830")
const MINT := Color("#89c9a4")

# Preserve milestone IDs from earlier saves, including opening Kaset 97 at 13.
enum Job {
	MEET_LIM, VISIT_MARKET, STREET_BRAWL, RETURN_CRATE, BUY_AWNING, AWNING_READY,
	VISIT_WORKSHOP, RUN_TO_DEPOT, REPORT_TO_LIM, LAST_BUS_DONE,
	BUY_KASET, BUY_TAPES, OPEN_KASET, COMPLETE,
	PORT_CONTACT, PORT_MANIFEST, PORT_OFFICE, PORT_STORY_DONE
}
enum District { TOWN, PORT }
enum DockShift { IDLE, COLLECT, RETURN }
const OBJECTIVES := [
	"Speak to Uncle Lim at the kopitiam",
	"Collect the coffee at Gerai Salmah",
	"Clear the market lane",
	"Deliver the coffee to Uncle Lim",
	"Fit the new awning at the kopitiam",
	"Ask Uncle Lim about the bus depot",
	"Take the Saga to Bengkel Chan",
	"Deliver the part to Azman at Bas Bayu",
	"Tell Uncle Lim the bus is running",
	"Meet Devi at Kaset 97",
	"Buy Kaset 97 from Devi",
	"Pick up cassette stock at Pasar Bayu",
	"Bring the stock back to Kaset 97",
	"Ask Uncle Lim about the Megajaya notice",
	"Meet Azman at Koperasi Bayu",
	"Find Ravi and the manifest at Gudang 3",
	"Show Elaine the manifest at the port office",
	"Explore Bandar Seri Bayu"
]

class Till:
	var cash := 0
	var elapsed := 0.0
	var interval: float
	var base_sale: int
	var trade_bonus := 0
	var sale: int:
		get:
			return base_sale + trade_bonus
	var capacity: int
	var upgrade_price: int
	var upgrade_name: String
	var level := 0

	func _init(sale_interval: float, sale_value: int, maximum: int, price: int, item: String) -> void:
		interval = sale_interval
		base_sale = sale_value
		capacity = maximum
		upgrade_price = price
		upgrade_name = item

	func earn_upgrade() -> void:
		level = 1
		base_sale += 8
		capacity += 40

	func tick(dt: float) -> bool:
		if cash >= capacity:
			return false
		elapsed += dt
		if elapsed < interval:
			return false
		elapsed -= interval
		cash = mini(capacity, cash + sale)
		return true

var job := Job.MEET_LIM
var cash := 237
var kopitiam_till := Till.new(25.0, 12, 60, 75, "Outdoor tables")
var kaset_till := Till.new(30.0, 20, 100, 95, "Neon sign")
var canteen_till := Till.new(22.0, 26, 120, 100, "Serving counter")
var canteen_owned := false
var dock_shift := DockShift.IDLE
var storm := HighWater.new()
var trade_stage := Terms.Stage.OFFER
var trade_outcome := Terms.Outcome.UNDECIDED
var trade_decision_open := false
var district := District.TOWN
var car_district := District.TOWN
var town_life := StreetLife.new(false)
var port_life := StreetLife.new(true)
var car_velocity := Vector2.ZERO
var bump_remaining := 0.0
var route_remaining := 0.0
var health := MAX_HEALTH
var p := Vector2(237, 187)
var facing := Vector2.DOWN
var car_p := Town.DRIVEWAY
var car_angle := 0.0
var driving := false
var camera := Vector2.ZERO
var foes: Array[Fighter] = []
var dock_brawl_active := false
var dock_brawl_won := false
var dodge_time := 0.0
var dodge_cooldown := 0.0
var dodge_direction := Vector2.DOWN
var attack_direction := Vector2.DOWN
var hit_time := 0.0
var swing_time := 0.0
var invulnerable_time := 0.0
var hurt_time := 0.0
var stride := 0.0
var clock := 0.0
var notice := ""
var notice_time := 0.0
var dialog: Array[String] = []
var speaker := ""
var title_open := true
var front_menu := FrontMenu.new()
var paused := false
var ledger_open := false
var map_open := false
var navigation := NavigationMap.new()
var game_audio := GameAudio.new()
var chapter := ComingHome.new()
var crime := CrimeWorld.new()
var intro := GuidedIntro.new()
var minimap_enabled := false

func _ready() -> void:
	add_child(game_audio)
	bind("north", [KEY_W, KEY_UP])
	bind("south", [KEY_S, KEY_DOWN])
	bind("west", [KEY_A, KEY_LEFT])
	bind("east", [KEY_D, KEY_RIGHT])
	bind("interact", [KEY_E, KEY_ENTER])
	bind("vehicle", [KEY_F])
	bind("attack", [KEY_SPACE])
	var mouse_attack := InputEventMouseButton.new()
	mouse_attack.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("attack",mouse_attack):
		InputMap.action_add_event("attack",mouse_attack)
	bind("dodge", [KEY_SHIFT])
	bind("collect", [KEY_R])
	bind("ledger", [KEY_TAB])
	bind("map", [KEY_M])
	bind("upgrade", [KEY_U])
	bind("trade_charter", [KEY_1, KEY_KP_1])
	bind("trade_contract", [KEY_2, KEY_KP_2])
	bind("mission_board", [KEY_J])
	bind("hold_up", [KEY_G])
	bind("weapon", [KEY_Q])
	bind("buy_arms", [KEY_B])
	bind("street_help", [KEY_H])
	bind("cash_chase", [KEY_N])
	bind("minimap", [KEY_V])
	bind("recover_car", [KEY_T])
	load_checkpoint()
	crime.setup(self)
	crime.blood.load_settings()
	front_menu.gore_enabled = crime.blood.enabled
	chapter.registry.sync_legacy(self)
	camera = camera_target()

func bind(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key: int in keys:
		var input := InputEventKey.new()
		input.physical_keycode = key
		InputMap.action_add_event(action, input)

func enter_game() -> void:
	title_open = false
	if front_menu.start_action=="intro":
		intro.start(self)
	elif not intro.completed or intro.running():
		intro.start(self,true)
	else:
		show_notice("M map / J missions / H street guide")

func _unhandled_input(event: InputEvent) -> void:
	if title_open and (event is InputEventMouseMotion or event is InputEventMouseButton):
		if front_menu.point(event):
			enter_game()
		apply_menu_preferences()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if title_open:
		if front_menu.key(event):
			enter_game()
		apply_menu_preferences()
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		if crime.help_open:
			crime.help_open = false
		elif chapter.modal() and dialog.is_empty():
			chapter.board_open = false
			chapter.panel = ""
		elif trade_decision_open and dialog.is_empty():
			trade_decision_open = false
		elif map_open:
			map_open = false
		elif ledger_open:
			ledger_open = false
		else:
			paused = not paused
		return
	if paused:
		if event.is_action("hold_up"):
			set_gore(not crime.blood.enabled)
		elif event.is_action("minimap"):
			minimap_enabled = not minimap_enabled
		elif event is InputEventKey and event.keycode==KEY_I:
			intro.start(self)
		return
	if intro.running():
		if intro.reading():
			if event.is_action("interact"): intro.interact(self)
			return
		if event.is_action("mission_board") or event.is_action("ledger") or event.is_action("street_help") or event.is_action("hold_up") or event.is_action("buy_arms") or event.is_action("weapon") or event.is_action("cash_chase") or event.is_action("minimap") or event.is_action("collect") or event.is_action("upgrade"):
			return
	if event.is_action("minimap") and dialog.is_empty() and not map_open and not chapter.modal():
		minimap_enabled = not minimap_enabled
		return
	if event.is_action("street_help") and dialog.is_empty():
		crime.help_open = not crime.help_open
		return
	if crime.help_open:
		return
	if chapter.modal() and dialog.is_empty():
		handle_chapter_input(event)
		return
	if event.is_action("mission_board") and crime.opening.running():
		show_notice("Finish the cash chase first. H opens the street guide.")
		return
	if event.is_action("mission_board") and dialog.is_empty() and not ledger_open and not map_open and not trade_decision_open:
		chapter.board_open = true
		return
	if trade_decision_open and dialog.is_empty():
		if event.is_action("trade_charter"):
			sign_trade_agreement(Terms.Outcome.CHARTER)
		elif event.is_action("trade_contract"):
			sign_trade_agreement(Terms.Outcome.CONTRACT)
		return
	if event.is_action("map") and chapter.room.is_empty() and not ledger_open and dialog.is_empty():
		map_open = not map_open
		return
	if map_open:
		return
	if event.is_action("ledger") and chapter.room.is_empty() and dialog.is_empty():
		ledger_open = not ledger_open
		return
	if ledger_open:
		return
	if not dialog.is_empty():
		if event.is_action("interact"):
			dialog.pop_front()
		return
	if event.is_action("recover_car"):
		crime.recover_wreck(self)
	elif event.is_action("weapon"):
		crime.cycle_weapon(self)
	elif event.is_action("hold_up"):
		crime.hold_up(self)
	elif event.is_action("buy_arms"):
		crime.buy(self)
	elif event.is_action("cash_chase"):
		if district == District.TOWN and p.distance_to(SHOP) < 50:
			crime.opening.start(self)
		else:
			show_notice("N at Lim's starts the cash chase. H street guide.")
	elif event.is_action("interact"):
		interact()
	elif event.is_action("vehicle"):
		toggle_car()
	elif event.is_action("collect"):
		collect_register()
	elif event.is_action("upgrade"):
		upgrade_business()
	elif event.is_action("attack") and not driving:
		attack()
	elif event.is_action("dodge") and not driving:
		dodge()

func handle_chapter_input(event: InputEvent) -> void:
	if event.is_action("mission_board") and chapter.board_open:
		chapter.board_open = false
		return
	var number := 0
	if event is InputEventKey:
		match event.keycode:
			KEY_1, KEY_KP_1:
				number = 1
			KEY_2, KEY_KP_2:
				number = 2
			KEY_3, KEY_KP_3:
				number = 3
			KEY_4, KEY_KP_4:
				number = 4
	if chapter.board_open:
		if number >= 1 and number <= 3:
			chapter.select(self, ["M04", "M05", "M06"][number - 1])
		elif number == 4:
			chapter.abandon(self)
	elif number > 0:
		chapter.choice(self, number)

func _physics_process(dt: float) -> void:
	var subdued := intro.reading() or crime.help_open or paused or ledger_open or map_open or trade_decision_open or chapter.modal() or not dialog.is_empty()
	if not title_open and not subdued:
		clock += dt
		hit_time = maxf(0.0, hit_time - dt)
		swing_time = maxf(0.0, swing_time - dt)
		invulnerable_time = maxf(0.0, invulnerable_time - dt)
		hurt_time = maxf(0.0, hurt_time - dt)
		notice_time = maxf(0.0, notice_time - dt)
		bump_remaining = maxf(0.0, bump_remaining - dt)
		dodge_cooldown = maxf(0.0, dodge_cooldown - dt)
		if chapter.room.is_empty():
			current_life().tick(dt, car_p if car_district == district else AWAY, p, crime.parked_positions(self))
		if crime.hit_stop > 0:
			crime.hit_stop = maxf(0.0,crime.hit_stop-dt)
		else:
			move_player(dt)
		if not driving and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			var aim := get_viewport().get_mouse_position() + camera - p
			if aim.length() > 2: facing = aim.normalized()
		if not driving and not intro.training() and Input.is_action_pressed("attack"):
			attack()
		tick_business(dt)
		chapter.tick(self, dt)
		crime.tick(self, dt)
		if dock_brawl_active and not Port.SPARRING_YARD.grow(16.0).has_point(p):
			finish_dock_brawl(false)
		elif not foes.is_empty():
			update_foes(dt)
		dodge_time = maxf(0.0, dodge_time - dt)
		intro.tick(self)
	game_audio.update_mix(dt, district, not title_open, subdued, driving, car_velocity.length())
	game_audio.wanted_mix(crime.heat > 0 and not title_open and not subdued, dt)
	camera = camera.lerp(camera_target(), minf(1.0, dt * 10.0))
	queue_redraw()

func current_life() -> StreetLife:
	return town_life if district == District.TOWN else port_life

func open_at(position: Vector2, radius: float) -> bool:
	if not chapter.room.is_empty():
		return ComingHome.ROOM_FLOOR.grow(-radius).has_point(position) and not Rect2(196, 78, 88, 31).grow(radius).has_point(position)
	return Town.open_at(position, radius) if district == District.TOWN else Port.open_at(position, radius)

func movement_input() -> Vector2:
	return Input.get_vector("west", "east", "north", "south")

func move_player(dt: float) -> void:
	var move := movement_input()
	if driving:
		drive_car(move, dt)
		return
	if dodge_time > 0.0:
		step_on_foot(dodge_direction * DODGE_SPEED * minf(dt, dodge_time))
		return
	if move.is_zero_approx():
		stride = 0.0
		return
	facing = move.normalized()
	step_on_foot(move * 96.0 * dt)
	stride += dt * 18.0

func step_on_foot(step: Vector2) -> void:
	var next := slide(p, step, 5.0)
	if chapter.room.is_empty() and car_district == district and next.distance_to(car_p) < 16.0 and next.distance_to(car_p) < p.distance_to(car_p):
		return
	p = next

func dodge() -> void:
	if dodge_cooldown > 0.0:
		return
	var move := movement_input()
	dodge_direction = facing if move.is_zero_approx() else move.normalized()
	facing = dodge_direction
	dodge_time = DODGE_DURATION
	dodge_cooldown = DODGE_COOLDOWN
	hit_time = 0.0
	game_audio.play_effect(GameAudio.Effect.DODGE)

func drive_car(move: Vector2, dt: float) -> void:
	var acceleration := 1050.0 if move.is_zero_approx() else 820.0
	if storm.is_raining():
		acceleration *= 0.83
	var max_speed := crime.speed(self)
	if not chapter.van_in_use and crime.fleet[crime.active_car].hp <= 0:
		max_speed = 0.0
	if Input.is_action_pressed("dodge"):
		max_speed *= 0.42
		acceleration *= 2.2
	car_velocity = car_velocity.move_toward(move * max_speed, acceleration * dt)
	if car_velocity.length_squared() > 4.0:
		car_angle = lerp_angle(car_angle, car_velocity.angle(), minf(1.0, dt * 13.0))
	var step := car_velocity * dt
	var struck := false
	var life := current_life()
	for axis in [Vector2.RIGHT, Vector2.DOWN]:
		var movement := step.project(axis)
		if movement.is_zero_approx():
			continue
		var next := car_p + movement
		var fast_enough := absf(car_velocity.dot(axis)) >= LETHAL_CAR_SPEED and not intro.training()
		if open_at(next, 13.0) and not life.blocks(car_p, next, true, fast_enough) and not crime.blocks(self, car_p, next):
			if fast_enough and life.hit_walkers(car_p, next):
				struck = true
				for victim: Vector2 in life.impact_points:
					crime.blood.emit_hit(self,victim,car_velocity.normalized(),true,1.4)
				crime.report(self,3,"Pedestrian hit")
			if fast_enough and hit_fighters_with_car(car_p, next):
				struck = true
			if fast_enough:
				crime.ram_police(self,car_p,next)
			car_p = next
		else:
			if car_velocity.length() > 90.0 and bump_remaining <= 0.0:
				bump_remaining = 0.35
				game_audio.play_effect(GameAudio.Effect.BUMP)
				crime.damage_car(self,car_velocity.length()/15.0)
				crime.flash(car_p,"CRASH",GOLD)
			car_velocity -= car_velocity.project(axis)
	p = car_p
	if struck:
		car_velocity *= 0.62
		game_audio.play_effect(GameAudio.Effect.IMPACT)
		finish_brawl_if_clear()

func hit_fighters_with_car(start: Vector2, finish: Vector2) -> bool:
	var struck := false
	for index in range(foes.size() - 1, -1, -1):
		if StreetLife.strikes(foes[index].pos, start, finish):
			crime.defeated(self,foes[index].pos)
			foes.remove_at(index)
			struck = true
	return struck

func slide(position: Vector2, step: Vector2, radius: float) -> Vector2:
	var horizontal := position + Vector2(step.x, 0)
	if open_at(horizontal, radius):
		position = horizontal
	var vertical := position + Vector2(0, step.y)
	if open_at(vertical, radius):
		position = vertical
	return position

func toggle_car() -> void:
	if intro.training():
		if not intro.allows_vehicle(self): return
		if not driving:
			driving = true
			p = car_p
			game_audio.play_effect(GameAudio.Effect.IGNITION)
			return
	if dock_brawl_active or dodge_time > 0.0:
		return
	if chapter.toggle_vehicle(self):
		return
	if crime.toggle_vehicle(self):
		return
	if not driving:
		if car_district == district and p.distance_to(car_p) <= 29.0:
			driving = true
			p = car_p
			game_audio.play_effect(GameAudio.Effect.IGNITION)
		return
	for direction: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		var exit := car_p + direction * 23.0
		if open_at(exit, 6.0) and not current_life().blocks(car_p, exit, false):
			p = exit
			driving = false
			car_velocity = Vector2.ZERO
			return
	show_notice("No room to get out here.")

func at_gate() -> bool:
	return p.distance_to(Town.GATE if district == District.TOWN else Port.GATE) < 30.0

func cross_gate() -> void:
	if chapter.running() and district == District.TOWN:
		show_notice("Finish this Coming Home job or leave it with J.")
		return
	if district == District.TOWN:
		if job < Job.PORT_CONTACT and not crime.opening.done:
			show_notice("Port access is closed. Follow the story to get a pass.")
			return
		district = District.PORT
		p = Port.GATE + Vector2(40, 0)
	else:
		district = District.TOWN
		p = Town.GATE - Vector2(40, 0)
	if driving:
		car_district = district
		car_p = p
		car_velocity = Vector2.ZERO
	camera = camera_target()
	save_checkpoint()

func interact() -> void:
	if intro.interact(self):
		return
	if dock_brawl_active or dodge_time > 0.0:
		return
	if crime.interact(self):
		return
	if chapter.interact(self):
		return
	if chapter.running():
		if district == District.PORT and at_gate():
			cross_gate()
		else:
			show_notice("Follow the mission marker. J opens the mission board.")
		return
	if at_gate():
		cross_gate()
		return
	if interact_high_water():
		return
	if driving:
		show_notice("Press F to get out first.")
		return
	if interact_trade_chapter():
		return
	if district == District.PORT:
		interact_at_port()
		return
	match job:
		Job.MEET_LIM:
			if p.distance_to(SHOP) < 26:
				job = Job.VISIT_MARKET
				say("UNCLE LIM", [
					"Ah Hock. You came home. That's enough already.",
					"Salmah kept our coffee sack at the market.",
					"Take the Saga. The key still gets stuck.",
					"Whatever happened out there, you can tell me when you're ready."
				])
		Job.VISIT_MARKET:
			if p.distance_to(MARKET) < 26:
				job = Job.STREET_BRAWL
				start_brawl()
				say("KAK SALMAH", [
					"Your coffee's here. So are three men blocking my lane.",
					"Press Shift to dodge when they wind up. Then come back for the sack."
				])
		Job.RETURN_CRATE:
			if p.distance_to(SHOP) < 26:
				job = Job.BUY_AWNING
				receive_cash(DELIVERY_PAY)
				save_checkpoint()
				say("UNCLE LIM", [
					"Coffee! The regulars were about to stage a protest.",
					"Here's RM180 for the delivery. Want to fix the awning?",
					"RM120 gets us one that doesn't rain on the customers."
				])
		Job.BUY_AWNING:
			if p.distance_to(SHOP) < 26:
				cash -= AWNING_PRICE
				job = Job.AWNING_READY
				save_checkpoint()
				say("UNCLE LIM", [
					"Look at that. We can serve kopi in the rain again.",
					"Azman called from the bus depot. Come see me when you’re ready."
				])
		Job.AWNING_READY:
			if p.distance_to(SHOP) < 26:
				job = Job.VISIT_WORKSHOP
				save_checkpoint()
				say("UNCLE LIM", [
					"Azman's bus needs a starter. He's holding the last trip.",
					"Pick it up at Bengkel Chan. Park the Saga nearby."
				])
		Job.VISIT_WORKSHOP:
			if p.distance_to(Town.WORKSHOP) < 26:
				if car_p.distance_to(Town.WORKSHOP) > 58:
					show_notice("Bring the Saga closer to Bengkel Chan.")
					return
				job = Job.RUN_TO_DEPOT
				route_remaining = ROUTE_LIMIT
				say("MR CHAN", [
					"I've put the starter in your Saga. Azman's about to close.",
					"Cross the main road, then take the middle street south."
				])
		Job.RUN_TO_DEPOT:
			if p.distance_to(Town.DEPOT) < 26:
				if car_p.distance_to(Town.DEPOT) > 58:
					show_notice("The starter is in the Saga. Bring it closer.")
					return
				job = Job.REPORT_TO_LIM
				receive_cash(DEPOT_PAY)
				save_checkpoint()
				say("AZMAN", [
					"You made it. Now the last bus can leave on time.",
					"Here's RM150. Tell Uncle Lim I'll drop by for kopi tomorrow.",
					"These shops keep the last bus running. We look after each other."
				])
		Job.REPORT_TO_LIM:
			if p.distance_to(SHOP) < 26:
				job = Job.LAST_BUS_DONE
				save_checkpoint()
				say("UNCLE LIM", [
					"People can get home tonight. That's a good day's work.",
					"Devi wants to reopen Kaset 97. Go see what she has in mind."
				])
		Job.LAST_BUS_DONE:
			if p.distance_to(Town.KASET) < 26:
				job = Job.BUY_KASET
				save_checkpoint()
				say("DEVI", [
					"For RM%d, you can buy the shop. I'll run the counter." % KASET_PRICE,
					"Proper stock first, though. Ravi has a box at Pasar Bayu."
				])
		Job.BUY_KASET:
			if p.distance_to(Town.KASET) < 26:
				if not spend(KASET_PRICE):
					return
				job = Job.BUY_TAPES
				save_checkpoint()
				say("DEVI", [
					"Keys are yours. Ravi's by the loading side of Pasar Bayu.",
					"Bring back that first box and we can open today."
				])
		Job.BUY_TAPES:
			if p.distance_to(Town.TAPE_SUPPLIER) < 26:
				if not spend(TAPES_PRICE):
					return
				job = Job.OPEN_KASET
				save_checkpoint()
				say("RAVI", ["Half's slow rock. The other half is whatever my cousin recorded."])
		Job.OPEN_KASET:
			if p.distance_to(Town.KASET) < 26:
				job = Job.COMPLETE
				save_checkpoint()
				say("DEVI", [
					"Stock's on the shelves. Kaset 97 is back in business.",
					"We've got a counter again. I almost forgot how that felt.",
					"Salmah needs help with her licence. Press J for the Coming Home jobs."
				])
		Job.COMPLETE:
			if not chapter.chapter_complete():
				show_notice("Finish Coming Home first. Press J to choose a job.")
				return
			if p.distance_to(SHOP) < 26:
				job = Job.PORT_CONTACT
				save_checkpoint()
				say("UNCLE LIM", [
					"Megajaya wants the port's last independent loading slot.",
					"If they get it, the market and our shop pay their rates.",
					"Take this pass east to the port. Azman is at the co-op."
				])
		_:
			if p.distance_to(SHOP) < 26:
				var response := "I'll keep the kettle on."
				if trade_outcome == Terms.Outcome.CHARTER:
					response = "Sharing the berth has brought our freight costs down."
				elif trade_outcome == Terms.Outcome.CONTRACT:
					response = "Azman says the crews are getting better pay. That's something."
				say("UNCLE LIM", [response])
			elif job >= Job.COMPLETE and p.distance_to(Town.KASET) < 26:
				var response := "The first customer's already asking for a discount."
				if trade_outcome == Terms.Outcome.CHARTER:
					response = "That shared delivery got us a fresh rack of tapes."
				elif trade_outcome == Terms.Outcome.CONTRACT:
					response = "We still get our deliveries. Just later in the day."
				say("DEVI", [response])

func interact_at_port() -> void:
	var at_coop := p.distance_to(Port.COOP) < 26
	var at_warehouse := p.distance_to(Port.WAREHOUSE) < 26
	match job:
		Job.PORT_CONTACT:
			if at_coop:
				job = Job.PORT_MANIFEST
				save_checkpoint()
				say("AZMAN", [
					"Megajaya says this berth sat empty all month.",
					"Ravi has the signed loading sheets at Gudang 3. Find him."
				])
		Job.PORT_MANIFEST:
			if at_warehouse:
				job = Job.PORT_OFFICE
				save_checkpoint()
				say("RAVI", [
					"Three weeks of loading sheets, signed by the weigh clerk.",
					"Take the original to Elaine Tan before she signs the lease."
				])
		Job.PORT_OFFICE:
			if p.distance_to(Port.OFFICE) < 26:
				job = Job.PORT_STORY_DONE
				receive_cash(MANIFEST_PAY)
				save_checkpoint()
				say("ELAINE TAN", [
					"These loads were missing from my report. I'll put the lease on hold.",
					"The co-op left RM%d for bringing the record in." % MANIFEST_PAY,
					"Tell Lim the berth is still open. Azman and Jabbar are here if you need them."
				])
		Job.PORT_STORY_DONE:
			if p.distance_to(Port.JABBAR) < 27:
				start_dock_brawl()
			elif p.distance_to(Port.CANTEEN) < 26:
				buy_canteen()
			elif at_coop:
				coop_shift()
			elif at_warehouse and dock_shift == DockShift.COLLECT:
				dock_shift = DockShift.RETURN
				save_checkpoint()
				say("RAVI", ["Here's the parts box. Azman needs it at the co-op."])

func at_trade_stop() -> bool:
	if job != Job.PORT_STORY_DONE or trade_stage == Terms.Stage.COMPLETE:
		return false
	var step: Dictionary = Terms.STEPS[trade_stage]
	return step.port == (district == District.PORT) and p.distance_to(step.spot) < 26.0

func interact_trade_chapter() -> bool:
	if not at_trade_stop():
		return false
	if trade_stage == Terms.Stage.CHOOSE:
		trade_decision_open = true
		return true
	var step: Dictionary = Terms.STEPS[trade_stage]
	var lines: Array[String] = []
	lines.assign(step.lines)
	trade_stage = (int(trade_stage) + 1) as Terms.Stage
	trade_decision_open = trade_stage == Terms.Stage.CHOOSE
	save_checkpoint()
	say(step.speaker, lines)
	return true

func sign_trade_agreement(outcome: Terms.Outcome) -> void:
	if not trade_decision_open or trade_stage != Terms.Stage.CHOOSE or not at_trade_stop():
		return
	trade_decision_open = false
	trade_stage = Terms.Stage.COMPLETE
	trade_outcome = outcome
	apply_trade_rates()
	if outcome == Terms.Outcome.CHARTER:
		say("ELAINE TAN", [
			"The traders keep the morning slot. The charter's signed.",
			"Kopitiam Lim and Kaset 97 now earn RM%d extra per sale." % Terms.SHOP_BONUS
		])
	else:
		receive_cash(Terms.SIGNING_PAY)
		say("ELAINE TAN", [
			"Megajaya gets the morning slot. Your signing fee is RM%d." % Terms.SIGNING_PAY,
			"Azman's dock shifts now pay RM%d. The afternoon berth stays open." % dock_shift_pay()
		])
	save_checkpoint()

func high_water_unlocked() -> bool:
	return job == Job.PORT_STORY_DONE and trade_outcome != Terms.Outcome.UNDECIDED

func high_water_contract() -> bool:
	return trade_outcome == Terms.Outcome.CONTRACT

func at_high_water_stop() -> bool:
	return high_water_unlocked() and storm.stage != HighWater.Stage.COMPLETE \
		and storm.in_port() == (district == District.PORT) \
		and p.distance_to(storm.target(high_water_contract())) < 30.0

func interact_high_water() -> bool:
	if not at_high_water_stop():
		return false
	var contract := high_water_contract()
	match storm.stage:
		HighWater.Stage.BRIEFING:
			if driving:
				show_notice("Press F to speak to Elaine.")
				return true
			storm.stage = HighWater.Stage.LOAD
			save_checkpoint()
			var source := "Azman's crew has the cartons at Koperasi Bayu." if contract else "Ravi has the traders' cartons at Gudang 3."
			say("ELAINE TAN", [
				"The lower quay is taking water. The last dry cartons are still here.",
				source,
				"Take the Saga. Stop at Kaset 97 first, then at Lim's kopitiam."
			])
		HighWater.Stage.LOAD:
			if car_district != district or car_p.distance_to(storm.target(contract)) > 58.0:
				show_notice("Bring the Saga to the loading stop.")
				return true
			storm.start()
			save_checkpoint()
			var loader := "AZMAN" if contract else "RAVI"
			say(loader, [
				"Cartons are in the Saga. You've got %d seconds once we finish here." % int(HighWater.SECONDS),
				"Stop by each door and press E. You can stay in the car."
			])
		HighWater.Stage.KASET, HighWater.Stage.KOPITIAM:
			if not driving:
				show_notice("The cartons are in the Saga. Pull up in the car.")
				return true
			if storm.stage == HighWater.Stage.KASET:
				storm.stage = HighWater.Stage.KOPITIAM
				show_notice("Devi has her cartons. Head straight to Lim's.")
			else:
				storm.stage = HighWater.Stage.COMPLETE
				storm.remaining = 0.0
				var reward := HighWater.CONTRACT_PAY if contract else HighWater.CHARTER_PAY
				receive_cash(reward)
				save_checkpoint()
				say("UNCLE LIM", [
					"Both shops got their stock before the shutters came down.",
					"Here's RM%d. Come in for kopi before you head out again." % reward
				])
	return true

func apply_trade_rates() -> void:
	var bonus := Terms.SHOP_BONUS if trade_outcome == Terms.Outcome.CHARTER else 0
	kopitiam_till.trade_bonus = bonus
	kaset_till.trade_bonus = bonus

func dock_shift_pay() -> int:
	return DOCK_SHIFT_PAY + (Terms.DOCK_BONUS if trade_outcome == Terms.Outcome.CONTRACT else 0)

func buy_canteen() -> void:
	if canteen_owned:
		say("CANTEEN COOK", ["The first shift cleaned out the curry puffs."])
	elif spend(CANTEEN_PRICE):
		canteen_owned = true
		save_checkpoint()
		say("CANTEEN COOK", [
			"The keys are yours. I'll keep serving the dock crews.",
			"Check the ledger for takings, or press U here to fit a serving counter."
		])

func coop_shift() -> void:
	match dock_shift:
		DockShift.IDLE:
			dock_shift = DockShift.COLLECT
			save_checkpoint()
			say("AZMAN", ["Got a parts box at Gudang 3. RM%d to bring it here." % dock_shift_pay()])
		DockShift.RETURN:
			dock_shift = DockShift.IDLE
			receive_cash(dock_shift_pay())
			save_checkpoint()
			say("AZMAN", ["That's RM%d. Come back anytime for another shift." % dock_shift_pay()])
		_:
			say("AZMAN", ["Ravi is waiting at Gudang 3."])

func receive_cash(amount: int) -> void:
	cash += amount
	game_audio.play_effect(GameAudio.Effect.CASH)

func spend(price: int) -> bool:
	if cash < price:
		show_notice("You need RM%d more. Collect takings or take a job." % (price - cash))
		return false
	cash -= price
	return true

func tick_business(dt: float) -> void:
	if storm.tick(dt):
		save_checkpoint()
		show_notice("The shutters closed. Return to the loading stop to retry.")
	if job == Job.RUN_TO_DEPOT:
		route_remaining -= dt
		if route_remaining <= 0.0:
			job = Job.VISIT_WORKSHOP
			show_notice("Depot closed. Return to Bengkel Chan to retry.")
	var kopitiam_sale := job >= Job.AWNING_READY and kopitiam_till.tick(dt)
	var kaset_sale := job >= Job.COMPLETE and kaset_till.tick(dt)
	var canteen_sale := canteen_owned and canteen_till.tick(dt)
	if kopitiam_sale or kaset_sale or canteen_sale:
		save_checkpoint()

func nearby_till() -> Till:
	if driving:
		return null
	if district == District.PORT:
		return canteen_till if canteen_owned and p.distance_to(Port.CANTEEN) < 26 else null
	if job >= Job.AWNING_READY and p.distance_to(SHOP) < 26:
		return kopitiam_till
	if job >= Job.COMPLETE and p.distance_to(Town.KASET) < 26:
		return kaset_till
	return null

func collect_register() -> void:
	var till := nearby_till()
	if till == null:
		return
	if till.cash == 0:
		show_notice("No takings to collect here yet.")
		return
	show_notice("Collected RM%d." % till.cash)
	receive_cash(till.cash)
	till.cash = 0
	save_checkpoint()

func upgrade_business() -> void:
	var till := nearby_till()
	if till == null or job < Job.PORT_CONTACT:
		return
	if till.level > 0:
		show_notice("This business already has its upgrade.")
	elif spend(till.upgrade_price):
		till.earn_upgrade()
		save_checkpoint()
		show_notice("%s fitted. RM%d per sale." % [till.upgrade_name, till.sale])

func start_brawl() -> void:
	foes = [
		Fighter.new(Fighter.Kind.BRAWLER, MARKET + Vector2(-39, 25), 2, 0.65),
		Fighter.new(Fighter.Kind.BRAWLER, MARKET + Vector2(34, 20), 2, 0.98),
		Fighter.new(Fighter.Kind.RUNNER, MARKET + Vector2(52, 49), 2, 1.32)
	]

func start_dock_brawl() -> void:
	reset_fight_controls()
	p = Port.JABBAR + Vector2(20, 19)
	facing = Vector2.RIGHT
	dock_brawl_active = true
	foes = [
		Fighter.new(Fighter.Kind.BRAWLER, Vector2(773, 458), 3, 0.80),
		Fighter.new(Fighter.Kind.RUNNER, Vector2(809, 507), 2, 1.18),
		Fighter.new(Fighter.Kind.RUNNER, Vector2(857, 456), 2, 1.61),
		Fighter.new(Fighter.Kind.HEAVY, Vector2(861, 508), 5, 2.00, 2)
	]
	var offer := "Same rules as last time. Ready for another round?"
	if not dock_brawl_won:
		offer = "Clear the yard and the crew puts in RM%d." % DOCK_BRAWL_PAY
	say("JABBAR", [
		offer,
		"Watch the rushers. When I brace, dodge and hit me as I recover."
	])

func finish_dock_brawl(victory: bool) -> void:
	dock_brawl_active = false
	foes.clear()
	reset_fight_controls()
	p = Port.JABBAR
	if not victory:
		say("JABBAR", ["Take a breather. Talk to me when you want another round."])
	elif not dock_brawl_won:
		dock_brawl_won = true
		receive_cash(DOCK_BRAWL_PAY)
		save_checkpoint()
		say("JABBAR", ["Good round, Ah Hock. That's RM%d from the crew." % DOCK_BRAWL_PAY])
	else:
		say("JABBAR", ["Good practice. We'll be here if you want another go."])

func reset_fight_controls() -> void:
	health = MAX_HEALTH
	invulnerable_time = 0.0
	hurt_time = 0.0
	dodge_time = 0.0
	dodge_cooldown = 0.0
	swing_time = 0.0
	hit_time = 0.0

func attack() -> void:
	if intro.training(): return
	if swing_time > 0.0 or dodge_time > 0.0:
		return
	if crime.fire(self):
		return
	attack_direction = facing
	swing_time = 0.22
	hit_time = 0.15
	var effect := GameAudio.Effect.PUNCH
	var reach := 39.0 if crime.weapon == 1 else 29.0
	var damage := 2 if crime.weapon == 1 else 1
	crime.melee(self,reach,damage)
	for index in range(foes.size() - 1, -1, -1):
		var foe := foes[index]
		var offset := foe.pos - p
		if not crime.visible(self,p,foe.pos) or offset.length() > reach or (offset.length() > 8.0 and attack_direction.dot(offset.normalized()) < 0.38):
			continue
		if foe.guarding():
			foe.guard_flash = 0.19
			if effect == GameAudio.Effect.PUNCH:
				effect = GameAudio.Effect.GUARD
			continue
		effect = GameAudio.Effect.IMPACT
		foe.hp -= damage
		crime.flash(foe.pos,"HIT",GOLD)
		if foe.hp > 0:
			crime.blood.emit_hit(self,foe.pos,attack_direction)
		if foe.hp <= 0:
			crime.defeated(self,foe.pos)
			foes.remove_at(index)
			continue
		foe.hit_flash = 0.16
		foe.phase = Fighter.Phase.RECOVER
		foe.phase_time = maxf(0.34, foe.phase_time)
		foe.pos = slide(foe.pos, offset.normalized() * (8.0 if foe.kind == Fighter.Kind.HEAVY else 13.0), 5.0)
	game_audio.play_effect(effect)
	finish_brawl_if_clear()

func finish_brawl_if_clear() -> void:
	if not foes.is_empty():
		return
	if crime.fight_finished(self):
		return
	if chapter.fight_finished(self):
		return
	if dock_brawl_active:
		finish_dock_brawl(true)
	elif job == Job.STREET_BRAWL:
		reset_fight_controls()
		job = Job.RETURN_CRATE
		say("KAK SALMAH", ["Finally, a clear lane. Here's the coffee. Take it to Lim before he closes."])

func update_foes(dt: float) -> void:
	for foe in foes:
		foe.hit_flash = maxf(0.0, foe.hit_flash - dt)
		foe.guard_flash = maxf(0.0, foe.guard_flash - dt)
		foe.phase_time = maxf(0.0, foe.phase_time - dt)
		match foe.phase:
			Fighter.Phase.APPROACH:
				approach_player(foe, dt)
			Fighter.Phase.WINDUP:
				if foe.phase_time <= 0.0 and release_attack(foe):
					return
			Fighter.Phase.LUNGE:
				var next := slide(foe.pos, foe.direction * Fighter.LUNGE_SPEED * dt, 5.0)
				var blocked := foe.pos.distance_to(next) < Fighter.LUNGE_SPEED * dt * 0.4
				foe.pos = next
				if not foe.lunge_hit and p.distance_to(foe.pos) <= 14.0:
					foe.lunge_hit = true
					if take_hit(foe):
						return
				if blocked or foe.phase_time <= 0.0:
					foe.recover()
			Fighter.Phase.RECOVER:
				if foe.phase_time <= 0.0:
					foe.phase = Fighter.Phase.APPROACH

func approach_player(foe: Fighter, dt: float) -> void:
	if driving:
		return
	var offset := p - foe.pos
	var distance := offset.length()
	if distance > 185.0:
		return
	foe.cooldown = maxf(0.0, foe.cooldown - dt)
	var reach: float = foe.style.reach
	if distance <= reach and foe.cooldown <= 0.0:
		foe.wind_up(offset.normalized())
		return
	if distance < reach * 0.72:
		return
	var separation := Vector2.ZERO
	for other in foes:
		var gap := foe.pos - other.pos
		if other != foe and gap.length() < 19.0:
			separation += gap.normalized() * 0.65
	foe.direction = offset.normalized()
	var move := (foe.direction + separation).limit_length()
	foe.pos = slide(foe.pos, move * float(foe.style.speed) * dt, 5.0)

func release_attack(foe: Fighter) -> bool:
	if foe.kind == Fighter.Kind.RUNNER:
		foe.phase = Fighter.Phase.LUNGE
		foe.phase_time = Fighter.LUNGE_TIME
		foe.lunge_hit = false
		return false
	foe.recover()
	var offset := p - foe.pos
	if foe.kind == Fighter.Kind.HEAVY:
		return offset.length() <= Fighter.HEAVY_RADIUS and take_hit(foe)
	return offset.length() <= 23.0 and (offset.length() < 8.0 or foe.direction.dot(offset.normalized()) > 0.48) and take_hit(foe)

# True means the encounter ended, so stop iterating over its fighters.
func take_hit(foe: Fighter) -> bool:
	if driving or dodge_time > 0.0 or invulnerable_time > 0.0:
		return false
	health -= foe.damage
	crime.blood.emit_hit(self,p,foe.pos.direction_to(p),health<=0)
	game_audio.play_effect(GameAudio.Effect.IMPACT)
	invulnerable_time = 0.64
	hurt_time = 0.14
	step_on_foot(foe.pos.direction_to(p) * (19.0 if foe.kind == Fighter.Kind.HEAVY else 12.0))
	if health > 0:
		return false
	if crime.opening.running() or crime.turf_fight or crime.heat > 0:
		crime.busted(self,"WASTED")
	elif chapter.active == "M06":
		chapter.retry_closing(self)
	elif dock_brawl_active:
		finish_dock_brawl(false)
	else:
		retry_market()
	return true

func retry_market() -> void:
	reset_fight_controls()
	p = Vector2(703, 421)
	invulnerable_time = 1.0
	start_brawl()
	say("KAK SALMAH", ["Sit down a second. Take a breath. Give it another go when you're ready."])

func save_checkpoint() -> void:
	var save := ConfigFile.new()
	# A timed delivery restarts at the workshop after a reload.
	var checkpoint := Job.VISIT_WORKSHOP if job == Job.RUN_TO_DEPOT else job
	save.set_value("progress", "job", int(checkpoint))
	save.set_value("progress", "cash", cash)
	save.set_value("progress", "register_cash", kopitiam_till.cash)
	save.set_value("progress", "kaset_cash", kaset_till.cash)
	save.set_value("progress", "canteen_cash", canteen_till.cash)
	save.set_value("progress", "canteen_owned", canteen_owned)
	save.set_value("progress", "dock_shift", int(dock_shift))
	save.set_value("progress", "dock_brawl_won", dock_brawl_won)
	save.set_value("trade", "stage", int(trade_stage))
	save.set_value("trade", "outcome", int(trade_outcome))
	save.set_value("high_water", "stage", storm.checkpoint())
	save.set_value("business", "kopitiam_level", kopitiam_till.level)
	save.set_value("business", "kaset_level", kaset_till.level)
	save.set_value("business", "canteen_level", canteen_till.level)
	save.set_value("location", "district", int(district))
	save.set_value("location", "player", p)
	save.set_value("location", "car_district", int(chapter.saga_district if chapter.van_in_use else car_district))
	save.set_value("location", "car", chapter.saga_position if chapter.van_in_use else car_p)
	save.set_value("location", "car_angle", chapter.saga_angle if chapter.van_in_use else car_angle)
	save.set_value("location", "driving", driving and not chapter.van_in_use and chapter.room.is_empty())
	chapter.registry.sync_legacy(self)
	if chapter.van_in_use:
		chapter.van_position = car_p
	chapter.save_to(save)
	crime.save_to(self,save)
	intro.save_to(save)
	var error := save.save(SAVE_PATH + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)
	if error != OK:
		push_warning("Could not save Jalan Jalan checkpoint: %s" % error_string(error))

func load_checkpoint() -> void:
	var save := ConfigFile.new()
	if save.load(SAVE_PATH) != OK:
		return
	intro.load_from(save)
	var checkpoint := int(save.get_value("progress", "job", Job.MEET_LIM))
	if checkpoint < Job.MEET_LIM or checkpoint > Job.PORT_STORY_DONE or checkpoint == Job.RUN_TO_DEPOT:
		return
	job = checkpoint as Job
	var default_cash := 237 + (DELIVERY_PAY if job >= Job.BUY_AWNING else 0)
	if job >= Job.AWNING_READY:
		default_cash -= AWNING_PRICE
	if job >= Job.REPORT_TO_LIM:
		default_cash += DEPOT_PAY
	if job >= Job.BUY_TAPES:
		default_cash -= KASET_PRICE
	if job >= Job.OPEN_KASET:
		default_cash -= TAPES_PRICE
	if job == Job.PORT_STORY_DONE:
		default_cash += MANIFEST_PAY
	cash = maxi(0, int(save.get_value("progress", "cash", default_cash)))
	if job == Job.PORT_STORY_DONE:
		dock_shift = clampi(int(save.get_value("progress", "dock_shift", 0)), 0, 2) as DockShift
		canteen_owned = bool(save.get_value("progress", "canteen_owned", false))
		dock_brawl_won = bool(save.get_value("progress", "dock_brawl_won", false))
		trade_stage = clampi(int(save.get_value("trade", "stage", 0)), 0, Terms.Stage.COMPLETE) as Terms.Stage
		if trade_stage == Terms.Stage.COMPLETE:
			trade_outcome = clampi(int(save.get_value("trade", "outcome", 0)), 0, Terms.Outcome.CONTRACT) as Terms.Outcome
	if high_water_unlocked():
		storm.restore(int(save.get_value("high_water", "stage", HighWater.Stage.BRIEFING)))
	apply_trade_rates()
	load_till(save, kopitiam_till, "kopitiam_level", "register_cash")
	if job >= Job.COMPLETE:
		load_till(save, kaset_till, "kaset_level", "kaset_cash")
	if canteen_owned:
		load_till(save, canteen_till, "canteen_level", "canteen_cash")
	load_location(save)
	crime.load_from(self, save)
	chapter.load_from(self, save)

func load_till(save: ConfigFile, till: Till, level_key: String, cash_key: String) -> void:
	if job >= Job.PORT_CONTACT and int(save.get_value("business", level_key, 0)) == 1:
		till.earn_upgrade()
	till.cash = clampi(int(save.get_value("progress", cash_key, 0)), 0, till.capacity)

func load_location(save: ConfigFile) -> void:
	var port_unlocked := job >= Job.PORT_CONTACT or bool(save.get_value("crime","opening_done",false))
	if port_unlocked and int(save.get_value("location", "district", 0)) == District.PORT:
		district = District.PORT
		p = Port.GATE + Vector2(40, 0)
	var saved_p: Variant = save.get_value("location", "player", p)
	if saved_p is Vector2 and open_at(saved_p, 5.0):
		p = saved_p
	if port_unlocked and int(save.get_value("location", "car_district", 0)) == District.PORT:
		car_district = District.PORT
		car_p = Port.GATE + Vector2(40, 0)
	var saved_car: Variant = save.get_value("location", "car", car_p)
	if saved_car is Vector2:
		var legal := Town.open_at(saved_car, 13.0) if car_district == District.TOWN else Port.open_at(saved_car, 13.0)
		if legal:
			car_p = saved_car
	car_angle = float(save.get_value("location", "car_angle", 0.0))
	driving = car_district == district and bool(save.get_value("location", "driving", false))
	if driving:
		p = car_p

func say(who: String, lines: Array[String]) -> void:
	speaker = who
	dialog = lines.duplicate()

func show_notice(message: String) -> void:
	notice = message
	notice_time = 4.0

func camera_target() -> Vector2:
	if not chapter.room.is_empty():
		return Vector2.ZERO
	var size := Port.SIZE if district == District.PORT else Town.SIZE
	return (p - VIEW / 2).clamp(Vector2.ZERO, size - VIEW)

func track_trade_chapter() -> bool:
	if job != Job.PORT_STORY_DONE or trade_stage == Terms.Stage.COMPLETE:
		return false
	return trade_stage != Terms.Stage.OFFER or dock_shift == DockShift.IDLE

func track_high_water() -> bool:
	if not high_water_unlocked() or storm.stage == HighWater.Stage.COMPLETE:
		return false
	return storm.stage != HighWater.Stage.BRIEFING or dock_shift == DockShift.IDLE

func objective_position() -> Vector2:
	if intro.running(): return intro.target(self)
	if crime.opening.running() or crime.smuggling:
		return crime.objective(self) if district == District.TOWN else Port.GATE
	if chapter.tracking(self):
		return chapter.target(self)
	if track_high_water():
		if storm.in_port() == (district == District.PORT):
			return storm.target(high_water_contract())
		return Port.GATE if district == District.PORT else Town.GATE
	if track_trade_chapter():
		var step: Dictionary = Terms.STEPS[trade_stage]
		if step.port == (district == District.PORT):
			return step.spot
		return Port.GATE if district == District.PORT else Town.GATE
	if district == District.PORT:
		match job:
			Job.PORT_CONTACT:
				return Port.COOP
			Job.PORT_MANIFEST:
				return Port.WAREHOUSE
			Job.PORT_OFFICE:
				return Port.OFFICE
			Job.PORT_STORY_DONE:
				if dock_shift == DockShift.COLLECT:
					return Port.WAREHOUSE
				if dock_shift == DockShift.RETURN:
					return Port.COOP
				return Vector2.ZERO if canteen_owned else Port.CANTEEN
		return Port.GATE
	match job:
		Job.VISIT_MARKET, Job.STREET_BRAWL:
			return MARKET
		Job.VISIT_WORKSHOP:
			return Town.WORKSHOP
		Job.RUN_TO_DEPOT:
			return Town.DEPOT
		Job.LAST_BUS_DONE, Job.BUY_KASET, Job.OPEN_KASET:
			return Town.KASET
		Job.BUY_TAPES:
			return Town.TAPE_SUPPLIER
		Job.PORT_CONTACT, Job.PORT_MANIFEST, Job.PORT_OFFICE:
			return Town.GATE
		Job.PORT_STORY_DONE:
			if dock_shift != DockShift.IDLE or not canteen_owned:
				return Town.GATE
			return Vector2.ZERO
		_:
			return SHOP

func _draw() -> void:
	if title_open:
		front_menu.paint(self,job>=Job.BUY_AWNING,intro.completed)
		return
	if not chapter.room.is_empty():
		chapter.paint_room(self)
		draw_interface()
		if chapter.modal() and dialog.is_empty():
			chapter.draw_panel(self)
		elif paused:
			draw_pause_panel()
		return
	var origin := camera.round()
	draw_set_transform(-origin)
	if district == District.TOWN:
		Town.paint(self, job >= Job.AWNING_READY, job >= Job.COMPLETE,
			kopitiam_till.level, kaset_till.level, job >= Job.PORT_CONTACT)
	else:
		var berth_sign := ""
		match trade_outcome:
			Terms.Outcome.CHARTER:
				berth_sign = "SLOT KOPERASI"
			Terms.Outcome.CONTRACT:
				berth_sign = "SLOT MEGAJAYA"
		Port.paint(self, canteen_owned, canteen_till.level > 0, job == Job.PORT_STORY_DONE, berth_sign)
	crime.blood.paint_stains(self)
	chapter.paint_sites(self)
	for foe in foes:
		draw_attack_tell(foe)
	draw_world_actors(origin)
	chapter.paint_chase(self, origin)
	crime.paint_world(self,origin)
	draw_set_transform(Vector2.ZERO)
	if storm.is_raining():
		HighWater.draw_rain(self, VIEW, clock)
	draw_objective_marker(origin)
	draw_interface()
	if minimap_visible():
		draw_minimap()
	if crime.help_open:
		crime.paint_hud(self)
	elif chapter.modal() and dialog.is_empty():
		chapter.draw_panel(self)
	elif trade_decision_open and dialog.is_empty():
		draw_trade_decision()
	elif map_open:
		draw_full_map()
	elif ledger_open:
		draw_ledger()
	elif paused:
		draw_pause_panel()

func draw_world_actors(origin: Vector2) -> void:
	var actors: Array[Dictionary] = [
		{"pos": SHOP + Vector2(-23, -5), "kind": "npc", "person": NpcArt.Person.LIM},
		{"pos": MARKET + Vector2(21, 1), "kind": "npc", "person": NpcArt.Person.SALMAH},
		{"pos": Town.TAPE_SUPPLIER + Vector2(-12, 0), "kind": "npc", "person": NpcArt.Person.RAVI},
		{"pos": Town.KASET + Vector2(-17, -1), "kind": "npc", "person": NpcArt.Person.DEVI},
		{"pos": Vector2(334, 149), "kind": "npc", "person": 0, "pedestrian": true},
		{"pos": Vector2(578, 191), "kind": "npc", "person": 7, "pedestrian": true},
		{"pos": Town.WORKSHOP + Vector2(19, 1), "kind": "npc", "person": NpcArt.Person.CHAN},
		{"pos": Town.DEPOT + Vector2(-22, -1), "kind": "npc", "person": NpcArt.Person.AZMAN}
	]
	if chapter.active == "M06" and chapter.stage() >= ComingHome.Closing.MEET_SALMAH:
		actors.remove_at(1)
	if district == District.PORT:
		actors = [
			{"pos": Port.COOP + Vector2(15, 0), "kind": "npc", "person": NpcArt.Person.AZMAN},
			{"pos": Port.WAREHOUSE + Vector2(16, -1), "kind": "npc", "person": NpcArt.Person.RAVI},
			{"pos": Port.OFFICE + Vector2(18, -2), "kind": "npc", "person": NpcArt.Person.ELAINE},
			{"pos": Port.CANTEEN + Vector2(20, -1), "kind": "npc", "person": 1, "pedestrian": true}
		]
		if job == Job.PORT_STORY_DONE and not dock_brawl_active:
			actors.append({"pos": Port.JABBAR - Vector2(7, 3), "kind": "npc", "person": NpcArt.Person.JABBAR})
	for vehicle: Dictionary in current_life().traffic:
		if district == District.TOWN or vehicle.pos.x < 911.0:
			actors.append({"pos": vehicle.pos, "kind": "traffic", "vehicle": vehicle})
	for walker: Dictionary in current_life().walkers:
		actors.append({"pos": walker.pos, "kind": "walker", "walker": walker})
	if car_district == district:
		actors.append({"pos": car_p, "kind": "car"})
	if not driving:
		actors.append({"pos": p, "kind": "player"})
	for foe in foes:
		actors.append({"pos": foe.pos, "kind": "foe", "foe": foe})
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.y < b.pos.y)
	for actor: Dictionary in actors:
		var point: Vector2 = actor.pos
		match actor.kind:
			"car":
				draw_set_transform(Vector2.ZERO)
				if chapter.van_in_use:
					chapter.draw_van(self, point, car_angle, origin)
				else:
					var vehicle: Dictionary = crime.fleet[crime.active_car]
					CrimeArt.paint_car(self,point,origin,car_angle,vehicle.model,vehicle.hp)
					draw_set_transform(-origin)
				if driving and bump_remaining > 0.1:
					draw_rect(Rect2(point - Vector2(2, 15), Vector2(4, 4)), GOLD)
			"traffic":
				var vehicle: Dictionary = actor.vehicle
				var angle := 0.0 if vehicle.speed > 0.0 else PI
				CrimeArt.paint_car(self,point,origin,angle,int(vehicle.get("model",1)))
				draw_set_transform(-origin)
			"walker":
				var walker: Dictionary = actor.walker
				NpcArt.paint(self,point,origin,int(walker.get("person",0)),walker.direction,walker.stride,true,true,walker.get("fear",0.0)>0,walker.fallen>0)

			"player":
				draw_ah_hock(point, origin)
			"foe":
				var foe: Fighter = actor.foe
				var shirt: Color = CREAM if foe.hit_flash > 0.0 else foe.style.color
				var animation := clock * 13.0 if foe.phase == Fighter.Phase.APPROACH else 0.0
				if dock_brawl_active and foe.kind == Fighter.Kind.HEAVY:
					NpcArt.paint(self,point,origin,NpcArt.Person.JABBAR,foe.direction,animation,foe.phase==Fighter.Phase.APPROACH)
				else:
					Town.person(self, point, shirt, foe.direction, animation)
				if foe.kind == Fighter.Kind.HEAVY:
					for side in [-8, 5]:
						draw_rect(Rect2(point + Vector2(side, -12), Vector2(3, 6)), shirt.darkened(0.22))
				draw_rect(Rect2(point - Vector2(9, 25), Vector2(18, 3)), DARK)
				draw_rect(Rect2(point - Vector2(8, 24), Vector2(16.0 * foe.hp / foe.max_hp, 1)), Color("#e68270"))
				if foe.guard_flash > 0.0:
					label(point - Vector2(15, 29), "GUARD", 8, GOLD)
			"npc":
				NpcArt.paint(self,point,origin,actor.person,Vector2.DOWN,0,false,actor.get("pedestrian",false))

func draw_ah_hock(point: Vector2, origin: Vector2) -> void:
	if dodge_time > 0.0:
		var end := point - dodge_direction * 18.0
		draw_line(end, point - Vector2(0, 3), Color("#a3dbc2b4"), 3)
		AhHockSprite.paint(self, point, origin, dodge_direction, stride, AhHockSprite.Action.DODGE)
	elif hurt_time > 0.0:
		AhHockSprite.paint(self, point, origin, facing, stride, AhHockSprite.Action.HURT)
	elif invulnerable_time <= 0.0 or int(clock * 19) % 2 == 0:
		if crime.weapon > 0:
			var direction := attack_direction if swing_time > 0 and crime.weapon == 1 else facing
			var walking := not movement_input().is_zero_approx()
			var cell := CrimeArt.weapon_cell(direction,crime.weapon,stride,walking,swing_time,crime.shot_wait)
			CrimeArt.paint_person(self,point,CrimeArt.WEAPONS,cell)
		else:
			var direction := attack_direction if hit_time > 0.0 else facing
			var action := AhHockSprite.Action.PUNCH if hit_time > 0.0 else AhHockSprite.Action.MOVE
			AhHockSprite.paint(self, point, origin, direction, stride, action)
	if hit_time > 0.0:
		var start := attack_direction.angle() - 1.15
		draw_arc(point - Vector2(0, 8), 18, start, start + 2.3, 12, CREAM, 2)

func draw_attack_tell(foe: Fighter) -> void:
	if foe.phase != Fighter.Phase.WINDUP:
		return
	var point := foe.pos.round()
	var danger := Color("#f9b363")
	match foe.kind:
		Fighter.Kind.BRAWLER:
			var angle := foe.direction.angle()
			draw_arc(point, 21, angle - 0.89, angle + 0.89, 10, danger, 2)
		Fighter.Kind.RUNNER:
			var end := point + foe.direction * Fighter.LUNGE_SPEED * Fighter.LUNGE_TIME
			draw_line(point, end, Color("#f9b36375"), 9)
			var side := foe.direction.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([
				end + foe.direction * 6.0, end - foe.direction * 3.0 + side, end - foe.direction * 3.0 - side
			]), danger)
		Fighter.Kind.HEAVY:
			draw_circle(point, Fighter.HEAVY_RADIUS, Color("#e4827048"))
			draw_arc(point, Fighter.HEAVY_RADIUS, 0.0, TAU, 24, Color("#ec927b"), 2)

func draw_objective_marker(origin: Vector2) -> void:
	if dock_brawl_active:
		return
	var target := objective_position()
	if target == Vector2.ZERO:
		return
	var at := target - origin
	var visible := Rect2(12,31,456,204)
	var map_obscures_target := minimap_visible() and MINIMAP_PANEL.grow(11).has_point(at)
	if visible.has_point(at) and not map_obscures_target:
		var bounce := roundf(sin(clock * 4.0) * 2.0)
		var center := at - Vector2(0, 10 + bounce)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-4, -4), center + Vector2(4, -4), center + Vector2(0, 2)
		]), GOLD)
		return
	var edge := at.clamp(visible.position, visible.end)
	if minimap_visible() and MINIMAP_PANEL.grow(11).has_point(edge):
		edge.x = MINIMAP_PANEL.position.x - 12
	var direction := edge.direction_to(at)
	var across := direction.orthogonal()
	draw_circle(edge, 9, DARK)
	draw_colored_polygon(PackedVector2Array([
		edge + direction * 6, edge - direction * 3 + across * 4, edge - direction * 3 - across * 4
	]), GOLD)

func objective_text() -> String:
	if intro.running(): return intro.objective(self)
	if not crime.text().is_empty():
		return crime.text()
	if chapter.tracking(self):
		return chapter.text()
	var objective: String = OBJECTIVES[job]
	if job == Job.PORT_STORY_DONE:
		match dock_shift:
			DockShift.COLLECT:
				objective = "Collect Azman's parts from Gudang 3"
			DockShift.RETURN:
				objective = "Bring the parts to Azman at Koperasi Bayu"
			_:
				if not canteen_owned:
					objective = "Visit Kantin Dok or take a dock shift"
	if dock_brawl_active:
		return "Dockside Showdown  ·  %d fighters left" % foes.size()
	if track_high_water():
		return storm.objective(high_water_contract())
	if track_trade_chapter():
		return Terms.STEPS[trade_stage].objective
	return objective

func draw_interface() -> void:
	CompactHud.paint(self)

func context_prompt() -> String:
	var prompt := ""
	var destination := objective_position()
	if not chapter.room.is_empty():
		prompt = "E  Read the records" if p.distance_to(ComingHome.KIOSK_DESK) < 27 else "E at the door to leave"
	elif chapter.running():
		prompt = "E  Mission action    J  Jobs"
		if chapter.active == "M05" and chapter.stage() >= ComingHome.Van.RECOVER:
			prompt = "F  Enter / leave van    E  Cargo action    J  Jobs"
	elif at_gate():
		prompt = "E  To Pekan Lama" if district == District.PORT else "E  To Pelabuhan Besar"
		if job < Job.PORT_CONTACT and not crime.opening.done:
			prompt = "Port road closed"
	elif at_high_water_stop():
		match storm.stage:
			HighWater.Stage.BRIEFING:
				prompt = "E  Talk to Elaine" if not driving else "F  Exit Proton Saga"
			HighWater.Stage.LOAD:
				prompt = "E  Load the Saga"
			_:
				prompt = "E  Drop off the cartons" if driving else "Bring the Saga to the door"
	elif not driving and at_trade_stop():
		prompt = "E  Review the agreements" if trade_stage == Terms.Stage.CHOOSE else "E  Talk to %s" % String(Terms.STEPS[trade_stage].speaker).capitalize()
	elif district == District.PORT and not driving and job == Job.PORT_STORY_DONE:
		if p.distance_to(Port.JABBAR) < 27:
			prompt = "E  Spar with Jabbar" if dock_brawl_won else "E  Dockside Showdown  ·  RM%d" % DOCK_BRAWL_PAY
		elif p.distance_to(Port.CANTEEN) < 26 and not canteen_owned:
			prompt = "E  Buy Kantin Dok  ·  RM%d" % CANTEEN_PRICE
		elif p.distance_to(Port.COOP) < 26:
			prompt = "E  Talk to Azman"
		elif dock_shift == DockShift.COLLECT and p.distance_to(Port.WAREHOUSE) < 26:
			prompt = "E  Collect the parts"
	elif not driving and job != Job.STREET_BRAWL and destination != Vector2.ZERO and p.distance_to(destination) < 26:
		match job:
			Job.BUY_AWNING:
				prompt = "E  Buy awning  ·  RM%d" % AWNING_PRICE
			Job.BUY_KASET:
				prompt = "E  Buy Kaset 97  ·  RM%d" % KASET_PRICE
			Job.BUY_TAPES:
				prompt = "E  Buy cassette stock  ·  RM%d" % TAPES_PRICE
			_:
				prompt = "E  Talk / interact"
	if prompt.is_empty() and driving:
		prompt = "F  Exit Proton Saga"
	elif prompt.is_empty() and car_district == district and p.distance_to(car_p) < 29.0:
		prompt = "F  Drive Proton Saga"
	if job == Job.STREET_BRAWL or dock_brawl_active:
		prompt = "SPACE  Punch    SHIFT  Dodge  ·  %d left" % foes.size()
	var till := nearby_till()
	if till != null and till.cash > 0:
		var collect_prompt := "R  Collect RM%d" % till.cash
		prompt = collect_prompt if prompt.is_empty() else prompt + "   ·   " + collect_prompt
	if till != null and job >= Job.PORT_CONTACT and till.level == 0:
		var upgrade_prompt := "U  %s RM%d" % [till.upgrade_name, till.upgrade_price]
		prompt = upgrade_prompt if prompt.is_empty() else prompt + "   ·   " + upgrade_prompt
	if chapter.room.is_empty() and not chapter.running() and not dock_brawl_active:
		var street_context := false
		if district == District.TOWN:
			for site: Vector2 in [CrimeWorld.DEALER,CrimeWorld.CHOP,CrimeWorld.SMUGGLE,CrimeWorld.TURF]:
				street_context = street_context or p.distance_to(site) < 34
			street_context = street_context or crime.closest_store(self) >= 0
			street_context = street_context or (p.distance_to(SHOP) < 27 and (crime.heat > 0 or health < MAX_HEALTH))
		if prompt.is_empty() or driving or street_context:
			prompt = crime.prompt(self)
		if crime.opening.running():
			match crime.opening.stage:
				CrimeWorld.Opening.Stage.FIGHT:
					prompt = "Hold SPACE / left mouse attack / SHIFT dodge"
				CrimeWorld.Opening.Stage.CHASE:
					prompt = crime.prompt(self) if driving else "F take the marked car, then ram the red getaway car"
				CrimeWorld.Opening.Stage.BAG:
					prompt = "F exit / E pick up the cash bag"
				_:
					prompt = crime.opening.text()
	return prompt

func draw_dialogue() -> void:
	panel(Rect2(12, 193, 456, 69))
	var text_x := 23
	if DialoguePortraits.has_portrait(speaker):
		DialoguePortraits.draw_face(self, speaker, Rect2(22, 202, 50, 50))
		text_x = 84
	if speaker != "AH HOCK":
		DialoguePortraits.draw_face(self, "AH HOCK", Rect2(407, 202, 50, 50), true)
	label(Vector2(text_x, 210), speaker, 10, GOLD)
	var paragraph := DialoguePortraits.make_paragraph(dialog[0], 393 - text_x)
	paragraph.draw(get_canvas_item(), Vector2(text_x, 214), CREAM)
	label(Vector2(338, 252), "E  Continue", 9, MINT)

func district_label(place: District) -> String:
	return "Pelabuhan Besar" if place == District.PORT else "Pekan Lama"

func minimap_visible() -> bool:
	return minimap_enabled and not intro.running() and not crime.help_open and chapter.room.is_empty() and not chapter.modal() and not title_open and not paused and not ledger_open and not map_open and not trade_decision_open and dialog.is_empty() and foes.is_empty()

func configure_navigation() -> void:
	navigation.port = district == District.PORT
	navigation.unlocked = job >= Job.PORT_CONTACT or crime.opening.done
	navigation.player = p
	navigation.heading = Vector2.from_angle(car_angle) if driving else facing
	navigation.parked_here = car_district == district and not driving
	navigation.vehicle = car_p
	if chapter.van_in_use:
		navigation.parked_here = chapter.saga_district == district
		navigation.vehicle = chapter.saga_position
	navigation.extra_points = [] if intro.running() else crime.map_points(self)
	navigation.target = Port.SPARRING_YARD.get_center() if dock_brawl_active else objective_position()

func draw_minimap() -> void:
	configure_navigation()
	draw_rect(MINIMAP_PANEL,Color("#17232bcb"))
	label(Vector2(12,189),"V Hide map",8)
	navigation.draw(self,Rect2(12,194,78,39))

func draw_full_map() -> void:
	configure_navigation()
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#152229c9"))
	panel(Rect2(26, 14, 428, 242))
	label(Vector2(42,37),district_label(district)+" / MAP",18,GOLD)
	label(Vector2(42, 54), objective_text(), 11)
	navigation.draw(self, Rect2(42, 64, 276, 159), true)

	draw_line(Vector2(327, 64), Vector2(327, 223), Color("#8f8366"))
	map_legend_row(81, NavigationMap.Marker.PLAYER, "Ah Hock")
	map_legend_row(103, NavigationMap.Marker.VEHICLE, "Parked vehicle")
	map_legend_row(125, NavigationMap.Marker.OBJECTIVE, "Active objective")
	map_legend_row(147, NavigationMap.Marker.GATE, "District road")
	label(Vector2(337, 176), "PORT ROAD", 8, GOLD)
	if job < Job.PORT_CONTACT and not crime.opening.done:
		label(Vector2(337, 191), "Closed", 10)
	elif district == District.TOWN:
		label(Vector2(337, 191), "East to the port", 10)
	else:
		label(Vector2(337, 191), "West to Pekan Lama", 10)
	if navigation.unlocked:
		label(Vector2(337, 210), "E at the road sign", 9, MINT)

	var status := "Saga parked in %s" % district_label(car_district)
	if driving:
		status = "Driving the delivery van" if chapter.van_in_use else "Driving the Proton Saga"
	label(Vector2(42, 244), status, 10)
	label(Vector2(351, 244), "M / ESC  Close", 10, GOLD)

func map_legend_row(y: float, marker: NavigationMap.Marker, caption: String) -> void:
	NavigationMap.draw_marker(self, Vector2(343, y - 3.0), marker, true)
	label(Vector2(358, y), caption, 10)

func draw_trade_decision() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#152229df"))
	panel(Rect2(36, 25, 408, 220))
	label(Vector2(54, 56), "TERMS OF TRADE", 24, GOLD)
	label(Vector2(54, 76), "Choose who gets the morning loading slot.", 12)
	panel(Rect2(54, 91, 372, 55))
	label(Vector2(67, 113), "1   Traders' charter", 14, MINT)
	label(Vector2(68, 132), "Kopitiam Lim and Kaset 97 earn +RM%d per sale." % Terms.SHOP_BONUS, 11)
	panel(Rect2(54, 154, 372, 55))
	label(Vector2(67, 176), "2   Megajaya contract", 14, GOLD)
	label(Vector2(68, 195), "RM%d now and +RM%d for each dock shift." % [Terms.SIGNING_PAY, Terms.DOCK_BONUS], 11)
	label(Vector2(54, 228), "Press 1 or 2 to sign", 11, CREAM)
	label(Vector2(321, 228), "ESC   Decide later", 10, MINT)

func draw_ledger() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#152229ba"))
	panel(Rect2(47, 33, 386, 204))
	label(Vector2(65, 62), "BUSINESS LEDGER", 23, GOLD)
	label(Vector2(65, 82), "Ah Hock's cash   RM%d" % cash, 12)
	if trade_outcome != Terms.Outcome.UNDECIDED:
		label(Vector2(255, 82), Terms.outcome_label(trade_outcome), 10, MINT)
	draw_line(Vector2(65, 92), Vector2(415, 92), Color("#8f8366"))
	var kopitiam_status := till_summary(kopitiam_till) if job >= Job.AWNING_READY else "Awning repair needed"
	var kaset_status := "Closed"
	if job == Job.BUY_KASET:
		kaset_status = "Available for RM%d" % KASET_PRICE
	elif job >= Job.BUY_TAPES and job < Job.COMPLETE:
		kaset_status = "Owned  ·  Stock pending"
	elif job >= Job.COMPLETE:
		kaset_status = till_summary(kaset_till)
	var canteen_status := "Port property"
	if canteen_owned:
		canteen_status = till_summary(canteen_till)
	elif job == Job.PORT_STORY_DONE:
		canteen_status = "Available for RM%d" % CANTEEN_PRICE
	ledger_row(119, "Kopitiam Lim", kopitiam_status)
	ledger_row(146, "Kaset 97", kaset_status)
	ledger_row(173, "Kantin Dok", canteen_status)
	draw_line(Vector2(65, 184), Vector2(415, 184), Color("#8f8366"))
	label(Vector2(65, 203), "R  Collect     U  Upgrade at the business", 11)
	label(Vector2(305, 222), "TAB / ESC   Close", 10, GOLD)

func ledger_row(y: int, business: String, status: String) -> void:
	label(Vector2(65, y), business, 13)
	label(Vector2(206, y), status, 11, MINT)

func till_summary(till: Till) -> String:
	return "RM%d/%d in till  ·  RM%d every %ds" % [till.cash, till.capacity, till.sale, int(till.interval)]

func panel(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), Color("#141b229a"))
	draw_rect(rect, DARK)
	draw_rect(rect, Color("#8f8366"), false)

func label(at: Vector2, message: String, size: int, color: Color = CREAM) -> void:
	draw_string(ThemeDB.fallback_font, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func apply_menu_preferences() -> void:
	if front_menu.preferences_changed:
		front_menu.preferences_changed = false
		set_gore(front_menu.gore_enabled)

func set_gore(enabled: bool) -> void:
	crime.blood.set_enabled(enabled)
	front_menu.gore_enabled = enabled
	queue_redraw()

func draw_pause_panel() -> void:
	panel(Rect2(111,58,258,157))
	label(Vector2(129,84),"PAUSED",19,GOLD)
	label(Vector2(129,111),"G   Gore: "+("ON" if crime.blood.enabled else "OFF"),12,MINT)
	label(Vector2(129,134),"V   Minimap: "+("ON" if minimap_enabled else "OFF"),12,MINT)
	label(Vector2(129,157),"I   Restart introduction",12)
	label(Vector2(129,195),"ESC   Resume",11)
