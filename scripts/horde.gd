class_name Horde
extends Node3D
## The Magpies: spawning, driving, attacks and damage.

const KINDS := {
	dart = {hp = 11.0, r = 1.2, speed = 25.0, dmg = 2.5, xp = 1, mass = 1.0, col = Look.VIOLET},
	skiff = {hp = 30.0, r = 1.8, speed = 20.0, dmg = 4.5, xp = 2, mass = 2.0, col = Look.VIOLET},
	hopper = {hp = 18.0, r = 1.2, speed = 24.0, dmg = 2.0, xp = 2, mass = 1.0, col = Look.PINK},
	lobber = {hp = 60.0, r = 2.2, speed = 16.0, dmg = 9.0, xp = 5, mass = 3.0, col = Look.VIOLET},
	bruiser = {hp = 170.0, r = 2.6, speed = 19.0, dmg = 10.0, xp = 9, mass = 6.0, col = Look.PLUM},
	foundry = {hp = 2100.0, r = 5.0, speed = 15.0, dmg = 14.0, xp = 60, mass = 60.0, col = Look.RUST},
}

## Who sits where: sprite, seat, size.
const CREWS := {
	dart = [["rider", Vector3(0, 0.75, 0.35), 1.56]],
	skiff = [["rider", Vector3(0, 0.85, -0.1), 1.50], ["raider", Vector3(0, 1.2, 1.5), 1.44]],
	hopper = [["raider", Vector3(0, 1.0, 0.2), 1.62]],
	lobber = [["raider", Vector3(0.7, 1.25, 2.6), 1.50]],
	bruiser = [["raider", Vector3(0, 3.2, 0.7), 1.56]],
	foundry = [["raider", Vector3(-1.5, 3.4, 4.6), 1.88], ["raider", Vector3(1.6, 3.4, -1.4), 1.88]],
}

class Foe:
	var kind := ""
	var d: Dictionary
	var node: Node3D
	var body: MeshInstance3D
	var riders: Array[PixelActor] = []
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var hp := 1.0
	var max_hp := 1.0
	var r := 1.0
	var elite := false
	var dead := false
	var t := 0.0
	var side := 1.0
	var slot := 0.0
	var gap := 5.0
	var atk := 2.0
	var hit_cd := 0.0
	var saw_cd := 0.0
	var burn := 0.0
	var burn_t := 0.0
	var flash := 0.0
	var aboard := false
	var grip := 1.0
	var lane := 0.0
	var phase := 0

class Shell:
	var node: Node3D
	var a: Vector3
	var b: Vector3
	var t := 0.0
	var life := 1.0
	var dmg := 10.0
	var r := 3.0
	var arc := true

var g
var foes: Array[Foe] = []
var shells: Array[Shell] = []
var boss: Foe
var kills := 0
var bosses := 0
var _spawn := 1.0
var _boss_at := 180.0
var _elite_at := 70.0
var _grid := {}


func reset() -> void:
	for e in foes:
		e.node.queue_free()
	for s in shells:
		s.node.queue_free()
	foes.clear()
	shells.clear()
	boss = null
	kills = 0
	bosses = 0
	_spawn = 1.0
	_boss_at = 180.0
	_elite_at = 70.0


func scale_hp() -> float:
	var m: float = g.time / 60.0
	return 1.0 + m * 0.34 + m * m * 0.06


func tick(dt: float) -> void:
	_direct(dt)
	_grid.clear()
	for e in foes:
		var key := Vector2i(int(floorf(e.p.x / 5.0)), int(floorf(e.p.z / 5.0)))
		_grid.get_or_add(key, []).append(e)
	for e in foes:
		if not e.dead:
			_drive(e, dt)
	_tick_shells(dt)
	for i in range(foes.size() - 1, -1, -1):
		if foes[i].dead:
			foes[i].node.queue_free()
			foes.remove_at(i)


# ---------------------------------------------------------------- director

func _direct(dt: float) -> void:
	if g.state != g.PLAY:
		return
	var t: float = g.time
	if t > _elite_at:
		_elite_at += 55.0
		spawn("bruiser" if t > 200.0 else "skiff", true)
	if t > _boss_at and boss == null:
		_boss_at += 180.0
		boss = spawn("foundry")
		g.sfx.play("horn", -2.0, 0.0)
		g.hud.banner("THE FOUNDRY ROLLS IN", Look.CORAL)
	_spawn -= dt
	var cap := int(minf(13.0 + t * 0.15, 85.0)) - (15 if boss else 0)
	if _spawn <= 0.0 and foes.size() < cap:
		# pressure swells and eases on a 45 second cycle
		var swell := 0.65 + 0.35 * sin(t * TAU / 45.0)
		_spawn = maxf(1.05 - t * 0.0024, 0.24) / (0.6 + swell)
		var n := 1 + int(t / 170.0)
		if randf() < 0.13:
			n += 3
		for i in mini(n, 5):
			spawn(_pick(t))


func _pick(t: float) -> String:
	var bag := {dart = 10.0}
	if t > 35.0: bag.skiff = 5.0
	if t > 65.0: bag.hopper = 3.5
	if t > 110.0: bag.lobber = 1.8
	if t > 155.0: bag.bruiser = 0.8 + t * 0.002
	var sum := 0.0
	for k in bag:
		sum += bag[k]
	var r := randf() * sum
	for k in bag:
		r -= bag[k]
		if r <= 0.0:
			return k
	return "dart"


func spawn(kind: String, elite := false) -> Foe:
	var e := Foe.new()
	e.kind = kind
	e.d = KINDS[kind]
	e.elite = elite
	var s := scale_hp()
	if kind == "foundry":
		s = 1.0 + bosses * 1.5
	e.max_hp = e.d.hp * s * (9.0 if elite else 1.0)
	e.hp = e.max_hp
	e.r = e.d.r * (1.4 if elite else 1.0)
	e.side = -1.0 if randf() < 0.5 else 1.0
	e.slot = randf_range(-9.0, 13.0)
	e.gap = randf_range(3.5, 9.0)
	e.atk = randf_range(1.5, 4.0)
	e.lane = randf() * TAU
	var roll := randf()
	if kind == "foundry":
		e.p = Vector3(e.side * 9.0, 0, 62)
	elif roll < 0.68:
		e.p = Vector3(randf_range(-20, 20), 0, randf_range(40, 56))
	elif roll < 0.86:
		e.p = Vector3(e.side * randf_range(46, 56), 0, randf_range(-10, 26))
	else:
		e.p = Vector3(randf_range(-16, 16), 0, randf_range(-120, -95))
	e.node = Node3D.new()
	e.body = Models.inst(kind)
	e.node.add_child(e.body)
	for c: Array in CREWS.get(kind, []):
		var a := PixelActor.make(c[0], c[2])
		a.boost = 1.25
		a.position = c[1]
		e.node.add_child(a)
		e.riders.append(a)
	e.node.scale = Vector3.ONE * (1.45 if elite else 1.15 if kind != "foundry" else 1.1)
	if elite:
		e.body.set_instance_shader_parameter("tint", Color(1.0, 0.75, 0.1, 0.55))
	e.node.position = e.p
	add_child(e.node)
	foes.append(e)
	return e


# ---------------------------------------------------------------- driving

func _drive(e: Foe, dt: float) -> void:
	e.t += dt
	e.hit_cd -= dt
	e.saw_cd -= dt
	e.flash = maxf(e.flash - dt * 9.0, 0.0)
	if e.burn_t > 0.0:
		e.burn_t -= dt
		if randf() < dt * 9.0:
			g.fx.puff(e.p + Vector3(randf_range(-0.6, 0.6), 1.4, 0), Vector3(0, 4, 5), 0.42, 0.3, Fx.FIRE)
		damage(e, e.burn * dt, false, true)
		if e.dead:
			return
	if e.aboard:
		_ride(e, dt)
		return
	var rig: Rig = g.rig
	var want := Vector3.ZERO
	var top: float = e.d.speed * (0.85 if e.elite else 1.0)
	match e.kind:
		"dart":
			# weave alongside, then dive at the flank
			e.atk -= dt
			var lunge := e.atk < 0.0
			if e.atk < -1.3:
				e.atk = randf_range(1.6, 3.6)
				e.slot = randf_range(-9.0, 13.0)
			var off := 0.0 if lunge else 2.0 + e.gap + sin(e.t * 2.1 + e.lane) * 2.0
			want = Vector3(rig.x + e.side * off, 0, rig.z + e.slot)
		"skiff":
			e.atk -= dt
			var ram := e.atk < 0.0
			if e.atk < -1.8:
				e.atk = randf_range(2.8, 5.0)
				_shoot(e, 9.0, 3.0)
			want = Vector3(rig.x + e.side * (0.0 if ram else 6.5 + e.gap * 0.3), 0, rig.z + e.slot * 0.8)
		"hopper":
			want = Vector3(rig.tail_x + e.side * 2.6, 0, rig.z + 5.0 + e.slot * 0.3)
			var c := rig.closest(Vector2(e.p.x, e.p.z))
			if c.distance_to(Vector2(e.p.x, e.p.z)) < 4.6 and e.p.z > rig.z - 4.0:
				_board(e)
				return
		"lobber":
			want = Vector3(rig.x * 0.3 + e.side * (13.0 + e.gap * 0.5), 0, rig.z + e.slot * 1.3)
			e.atk -= dt
			if e.atk < 0.0 and absf(e.p.z - rig.z) < 40.0:
				e.atk = randf_range(3.2, 4.8)
				_lob(e.p + Vector3(0, 3, 0), Vector3(rig.x + rig.vx * 0.3, 0, rig.z + randf_range(-7, 7)), 1.35, 3.4, e.d.dmg)
		"bruiser":
			e.atk -= dt
			var ram2 := e.atk < 0.0
			if e.atk < -2.0:
				e.atk = 3.5
				e.side = -e.side if randf() < 0.3 else e.side
			want = Vector3(rig.x + e.side * (0.0 if ram2 else 9.0), 0, rig.z + e.slot * 0.7)
		"foundry":
			want = _boss_mind(e, dt)
	var to := want - e.p
	var goal := (to * 1.7).limit_length(top)
	# steer round hazards; darts are reckless and often don't make it
	for h: World.Thing in g.world.things:
		if h.kind == "repair" or h.kind == "crate":
			continue
		var dz := e.p.z - h.p.z
		if dz > -1.0 and dz < 20.0 and absf(h.p.x - e.p.x) < h.r + e.r + 0.6 and (e.kind != "dart" or e.gap > 6.0):
			goal.x += (1.0 if e.p.x >= h.p.x else -1.0) * 15.0
		if e.kind != "foundry" and absf(dz) < h.r + e.r * 0.5 and absf(h.p.x - e.p.x) < h.r + e.r * 0.4 and not h.dead:
			if h.kind == "barrel":
				g.world.explode_barrel(h)
			else:
				damage(e, 45.0 + e.max_hp * 0.3, false)
				e.v += Vector3((e.p.x - h.p.x) * 5.0, 0, 16)
			if e.dead:
				return
	e.v += (goal - e.v) * minf(dt * (3.2 / sqrt(e.d.mass) + 0.8), 1.0)
	# keep apart from neighbours
	var cell := Vector2i(int(floorf(e.p.x / 5.0)), int(floorf(e.p.z / 5.0)))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			for o: Foe in _grid.get(Vector2i(cx, cz), []):
				if o == e or o.aboard:
					continue
				var d := e.p - o.p
				var mn := e.r + o.r
				var l := d.length_squared()
				if l < mn * mn and l > 0.001:
					l = sqrt(l)
					e.v += d / l * (mn - l) * 26.0 * dt * minf(o.d.mass / e.d.mass, 3.0)
	e.p += e.v * dt
	_contact(e)
	if e.dead:
		return
	e.p.y = absf(sin(e.t * 11.0 + e.lane)) * (0.14 if e.kind != "foundry" else 0.05)
	e.node.position = e.p
	e.node.rotation = Vector3(clampf(e.v.z * 0.006, -0.12, 0.12), clampf(-e.v.x * 0.035, -0.7, 0.7), clampf(-e.v.x * (0.03 if e.d.mass < 2.0 else 0.008), -0.5, 0.5))
	e.body.set_instance_shader_parameter("flash", e.flash)
	for a in e.riders:
		a.flash = e.flash
	if randf() < dt * 7.0:
		g.fx.puff(e.p + Vector3(0, 0.3, e.r), Vector3(0, 1.5, 7), randf_range(0.3, 0.6) * e.r * 0.7, 0.4, Fx.DUST)


func _contact(e: Foe) -> void:
	var rig: Rig = g.rig
	var q := Vector2(e.p.x, e.p.z)
	var c := rig.closest(q)
	var d := q - c
	var l := d.length()
	var mn := Rig.HALF + e.r * 0.75
	if l >= mn:
		return
	var n := d / l if l > 0.01 else Vector2(e.side, 0)
	e.p.x += n.x * (mn - l)
	e.p.z += n.y * (mn - l)
	if e.hit_cd > 0.0 or g.state != g.PLAY:
		return
	e.hit_cd = 0.9
	var boosting := rig.boost_t > 0.0
	# how hard the rig swung into them
	var slam := maxf(rig.vx * n.x, 0.0) + maxf(-rig.vz * -n.y, 0.0) * 0.5 + (16.0 if boosting else 0.0)
	var nose := c.y < rig.z - 7.0
	var ram: float = (6.0 + slam * 2.4) * g.stats.ram * (1.6 if nose else 1.0) + g.stats.spikes
	e.v += Vector3(n.x, 0, n.y) * (12.0 + slam) / sqrt(e.d.mass)
	var at := Vector3(c.x + n.x * 2.0, 1.4, c.y + n.y * 2.0)
	g.fx.puff(at, Vector3.ZERO, 0.8, 0.14, [Color(1, 0.95, 0.6, 0)])
	g.sfx.play("clang", -8.0)
	if not boosting:
		rig.hurt(e.d.dmg * (1.5 if e.elite else 1.0) * (0.35 if slam > 6.0 else 1.0) * (1.0 + g.time * 0.0006))
	damage(e, ram)


# ---------------------------------------------------------------- boarders

func _board(e: Foe) -> void:
	e.aboard = true
	e.grip = 1.0
	e.body.visible = false
	e.slot = randf_range(1.0, 13.0)
	e.side = signf(e.p.x - g.rig.x) if absf(e.p.x - g.rig.x) > 0.1 else 1.0
	g.fx.debris(e.p, Look.PINK, 3, 6.0)
	g.fx.text(e.p, "BOARDED!", Look.PINK, 1.1)
	g.sfx.play("warn", -12.0)


func _ride(e: Foe, dt: float) -> void:
	var rig: Rig = g.rig
	var goal := rig.trailer.global_transform * Vector3(e.side * 2.0, 2.3 + sin(e.t * 6.0) * 0.12, e.slot)
	e.p = e.p.lerp(goal, minf(dt * 9.0, 1.0))
	e.node.position = e.p
	e.node.rotation = Vector3(0, e.side * 1.3, sin(e.t * 13.0) * 0.2)
	e.riders[0].flash = e.flash
	if e.hit_cd <= 0.0:
		e.hit_cd = 0.8
		rig.hurt(e.d.dmg)
		e.riders[0].fire()
		g.fx.puff(e.p + Vector3(-e.side * 0.6, 1, 0), Vector3(0, 3, 4), 0.35, 0.2, Fx.FIRE)
	# hard swerves throw them off
	if absf(rig.vx) > 9.0:
		e.grip -= dt * (absf(rig.vx) - 6.0) * 0.22
	if e.grip <= 0.0:
		g.fx.text(e.p, "SHOOK OFF!", Look.LIME, 1.2)
		damage(e, 99999.0, false)


# ---------------------------------------------------------------- attacks

func _shoot(e: Foe, spread: float, dmg: float) -> void:
	e.riders[-1].fire()
	var s := Shell.new()
	s.arc = false
	s.a = e.p + Vector3(0, 2, 0)
	s.b = Vector3(g.rig.x + randf_range(-1, 1), 1.8, clampf(e.p.z, g.rig.z - 9, g.rig.z + 9) + randf_range(-spread, spread) * 0.2)
	s.life = maxf(s.a.distance_to(s.b) / 26.0, 0.2)
	s.dmg = dmg
	s.r = 2.4
	s.node = Models.inst("bolt")
	add_child(s.node)
	s.node.position = s.a
	shells.append(s)


func _lob(from: Vector3, to: Vector3, life: float, r: float, dmg: float) -> void:
	var s := Shell.new()
	s.a = from
	s.b = to
	s.life = life
	s.dmg = dmg
	s.r = r
	s.node = Models.inst("bomb")
	s.node.scale = Vector3.ONE * 1.5
	add_child(s.node)
	s.node.position = from
	shells.append(s)
	g.fx.ring(to, r, life, Color(1.0, 0.25, 0.2, 0.95), true)


func _tick_shells(dt: float) -> void:
	for i in range(shells.size() - 1, -1, -1):
		var s := shells[i]
		s.t += dt
		var f := minf(s.t / s.life, 1.0)
		var p := s.a.lerp(s.b, f)
		if s.arc:
			p.y += sin(f * PI) * 11.0
		s.node.position = p
		s.node.rotate_x(dt * 7.0)
		if f >= 1.0:
			var c: Vector2 = g.rig.closest(Vector2(p.x, p.z))
			if c.distance_to(Vector2(p.x, p.z)) < s.r + (Rig.HALF * 0.6 if s.arc else 0.0):
				g.rig.hurt(s.dmg * (1.0 + g.time * 0.001))
			if s.arc:
				g.fx.explosion(p, s.r)
				g.sfx.play("boom", -9.0)
			s.node.queue_free()
			shells.remove_at(i)


func _boss_mind(e: Foe, dt: float) -> Vector3:
	var rig: Rig = g.rig
	e.atk -= dt
	if e.atk < 0.0:
		e.phase = (e.phase + 1) % 4
		match e.phase:
			0:
				e.atk = 3.0
				for i in 6:
					var at := Vector3(clampf(rig.x + randf_range(-9, 9), -13, 13), 0, rig.z + randf_range(-10, 11))
					_lob(e.p + Vector3(0, 6, 1), at, 1.3 + i * 0.16, 3.6, 13.0)
			1:
				e.atk = 2.6
				for i in 3:
					spawn("dart" if bosses == 0 else "skiff").p = e.p + Vector3(randf_range(-6, 6), 0, 8)
			2:
				e.atk = 2.6
				for i in 5:
					_shoot(e, (i - 2) * 9.0, 6.0)
			3:
				# telegraphed broadside
				e.atk = 3.0
				e.side = signf(e.p.x - rig.x)
				g.fx.text(e.p + Vector3(0, 5, 0), "!!", Look.CORAL, 3.0)
				g.sfx.play("horn", -8.0, 0.0, 1.3)
	var ram := e.phase == 3 and e.atk < 2.1 and e.atk > 0.7
	return Vector3(clampf(rig.x + e.side * (1.0 if ram else 10.5), -17, 17), 0, rig.z + sin(e.t * 0.45) * 6.0 - 4.0)


# ---------------------------------------------------------------- damage

func damage(e: Foe, amount: float, can_crit := true, quiet := false) -> void:
	if e.dead:
		return
	var crit: bool = can_crit and randf() < g.stats.crit
	if crit:
		amount *= 2.2
	e.hp -= amount
	if not quiet:
		e.flash = 1.0
	if crit or (amount > 45.0 and amount < 9999.0 and not quiet):
		g.fx.text(e.p, str(int(amount)), Look.MUSTARD if crit else Color.WHITE, 1.25 if crit else 0.9)
	if e.hp <= 0.0:
		_kill(e)


func _kill(e: Foe) -> void:
	e.dead = true
	kills += 1
	var big: float = e.d.mass
	g.fx.explosion(e.p, 1.6 + e.r * 0.9)
	g.fx.debris(e.p, e.d.col, 4 + int(minf(big, 8.0)))
	g.sfx.play("boom", -10.0 + minf(big, 6.0), 0.15)
	var value: int = e.d.xp
	while value > 0:
		var v := 20 if value >= 20 else 5 if value >= 5 else 1
		value -= v
		g.world.drop(e.p + Vector3(0, 1.5, 0), v, Vector3(randf_range(-5, 5), randf_range(7, 12), randf_range(-6, 2)))
	if e.elite or e.kind == "foundry":
		g.salvage(e.p)
	if e == boss:
		boss = null
		bosses += 1
		g.fx.explosion(e.p + Vector3(0, 3, 0), 12.0)
		g.fx.debris(e.p, Look.RUST, 30, 18.0)
		g.sfx.play("bigboom", 0.0)
		g.fx.shake = 1.0
		g.rig.heal(g.stats.max_hp * 0.35)
		g.hud.banner("FOUNDRY SCRAPPED", Look.LIME)
		g.rerolls += 1


func blast(p: Vector3, r: float, dmg: float, push := 8.0) -> void:
	for e in foes:
		if e.dead:
			continue
		var d := e.p - p
		d.y = 0.0
		var l := d.length()
		if l < r + e.r:
			damage(e, dmg * lerpf(1.0, 0.55, clampf(l / (r + e.r), 0, 1)))
			e.v += d.normalized() * push / sqrt(e.d.mass)
	for t: World.Thing in g.world.things:
		if t.kind == "barrel" and not t.dead and t.p.distance_to(p) < r + 1.0:
			g.world.explode_barrel(t)


func nearest(p: Vector3, reach: float, skip: Array = []) -> Foe:
	var best: Foe = null
	var bd := reach * reach
	for e in foes:
		if e.dead or skip.has(e):
			continue
		var d := e.p.distance_squared_to(p)
		if e.aboard:
			d *= 0.35 # boarders get priority
		if d < bd:
			bd = d
			best = e
	return best


## Everything within `width` of a ray, nearest first.
func along(from: Vector3, dir: Vector3, reach: float, width: float) -> Array[Foe]:
	var hit: Array[Foe] = []
	var keys := {}
	var f := Vector2(from.x, from.z)
	var n := Vector2(dir.x, dir.z).normalized()
	for e in foes:
		if e.dead:
			continue
		var q := Vector2(e.p.x, e.p.z) - f
		var along_d := q.dot(n)
		if along_d < -1.0 or along_d > reach + e.r:
			continue
		if absf(q.cross(n)) < width + e.r:
			keys[e] = along_d
			hit.append(e)
	hit.sort_custom(func(a: Foe, b: Foe) -> bool: return keys[a] < keys[b])
	return hit
