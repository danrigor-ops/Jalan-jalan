extends RefCounted
## No persistent map or stacked status panels in the normal playfield.
const TOP := Rect2(6,6,468,18)
const BOTTOM_Y := 244
static func fit(text: String, width: float, size: int) -> String:
	var font := ThemeDB.fallback_font
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width: return text
	var clipped := text
	while not clipped.is_empty() and font.get_string_size(clipped+"...",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		clipped = clipped.left(clipped.length()-1)
	return clipped+"..."
static func blocked(game) -> bool:
	return game.paused or game.map_open or game.ledger_open or game.trade_decision_open or game.chapter.modal() or game.crime.help_open
static func hint(game) -> String:
	var recovery: String = game.crime.recovery_prompt(game)
	if not recovery.is_empty(): return recovery
	if game.intro.running(): return game.intro.hint(game)
	if game.crime.busted_time>0: return "Move away / Shift dodge"
	if game.notice_time>0: return game.notice
	var prompt: String = game.context_prompt()
	if prompt=="Q weapon / SPACE attack / G hold-up / H guide": return game.crime.weapon_name() if game.crime.weapon>0 else ""
	return prompt
static func paint(game) -> void:
	if blocked(game): return
	game.draw_rect(TOP,Color("#17232bd9"))
	var objective: String = game.objective_text()
	if game.job==game.Job.RUN_TO_DEPOT or game.storm.running():
		objective = "%ds / %s" % [ceili(game.storm.remaining if game.storm.running() else game.route_remaining),objective]
	game.label(Vector2(12,18),fit(objective,304,9),9,game.GOLD)
	for i in game.MAX_HEALTH:
		game.draw_rect(Rect2(332+i*8,12,5,5),Color("#e48270") if i<game.health else Color("#58535a"))
	game.label(Vector2(383,18),fit("RM %d" % game.cash,82,10),10,game.GOLD)
	if game.crime.heat>0 or game.crime.report_left>0:
		var status := "Witness calling"
		if game.crime.heat>0:
			status = "*".repeat(game.crime.level())+" "+("PURSUIT" if game.crime.spotted else "SEARCH %ds" % ceili(18-game.crime.unseen))
		game.draw_rect(Rect2(356,28,118,15),Color("#17232bd9"))
		game.label(Vector2(362,39),status,9,Color("#ff9c88"))
	if game.intro.reading():
		game.intro.paint_card(game)
		return
	if not game.dialog.is_empty():
		game.draw_dialogue()
		return
	var prompt := fit(hint(game),426,10)
	if not prompt.is_empty():
		var width := ThemeDB.fallback_font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		var left := floorf((480-width)/2)
		game.draw_rect(Rect2(left-8,BOTTOM_Y,width+16,18),Color("#17232bdf"))
		game.label(Vector2(left,257),prompt,10)
	if game.crime.robbery>=0:
		game.draw_rect(Rect2(174,239,132*minf(1,game.crime.robbery_progress/3),2),game.GOLD)
