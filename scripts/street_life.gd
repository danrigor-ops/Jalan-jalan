extends RefCounted

var traffic: Array[Dictionary] = []
var walkers: Array[Dictionary] = []

func _init(port: bool) -> void:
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
			walkway(Vector2(564, 410), Vector2(822, 410), 24, Color("#ac9a68"), 44)
		]

func walkway(start: Vector2, finish: Vector2, speed: float, color: Color, offset: float) -> Dictionary:
	return {
		"start": start, "finish": finish, "offset": offset,
		"pos": start.move_toward(finish, offset), "direction": start.direction_to(finish),
		"speed": speed, "color": color, "stride": 0.0
	}

func tick(dt: float, parked_saga: Vector2, player: Vector2) -> void:
	for walker in walkers:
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
		var next := Vector2(wrapf(position.x + vehicle.speed * dt, -30.0, 990.0), position.y)
		var blocked := getting_closer(position, next, parked_saga, 44.0, 19.0)
		blocked = blocked or getting_closer(position, next, player, 29.0, 13.0)
		for walker in walkers:
			if getting_closer(position, next, walker.pos, 31.0, 14.0):
				blocked = true
				break
		for other in traffic:
			if other.pos != position and getting_closer(position, next, other.pos, 38.0, 10.0):
				blocked = true
				break
		if not blocked:
			vehicle.pos = next

func blocks(position: Vector2, next: Vector2, driving: bool) -> bool:
	for vehicle in traffic:
		if getting_closer(position, next, vehicle.pos, 31.0 if driving else 19.0, 15.0 if driving else 9.0):
			return true
	if driving:
		for walker in walkers:
			if next.distance_squared_to(walker.pos) < 16.0 * 16.0 and next.distance_squared_to(walker.pos) < position.distance_squared_to(walker.pos):
				return true
	return false

func getting_closer(position: Vector2, next: Vector2, target: Vector2, across: float, down: float) -> bool:
	var offset := (next - target).abs()
	return offset.x < across and offset.y < down and next.distance_squared_to(target) < position.distance_squared_to(target)
