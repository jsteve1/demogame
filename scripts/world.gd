class_name World
extends Node3D
## The endless desert: ground, sky, scenery, road hazards and pickups.
## The rig stays near the origin and everything here scrolls toward +Z.

const ROAD := 14.0
const FAR := -230.0
const PALETTES: Array[Dictionary] = [
	{name = "THE SALTPAN", top = "2f8f9d", hor = "ffc49a", sun = "fff3c4", a = "f6c793", b = "eaa478", road = "8a6f83", amb = "7f74a8", light = "fff0d2", stars = 0.0, e = 1.25},
	{name = "COPPER SHELF", top = "d9624a", hor = "ffd27a", sun = "fffbe0", a = "ef9a57", b = "d5713f", road = "7b5562", amb = "8d5f8c", light = "ffe0ac", stars = 0.0, e = 1.3},
	{name = "THE GLOW FLATS", top = "1b1440", hor = "b0609c", sun = "ffb0c8", a = "a295b8", b = "8478a2", road = "5d5674", amb = "9a92b8", light = "f0e6ff", stars = 0.6, e = 1.05},
	{name = "STORM REACH", top = "33505a", hor = "b9d18f", sun = "f3ffd0", a = "b9b573", b = "93965c", road = "56605f", amb = "5f7f88", light = "eaffd8", stars = 0.0, e = 1.1},
]

class Thing:
	var kind := ""
	var node: Node3D
	var p := Vector3.ZERO
	var r := 1.0
	var hp := 30.0
	var dead := false

class Scrap:
	var p: Vector3
	var v: Vector3
	var value := 1
	var pulled := false
	var spin := 0.0

var g
var dist := 0.0
var things: Array[Thing] = []
var scraps: Array[Scrap] = []
var region := -1
var env := Environment.new()
var sun := DirectionalLight3D.new()
var _ground: ShaderMaterial
var _sky: ShaderMaterial
var _props: Array[MeshInstance3D] = []
var _next_row := 60.0
var _mm := MultiMesh.new()
var _spin := 0.0
var _compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _ready() -> void:
	_ground = Look.shader("ground")
	_ground.set_shader_parameter("noise_tex", Look.noise())
	_ground.set_shader_parameter("road_half", ROAD)
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 640)
	plane.material = _ground
	var gm := MeshInstance3D.new()
	gm.mesh = plane
	gm.position.z = -200
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gm)

	_sky = Look.shader("sky")
	_sky.set_shader_parameter("noise_tex", Look.noise())
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = 1.2
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.shadow_blur = 0.4
	add_child(sun)

	for i in 52:
		var m := MeshInstance3D.new()
		add_child(m)
		_props.append(m)
		_place(m, FAR + randf() * 270.0)

	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = Models.get_mesh("scrap")
	_mm.instance_count = 320
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.custom_aabb = AABB(Vector3(-60, -5, -260), Vector3(120, 40, 340))
	add_child(mi)
	apply_palette(0.0)


func reset() -> void:
	dist = 0.0
	region = -1
	_next_row = 60.0
	for t in things:
		t.node.queue_free()
	things.clear()
	scraps.clear()


func _place(m: MeshInstance3D, z: float) -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var roll := randf()
	var s := randf_range(0.8, 1.35)
	var x := 0.0
	var id := ""
	if roll < 0.2:
		id = "mesa"
		x = randf_range(75, 150)
		s *= 1.3
	elif roll < 0.3:
		id = "spire"
		x = randf_range(36, 80)
	elif roll < 0.36:
		id = "arch"
		x = randf_range(48, 85)
	elif roll < 0.42:
		id = "dish"
		x = randf_range(32, 50)
	elif roll < 0.5:
		id = "pylon"
		x = randf_range(30, 38)
	elif roll < 0.57:
		id = "ribs"
		x = randf_range(24, 40)
	elif roll < 0.78:
		id = "scrub"
		x = randf_range(17, 46)
	else:
		id = "stones"
		x = randf_range(19, 50)
	m.mesh = Models.get_mesh(id)
	m.position = Vector3(side * x, 0, z)
	m.rotation.y = randf() * TAU
	m.scale = Vector3.ONE * s


func apply_palette(meters: float) -> void:
	var f := meters / 2600.0
	var i := int(f) % PALETTES.size()
	var a := PALETTES[i]
	var b := PALETTES[(i + 1) % PALETTES.size()]
	var w := smoothstep(0.82, 1.0, fposmod(f, 1.0))
	var mix := func(key: String) -> Color: return Color(a[key]).lerp(Color(b[key]), w)
	_ground.set_shader_parameter("sand_a", mix.call("a"))
	_ground.set_shader_parameter("sand_b", mix.call("b"))
	_ground.set_shader_parameter("road", mix.call("road"))
	_sky.set_shader_parameter("top", mix.call("top"))
	_sky.set_shader_parameter("horizon", mix.call("hor"))
	_sky.set_shader_parameter("sun_col", mix.call("sun"))
	_sky.set_shader_parameter("stars", lerpf(a.stars, b.stars, w))
	env.fog_light_color = mix.call("hor")
	env.ambient_light_color = mix.call("amb")
	sun.light_color = mix.call("light")
	sun.light_energy = lerpf(a.e, b.e, w)
	if _compat:
		sun.light_energy *= 0.8
		env.ambient_light_energy = 1.05
	PixelActor.tint = Color.WHITE.lerp(sun.light_color, 0.55) * lerpf(1.0, 0.75, lerpf(a.stars, b.stars, w))
	if g and g.state == g.PLAY and int(f) != region and w < 0.5:
		region = int(f)
		g.hud.banner(a.name, Look.CREAM)


func tick(dt: float, speed: float) -> void:
	var step := speed * dt
	dist += step
	_spin += dt
	_ground.set_shader_parameter("scroll", fposmod(dist, 400.0))
	apply_palette(dist)
	for m in _props:
		m.position.z += step
		if m.position.z > 45.0 + absf(m.position.x) * 0.3:
			_place(m, FAR - randf() * 30.0)
	if g.state != g.PLAY and g.state != g.DEAD:
		return
	if g.state == g.PLAY:
		_next_row -= step
		if _next_row <= 0.0:
			_next_row = randf_range(34, 58) - minf(g.time * 0.03, 14.0)
			_spawn_row()
	for t in things:
		t.p.z += step
		t.node.position = t.p
		if t.p.z > 45.0:
			t.dead = true
	_tick_scrap(dt, step)
	for i in range(things.size() - 1, -1, -1):
		if things[i].dead:
			things[i].node.queue_free()
			things.remove_at(i)


func spawn_thing(kind: String, p: Vector3) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.p = p
	t.r = {wreck = 2.3, rock = 2.1, barrel = 1.4, barricade = 2.4, repair = 1.6, crate = 1.6}[kind]
	t.hp = 18.0 if kind == "barrel" else 9999.0
	t.node = Models.inst(kind)
	if kind != "barricade":
		t.node.rotation.y = randf() * TAU
	t.node.position = p
	add_child(t.node)
	things.append(t)
	return t


func _spawn_row() -> void:
	var z := FAR + 20.0
	var x := randf_range(-ROAD + 2.5, ROAD - 2.5)
	var roll := randf()
	if roll < 0.2:
		# a trail of scrap to steer for
		var amp := randf_range(0.0, 3.0)
		for i in 9:
			drop(Vector3(clampf(x + sin(i * 0.6) * amp, -13, 13), 1.0, z - i * 4.0), 1, Vector3.ZERO, true)
	elif roll < 0.28:
		spawn_thing("repair", Vector3(x, 0, z))
	elif roll < 0.5:
		spawn_thing("barrel", Vector3(x, 0, z))
	else:
		spawn_thing(["wreck", "rock", "barricade"].pick_random(), Vector3(x, 0, z))
		if g.time > 60.0 and randf() < 0.45:
			var x2 := x + (13.0 if x < 0.0 else -13.0)
			spawn_thing(["wreck", "rock", "barrel"].pick_random(), Vector3(x2, 0, z - randf() * 8.0))


## Road-fixed scrap rides the ground; dropped scrap tumbles along slower so it can be caught.
func drop(p: Vector3, value: int, v := Vector3.ZERO, fixed := false) -> void:
	if scraps.size() >= 310:
		scraps[randi() % scraps.size()].value += value
		return
	var s := Scrap.new()
	s.p = p
	s.v = v
	s.value = value
	s.spin = -1.0 if fixed else randf() * 6.0
	scraps.append(s)


func _tick_scrap(dt: float, step: float) -> void:
	var reach: float = g.stats.magnet
	var i := 0
	while i < scraps.size():
		var s := scraps[i]
		var c: Vector2 = g.rig.closest(Vector2(s.p.x, s.p.z))
		var to := Vector3(c.x, 2.0, c.y) - s.p
		var d := to.length()
		if s.pulled:
			s.v = s.v.lerp(to / maxf(d, 0.1) * 46.0, minf(dt * 9.0, 1.0))
			s.p += s.v * dt
		else:
			if s.spin < 0.0:
				s.p.z += step
			else:
				s.v.y -= 30.0 * dt
				s.p += s.v * dt
				s.p.z += 7.0 * dt
				if s.p.y < 0.6:
					s.p.y = 0.6
					s.v = Vector3(s.v.x * 0.6, absf(s.v.y) * 0.45, s.v.z * 0.6)
			if d < reach:
				s.pulled = true
		if d < 2.4 and g.state == g.PLAY:
			g.gain(s.value)
			s.p.z = 999.0
		if s.p.z > 48.0:
			scraps[i] = scraps[scraps.size() - 1]
			scraps.pop_back()
			continue
		var col := Color(0.72, 0.94, 0.24, 0)
		var size := 1.0
		if s.value >= 20:
			col = Color(1.0, 0.37, 0.64, 0)
			size = 1.7
		elif s.value >= 5:
			col = Color(0.35, 0.85, 0.94, 0)
			size = 1.3
		_mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, _spin * 4.0 + i, 0)).scaled(Vector3.ONE * size), s.p))
		_mm.set_instance_color(i, g.fx._lin(col))
		i += 1
	_mm.visible_instance_count = scraps.size()


func pull_all() -> void:
	for s in scraps:
		s.pulled = true


func explode_barrel(t: Thing) -> void:
	if t.dead:
		return
	t.dead = true
	g.fx.explosion(t.p, 6.5)
	g.sfx.play("boom", -4.0)
	g.horde.blast(t.p, 6.5, 70.0 + g.time * 0.5, 12.0)
