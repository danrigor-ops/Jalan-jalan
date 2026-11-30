extends RefCounted
## Short, replayable cold open. Legacy campaign milestones remain stable.
const Fighter = preload("res://scripts/fighter.gd")
enum Stage { READY, FIGHT, CHASE, BAG, ESCAPE, RETURN, DONE }
const ROUTE := [Vector2(410,220), Vector2(480,220), Vector2(480,601), Vector2(855,601), Vector2(855,842), Vector2(480,842), Vector2(113,842), Vector2(113,601), Vector2(480,601), Vector2(480,220)]
var stage := Stage.READY
var done := false
var van := Vector2(350,220)
var van_hp := 3
var waypoint := 0
var angle := 0.0
var impact_wait := 0.0
var chase_left := 120.0
var bag := Vector2.ZERO

func running() -> bool:
	return stage > Stage.READY and stage < Stage.DONE

func start(game, preserve_position: bool = false) -> void:
	if running() or game.crime.heat > 0 or game.crime.report_left > 0 or game.crime.busy(game) or not game.chapter.room.is_empty() or game.driving:
		game.show_notice("Finish the current job, lose police and leave the car first.")
		return
	game.district = game.District.TOWN
	if not preserve_position: game.p = Vector2(237,187)
	game.health = game.MAX_HEALTH
	game.foes.assign([
		Fighter.new(Fighter.Kind.BRAWLER, Vector2(283,185), 2, 1.1),
		Fighter.new(Fighter.Kind.RUNNER, Vector2(309,194), 2, 1.8)
	])
	stage = Stage.FIGHT
	van = Vector2(350,220)
	van_hp = 3
	waypoint = 0
	chase_left = 120.0
	game.dialog.clear()
	game.show_notice("Collectors took Lim's money! SPACE fight / SHIFT dodge")

func fight_finished(game) -> bool:
	if stage != Stage.FIGHT:
		return false
	stage = Stage.CHASE
	game.show_notice("The driver is escaping! F take a car. Ram the red getaway car.")
	return true

func strike_van(game, amount: int) -> void:
	if stage != Stage.CHASE or impact_wait > 0.0:
		return
	van_hp -= amount
	impact_wait = 0.8
	game.crime.flash(van, "HIT", Color("#ffe1a1"))
	if van_hp <= 0:
		bag = van
		stage = Stage.BAG
		game.show_notice("Cash bag dropped! Get out with F, then E to pick it up.")

func tick(game, dt: float) -> void:
	impact_wait = maxf(0.0, impact_wait - dt)
	if stage == Stage.CHASE:
		chase_left -= dt
		if chase_left <= 0.0:
			fail(game, "Driver escaped. N at Lim's to retry the cash chase.")
			return
		drive_route(game,dt)
		if game.driving and game.p.distance_to(van) < 36.0 and game.car_velocity.length() > 85.0:
			strike_van(game, 1)
			game.car_velocity *= 0.58
			game.crime.damage_car(game, 8.0)
	elif stage == Stage.ESCAPE and game.crime.heat == 0 and game.crime.report_left <= 0.0:
		stage = Stage.RETURN
		game.show_notice("Police lost you. Return Lim's money. E at the kopitiam.")

func drive_route(game, dt: float) -> void:
	# Spend movement along road segments, checking the whole swept path. Small
	# steps also prevent wall tunnelling on a slow frame or at a route corner.
	var remaining := 128.0 * maxf(0,dt)
	while remaining > 0.001:
		var target: Vector2 = ROUTE[waypoint]
		var distance := van.distance_to(target)
		if distance < 0.001:
			waypoint = (waypoint+1)%ROUTE.size()
			continue
		var step := minf(4.0,minf(distance,remaining))
		var next := van.move_toward(target,step)
		if not game.Town.open_at(next,16.0): return
		angle = van.angle_to_point(next)
		van = next
		remaining -= step

func interact(game) -> bool:
	if not running():
		return false
	if stage == Stage.BAG and not game.driving and game.p.distance_to(bag) < 30:
		stage = Stage.ESCAPE
		game.crime.report(game, 3, "Getaway reported", true)
		game.show_notice("Money recovered. Lose the police, then get back to Lim!")
	elif stage == Stage.RETURN and not game.driving and game.p.distance_to(game.SHOP) < 29:
		var first_clear := not done
		done = true
		stage = Stage.DONE
		if first_clear: game.receive_cash(180)
		if game.job < game.Job.BUY_AWNING:
			game.job = game.Job.BUY_AWNING
		game.health = game.MAX_HEALTH
		game.save_checkpoint()
		game.show_notice("LIM: Keep RM180. Kopitiam is your safehouse. H street jobs." if first_clear else "Cash chase replay cleared. H for street jobs.")
	elif stage == Stage.ESCAPE:
		if game.p.distance_to(game.SHOP) < 29:
			game.crime.hide(game)
	else:
		game.show_notice(text())
	return true

func fail(game, message: String) -> void:
	stage = Stage.READY
	game.foes.clear()
	game.show_notice(message)

func target() -> Vector2:
	match stage:
		Stage.FIGHT: return Vector2(290,187)
		Stage.CHASE: return van
		Stage.BAG: return bag
		Stage.RETURN: return Vector2(231,151)
	return Vector2.ZERO

func text() -> String:
	match stage:
		Stage.FIGHT: return "Fight off Lim's collectors"
		Stage.CHASE: return "Ram the getaway car  %ds  /  %d hits" % [ceili(chase_left),van_hp]
		Stage.BAG: return "F exit / E recover the cash bag"
		Stage.ESCAPE: return "Lose the police / hide at Lim's when unseen"
		Stage.RETURN: return "E return Lim's money / RM180"
	return ""

func paint(game, origin: Vector2) -> void:
	if stage in [Stage.CHASE, Stage.BAG]:
		game.crime.Art.paint_car(game,van,origin,angle,4,float(van_hp)*33.34)
		game.draw_set_transform(-origin)
		if stage == Stage.CHASE:
			game.draw_rect(Rect2(van - Vector2(16,20),Vector2(32,3)),game.DARK)
			game.draw_rect(Rect2(van - Vector2(16,20),Vector2(32.0*van_hp/3,3)),game.GOLD)
		else:
			game.draw_rect(Rect2(bag - Vector2(5,6),Vector2(10,7)),game.GOLD)
