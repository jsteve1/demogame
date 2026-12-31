class_name Game
extends Node3D
## Owns the run: state, input, camera, XP and level-ups.

const TITLE := 0
const PLAY := 1
const LEVEL := 2
const PAUSE := 3
const DEAD := 4
const STAGES: Array[Dictionary] = [
	{level = 1, name = "JUNKER", line = ""},
	{level = 8, name = "ROAD CAPTAIN", line = "Leather on. Both barrels loaded. Armored rig online."},
	{level = 18, name = "HALF MACHINE", line = "Half man. Half steel. Shoulder burner lit."},
]
const SAVE := "user://hellhaul.cfg"

var state := TITLE
var time := 0.0
var level := 1
var xp := 0
var pending := 0
var rerolls := 2
var owned := {}
var evolved := {}
var stats := {}
var best := {dist = 0.0, kills = 0, time = 0.0}
var new_best := false

var world: World
var rig: Rig
var horde: Horde
var arsenal: Arsenal
var fx: Fx
var sfx: Sfx
var hud: Hud
var cam := Camera3D.new()
var zoom := 1.0
var bot: Node
var keep_best := true ## tests turn this off so they never touch the real record
var _cam_x := 0.0
var _t := 0.0
var _slow := 1.0
var _dead_t := 0.0
var _boom_t := 0.0


func _ready() -> void:
	_bind()
	stats = Upgrades.stats(owned)
	fx = Fx.new()
	sfx = Sfx.new()
	world = World.new()
	rig = Rig.new()
	horde = Horde.new()
	arsenal = Arsenal.new()
	for n: Node in [fx, sfx, world, rig, horde, arsenal]:
		if "g" in n:
			n.set("g", self)
		add_child(n)
	cam.fov = 58.0
	cam.far = 420.0
	cam.near = 0.5
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.g = self
	layer.add_child(hud)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		for k: String in best:
			best[k] = cfg.get_value("best", k, best[k])
	owned = {chatter = 3, arc = 1, hornet = 3, moth = 1, tick = 1, plow = 1}
	arsenal.sync()
	if OS.get_cmdline_user_args().has("--bot"):
		bot = load("res://tests/bot.gd").new()
		bot.set("g", self)
		add_child(bot)


func _bind() -> void:
	var keys := {
		left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], up = [KEY_W, KEY_UP], down = [KEY_S, KEY_DOWN],
		boost = [KEY_SPACE, KEY_SHIFT], pause = [KEY_ESCAPE, KEY_P], mute = [KEY_M], reroll = [KEY_R], full = [KEY_F11],
	}
	for a: String in keys:
		InputMap.add_action(a, 0.25)
		for k: Key in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for p: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = p[1]
		e.axis_value = p[2]
		InputMap.action_add_event(p[0], e)
	for p: Array in [["boost", JOY_BUTTON_A], ["pause", JOY_BUTTON_START], ["reroll", JOY_BUTTON_X]]:
		var e := InputEventJoypadButton.new()
		e.button_index = p[1]
		InputMap.action_add_event(p[0], e)


func start() -> void:
	time = 0.0
	level = 1
	xp = 0
	pending = 0
	rerolls = 2
	_slow = 1.0
	new_best = false
	owned = {chatter = 1}
	evolved = {}
	rig.stage = 0 # before _restat, or the last run's form bonus carries over
	_restat()
	world.reset()
	horde.reset()
	arsenal.reset()
	fx.clear()
	rig.reset()
	arsenal.sync()
	state = PLAY
	sfx.duck(false)
	sfx.play("horn", -8.0, 0.0)
	hud.refresh()


func _restat() -> void:
	var before: float = stats.max_hp
	stats = Upgrades.stats(owned)
	# each stage toughens the whole rig
	stats.max_hp += rig.stage * 50.0
	stats.armor += rig.stage
	stats.dmg += rig.stage * 0.15
	rig.hp = minf(rig.hp + maxf(stats.max_hp - before, 0.0), stats.max_hp)


## Driver and rig transform together at set levels.
func _check_stage() -> void:
	var n := rig.stage
	while n + 1 < STAGES.size() and level >= STAGES[n + 1].level:
		n += 1
	if n == rig.stage:
		return
	rig.set_stage(n)
	_restat()
	rig.heal(stats.max_hp * 0.5)
	hud.splash()
	_slow = 0.25
	sfx.play("evolve", -2.0, 0.0, 0.8)
	var at := Vector3(rig.x, 1.0, rig.z)
	fx.explosion(at, 9.0, Fx.FIRE)
	fx.ring(at, 26.0, 0.45, Color(1, 0.6, 0.25, 0.35))
	horde.blast(at, 24.0, 120.0 * n, 30.0)


func need() -> int:
	return 4 + level * 3 + int(level * level * 0.3)


func gain(v: int) -> void:
	xp += v
	sfx.play("pickup", -17.0, 0.04, 0.8 + 0.6 * float(xp) / need())
	while xp >= need():
		xp -= need()
		level += 1
		pending += 1


## Elite and boss drops: a crate that hands out free upgrades.
func salvage(p: Vector3) -> void:
	world.pull_all()
	fx.text(p, "SALVAGE!", Look.LIME, 1.8)
	pending += 1


func choose(o: Dictionary) -> void:
	var id: String = o.id
	if id == "patch":
		rig.heal(40.0)
	elif o.kind == "evo":
		evolved[id] = true
		sfx.play("evolve", -4.0, 0.0)
		hud.banner(Upgrades.DB[id].evo.to_upper(), Look.PINK)
	else:
		owned[id] = owned.get(id, 0) + 1
		_restat()
	arsenal.sync()
	sfx.play("select", -6.0)
	pending -= 1
	if pending > 0:
		hud.show_cards(Upgrades.offer(self))
	else:
		state = PLAY
		sfx.duck(false)
		hud.refresh()
		_check_stage()


func reroll() -> void:
	if rerolls > 0 and state == LEVEL:
		rerolls -= 1
		sfx.play("select", -6.0)
		hud.show_cards(Upgrades.offer(self))


func die() -> void:
	state = DEAD
	_dead_t = 0.0
	_slow = 0.35
	sfx.play("bigboom")
	sfx.play("gameover", -5.0, 0.0)
	fx.explosion(Vector3(rig.x, 2, rig.z - 6), 9.0)
	new_best = world.dist > best.dist
	best.dist = maxf(best.dist, world.dist)
	best.kills = maxi(best.kills, horde.kills)
	best.time = maxf(best.time, time)
	var cfg := ConfigFile.new()
	for k: String in best:
		cfg.set_value("best", k, best[k])
	if bot == null and keep_best:
		cfg.save(SAVE)


func toggle_pause() -> void:
	if state == PLAY:
		state = PAUSE
	elif state == PAUSE:
		state = PLAY
	else:
		return
	sfx.duck(state == PAUSE)
	hud.refresh()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		toggle_pause()
	elif e.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif e.is_action_pressed("reroll"):
		reroll()
	elif e.is_action_pressed("full"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif e.is_action_pressed("boost") and state == PLAY:
		rig.boost_pressed = true
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(zoom - 0.06, 0.75)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(zoom + 0.06, 1.6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == PLAY and bot == null:
		toggle_pause()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_t += dt
	match state:
		TITLE:
			fx.drift = 34.0
			rig.vx = cos(_t * 0.5) * 1.5
			rig.x = sin(_t * 0.5) * 3.0
			rig.tail_x = lerpf(rig.tail_x, rig.x, dt * 3.0)
			rig._t += dt
			rig.pose(dt)
			world.tick(dt, 34.0)
			fx.tick(dt)
			sfx.engine(1.1)
		PLAY:
			_slow = move_toward(_slow, 1.0, dt * 0.35)
			_play(dt * _slow)
		DEAD:
			_dead_t += dt
			_slow = lerpf(_slow, 1.0, dt * 0.5)
			var d := dt * _slow
			rig.speed = lerpf(rig.speed, 0.0, d * 0.9)
			rig.vx = lerpf(rig.vx, 0.0, d * 2.0)
			rig._t += d * rig.speed / 34.0
			rig.pose(d)
			fx.drift = rig.speed
			world.tick(d, rig.speed)
			horde.tick(d)
			_boom_t -= d
			if _boom_t < 0.0 and _dead_t < 4.0:
				_boom_t = 0.2
				fx.explosion(rig.trailer.global_transform * Vector3(randf_range(-2, 2), 2.5, randf_range(-4, 14)), randf_range(3, 6))
				fx.debris(Vector3(rig.x, 2, rig.z), Look.TEAL, 3, 14.0)
				sfx.play("boom", -8.0)
			fx.tick(d)
			sfx.engine(0.4 + rig.speed / 50.0)
			if _dead_t > 2.2 and not hud.over:
				hud.over = true
				hud.refresh()
	_camera(dt)


func _play(dt: float) -> void:
	time += dt
	if bot == null:
		rig.steer = Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
		arsenal.focus = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var m := get_viewport().get_mouse_position()
		var hit: Variant = Plane.PLANE_XZ.intersects_ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
		if hit != null:
			arsenal.focus_at = hit
	rig.tick(dt)
	fx.drift = rig.speed
	world.tick(dt, rig.speed)
	_hazards()
	horde.tick(dt)
	if state == PLAY:
		arsenal.tick(dt)
	fx.tick(dt)
	if pending > 0 and state == PLAY:
		state = LEVEL
		sfx.duck(true)
		sfx.play("levelup", -7.0, 0.0)
		hud.show_cards(Upgrades.offer(self))


func _hazards() -> void:
	for t in world.things:
		if t.dead or t.p.z < rig.z - 16.0 or t.p.z > rig.z + 14.0:
			continue
		var c := rig.closest(Vector2(t.p.x, t.p.z))
		if c.distance_to(Vector2(t.p.x, t.p.z)) > t.r + Rig.HALF * 0.8:
			continue
		if t.kind == "repair":
			t.dead = true
			rig.heal(25.0)
			sfx.play("levelup", -12.0, 0.0, 1.4)
			fx.explosion(t.p, 2.0, [Color(0.9, 1, 0.6, 0), Color(0.72, 0.94, 0.24, 0)])
		elif t.kind == "barrel":
			world.explode_barrel(t)
			if rig.boost_t <= 0.0:
				rig.hurt(10.0)
		else:
			t.dead = true
			fx.debris(t.p, Look.RUST, 12, 13.0)
			fx.explosion(t.p, 3.0, Fx.DUST)
			sfx.play("clang", -3.0)
			fx.shake = minf(fx.shake + 0.4, 1.0)
			if rig.boost_t <= 0.0:
				rig.hurt(12.0 / (1.0 + stats.plow * 0.6))
				rig.speed *= 0.75


func _camera(dt: float) -> void:
	var shake := fx.shake * fx.shake * 1.1
	var jolt := Vector3(sin(_t * 61.0), sin(_t * 73.0 + 1.0), 0) * shake
	if state == TITLE:
		var a := -0.75 + sin(_t * 0.12) * 0.3
		cam.position = Vector3(sin(a) * 19.0, 5.2, -5.0 - cos(a) * 17.0)
		cam.look_at(Vector3(rig.x * 0.5 + 9.0, 4.0, -1.5))
		cam.fov = 52.0
		return
	_cam_x = lerpf(_cam_x, rig.x * 0.55, 1.0 - exp(-4.0 * dt))
	var want := 58.0 + (7.0 if rig.boost_t > 0.0 else 0.0)
	cam.fov = lerpf(cam.fov, want, 1.0 - exp(-5.0 * dt))
	var at := Vector3(_cam_x, 19.5 * zoom, 27.0 * zoom) if state != DEAD else Vector3(_cam_x + 14.0, 15.0, 25.0)
	cam.position = cam.position.lerp(at, 1.0 - exp(-5.0 * dt)) if cam.position.y > 6.0 else at
	cam.look_at(Vector3(_cam_x, 0.0, -5.0))
	cam.position += cam.basis * jolt
