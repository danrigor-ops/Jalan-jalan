extends Node

enum Effect { PUNCH, IMPACT, GUARD, DODGE, IGNITION, BUMP, CASH, GUNSHOT }

const DISTRICT_TRACKS := [
	preload("res://assets/audio/pekan_lama.ogg"),
	preload("res://assets/audio/pelabuhan_besar.ogg")
]
const EFFECT_STREAMS := [
	preload("res://assets/audio/punch.wav"),
	preload("res://assets/audio/impact.wav"),
	preload("res://assets/audio/guard.wav"),
	preload("res://assets/audio/dodge.wav"),
	preload("res://assets/audio/ignition.wav"),
	preload("res://assets/audio/bump.wav"),
	preload("res://assets/audio/cash.wav"),
	preload("res://assets/audio/gunshot.wav")
]
const ENGINE_STREAM = preload("res://assets/audio/engine.ogg")
const SILENT_DB := -60.0

var enabled := true
var music: Array[AudioStreamPlayer] = []
var effects: Array[AudioStreamPlayer] = []
var engine: AudioStreamPlayer
var siren: AudioStreamPlayer

func _ready() -> void:
	for stream: AudioStreamOggVorbis in DISTRICT_TRACKS:
		music.append(make_loop(stream))
	for stream: AudioStreamWAV in EFFECT_STREAMS:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = -9.0
		add_child(player)
		effects.append(player)
	engine = make_loop(ENGINE_STREAM)
	siren = AudioStreamPlayer.new()
	var alarm := preload("res://assets/audio/siren.wav").duplicate() as AudioStreamWAV
	alarm.loop_mode = AudioStreamWAV.LOOP_FORWARD
	alarm.loop_begin = 0
	alarm.loop_end = alarm.data.size()/2
	siren.stream = alarm
	siren.volume_db = SILENT_DB
	add_child(siren)

func make_loop(stream: AudioStreamOggVorbis) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var loop := stream.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	player.stream = loop
	player.volume_db = SILENT_DB
	add_child(player)
	return player

func play_effect(effect: Effect) -> void:
	if not enabled: return
	effects[effect].play()

func update_mix(dt: float, district: int, in_game: bool, subdued: bool, driving: bool, speed: float) -> void:
	for index in music.size():
		var active := in_game and index == district
		var volume := SILENT_DB
		if active:
			volume = -22.0 if subdued else -15.0
		mix_loop(music[index], active, volume, dt * 75.0)
	var throttle := clampf(speed / 220.0, 0.0, 1.0)
	engine.pitch_scale = lerpf(0.82, 1.62, throttle)
	var engine_active := in_game and driving and not subdued
	mix_loop(engine, engine_active, lerpf(-28.0, -19.0, throttle) if engine_active else SILENT_DB, dt * 170.0)

func mix_loop(player: AudioStreamPlayer, active: bool, target_db: float, step: float) -> void:
	if not enabled:
		player.stop()
		return
	if active and not player.playing:
		player.play()
	player.volume_db = move_toward(player.volume_db, target_db, step)
	if not active and player.volume_db <= SILENT_DB and player.playing:
		player.stop()

func wanted_mix(active: bool, dt: float) -> void:
	mix_loop(siren,active,-24.0 if active else SILENT_DB,dt*100)

func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
