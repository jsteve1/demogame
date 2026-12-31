extends Node
## Plays the game by itself. Run with:
##   godot --fixed-fps 30 --path . -- --bot [--secs=300] [--shots=DIR] [--every=20] [--god] [--seed=1] [--level=9] [--die=5] [--dist=5500] [--at=480]
##   --smart     builds up a few weapons instead of picking at random
##   --perf      real-time frame rate, printed every 10 seconds (leave out --fixed-fps)
##   --wav=FILE  records everything the game sends to the speakers
## Prints progress, saves screenshots, and exits when the run ends.

var g
var secs := 300.0
var every := 20.0
var shots := ""
var god := false
var die_at := INF
var skip := 0.0
var warp := 1
var _next := 0.0
var _clock := 0.0
var _wait := 0
var _splash := false
var _frames := 0
var _name := ""
var perf := false
var smart := false
var wav := ""
var at := 0.0
var _rec: AudioEffectRecord
var _ms: Array[float] = []
var _cpu := 0.0
var _gpu := 0.0
var _foes := 0
var _last := 0


func _ready() -> void:
	seed(1)
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"--secs": secs = float(kv[1])
			"--every": every = float(kv[1])
			"--shots": shots = kv[1]
			"--god": god = true
			"--die": die_at = float(kv[1])
			"--dist": skip = float(kv[1])
			"--level": warp = int(kv[1])
			"--seed": seed(int(kv[1]))
			"--perf": perf = true
			"--smart": smart = true
			"--wav": wav = kv[1]
			"--at": at = float(kv[1])
	_next = every
	# only draw the frames we keep, so full runs stay quick without a GPU
	if shots != "":
		RenderingServer.render_loop_enabled = false
	if perf:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		print("GPU %s, %s" % [RenderingServer.get_video_adapter_name(), get_window().size])
	if wav != "":
		_rec = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, _rec)
		_rec.set_recording_active(true)


func _measure() -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_ms.append((now - _last) / 1000.0)
		_cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_foes = maxi(_foes, g.horde.foes.size())
	_last = now
	var sum := 0.0
	for m in _ms:
		sum += m
	if sum < 10000.0:
		return
	var n := _ms.size()
	_ms.sort()
	print("PERF t=%d fps=%d p99=%.1fms worst=%.1fms over16=%d cpu=%.1fms gpu=%.1fms foes=%d calls=%d" % [g.time, n * 1000.0 / sum, _ms[int(n * 0.99)], _ms[-1], _ms.filter(func(m: float) -> bool: return m > 16.7).size(), _cpu / n, _gpu / n, _foes, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_ms.clear()
	_cpu = 0.0
	_gpu = 0.0
	_foes = 0


func _end() -> void:
	if _rec:
		_rec.set_recording_active(false)
		_rec.get_recording().save_to_wav(wav)
		_rec = null
	get_tree().quit()


func _process(dt: float) -> void:
	if perf:
		_measure()
	_frames += 1
	_clock += dt
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_save(_name)
		return
	match g.state:
		g.TITLE:
			if _frames == 40:
				_snap("title")
			elif _frames > 45:
				g.start()
				g.world.dist = skip
				if at > 0.0:
					g.time = at
					_next = at + every
				if warp > 1:
					g.level = warp
					g.pending = 1
					g.time = maxf(at, warp * 9.0)
					for id: String in ["scatter", "flame", "arc", "hornet"]:
						g.owned[id] = 3
		g.PLAY:
			_drive()
			if shots != "" and g.hud._splash_t > 0.0 and g.hud._splash_t < 1.6 and not _splash:
				_splash = true
				_snap("splash_%d" % g.rig.stage)
				return
			if g.time > _next:
				_next += every
				print("t=%d lv=%d hp=%d/%d kills=%d foes=%d dist=%d own=%s evo=%s" % [g.time, g.level, g.rig.hp, g.stats.max_hp, g.horde.kills, g.horde.foes.size(), g.world.dist, g.owned, g.evolved.keys()])
				_snap("play_%03d" % int(g.time))
			if god:
				g.rig.hp = g.stats.max_hp
			if g.time > die_at:
				g.rig.hurt(99999.0)
			if g.time > secs:
				print("BOT DONE time limit")
				_end()
		g.LEVEL:
			if _name != "level_%d" % g.level and g.level in [2, 5, 12]:
				_wait = 12
				_name = "level_%d" % g.level
				return
			var cards: Array = g.hud._cards.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
			var pick: Dictionary = cards[0].o
			if smart:
				cards.sort_custom(func(a: UpgradeCard, b: UpgradeCard) -> bool: return _worth(a.o) > _worth(b.o))
				pick = cards[0].o
			for c: UpgradeCard in cards:
				if c.o.kind == "evo":
					pick = c.o
			g.choose(pick)
		g.DEAD:
			if g.hud.over:
				print("BOT DEAD t=%.1f lv=%d kills=%d dist=%d own=%s" % [g.time, g.level, g.horde.kills, g.world.dist, g.owned])
				if shots != "" and _name != "over":
					_snap("over")
				else:
					_end()


## Roughly what a sensible player picks: a few strong weapons, their partners, then hull.
func _worth(o: Dictionary) -> float:
	var d: Dictionary = Upgrades.DB[o.id]
	var guns := 0
	for id: String in g.owned:
		if d.type == "gear" and Upgrades.DB[id].get("need", "") == o.id:
			return 6.0
		guns += 1 if Upgrades.DB[id].type == "weapon" else 0
	if d.type == "weapon":
		return 5.0 + g.owned.get(o.id, 0) * 0.2 if o.kind == "up" else 7.0 if guns < 3 else 2.0
	return {plates = 5.5, wrench = 5.2, hotload = 5.4, coolant = 5.3, auntie = 4.5}.get(o.id, 3.0)


## A mediocre driver: dodges what is ahead and shakes off boarders.
func _drive() -> void:
	var rig: Rig = g.rig
	var want := 0.0
	var best := INF
	for lane in range(-10, 11, 2):
		var cost := absf(lane - rig.x) * 0.25 + absf(lane) * 0.05
		for t: World.Thing in g.world.things:
			var dz := rig.z - 10.0 - t.p.z
			if dz > -8.0 and dz < 60.0 and absf(t.p.x - lane) < t.r + 3.2:
				cost += -6.0 if t.kind == "repair" else 20.0
		for s: Horde.Shell in g.horde.shells:
			if s.arc and absf(s.b.x - lane) < s.r + 2.5:
				cost += 8.0
		if cost < best:
			best = cost
			want = lane
	rig.steer = Vector2(clampf((want - rig.x) * 0.6, -1, 1), 0)
	for e: Horde.Foe in g.horde.foes:
		if e.aboard:
			rig.steer.x = signf(sin(g.time * 2.2))
			break
	rig.boost_pressed = g.horde.foes.size() > 12 or best > 15.0


func _snap(n: String) -> void:
	_name = n
	if shots != "":
		RenderingServer.render_loop_enabled = true
		_wait = 3


func _save(n: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))
	print("DRAW %s calls=%d tris=%d" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	RenderingServer.render_loop_enabled = false
