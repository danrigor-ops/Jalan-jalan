extends RefCounted

const RESPAWN_SECONDS := 26.0
const WALKER_HIT_RADIUS := 16.0
const Town = preload("res://scripts/pekan_lama.gd")
const Port = preload("res://scripts/pelabuhan_besar.gd")
var in_port := false

var traffic: Array[Dictionary] = []
var walkers: Array[Dictionary] = []
var impact_points: Array[Vector2] = []

func _init(port: bool) -> void:
	in_port = port
	var scale := 0.83 if port else 1.0
	traffic = [
		{"pos": Vector2(84, 184), "speed": 67.0 * scale, "color": Color("#679b97")},
		{"pos": Vector2(523, 184), "speed": 67.0 * scale, "color": Color("#b07562")},
		{"pos": Vector2(329, 253), "speed": -76.0 * scale, "color": Color("#8a83a8")},
		{"pos": Vector2(781, 253), "speed": -76.0 * scale, "color": Color("#d3a963")}
	]
	if port:
		walkers = [
			walkway(Vector2(154, 159), Vector2(421, 159), 30, Color("#a9946e"), 35),
			walkway(Vector2(380, 281), Vector2(698, 281), 24, Color("#719d92"), 104),
			walkway(Vector2(590, 422), Vector2(809, 422), 27, Color("#b58391"), 0)
		]
	else:
		walkers = [
			walkway(Vector2(60, 160), Vector2(393, 160), 25, Color("#b68261"), 81),
			walkway(Vector2(531, 160), Vector2(906, 160), 30, Color("#759d89"), 15),
			walkway(Vector2(116, 281), Vector2(402, 281), 27, Color("#aa839e"), 131),
			walkway(Vector2(408, 157), Vector2(408, 281), 23, Color("#8ca8b9"), 73),
			walkway(Vector2(564, 410), Vector2(822, 410), 24, Color("#ac9a68"), 44),
			walkway(Vector2(165, 650), Vector2(435, 650), 27, Color("#ad7281"), 35),
			walkway(Vector2(166, 786), Vector2(438, 786), 24, Color("#9f9362"), 106),
			walkway(Vector2(167, 653), Vector2(167, 561), 26, Color("#719db6"), 35),
			walkway(Vector2(529, 650), Vector2(795, 650), 24, Color("#7b84a6"), 5),
			walkway(Vector2(530, 787), Vector2(795, 787), 28, Color("#728e83"), 115),
			walkway(Vector2(534, 1019), Vector2(796, 1019), 26, Color("#ab8d63"), 166),
			walkway(Vector2(526, 995), Vector2(526, 1136), 29, Color("#b48179"), 65),
			walkway(Vector2(214, 1233), Vector2(787, 1233), 22, Color("#6f9694"), 265)
		]
		traffic.append({"pos": Vector2(248, 581), "speed": 71.0, "color": Color("#b58063"), "loop": Town.SOUTH_ROAD})
		traffic.append({"pos": Vector2(688, 620), "speed": -73.0, "color": Color("#6d9b88"), "loop": Town.SOUTH_ROAD})
		traffic.append({"pos": Vector2(284, 1058), "speed": 62.0, "color": Color("#a19db4"), "loop": Town.JETTY_ROAD})
		traffic.append({"pos": Vector2(669, 1098), "speed": -66.0, "color": Color("#be9662"), "loop": Town.JETTY_ROAD})

	# Every class appears in town traffic; the port favours working vehicles.
	var models := [2,7,4,0] if port else [6,3,4,1,0,5,2,7]
	for i in walkers.size():
		walkers[i]["person"] = i%8
	for i in traffic.size():
		traffic[i]["model"] = models[i%models.size()]

func walkway(start: Vector2, finish: Vector2, speed: float, color: Color, offset: float) -> Dictionary:
	return {
		"start": start, "finish": finish, "offset": offset,
		"pos": start.move_toward(finish, offset), "direction": start.direction_to(finish),
		"speed": speed, "color": color, "stride": 0.0, "fallen": 0.0
	}

func tick(dt: float, parked_saga: Vector2, player: Vector2, extra_parked: Array[Vector2] = []) -> void:
	for walker in walkers:
		if walker.fallen > 0.0:
			walker.fallen = maxf(0.0, walker.fallen - dt)
			if walker.fallen > 0.0:
				continue
			var spawn: Vector2 = walker.start
			if spawn.distance_to(player) < 118.0 or spawn.distance_to(parked_saga) < 45.0:
				walker.fallen = 1.0
				continue
			walker.pos = spawn
			walker.offset = 0.0
		if walker.get("fear",0.0) > 0:
			walker.fear = maxf(0,walker.fear-dt)
			var escape: Vector2 = player.direction_to(walker.pos)
			var flee: Vector2 = walker.pos + escape*68*dt
			if (Port.open_at(flee,5) if in_port else Town.open_at(flee,5)): walker.pos = flee
			walker.direction = escape
			walker.stride += dt*18
			continue
		var length: float = walker.start.distance_to(walker.finish)
		var offset: float = fposmod(walker.offset + walker.speed * dt, length * 2.0)
		var next: Vector2 = walker.start.lerp(walker.finish, 1.0 - absf(1.0 - offset / length))
		if next.distance_to(parked_saga) < 19.0 and next.distance_to(parked_saga) < walker.pos.distance_to(parked_saga):
			walker.stride = 0.0
			continue
		walker.direction = walker.pos.direction_to(next)
		walker.pos = next
		walker.offset = offset
		walker.stride += dt * 12.0
	for vehicle in traffic:
		var position: Vector2 = vehicle.pos
		var lane: Rect2 = vehicle.get("loop", Rect2(-30, 0, 1020, 0))
		var next := Vector2(wrapf(position.x + vehicle.speed * dt, lane.position.x, lane.end.x), position.y)
		var blocked := getting_closer(position, next, parked_saga, 44.0, 19.0)
		blocked = blocked or getting_closer(position, next, player, 29.0, 13.0)
		for parked in extra_parked:
			blocked = blocked or getting_closer(position,next,parked,44.0,19.0)
		for walker in walkers:
			if walker.fallen <= 0.0 and getting_closer(position, next, walker.pos, 31.0, 14.0):
				blocked = true
				break
		for other in traffic:
			if other.pos != position and getting_closer(position, next, other.pos, 38.0, 10.0):
				blocked = true
				break
		if not blocked:
			vehicle.pos = next

func blocks(position: Vector2, next: Vector2, driving: bool, allow_impact: bool = false) -> bool:
	for vehicle in traffic:
		if getting_closer(position, next, vehicle.pos, 31.0 if driving else 19.0, 15.0 if driving else 9.0):
			return true
	if driving and not allow_impact:
		for walker in walkers:
			if walker.fallen <= 0.0 and getting_closer(position, next, walker.pos, WALKER_HIT_RADIUS, WALKER_HIT_RADIUS):
				return true
	return false

func hit_walkers(start: Vector2, finish: Vector2) -> bool:
	impact_points.clear()
	var hit := false
	for walker in walkers:
		if walker.fallen <= 0.0 and strikes(walker.pos, start, finish):
			impact_points.append(walker.pos)
			walker.fallen = RESPAWN_SECONDS
			walker.direction = start.direction_to(finish)
			hit = true
	return hit

static func strikes(point: Vector2, start: Vector2, finish: Vector2) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(point, start, finish)
	var offset := point - closest
	return offset.length_squared() <= WALKER_HIT_RADIUS * WALKER_HIT_RADIUS \
		and (finish - start).dot(point - start) >= 0.0

func getting_closer(position: Vector2, next: Vector2, target: Vector2, across: float, down: float) -> bool:
	var offset := (next - target).abs()
	return offset.x < across and offset.y < down and next.distance_squared_to(target) < position.distance_squared_to(target)
