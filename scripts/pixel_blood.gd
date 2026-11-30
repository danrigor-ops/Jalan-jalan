extends RefCounted
## Cosmetic-only pixel blood. Settings persist separately from campaign saves.
const SETTINGS_PATH := "user://preferences.cfg"
const MAX_PARTICLES := 192
const MAX_STAINS := 48
const COLORS := [Color("#b9414f"),Color("#962c42"),Color("#6b2339")]
var enabled := true
var particles: Array[Dictionary] = []
var stains: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func load_settings() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		enabled = bool(settings.get_value("visuals","gore",true))
	if not enabled: clear()

func set_enabled(value: bool, persist: bool = true) -> void:
	enabled = value
	if not enabled: clear()
	if persist:
		var settings := ConfigFile.new()
		settings.load(SETTINGS_PATH)
		settings.set_value("visuals","gore",enabled)
		var error := settings.save(SETTINGS_PATH+".tmp")
		if error == OK: error = DirAccess.rename_absolute(SETTINGS_PATH+".tmp",SETTINGS_PATH)
		if error != OK: push_warning("Could not save gore preference: %s" % error_string(error))

func clear() -> void:
	particles.clear()
	stains.clear()

func space(game) -> String:
	return "%d:%s" % [game.district,game.chapter.room]

func emit_hit(game, point: Vector2, direction: Vector2, fatal: bool = false, force: float = 1.0) -> void:
	if not enabled: return
	var tag := space(game)
	var count := clampi(roundi((18 if fatal else 8)*force),4,30)
	var forward := direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	for i in count:
		var velocity := forward*rng.randf_range(20,65)*force + Vector2(rng.randf_range(-24,24),rng.randf_range(-50,12))
		particles.append({"pos":point-Vector2(0,8),"velocity":velocity,"left":rng.randf_range(0.24,0.55),"space":tag,"size":rng.randi_range(1,2),"color":COLORS[i%COLORS.size()]})
	while particles.size()>MAX_PARTICLES: particles.pop_front()
	var pixels: Array[Rect2] = []
	for i in (9 if fatal else 4):
		pixels.append(Rect2(rng.randi_range(-7,7),rng.randi_range(-3,3),rng.randi_range(1,4),rng.randi_range(1,2)))
	stains.append({"pos":point,"pixels":pixels,"space":tag,"left":14.0 if fatal else 8.0})
	while stains.size()>MAX_STAINS: stains.pop_front()

func tick(dt: float) -> void:
	if not enabled: return
	for i in range(particles.size()-1,-1,-1):
		var particle: Dictionary = particles[i]
		particle.left -= dt
		if particle.left<=0:
			particles.remove_at(i)
			continue
		particle.pos += particle.velocity*dt
		particle.velocity += Vector2(0,100)*dt
	for i in range(stains.size()-1,-1,-1):
		stains[i].left -= dt
		if stains[i].left<=0: stains.remove_at(i)

func paint_stains(game) -> void:
	if not enabled: return
	var tag := space(game)
	for stain in stains:
		if stain.space != tag: continue
		var color := COLORS[2]
		color.a = minf(1.0,stain.left/2.0)*0.85
		for pixel: Rect2 in stain.pixels:
			game.draw_rect(Rect2(stain.pos.round()+pixel.position,pixel.size),color)

func paint_particles(game) -> void:
	if not enabled: return
	var tag := space(game)
	for particle in particles:
		if particle.space == tag:
			game.draw_rect(Rect2(particle.pos.round(),Vector2.ONE*particle.size),particle.color)
