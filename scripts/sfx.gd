class_name Sfx
extends Node
## Small voice pool with per-sound rate limits, plus engine and music loops.

const GAP := {"shot": 0.045, "hit": 0.05, "zap": 0.08, "boom": 0.06, "pickup": 0.05, "hurt": 0.35, "warn": 0.9, "flame": 0.12, "saw": 0.12, "clang": 0.08}

## These skip the fight bus so they are always heard over the guns.
const CUES := ["pickup", "levelup", "select", "hurt", "boost", "horn", "warn", "evolve", "gameover", "bigboom"]

var muted := false
var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _engine := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _time := 0.0


func _ready() -> void:
	# headroom plus a limiter, so big fights stay loud without distorting
	AudioServer.set_bus_volume_db(0, -4.0)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -5.0
	AudioServer.add_bus_effect(0, lim)
	# guns and blasts share a bus that eases itself down as a fight fills up
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Fight")
	AudioServer.set_bus_send(1, "Master")
	AudioServer.set_bus_volume_db(1, -3.0)
	var comp := AudioEffectCompressor.new()
	comp.threshold = -22.0
	comp.ratio = 5.0
	comp.attack_us = 4000.0
	comp.release_ms = 180.0
	AudioServer.add_bus_effect(1, comp)
	for f in ["shot", "shotgun", "boom", "bigboom", "zap", "harpoon", "rocket", "pickup", "levelup", "select", "hit", "clang", "flame", "saw", "hurt", "boost", "horn", "warn", "evolve", "gameover", "laser"]:
		_streams[f] = load("res://assets/audio/%s.wav" % f)
	for i in 20:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	add_child(_engine)
	add_child(_music)
	var e: AudioStreamWAV = load("res://assets/audio/engine.wav").duplicate()
	e.loop_mode = AudioStreamWAV.LOOP_FORWARD
	e.loop_end = int(e.get_length() * e.mix_rate)
	_engine.stream = e
	_engine.volume_db = -19.0
	var m: AudioStreamOggVorbis = load("res://assets/audio/music.ogg")
	m.loop = true
	_music.stream = m
	_music.volume_db = -11.0
	_engine.play()
	_music.play()


func _process(dt: float) -> void:
	_time += dt


func play(id: String, db := 0.0, vary := 0.08, pitch := 1.0) -> void:
	if _time - float(_last.get(id, -9.0)) < float(GAP.get(id, 0.02)):
		return
	_last[id] = _time
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _streams[id]
	v.bus = "Master" if CUES.has(id) else "Fight"
	v.volume_db = db
	v.pitch_scale = maxf(pitch * randf_range(1.0 - vary, 1.0 + vary), 0.05)
	v.play()


func engine(pitch: float) -> void:
	_engine.pitch_scale = clampf(pitch, 0.4, 2.5)


func duck(on: bool) -> void:
	_music.volume_db = -19.0 if on else -11.0
	_engine.volume_db = -40.0 if on else -19.0


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
