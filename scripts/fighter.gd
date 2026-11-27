extends RefCounted

enum Kind { BRAWLER, RUNNER, HEAVY }
enum Phase { APPROACH, WINDUP, LUNGE, RECOVER }

const TYPES := {
	Kind.BRAWLER: {"speed": 43.0, "reach": 18.0, "tell": 0.36, "recover": 0.51, "color": Color("#ae614d")},
	Kind.RUNNER: {"speed": 66.0, "reach": 45.0, "tell": 0.49, "recover": 0.55, "color": Color("#bda15c")},
	Kind.HEAVY: {"speed": 38.0, "reach": 28.0, "tell": 0.76, "recover": 0.93, "color": Color("#956b9c")}
}
const LUNGE_TIME := 0.24
const LUNGE_SPEED := 205.0
const HEAVY_RADIUS := 34.0

var kind: Kind
var phase := Phase.APPROACH
var pos: Vector2
var direction := Vector2.DOWN
var hp: int
var max_hp: int
var damage: int
var style: Dictionary
var phase_time := 0.0
var cooldown: float
var hit_flash := 0.0
var guard_flash := 0.0
var lunge_hit := false

func _init(type: Kind, spawn: Vector2, hearts: int, first_attack_delay: float, force: int = 1) -> void:
	kind = type
	pos = spawn
	hp = hearts
	max_hp = hearts
	damage = force
	cooldown = first_attack_delay
	style = TYPES[kind]

func guarding() -> bool:
	return kind == Kind.HEAVY and phase == Phase.WINDUP

func wind_up(toward: Vector2) -> void:
	if not toward.is_zero_approx():
		direction = toward
	phase = Phase.WINDUP
	phase_time = style.tell

func recover() -> void:
	phase = Phase.RECOVER
	phase_time = style.recover
