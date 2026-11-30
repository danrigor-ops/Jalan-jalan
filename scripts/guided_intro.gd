extends RefCounted
## Teach one action at a time before the existing cash-chase encounter.
enum Stage { READY, ARRIVAL, WALK, TALK, CAR, DRIVE, EXIT, RETURN_LIM, BRIEF, ACTION, DONE }
const LIM := Vector2(208,146)
const PRACTICE_STOP := Vector2(286,220)
var stage := Stage.READY
var completed := false
var retrying := false

func running() -> bool:
	return stage>Stage.READY and stage<Stage.DONE
func reading() -> bool:
	return stage in [Stage.ARRIVAL,Stage.TALK,Stage.BRIEF]
func training() -> bool:
	return running() and stage<Stage.ACTION

func start(game, resume: bool = false) -> void:
	var checkpoint := stage if resume and running() else Stage.ARRIVAL
	if checkpoint in [Stage.DRIVE,Stage.EXIT]: checkpoint = Stage.CAR
	if checkpoint == Stage.ACTION: checkpoint = Stage.BRIEF
	game.crime.sync_car(game)
	if game.chapter.running(): game.chapter.abandon(game)
	game.chapter.board_open = false
	game.chapter.panel = ""
	game.chapter.room = ""
	game.dock_brawl_active = false
	game.dock_shift = game.DockShift.IDLE
	if game.job == game.Job.STREET_BRAWL: game.job = game.Job.VISIT_MARKET
	if game.job == game.Job.RUN_TO_DEPOT: game.job = game.Job.VISIT_WORKSHOP
	if game.storm.running(): game.storm.restore(game.storm.checkpoint())
	game.foes.clear()
	game.dialog.clear()
	game.paused = false
	game.map_open = false
	game.ledger_open = false
	game.trade_decision_open = false
	game.crime.help_open = false
	game.minimap_enabled = false
	game.crime.clear_police()
	game.crime.bullets.clear()
	game.crime.blood.clear()
	game.crime.smuggling = false
	game.crime.robbery = -1
	game.crime.turf_fight = false
	game.crime.opening.stage = game.crime.Opening.Stage.READY
	game.crime.weapon = 0
	game.crime.active_car = 0
	game.crime.fleet[0].pos = game.Town.DRIVEWAY
	game.crime.fleet[0].district = 0
	game.crime.fleet[0].angle = 0.0
	game.crime.fleet[0].hp = 100.0
	game.crime.restore_active(game)
	game.district = game.District.TOWN
	game.driving = false
	game.p = Vector2(237,187)
	game.reset_fight_controls()
	game.notice_time = 0
	stage = checkpoint
	retrying = checkpoint == Stage.BRIEF
	if stage == Stage.RETURN_LIM:
		game.car_p = PRACTICE_STOP
		game.crime.sync_car(game)
		game.p = PRACTICE_STOP+Vector2(0,23)
	game.camera = game.camera_target()
	game.save_checkpoint()

func advance(game, next: Stage) -> void:
	stage = next
	game.notice_time = 0
	game.save_checkpoint()

func interact(game) -> bool:
	if not running(): return false
	match stage:
		Stage.ARRIVAL:
			advance(game,Stage.WALK)
		Stage.WALK:
			if game.p.distance_to(LIM)<25: advance(game,Stage.TALK)
		Stage.TALK:
			advance(game,Stage.CAR)
		Stage.RETURN_LIM:
			if not game.driving and game.p.distance_to(LIM)<28: advance(game,Stage.BRIEF)
		Stage.BRIEF:
			stage = Stage.ACTION
			game.crime.opening.start(game,true)
			if not game.crime.opening.running(): stage = Stage.BRIEF
			game.save_checkpoint()
		Stage.ACTION:
			var handled: bool = game.crime.opening.interact(game)
			tick(game)
			return handled
	return true

func tick(game) -> void:
	if training() and game.crime.fleet[0].hp<=0:
		game.crime.fleet[0].hp = 100.0
		game.car_velocity = Vector2.ZERO
	match stage:
		Stage.CAR:
			if game.driving: advance(game,Stage.DRIVE)
		Stage.DRIVE:
			if game.driving and game.p.distance_to(PRACTICE_STOP)<21: advance(game,Stage.EXIT)
		Stage.EXIT:
			if not game.driving: advance(game,Stage.RETURN_LIM)
		Stage.ACTION:
			if game.crime.opening.stage == game.crime.Opening.Stage.DONE:
				completed = true
				advance(game,Stage.DONE)
				game.show_notice("Introduction complete. M map / J missions / H street guide")
			elif not game.crime.opening.running():
				retrying = true
				game.crime.clear_police()
				game.driving = false
				game.p = Vector2(237,187)
				game.reset_fight_controls()
				advance(game,Stage.BRIEF)

func allows_vehicle(game) -> bool:
	if not training(): return true
	if stage not in [Stage.CAR,Stage.DRIVE,Stage.EXIT,Stage.RETURN_LIM]: return false
	return game.driving or (game.crime.active_car==0 and game.p.distance_to(game.car_p)<=29)

func target(game) -> Vector2:
	match stage:
		Stage.WALK,Stage.RETURN_LIM: return LIM
		Stage.CAR: return game.car_p
		Stage.DRIVE: return PRACTICE_STOP if game.driving else game.car_p
		Stage.EXIT: return Vector2.ZERO
		Stage.ACTION:
			if game.crime.opening.stage==game.crime.Opening.Stage.ESCAPE and game.crime.unseen>=5: return LIM
			return game.crime.objective(game)
	return Vector2.ZERO

func objective(game) -> String:
	match stage:
		Stage.ARRIVAL: return "Coming Home / Introduction"
		Stage.WALK: return "Walk to Uncle Lim"
		Stage.TALK: return "Hear what happened at the kopitiam"
		Stage.CAR: return "Get into the marked Saga"
		Stage.DRIVE: return "Drive to the gold marker"
		Stage.EXIT: return "Stop and get out of the car"
		Stage.RETURN_LIM: return "Return to Uncle Lim"
		Stage.BRIEF: return "The collectors are back"
		Stage.ACTION: return game.crime.opening.text()
	return ""

func hint(game) -> String:
	match stage:
		Stage.WALK: return "E Talk to Lim" if game.p.distance_to(LIM)<25 else "WASD / arrows to walk to the gold marker"
		Stage.CAR: return "F Enter the Saga" if game.p.distance_to(game.car_p)<29 else "Walk to the marked car"
		Stage.DRIVE: return "WASD steer / Shift brake" if game.driving else "F Get back into the Saga"
		Stage.EXIT: return "Release movement to stop / F Get out"
		Stage.RETURN_LIM: return "E Talk to Lim" if game.p.distance_to(LIM)<28 else "Walk back to the gold marker"
		Stage.ACTION:
			match game.crime.opening.stage:
				game.crime.Opening.Stage.FIGHT: return "Hold Space to attack / Shift to dodge"
				game.crime.Opening.Stage.CHASE: return "Steer into the red car / three hits" if game.driving else "F Take the marked car"
				game.crime.Opening.Stage.BAG: return "F Exit the car" if game.driving else "E Pick up the cash bag"
				game.crime.Opening.Stage.ESCAPE:
					if game.crime.unseen>=5: return "F Get out / E Hide at Lim's" if game.driving else "E Hide at Lim's kopitiam"
					return "Drive away and use buildings to break police sight"
				game.crime.Opening.Stage.RETURN: return "F Get out / E Return the money" if game.driving else "E Return the money to Lim"
	return ""

func paint_card(game) -> void:
	if not reading(): return
	var heading := "COMING HOME / AH HOCK"
	var message := "After years away, Ah Hock returns to Pekan Lama. Uncle Lim's kopitiam is in trouble."
	if stage==Stage.TALK:
		heading = "UNCLE LIM"
		message = "Collectors took today's cash. We will get it back. First, take the Saga for a short drive."
	elif stage==Stage.BRIEF:
		heading = "UNCLE LIM / THE COLLECTORS"
		message = "They're back! Stop the collectors, then recover our money from their driver."
		if retrying: message = "Let's try again. Stop the collectors first, then ram their getaway car and recover the money."
	game.panel(Rect2(18,181,444,78))
	game.label(Vector2(29,196),heading,10,game.GOLD)
	var paragraph := TextParagraph.new()
	paragraph.width = 420
	paragraph.add_string(message,ThemeDB.fallback_font,12)
	paragraph.draw(game.get_canvas_item(),Vector2(29,201),game.CREAM)
	game.label(Vector2(357,249),"E Continue",10,game.MINT)

func save_to(save: ConfigFile) -> void:
	save.set_value("introduction","stage",int(stage))
	save.set_value("introduction","completed",completed)
func load_from(save: ConfigFile) -> void:
	completed = bool(save.get_value("introduction","completed",false))
	stage = clampi(int(save.get_value("introduction","stage",Stage.DONE if completed else Stage.READY)),0,Stage.DONE) as Stage
