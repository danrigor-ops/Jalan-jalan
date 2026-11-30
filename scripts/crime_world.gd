extends RefCounted
## Arcade crime sandbox. All money, weapons and consequences remain game fiction.
const Town = preload("res://scripts/pekan_lama.gd")
const PixelBlood = preload("res://scripts/pixel_blood.gd")
const Art = preload("res://scripts/crime_art.gd")
const Opening = preload("res://scripts/crime_opening.gd")
const Fighter = preload("res://scripts/fighter.gd")
const CELL := 8
const WORKSHOP := Vector2(874,152)
const DEALER := Vector2(400,420)
const CHOP = Town.CHOP_POINT
const SMUGGLE := Vector2(408,1232)
const DROP := Vector2(599,386)
const TURF := Vector2(562,650)
const SPEEDS = Art.SPEEDS
const CAR_NAMES = Art.NAMES
const CAR_COLORS = Art.COLORS
const STORES := [Vector2(87,153), Vector2(277,397), Vector2(738,397)]
const STORE_NAMES := ["Runcit", "Kedai Ubat", "Gerai cashbox"]
var opening := Opening.new()
var blood := PixelBlood.new()
var fleet: Array[Dictionary] = []
var traffic_respawns: Array[Dictionary] = []
var active_car := 0
var collection_seeded := false
var heat := 0
var report_left := 0.0
var pending_heat := 0
var last_seen := Vector2.ZERO
var last_district := 0
var unseen := 0.0
var spotted := false
var police: Array[Dictionary] = []
var fallen_police: Array[Dictionary] = []
var spawn_wait := 0.0
var crime_wait := 0.0
var busted_time := 0.0
var bullets: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var loot: Array[Dictionary] = []
var weapon := 0
var bat := false
var pistol := false
var ammo := 0
var shot_wait := 0.0
var robbery := -1
var robbery_progress := 0.0
var store_wait := [0.0,0.0,0.0]
var smuggling := false
var cargo_time := 0.0
var job_wait := 0.0
var turf_owned := false
var turf_fight := false
var turf_cash := 0
var turf_tick := 0.0
var hit_stop := 0.0
var save_wait := 5.0
var dirty := false
var help_open := false
var grids: Dictionary = {}
var props: Array[Dictionary] = []

func setup(game) -> void:
	if fleet.is_empty():
		fleet.assign([
			car(game.car_p, game.car_district, 0, false),
			car(Vector2(314,237),0,1,true), car(Vector2(555,251),0,2,true),
			car(Vector2(332,620),0,1,true), car(Vector2(714,1096),0,2,true)
		])
		fleet[0].angle = game.car_angle
	seed_collection(game)
	for point: Vector2 in [Vector2(370,420),Vector2(410,436),Vector2(534,551),Vector2(802,790),Vector2(180,790)]:
		props.append({"pos":point,"hp":2,"wait":0.0})

func car(point: Vector2, place: int, model: int, stolen: bool) -> Dictionary:
	return {"pos":point,"district":place,"model":model,"stolen":stolen,"hp":100.0,"angle":0.0,"hot":false}

func sync_car(game) -> void:
	if fleet.is_empty() or game.chapter.van_in_use:
		return
	fleet[active_car].pos = game.car_p
	fleet[active_car].district = game.car_district
	fleet[active_car].angle = game.car_angle

func busy(game) -> bool:
	return smuggling or robbery >= 0 or turf_fight or game.chapter.running() or game.dock_brawl_active or game.storm.running() or game.job in [game.Job.STREET_BRAWL,game.Job.RUN_TO_DEPOT] or game.dock_shift != game.DockShift.IDLE or not game.foes.is_empty()

func level() -> int:
	return mini(3, ceili(heat / 3.0)) if heat > 0 else 0

func visible(game, start: Vector2, finish: Vector2) -> bool:
	if not game.chapter.room.is_empty():
		return false
	var steps := maxi(1, ceili(start.distance_to(finish) / 6.0))
	for i in range(1,steps):
		if not game.open_at(start.lerp(finish,float(i)/steps),0.0):
			return false
	return true

func report(game, severity: int, message: String, audible: bool = false) -> void:
	if game.intro.training(): return
	if game.intro.running() and opening.stage in [Opening.Stage.FIGHT,Opening.Stage.CHASE,Opening.Stage.BAG]: return
	if crime_wait > 0.0 and not audible:
		return
	crime_wait = 1.2
	var witness := audible
	for unit in police:
		if unit.district == game.district and unit.pos.distance_to(game.p) < 240 and visible(game,unit.pos,game.p):
			witness = true
	for walker in game.current_life().walkers:
		if walker.fallen <= 0.0 and walker.pos.distance_to(game.p) < 160 and visible(game,walker.pos,game.p):
			witness = true
			walker["fear"] = 5.0
	if not witness:
		game.show_notice(message + " / no witness")
		return
	pending_heat = mini(9,pending_heat + severity)
	if report_left <= 0.0:
		report_left = 1.5
	last_seen = game.p
	last_district = game.district
	unseen = 0.0
	dirty = true
	game.show_notice(message + " / witness calling police")

func nearest_car(game) -> int:
	var found := -1
	var distance := 30.0
	for i in fleet.size():
		if fleet[i].district != game.district:
			continue
		var gap: float = game.p.distance_to(fleet[i].pos)
		if gap < distance:
			found = i
			distance = gap
	return found

func toggle_vehicle(game) -> bool:
	if game.driving or not game.chapter.room.is_empty():
		return false
	sync_car(game)
	var found := nearest_car(game)
	# Moving traffic can also be taken. Its driver flees and the car leaves traffic.
	if found < 0:
		if fleet.size() >= 40:
			game.show_notice("Sell a vehicle at the chop shop before taking another.")
			return true
		var traffic: Array[Dictionary] = game.current_life().traffic
		for i in traffic.size():
			if game.p.distance_to(traffic[i].pos) < 31:
				fleet.append(car(traffic[i].pos,game.district,int(traffic[i].get("model",1)),true))
				fleet[-1]["color"] = traffic[i].color
				traffic_respawns.append({"vehicle":traffic[i].duplicate(),"district":game.district,"left":35.0})
				traffic.remove_at(i)
				found = fleet.size()-1
				break
	if found < 0:
		return false
	if fleet[found].hp <= 0.0:
		game.show_notice("Wrecked. T calls Chan for roadside repair / RM45.")
		return true
	active_car = found
	game.car_p = fleet[found].pos
	game.car_district = fleet[found].district
	game.car_angle = fleet[found].angle
	game.car_velocity = Vector2.ZERO
	game.driving = true
	game.p = game.car_p
	game.game_audio.play_effect(game.GameAudio.Effect.IGNITION)
	if fleet[found].stolen and not fleet[found].hot:
		fleet[found].hot = true
		report(game,2,"Vehicle stolen")
	game.show_notice("Driving %s / SHIFT handbrake / F exit" % CAR_NAMES[fleet[found].model])
	dirty = true
	return true

func speed(game) -> float:
	if game.chapter.van_in_use:
		return 185.0
	return SPEEDS[fleet[active_car].model] * (0.62 if fleet[active_car].hp < 30 else 1.0)

func damage_car(game, amount: float) -> void:
	if game.chapter.van_in_use:
		return
	var vehicle: Dictionary = fleet[active_car]
	vehicle.hp = maxf(0.0,vehicle.hp - amount)
	dirty = true
	if vehicle.hp <= 0:
		game.car_velocity = Vector2.ZERO
		game.show_notice("Engine wrecked! T roadside repair / F get out")

func nearby_wreck(game) -> int:
	if not game.chapter.room.is_empty() or game.chapter.van_in_use: return -1
	var found := -1
	var distance := 38.0
	for i in fleet.size():
		if fleet[i].district != game.district or fleet[i].hp > 0: continue
		var gap: float = game.p.distance_to(fleet[i].pos)
		if gap < distance:
			found = i
			distance = gap
	return found

func recovery_prompt(game) -> String:
	if nearby_wreck(game)<0: return ""
	return "T Chan: free tutorial repair" if game.intro.running() else "T Chan: roadside repair RM45"

func recover_wreck(game) -> void:
	sync_car(game)
	var found := nearby_wreck(game)
	if found<0:
		game.show_notice("Stand beside a wreck and press T for roadside repair.")
		return
	var free_lesson: bool = game.intro.running()
	if not free_lesson and not game.spend(45): return
	# Repair the existing fleet entry in place; ownership, model, location and
	# police status survive. Do not secretly respray or create a replacement car.
	fleet[found].hp = 100.0
	if found==active_car: game.car_velocity = Vector2.ZERO
	game.show_notice("CHAN: Engine repaired. F to drive." if free_lesson else "CHAN: Roadside repair / RM45. F to drive.")
	game.save_checkpoint()

func cycle_weapon(game) -> void:
	for i in 3:
		weapon = (weapon+1)%3
		if weapon == 0 or (weapon == 1 and bat) or (weapon == 2 and pistol):
			break
	game.show_notice("Weapon: " + weapon_name())

func weapon_name() -> String:
	return ["FISTS","BAT","PISTOL %d" % ammo][weapon]

func fire(game) -> bool:
	if weapon != 2:
		return false
	if shot_wait > 0:
		return true
	if ammo <= 0:
		game.show_notice("Empty. Q switch weapon / B buy ammo at the dealer")
		return true
	ammo -= 1
	shot_wait = 0.25
	var direction: Vector2 = game.facing
	bullets.append({"pos":game.p + direction*10,"direction":direction,"left":0.75,"district":game.district})
	flash(game.p + direction*14,"",Color("#ffdf8e"))
	game.game_audio.play_effect(game.GameAudio.Effect.GUNSHOT)
	report(game,2,"Gunfire reported",true)
	dirty = true
	return true

func melee(game, reach: float, damage: int) -> void:
	if not game.chapter.room.is_empty():
		return
	for unit in police:
		if unit.district != game.district or unit.hp <= 0:
			continue
		if in_swing(game,unit.pos,reach):
			unit.hp -= damage
			if unit.foot: blood.emit_hit(game,unit.pos,game.facing,unit.hp<=0)
			flash(unit.pos,"HIT",Color("#ffe1a1"))
			report(game,3,"Officer attacked",true)
	for walker in game.current_life().walkers:
		if walker.fallen <= 0 and in_swing(game,walker.pos,reach):
			walker.fallen = 26.0
			walker.direction = game.facing
			blood.emit_hit(game,walker.pos,game.facing)
			flash(walker.pos,"HIT",Color("#ffe1a1"))
			report(game,2,"Assault reported")
	if game.district == 0:
		for object in props:
			if object.hp > 0 and in_swing(game,object.pos,reach):
				object.hp -= damage
				flash(object.pos,"CRACK",Color("#ffe1a1"))
				if object.hp <= 0:
					report(game,1,"Property smashed")
					object.wait = 90.0
					loot.append({"pos":object.pos,"cash":12,"district":0,"left":30.0})

func in_swing(game, point: Vector2, reach: float) -> bool:
	var offset: Vector2 = point - game.p
	return offset.length() < reach and (offset.length() < 8 or game.facing.dot(offset.normalized()) > 0.25) and visible(game,game.p,point)

func defeated(game, point: Vector2) -> void:
	loot.append({"pos":point,"cash":15,"district":game.district,"left":40.0})
	flash(point,"DOWN",Color("#ffe1a1"))
	blood.emit_hit(game,point,game.p.direction_to(point),true)

func flash(point: Vector2, caption: String, color: Color) -> void:
	effects.append({"pos":point,"text":caption,"color":color,"left":0.4})
	hit_stop = 0.055

func closest_store(game) -> int:
	if game.district != 0 or game.driving:
		return -1
	for i in STORES.size():
		if game.p.distance_to(STORES[i]) < 34:
			return i
	return -1

func hold_up(game) -> void:
	if game.driving or not game.chapter.room.is_empty() or busy(game) or opening.running():
		game.show_notice("Finish the encounter first. Robberies use G on foot.")
		return
	if game.district == 0 and game.p.distance_to(TURF) < 32 and not turf_owned:
		turf_fight = true
		game.foes.assign([Fighter.new(Fighter.Kind.RUNNER,TURF+Vector2(30,0),3,0.8),Fighter.new(Fighter.Kind.HEAVY,TURF+Vector2(55,30),4,1.4)])
		report(game,1,"Rival crew challenged")
		game.show_notice("Clear the crew to take this racket. SPACE / SHIFT")
		return
	var site := closest_store(game)
	if site >= 0:
		if store_wait[site] > 0:
			game.show_notice("Cashbox empty. Try again in %ds." % ceili(store_wait[site]))
			return
		robbery = site
		robbery_progress = 0.0
		report(game,2,"Hold-up reported",true)
		game.show_notice("Hold G for 3 seconds. Stay by the cashbox.")
		return
	for walker in game.current_life().walkers:
		if walker.fallen <= 0 and not walker.get("robbed",false) and walker.pos.distance_to(game.p) < 28:
			walker["robbed"] = true
			walker["fear"] = 7.0
			game.receive_cash(10)
			report(game,2,"Street mugging reported",true)
			dirty = true
			return
	game.show_notice("G at a shop cashbox, passerby or rival crew. H street guide.")

func fight_finished(game) -> bool:
	if opening.fight_finished(game):
		return true
	if not turf_fight:
		return false
	turf_fight = false
	turf_owned = true
	game.receive_cash(100)
	game.show_notice("Racket taken! RM100 / collects RM15 every 45s. E here to collect.")
	game.save_checkpoint()
	return true

func interact(game) -> bool:
	if opening.interact(game):
		return true
	if not game.chapter.room.is_empty() or game.district != 0:
		return false
	if game.p.distance_to(game.SHOP) < 27 and (heat > 0 or report_left > 0):
		hide(game)
		return true
	if game.p.distance_to(WORKSHOP) < 32 and not game.chapter.van_in_use:
		if busy(game) and not smuggling:
			return false
		var found := active_car if game.driving else nearest_car(game)
		if found < 0:
			game.show_notice("Bring a damaged car close to Chan's workshop.")
			return true
		if fleet[found].hp >= 100 and not fleet[found].hot:
			return false
		if spotted:
			game.show_notice("CHAN: Lose the patrol first!")
		elif game.spend(45):
			fleet[found].hp = 100.0
			fleet[found].hot = false
			game.show_notice("Repaired and resprayed / RM45. Active police search continues.")
			game.save_checkpoint()
		return true
	if busy(game) and not smuggling:
		return false
	if game.p.distance_to(CHOP) < 34:
		if not game.driving or not fleet[active_car].stolen or game.chapter.van_in_use:
			game.show_notice("Bring a stolen vehicle here. RM90-150 depending on its condition.")
		elif heat > 0 or report_left > 0:
			game.show_notice("Lose the police before selling the car.")
		else:
			var pay := 90 + roundi(fleet[active_car].hp * 0.6)
			game.driving = false
			game.p = CHOP + Vector2(0,25)
			fleet.remove_at(active_car)
			active_car = 0
			restore_active(game)
			game.receive_cash(pay)
			game.save_checkpoint()
			game.show_notice("Vehicle sold / RM%d" % pay)
		return true
	if not game.driving and game.p.distance_to(DEALER) < 30:
		game.show_notice("B buy bat RM70 / pistol RM220 / 12 ammo RM35. Q switch.")
		return true
	if game.p.distance_to(TURF) < 30 and turf_owned:
		game.receive_cash(turf_cash)
		game.show_notice("Racket collected / RM%d" % turf_cash)
		turf_cash = 0
		game.save_checkpoint()
		return true
	if not game.driving and game.p.distance_to(game.SHOP) < 27 and game.health < game.MAX_HEALTH:
		game.health = game.MAX_HEALTH
		game.show_notice("Safehouse / health restored")
		game.save_checkpoint()
		return true
	if not smuggling and game.p.distance_to(SMUGGLE) < 30:
		if job_wait > 0:
			game.show_notice("Next jetty shipment in %ds" % ceili(job_wait))
		else:
			smuggling = true
			cargo_time = 65.0
			report(game,2,"Contraband shipment tipped off",true)
			game.show_notice("Contraband loaded! Get to the market in 65s. E deliver. RM180.")
		return true
	if smuggling and game.p.distance_to(DROP) < 30:
		if heat > 0 or report_left > 0:
			game.show_notice("Buyer won't meet with police searching. Lose them first!")
		else:
			smuggling = false
			job_wait = 90.0
			game.receive_cash(180)
			game.save_checkpoint()
			game.show_notice("Contraband delivered / RM180")
		return true
	return false

func buy(game) -> void:
	if game.district != 0 or game.driving or game.p.distance_to(DEALER) > 32:
		game.show_notice("B buys equipment at the back-alley dealer. H for directions.")
		return
	if not bat:
		if game.spend(70):
			bat = true
			weapon = 1
	elif not pistol:
		if game.spend(220):
			pistol = true
			ammo = 12
			weapon = 2
	elif game.spend(35):
		ammo = mini(96,ammo+12)
	game.save_checkpoint()
	game.show_notice("Equipment: %s / B buy next / Q switch" % weapon_name())

func hide(game) -> void:
	if game.driving:
		game.show_notice("F leave the car before entering the safehouse.")
	elif report_left > 0 or spotted or unseen < 5.0:
		game.show_notice("Lim won't open while police can see you. Stay unseen for 5s.")
	else:
		clear_police()
		game.health = game.MAX_HEALTH
		game.save_checkpoint()
		game.show_notice("Hidden at Lim's. Wanted cleared / health restored.")

func clear_police() -> void:
	heat = 0
	pending_heat = 0
	report_left = 0.0
	police.clear()
	spotted = false
	unseen = 0.0
	busted_time = 0.0

func tick(game, dt: float) -> void:
	blood.tick(dt)
	sync_car(game)
	respawn_traffic(game,dt)
	crime_wait = maxf(0.0,crime_wait-dt)
	shot_wait = maxf(0.0,shot_wait-dt)
	job_wait = maxf(0.0,job_wait-dt)
	for i in store_wait.size(): store_wait[i] = maxf(0.0,store_wait[i]-dt)
	for object in props:
		if object.hp <= 0:
			object.wait -= dt
			if object.wait <= 0: object.hp = 2
	for i in range(fallen_police.size()-1,-1,-1):
		fallen_police[i].left -= dt
		if fallen_police[i].left <= 0: fallen_police.remove_at(i)
	for i in range(effects.size()-1,-1,-1):
		effects[i].left -= dt
		if effects[i].left <= 0: effects.remove_at(i)
	for i in range(loot.size()-1,-1,-1):
		loot[i].left -= dt
		if loot[i].district == game.district and loot[i].pos.distance_to(game.p) < 17:
			game.receive_cash(loot[i].cash)
			dirty = true
			loot.remove_at(i)
		elif loot[i].left <= 0: loot.remove_at(i)
	if robbery >= 0:
		if game.driving or game.p.distance_to(STORES[robbery]) > 38 or not Input.is_action_pressed("hold_up") or not game.chapter.room.is_empty():
			robbery = -1
			robbery_progress = 0.0
		else:
			robbery_progress += dt
			if robbery_progress >= 3.0:
				game.receive_cash(85)
				store_wait[robbery] = 120.0
				robbery = -1
				game.save_checkpoint()
				game.show_notice("Cashbox emptied / RM85. Get out of sight!")
	if smuggling:
		cargo_time -= dt
		if cargo_time <= 0:
			smuggling = false
			job_wait = 45.0
			game.show_notice("Shipment expired. Jetty job available again in 45s.")
	if turf_owned:
		turf_tick += dt
		if turf_tick >= 45:
			turf_tick -= 45
			turf_cash = mini(150,turf_cash+15)
	if report_left > 0:
		report_left = maxf(0.0,report_left-dt)
		if report_left <= 0:
			heat = mini(9,heat + pending_heat)
			pending_heat = 0
			spawn_wait = 0.0
			dirty = true
	if heat > 0:
		update_police(game,dt)
	update_bullets(game,dt)
	opening.tick(game,dt)
	save_wait -= dt
	if save_wait <= 0:
		save_wait = 5.0
		if dirty:
			dirty = false
			game.save_checkpoint()

func grid(game, place: int) -> AStarGrid2D:
	if grids.has(place): return grids[place]
	var size: Vector2 = game.Town.SIZE if place == 0 else game.Port.SIZE
	var navigation := AStarGrid2D.new()
	navigation.region = Rect2i(0,0,ceili(size.x/CELL),ceili(size.y/CELL))
	navigation.cell_size = Vector2(CELL,CELL)
	navigation.offset = Vector2(CELL/2.0,CELL/2.0)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for y in navigation.region.size.y:
		for x in navigation.region.size.x:
			var point := Vector2(x*CELL+CELL/2,y*CELL+CELL/2)
			var legal: bool = game.Town.open_at(point,7) if place == 0 else game.Port.open_at(point,7)
			navigation.set_point_solid(Vector2i(x,y),not legal)
	grids[place] = navigation
	return navigation

func nearest_cell(navigation: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i(point / CELL)
	for radius in range(0,9):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var candidate := cell+Vector2i(x,y)
				if navigation.is_in_boundsv(candidate) and not navigation.is_point_solid(candidate): return candidate
	return Vector2i(-1,-1)

func spawn_police(game) -> void:
	var navigation := grid(game,game.district)
	for direction: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var point: Vector2 = game.p + direction * 205
		var cell := nearest_cell(navigation,point)
		if cell.x < 0: continue
		point = navigation.get_point_position(cell)
		if point.distance_to(game.p) < 155: continue
		police.append({"pos":point,"district":game.district,"hp":4,"attack":0.6,"path":PackedVector2Array(),"repath":0.0,"angle":0.0,"foot":false})
		return

func update_police(game, dt: float) -> void:
	spawn_wait -= dt
	var count := 0
	for unit in police:
		if unit.district == game.district and unit.hp > 0: count += 1
	if game.district == last_district and count < level()+1 and spawn_wait <= 0:
		spawn_police(game)
		spawn_wait = 2.0
	spotted = false
	for unit in police:
		if unit.district != game.district or unit.hp <= 0: continue
		if unit.pos.distance_to(game.p) < (260 if game.driving else 190) and visible(game,unit.pos,game.p):
			spotted = true
			last_seen = game.p
			last_district = game.district
	if spotted:
		unseen = 0.0
	else:
		unseen += dt
		if unseen >= 18.0 and report_left <= 0:
			clear_police()
			dirty = true
			game.show_notice("WANTED CLEARED / police lost your trail")
			return
	var near_arrest := false
	for i in range(police.size()-1,-1,-1):
		var unit: Dictionary = police[i]
		if unit.hp <= 0:
			var fallen: Dictionary = unit.duplicate()
			fallen["left"] = 7.0
			fallen_police.append(fallen)
			loot.append({"pos":unit.pos,"district":unit.district,"cash":20,"left":30.0})
			police.remove_at(i)
			continue
		if unit.district != game.district: continue
		var target: Vector2 = last_seen
		if last_district != game.district: target = game.p
		unit.attack = maxf(0.0,unit.attack-dt)
		unit.repath -= dt
		unit.foot = not game.driving and unit.pos.distance_to(game.p) < 80
		if unit.repath <= 0:
			var navigation := grid(game,game.district)
			var start := nearest_cell(navigation,unit.pos)
			var finish := nearest_cell(navigation,target)
			unit.path = navigation.get_point_path(start,finish) if start.x >= 0 and finish.x >= 0 else PackedVector2Array()
			unit.repath = 0.55
		if unit.pos.distance_to(target) > 10:
			var next: Vector2 = target
			if not visible(game,unit.pos,target) or unit.pos.distance_to(target) > 50:
				while unit.path.size() > 0 and unit.pos.distance_to(unit.path[0]) < 6:
					unit.path.remove_at(0)
				if unit.path.size() > 0: next = unit.path[0]
			var direction: Vector2 = unit.pos.direction_to(next)
			unit.angle = direction.angle()
			unit.pos = game.slide(unit.pos,direction*(84.0 if unit.foot else 148.0 + level()*10)*dt,6.0)
		var gap: float = unit.pos.distance_to(game.p)
		if gap < 27 and game.chapter.room.is_empty():
			if game.driving:
				if unit.attack <= 0:
					damage_car(game,10)
					game.car_velocity *= 0.75
					unit.attack = 0.9
				if not game.chapter.van_in_use and fleet[active_car].hp <= 0:
					near_arrest = true
			else:
				near_arrest = true
				if unit.attack <= 0:
					hurt(game,1)
					unit.attack = 1.1
					if heat == 0: return
	var vulnerable: bool = not game.driving or (not game.chapter.van_in_use and fleet[active_car].hp <= 0)
	busted_time = busted_time + dt if near_arrest and vulnerable and game.dodge_time <= 0 else maxf(0.0,busted_time-dt*2)
	if busted_time >= 2.5:
		busted(game,"BUSTED")

func hurt(game, amount: int) -> void:
	if game.invulnerable_time > 0 or game.dodge_time > 0: return
	game.health -= amount
	blood.emit_hit(game,game.p,Vector2.DOWN,game.health<=0)
	game.invulnerable_time = 0.7
	game.hurt_time = 0.15
	if game.health <= 0: busted(game,"WASTED")

func busted(game, reason: String) -> void:
	var loss := 0 if game.intro.running() else mini(game.cash,maxi(30,roundi(game.cash*0.15)))
	game.cash -= loss
	clear_police()
	bullets.clear()
	robbery = -1
	smuggling = false
	turf_fight = false
	game.foes.clear()
	if game.chapter.running(): game.chapter.abandon(game)
	if opening.running(): opening.fail(game,"")
	game.driving = false
	game.car_velocity = Vector2.ZERO
	game.district = 0
	game.p = Vector2(237,187)
	game.health = game.MAX_HEALTH
	game.invulnerable_time = 3.0
	if not game.intro.running(): ammo = 0
	weapon = 0
	game.dialog.clear()
	game.save_checkpoint()
	game.show_notice("%s / RM%d lost, ammo confiscated. N at Lim's retries the opening." % [reason,loss])

func update_bullets(game, dt: float) -> void:
	for i in range(bullets.size()-1,-1,-1):
		var bullet: Dictionary = bullets[i]
		bullet.left -= dt
		var consumed: bool = bullet.left <= 0 or bullet.district != game.district
		for substep in 4:
			if consumed: break
			bullet.pos += bullet.direction * 510.0 * dt / 4
			if not game.open_at(bullet.pos,1):
				consumed = true
				break
			for index in range(game.foes.size()-1,-1,-1):
				var foe = game.foes[index]
				if bullet.pos.distance_to(foe.pos) < 10:
					foe.hp -= 2
					if foe.hp>0: blood.emit_hit(game,foe.pos,bullet.direction)
					flash(foe.pos,"HIT",Color("#ffdf8e"))
					foe.recover()
					if foe.hp <= 0:
						defeated(game,foe.pos)
						game.foes.remove_at(index)
					game.finish_brawl_if_clear()
					consumed = true
					break
			if consumed: break
			for unit in police:
				if unit.district == game.district and unit.hp > 0 and bullet.pos.distance_to(unit.pos) < 13:
					unit.hp -= 2
					if unit.foot: blood.emit_hit(game,unit.pos,bullet.direction,unit.hp<=0)
					consumed = true
					report(game,3,"Officer shot",true)
					break
			if consumed: break
			for walker in game.current_life().walkers:
				if walker.fallen <= 0 and walker.pos.distance_to(bullet.pos) < 9:
					walker.fallen = 26.0
					blood.emit_hit(game,walker.pos,bullet.direction,true)
					consumed = true
					report(game,3,"Civilian shot",true)
					break
			if not consumed and game.district == 0:
				for object in props:
					if object.hp > 0 and object.pos.distance_to(bullet.pos) < 9:
						object.hp = 0
						object.wait = 90.0
						loot.append({"pos":object.pos,"cash":12,"district":0,"left":30.0})
						flash(object.pos,"CRACK",game.GOLD)
						consumed = true
						break
			if opening.stage == Opening.Stage.CHASE and bullet.pos.distance_to(opening.van) < 17:
				opening.strike_van(game,1)
				consumed = true
		if consumed: bullets.remove_at(i)

func restore_active(game) -> void:
	var vehicle: Dictionary = fleet[active_car]
	game.car_p = vehicle.pos
	game.car_district = vehicle.district
	game.car_angle = vehicle.angle
	game.car_velocity = Vector2.ZERO

func objective(game) -> Vector2:
	if opening.stage == Opening.Stage.CHASE and not game.driving:
		var target := Vector2.ZERO
		var distance := INF
		for vehicle in fleet:
			if vehicle.district == game.district and vehicle.hp > 0 and vehicle.pos.distance_to(game.p) < distance:
				target = vehicle.pos
				distance = vehicle.pos.distance_to(game.p)
		return target
	if opening.running(): return opening.target()
	if smuggling: return DROP
	return Vector2.ZERO

func text() -> String:
	if opening.running(): return opening.text()
	if smuggling: return "Contraband to market / %ds / RM180" % ceili(cargo_time)
	if turf_fight: return "Clear the rival crew / claim the racket"
	return ""

func prompt(game) -> String:
	if game.driving:
		return "%s %d%% / F exit / SHIFT handbrake" % [CAR_NAMES[fleet[active_car].model],roundi(fleet[active_car].hp)] if not game.chapter.van_in_use else "F exit van / SHIFT handbrake"
	if game.district == 0:
		if game.p.distance_to(DEALER) < 32: return "B buy equipment / Q weapon"
		if game.p.distance_to(CHOP) < 34: return "E sell stolen vehicle here"
		if game.p.distance_to(SMUGGLE) < 30: return "E take contraband shipment / RM180"
		if game.p.distance_to(TURF) < 32: return "E collect racket" if turf_owned else "G challenge rival crew"
		if closest_store(game) >= 0: return "Hold G rob cashbox / police will respond"
		if game.p.distance_to(game.SHOP) < 27:
			return "E hide / heal / N cash chase / H street guide"
	if nearest_car(game) >= 0: return "F enter / steal vehicle"
	return "Q weapon / SPACE attack / G hold-up / H guide"

func paint_world(game, origin: Vector2) -> void:
	if not game.chapter.room.is_empty(): return
	if game.district == 0:
		for object in props:
			if object.hp > 0: game.Town.crate(game,object.pos)
		for site in [DEALER,CHOP,SMUGGLE,TURF]:
			if game.intro.running(): continue
			game.draw_circle(site,6,Color("#91c6b2"),false,1)
			game.draw_string(ThemeDB.fallback_font,site+Vector2(-12,-20),{DEALER:"ARMS",CHOP:"CHOP",SMUGGLE:"CARGO",TURF:"CREW"}[site],HORIZONTAL_ALIGNMENT_LEFT,-1,8,game.MINT)
		for i in STORES.size():
			game.draw_rect(Rect2(STORES[i]-Vector2(4,5),Vector2(8,6)),Color("#b9a767") if store_wait[i] <= 0 else Color("#6b6c63"))
	for i in fleet.size():
		var vehicle: Dictionary = fleet[i]
		if i != active_car and vehicle.district == game.district:
			Art.paint_car(game,vehicle.pos,origin,vehicle.angle,vehicle.model,vehicle.hp)
			game.draw_set_transform(-origin)
	for unit in police:
		if unit.district != game.district or unit.hp <= 0: continue
		if unit.foot:
			Art.paint_person(game,unit.pos,Art.OFFICER,Art.officer_cell(Vector2.from_angle(unit.angle),game.clock,unit.pos.distance_to(last_seen)>12,unit.attack>0.8))
		else:
			Art.paint_car(game,unit.pos,origin,unit.angle,0,unit.hp*25.0,true,int(game.clock*8)%2 == 0)
			game.draw_set_transform(-origin)
	for fallen in fallen_police:
		if fallen.district != game.district: continue
		if fallen.foot:
			Art.paint_person(game,fallen.pos,Art.OFFICER,Art.officer_cell(Vector2.from_angle(fallen.angle),0,false,false,true))
		else:
			Art.paint_car(game,fallen.pos,origin,fallen.angle,0,0,true)
	blood.paint_particles(game)
	for item in loot:
		if item.district == game.district: game.draw_rect(Rect2(item.pos-Vector2(3,3),Vector2(6,5)),game.GOLD)
	for bullet in bullets:
		if bullet.district == game.district: game.draw_line(bullet.pos,bullet.pos-bullet.direction*7,Color("#ffe099"),2)
	for effect in effects:
		game.draw_circle(effect.pos,5*(effect.left/0.4),effect.color,false,1)
		if not effect.text.is_empty(): game.label(effect.pos+Vector2(-10,-20-(0.4-effect.left)*20),effect.text,8,effect.color)
	opening.paint(game,origin)

func paint_hud(game) -> void:
	if not game.dialog.is_empty(): return
	if help_open:
		game.draw_rect(Rect2(0,0,480,270),Color("#13202de8"))
		game.panel(Rect2(23,17,434,237))
		game.label(Vector2(37,41),"PEKAN LAMA / STREET GUIDE",18,game.GOLD)
		var lines := [
			"F take cars / SHIFT handbrake / SPACE attack / Q weapon",
			"Left mouse aim + fire / Hold G rob / M map / ESC pause",
			"B arms dealer: alley west of the main crossroads",
			"E chop shop: southeast garage, above the jetty road",
			"E contraband: fishing jetty, then market",
			"G rival crew: west edge of gardens (562,650)",
			"T beside wreck: roadside repair RM45 / E Chan: repair & respray",
			"Police: break sight, stay unseen 18s or hide after 5s",
			"N at Lim: replay cash chase / H close guide"
		]
		for i in lines.size(): game.label(Vector2(37,66+i*20),lines[i],10)

func save_to(game, save: ConfigFile) -> void:
	sync_car(game)
	for key in ["bat","pistol","ammo","weapon","turf_owned","turf_cash","store_wait","job_wait","collection_seeded"]:
		save.set_value("crime",key,get(key))
	save.set_value("crime","opening_done",opening.done)
	save.set_value("crime","heat",mini(9,heat+pending_heat))
	save.set_value("crime","fleet",fleet)
	save.set_value("crime","active_car",active_car)

func load_from(game, save: ConfigFile) -> void:
	collection_seeded = bool(save.get_value("crime","collection_seeded",false))
	bat = bool(save.get_value("crime","bat",false))
	pistol = bool(save.get_value("crime","pistol",false))
	ammo = clampi(int(save.get_value("crime","ammo",0)),0,96)
	weapon = clampi(int(save.get_value("crime","weapon",0)),0,2)
	if (weapon == 1 and not bat) or (weapon == 2 and not pistol): weapon = 0
	turf_owned = bool(save.get_value("crime","turf_owned",false))
	turf_cash = clampi(int(save.get_value("crime","turf_cash",0)),0,150)
	heat = clampi(int(save.get_value("crime","heat",0)),0,9)
	last_seen = game.p
	last_district = game.district
	smuggling = false
	opening.done = bool(save.get_value("crime","opening_done",false))
	if opening.done: opening.stage = Opening.Stage.DONE
	var waits: Variant = save.get_value("crime","store_wait",[])
	if waits is Array and waits.size() == 3:
		for i in 3: store_wait[i] = clampf(float(waits[i]),0,120)
	job_wait = clampf(float(save.get_value("crime","job_wait",0)),0,90)
	var stored: Variant = save.get_value("crime","fleet",[])
	if stored is Array and not stored.is_empty() and stored.size() <= 40:
		for candidate in stored:
			if not candidate is Dictionary: continue
			if not candidate.get("pos") is Vector2: continue
			var place := clampi(int(candidate.get("district",0)),0,1)
			var legal: bool = game.Town.open_at(candidate.pos,7) if place == 0 else game.Port.open_at(candidate.pos,7)
			if not legal: continue
			var vehicle := car(candidate.pos,place,clampi(int(candidate.get("model",0)),0,CAR_NAMES.size()-1),bool(candidate.get("stolen",false)))
			vehicle.hp = clampf(float(candidate.get("hp",100)),0,100)
			vehicle.angle = float(candidate.get("angle",0))
			vehicle.hot = bool(candidate.get("hot",false))
			if candidate.get("color") is Color: vehicle["color"] = candidate.color
			fleet.append(vehicle)
	if not fleet.is_empty():
		active_car = clampi(int(save.get_value("crime","active_car",0)),0,fleet.size()-1)
		restore_active(game)
		if game.driving: game.p = game.car_p

func blocks(game, start: Vector2, finish: Vector2) -> bool:
	for i in fleet.size():
		if i == active_car or fleet[i].district != game.district: continue
		if game.current_life().getting_closer(start,finish,fleet[i].pos,31,16): return true
	return false

func ram_police(game, start: Vector2, finish: Vector2) -> void:
	for unit in police:
		if unit.district == game.district and unit.hp > 0 and game.StreetLife.strikes(unit.pos,start,finish):
			unit.hp = 0
			if unit.foot: blood.emit_hit(game,unit.pos,start.direction_to(finish),true,1.4)
			report(game,3,"Police vehicle rammed",true)
			damage_car(game,15)
			flash(unit.pos,"RAM",game.GOLD)

func map_points(game) -> Array[Dictionary]:
	var points: Array[Dictionary] = []
	if game.district == 0:
		for entry in [[DEALER,"Arms"],[CHOP,"Chop"],[SMUGGLE,"Jetty"],[TURF,"Crew"],[game.SHOP,"Hide"]]:
			points.append({"pos":entry[0],"label":entry[1],"color":game.MINT})
		for site: Vector2 in STORES:
			points.append({"pos":site,"label":"$","color":game.GOLD})
	for unit in police:
		if unit.district == game.district and unit.hp > 0:
			points.append({"pos":unit.pos,"label":"","color":Color("#ff8c85")})
	return points

func parked_positions(game) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in fleet.size():
		if i != active_car and fleet[i].district == game.district:
			positions.append(fleet[i].pos)
	return positions

func respawn_traffic(game, dt: float) -> void:
	for i in range(traffic_respawns.size()-1,-1,-1):
		var entry: Dictionary = traffic_respawns[i]
		entry.left -= dt
		if entry.left > 0: continue
		var vehicle: Dictionary = entry.vehicle
		var lane: Rect2 = vehicle.get("loop",Rect2(0,0,960,0))
		var point := Vector2(lane.position.x+22,vehicle.pos.y)
		if game.district == entry.district and point.distance_to(game.p) < 230:
			point.x = lane.end.x-22
		if game.district == entry.district and point.distance_to(game.p) < 230: continue
		vehicle.pos = point
		var life = game.town_life if entry.district == 0 else game.port_life
		life.traffic.append(vehicle)
		traffic_respawns.remove_at(i)

func seed_collection(game) -> void:
	if collection_seeded: return
	# Public parking spots along the south road loops, all clear of buildings.
	for entry in [[3,Vector2(190,550)],[4,Vector2(580,650)],[5,Vector2(737,1129)],[6,Vector2(210,1129)],[7,Vector2(770,550)]]:
		fleet.append(car(entry[1],0,entry[0],true))
	collection_seeded = true
