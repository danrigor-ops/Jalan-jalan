extends RefCounted

const Town = preload("res://scripts/pekan_lama.gd")
const Port = preload("res://scripts/pelabuhan_besar.gd")

enum Stage { BRIEFING, LOAD, KASET, KOPITIAM, COMPLETE }

const SECONDS := 36.0
const CHARTER_PAY := 200
const CONTRACT_PAY := 240

var stage := Stage.BRIEFING
var remaining := 0.0

func in_port() -> bool:
	return stage == Stage.BRIEFING or stage == Stage.LOAD

func running() -> bool:
	return stage == Stage.KASET or stage == Stage.KOPITIAM

func is_raining() -> bool:
	return stage == Stage.LOAD or running()

func target(contract: bool) -> Vector2:
	match stage:
		Stage.BRIEFING:
			return Port.OFFICE
		Stage.LOAD:
			return Port.COOP if contract else Port.WAREHOUSE
		Stage.KASET:
			return Town.KASET
		Stage.KOPITIAM:
			return Town.SHOP
	return Vector2.ZERO

func objective(contract: bool) -> String:
	match stage:
		Stage.BRIEFING:
			return "High Water  /  Speak to Elaine"
		Stage.LOAD:
			return "Load the Saga at Koperasi Bayu" if contract else "Load the Saga at Gudang 3"
		Stage.KASET:
			return "Drop the cartons at Kaset 97"
		Stage.KOPITIAM:
			return "Drop the last cartons at Kopitiam Lim"
	return ""

func start() -> void:
	stage = Stage.KASET
	remaining = SECONDS

func tick(dt: float) -> bool:
	if not running():
		return false
	remaining = maxf(0.0, remaining - dt)
	if remaining > 0.0:
		return false
	stage = Stage.LOAD
	return true

func checkpoint() -> int:
	return Stage.LOAD if running() else int(stage)

func restore(saved: int) -> void:
	stage = clampi(saved, Stage.BRIEFING, Stage.COMPLETE) as Stage
	if running():
		stage = Stage.LOAD

static func draw_rain(canvas: Node2D, view: Vector2, clock: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view), Color("#173f5626"))
	for index in 55:
		var speed := 92.0 + (index % 5) * 21.0
		var x := fposmod(index * 71.0 - clock * speed * 0.31, view.x)
		var y := fposmod(index * 29.0 + clock * speed, view.y)
		var start_at := Vector2(x, y).round()
		canvas.draw_line(start_at, start_at + Vector2(-2, 5 + index % 4), Color("#b5dded60"))
