class_name Rig
extends Node3D
## The tanker: steering, articulation, boost, damage and the gear bolted to it.

const HINGE := -4.5
const LEN := 14.5
const HALF := 2.1
const MOUNTS: Array[Vector3] = [Vector3(0, 4.45, 1.3), Vector3(0, 4.45, 12.6), Vector3(0, 4.45, 6.9), Vector3(0, 4.45, 4.1), Vector3(0, 4.45, 9.8)]
const SEATS: Array[Vector3] = [Vector3(0.62, 4.4, 8.4), Vector3(-0.62, 4.4, 11.2), Vector3(-0.62, 4.4, 5.5)]

var g
var hp := 100.0
var x := 0.0
var z := 0.0
var vx := 0.0
var vz := 0.0
var tail_x := 0.0
var speed := 34.0
var boost_t := 0.0
var boost_cd := 0.0
var steer := Vector2.ZERO
var boost_pressed := false
var hurt_flash := 0.0
var cab := Node3D.new()
var trailer := Node3D.new()
var gear := {} ## visible upgrades
var stage := 0
var hero := Node3D.new()
var actor: PixelActor
var lasers: Array[MeshInstance3D] = []
var _wheels: Array[MeshInstance3D] = []
var _bodies: Array[MeshInstance3D] = []
var _t := 0.0
var _dust := 0.0


func _ready() -> void:
	add_child(cab)
	add_child(trailer)
	cab.position.z = -7.0
	trailer.position.z = HINGE
	var cm := Models.inst("cab")
	cab.add_child(cm)
	var tm := Models.inst("trailer")
	trailer.add_child(tm)
	_bodies = [cm, tm]
	hero.position = Vector3(0, 3.7, -0.35)
	cab.add_child(hero)
	actor = PixelActor.make("hero0", 2.65)
	actor.boost = 1.3 # dark leather has to stand out from the road
	hero.add_child(actor)
	for s: float in [-1.0, 1.0]:
		var l := Models.inst("laser")
		l.position = Vector3(s * 2.1, 1.95, 0.6)
		l.scale = Vector3.ONE * 1.3
		cab.add_child(l)
		lasers.append(l)
	for a: Array in [[cab, -1.6], [cab, 2.3], [trailer, 9.4], [trailer, 11.3], [trailer, 13.2]]:
		for s: float in [-1.0, 1.0]:
			var w := Models.inst("bigwheel")
			w.position = Vector3(s * 1.55, 0.85, a[1])
			a[0].add_child(w)
			_wheels.append(w)
	for spec: Array in [["plow", cab, "rigplow"], ["spikes", trailer, "rigspikes"], ["plates", trailer, "rigplates"]]:
		var m := Models.inst(spec[2])
		m.visible = false
		spec[1].add_child(m)
		gear[spec[0]] = m
		_bodies.append(m)


func reset() -> void:
	hp = g.stats.max_hp
	x = 0.0
	z = 0.0
	vx = 0.0
	vz = 0.0
	tail_x = 0.0
	speed = 34.0
	boost_t = 0.0
	boost_cd = 0.0
	hurt_flash = 0.0
	visible = true
	for k in gear:
		gear[k].visible = false
	set_stage(0)


## Swap driver and rig to a stage: 0 hauler, 1 armoured, 2 hovering warship.
func set_stage(n: int) -> void:
	stage = n
	_bodies[0].mesh = Models.get_mesh(["cab", "cab2", "cab3"][n])
	_bodies[1].mesh = Models.get_mesh(["trailer", "trailer2", "trailer3"][n])
	actor.become("hero%d" % n)
	hero.position = Vector3(0, 3.85 if n < 2 else 3.2, -0.5 if n < 2 else 0.6)
	for w in _wheels:
		w.visible = n < 2
	for l in lasers:
		l.visible = n == 2


func tick(dt: float) -> void:
	_t += dt
	var top := 13.0 + float(g.stats.tuned) * 1.6
	vx = move_toward(vx, steer.x * top, (52.0 if steer.x != 0.0 else 34.0) * dt)
	vz = move_toward(vz, steer.y * 11.0, 34.0 * dt)
	x += vx * dt
	z = clampf(z + vz * dt, -9.0, 5.0)
	if absf(x) > 12.2:
		x = clampf(x, -12.2, 12.2)
		vx *= 0.2
	tail_x = lerpf(tail_x, x, 1.0 - exp(-3.0 * dt))
	boost_cd = maxf(boost_cd - dt, 0.0)
	boost_t = maxf(boost_t - dt, 0.0)
	if boost_pressed and boost_cd <= 0.0:
		boost_t = 1.6 + g.stats.tuned * 0.15
		boost_cd = 9.0 - g.stats.tuned * 0.8
		g.sfx.play("boost", -5.0)
		g.fx.shake = 0.5
	boost_pressed = false
	var want := 34.0 + minf(g.time * 0.018, 14.0) - vz * 0.5 + (22.0 if boost_t > 0.0 else 0.0)
	speed = lerpf(speed, want, 1.0 - exp(-3.0 * dt))
	g.sfx.engine(0.75 + speed / 70.0 + absf(vx) * 0.008)
	if g.stats.regen > 0.0:
		heal(g.stats.regen * dt, false)
	pose(dt)


func pose(dt: float) -> void:
	position = Vector3(x, 0, z)
	cab.rotation.y = -atan2(vx, speed) * 1.1
	cab.rotation.z = -vx * 0.0045
	var hover := 0.65 + sin(_t * 2.4) * 0.14 if stage == 2 else 0.0
	cab.position.y = hover + (sin(_t * 23.0) * 0.035 + sin(_t * 9.0) * 0.03) * (0.2 if stage == 2 else 1.0)
	cab.rotation.x = 0.045 if boost_t > 0.0 else 0.0
	trailer.rotation.y = atan2(tail_x - x, LEN)
	trailer.rotation.z = -vx * 0.003
	trailer.position.y = 0.65 + sin(_t * 2.4 - 0.7) * 0.14 if stage == 2 else sin(_t * 19.0 + 1.0) * 0.03
	for w in _wheels:
		w.rotation.x -= speed * dt / 0.85
	hurt_flash = maxf(hurt_flash - dt * 5.0, 0.0)
	actor.flash = hurt_flash * 0.5
	for b in _bodies:
		b.set_instance_shader_parameter("flash", hurt_flash * 0.6)
	_dust -= dt
	if _dust <= 0.0:
		_dust = 0.05
		for s: float in [-1.6, 1.6]:
			g.fx.puff(trailer.global_transform * Vector3(s, 0.4, 13.8), Vector3(s * 2.0, 2.0, 6), randf_range(0.5, 0.9), 0.5, Fx.DUST if stage < 2 else Fx.FIRE)
		if boost_t > 0.0:
			for i in 2:
				g.fx.puff(cab.global_transform * Vector3(2.0, 4.6, 1.45 + i * 0.8), Vector3(1, 6, 10), 0.6, 0.35, Fx.FIRE)


## Closest point on the rig's spine (cab nose -> hinge -> tail), in XZ.
func closest(p: Vector2) -> Vector2:
	var h := Vector2(x, z + HINGE)
	var nose := h + Vector2(vx / speed, -1.0) * 5.2
	var tail := Vector2(tail_x, z + HINGE + LEN)
	var a := Geometry2D.get_closest_point_to_segment(p, nose, h)
	var b := Geometry2D.get_closest_point_to_segment(p, h, tail)
	return a if a.distance_squared_to(p) < b.distance_squared_to(p) else b


func hurt(amount: float, raw := false) -> void:
	if g.state != g.PLAY:
		return
	if not raw:
		amount = maxf(amount - g.stats.armor, amount * 0.25)
	hp -= amount
	if amount >= 1.5:
		hurt_flash = 1.0
		g.fx.shake = minf(g.fx.shake + 0.1 + amount * 0.012, 1.0)
		g.sfx.play("hurt", -10.0)
		g.hud.hurt = 1.0
	if hp <= 0.0:
		hp = 0.0
		g.die()


func heal(amount: float, show := true) -> void:
	hp = minf(hp + amount, g.stats.max_hp)
	if show:
		g.fx.text(Vector3(x, 4.0, z), "+%d" % int(amount), Look.LIME, 1.4)
