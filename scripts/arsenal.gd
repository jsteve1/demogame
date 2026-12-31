class_name Arsenal
extends Node3D
## Weapons and crew. Everything aims and fires itself; holding fire focuses the guns.

const TURRETS := ["chatter", "scatter", "flame", "arc", "harpoon", "hornet"]
const CREW := ["moth", "tick", "auntie"]

class Gun:
	var id := ""
	var node: Node3D
	var mesh: MeshInstance3D
	var actor: PixelActor
	var cd := 0.3
	var yaw := 0.0
	var kick := 0.0
	var tier := -1
	var slot := 0

class Shot:
	var kind := ""
	var node: Node3D
	var p: Vector3
	var v: Vector3
	var life := 2.0
	var dmg := 10.0
	var r := 1.0
	var target
	var hit: Array = []
	var evo := false
	var tick := 0.0

var g
var guns: Array[Gun] = []
var shots: Array[Shot] = []
var saws: Array[MeshInstance3D] = []
var focus := false
var focus_at := Vector3.ZERO
var _saw_a := 0.0
var _hero_cd := 0.0
var _hero_yaw := 0.0
var _laser_cd := 0.0
var _laser_side := 0
var _burner_cd := 0.0
var _burner_t := 0.0


func reset() -> void:
	for n in guns:
		if n.node:
			n.node.queue_free()
	for s in shots:
		s.node.queue_free()
	for s in saws:
		s.queue_free()
	guns.clear()
	shots.clear()
	saws.clear()


## Bring mounted hardware in line with what the player owns.
func sync() -> void:
	for id: String in g.owned:
		var d: Dictionary = Upgrades.DB[id]
		if d.type == "gear":
			if g.rig.gear.has(id):
				g.rig.gear[id].visible = true
			continue
		var gun: Gun = null
		for n in guns:
			if n.id == id:
				gun = n
		if gun == null:
			gun = Gun.new()
			gun.id = id
			if TURRETS.has(id) or CREW.has(id):
				var crew := CREW.has(id)
				for n in guns:
					if n.node and CREW.has(n.id) == crew:
						gun.slot += 1
				gun.node = Node3D.new()
				gun.node.position = Rig.SEATS[gun.slot] if crew else Rig.MOUNTS[gun.slot]
				gun.mesh = MeshInstance3D.new()
				gun.node.add_child(gun.mesh)
				g.rig.trailer.add_child(gun.node)
				if crew:
					gun.actor = PixelActor.make(id, 1.8)
					gun.node.add_child(gun.actor)
			guns.append(gun)
		if gun.node and TURRETS.has(id):
			var tier := 2 if g.evolved.has(id) else 1 if g.owned[id] >= 3 else 0
			if tier != gun.tier:
				gun.tier = tier
				gun.mesh.mesh = Models.get_mesh("%s:%d" % [id, tier])
				gun.mesh.scale = Vector3.ONE * (1.0 + tier * 0.1)
				gun.kick = 1.0
	if g.owned.has("saws"):
		var want: int = g.owned.saws + 1 + (5 if g.evolved.has("saws") else 0)
		while saws.size() < want:
			var m := Models.inst("saw")
			add_child(m)
			saws.append(m)


func tick(dt: float) -> void:
	_tick_hero(dt)
	for n in guns:
		_tick_gun(n, dt)
	_tick_shots(dt)
	if not saws.is_empty():
		_tick_saws(dt)


func _aim(from: Vector3, reach: float) -> Horde.Foe:
	if focus:
		var f: Horde.Foe = g.horde.nearest(focus_at, 7.0)
		if f and f.p.distance_to(from) < reach * 1.15:
			return f
	return g.horde.nearest(from, reach)


## The driver's own gun changes with each stage: flares, shotgun, then a rail cannon and a shoulder flamethrower.
func _tick_hero(dt: float) -> void:
	var rig: Rig = g.rig
	var st: Dictionary = g.stats
	var lvl: float = g.level
	_hero_cd -= dt * st.rate
	var from := rig.hero.global_position + Vector3(0, 2.6, 0)
	var target := _aim(from, [30.0, 22.0, 46.0][rig.stage] * st.area)
	if target:
		_hero_yaw = lerp_angle(_hero_yaw, atan2(from.x - target.p.x, from.z - target.p.z), minf(dt * 16.0, 1.0))
	rig.hero.rotation.y = _hero_yaw - rig.cab.rotation.y
	var aim := Vector3(-sin(_hero_yaw), 0, -cos(_hero_yaw))
	if target and _hero_cd <= 0.0:
		rig.actor.fire()
		match rig.stage:
			0:
				_hero_cd = 0.8
				_bullet(from + aim * 1.2, aim, 32.0 * st.area, (10.0 + lvl) * st.dmg, 1, Color(1, 0.45, 0.3), 0.16)
				g.sfx.play("shot", -13.0, 0.05, 0.75)
			1:
				_hero_cd = 0.95
				for i in 9:
					var d := aim.rotated(Vector3.UP, (i / 8.0 - 0.5) * 0.7)
					for e in _bullet(from + d, d, 22.0 * st.area, (7.0 + lvl * 0.9) * st.dmg, 2, Color(1, 0.8, 0.35), 0.13):
						e.v += d * 6.0 / sqrt(e.d.mass)
				g.fx.puff(from + aim * 1.8, aim * 8.0, 0.9, 0.15, [Color(1, 0.95, 0.7, 0)])
				g.sfx.play("shotgun", -7.0, 0.05, 0.9)
			2:
				_hero_cd = 0.75
				_laser(from + aim * 1.4, aim, 48.0 * st.area, (38.0 + lvl * 3.2) * st.dmg, 0.42)
	if rig.stage < 2:
		return
	_burner(target, from, aim, dt)
	_laser_cd -= dt * st.rate
	for l in rig.lasers:
		var t: Horde.Foe = g.horde.nearest(l.global_position, 36.0)
		if t:
			var to: Vector3 = t.p - l.global_position
			l.rotation.y = atan2(-to.x, -to.z) - rig.cab.rotation.y
	if _laser_cd <= 0.0:
		_laser_cd = 0.22
		_laser_side = 1 - _laser_side
		var l := rig.lasers[_laser_side]
		var yaw := l.rotation.y + rig.cab.rotation.y
		if g.horde.nearest(l.global_position, 36.0):
			var d := Vector3(-sin(yaw), 0, -cos(yaw))
			_laser(l.global_position + Vector3(0, 0.8, 0) + d, d, 38.0, (11.0 + lvl * 0.8) * st.dmg, 0.17)


## Short belches of fire from the right shoulder at anyone close.
func _burner(target: Horde.Foe, from: Vector3, aim: Vector3, dt: float) -> void:
	var st: Dictionary = g.stats
	var reach: float = 14.0 * st.area
	_burner_cd -= dt * st.rate
	_burner_t -= dt
	if _burner_cd <= 0.0 and target and target.p.distance_to(from) < reach:
		_burner_cd = 2.4
		_burner_t = 0.9
	if _burner_t <= 0.0:
		return
	var at := from + aim.cross(Vector3.UP) * 0.7 + Vector3(0, 1.0, 0) + aim
	if randf() < dt * 45.0:
		g.fx.puff(at, aim.rotated(Vector3.UP, randf_range(-0.22, 0.22)) * reach * randf_range(2.6, 3.4) + Vector3(0, -5.0, 0), randf_range(0.4, 0.65), 0.42, Fx.FIRE, 1.3)
	for e: Horde.Foe in g.horde.foes:
		var to := e.p - from
		to.y = 0.0
		if not e.dead and to.length() < reach + e.r and to.normalized().dot(aim) > 0.88:
			e.burn = maxf(e.burn, (9.0 + g.level * 0.7) * st.dmg)
			e.burn_t = 1.8
	g.sfx.play("flame", -17.0)


func _laser(from: Vector3, dir: Vector3, reach: float, dmg: float, width: float) -> void:
	for e in _bullet(from, dir, reach, dmg, 99, Color(1.0, 0.45, 0.15), width):
		g.fx.puff(e.p + Vector3(0, 1, 0), Vector3(0, 3, 3), 0.5, 0.16, Fx.FIRE)
	g.fx.beam(from, from + dir * reach - Vector3(0, from.y - 0.6, 0), width * 0.45, Color(1, 0.96, 0.85), 0.09)
	g.sfx.play("laser", -13.0 if width > 0.3 else -20.0, 0.08, 0.8 if width > 0.3 else 1.4)


func _tick_gun(n: Gun, dt: float) -> void:
	var st: Dictionary = g.stats
	var lvl: int = g.owned[n.id]
	var evo: bool = g.evolved.has(n.id)
	n.cd -= dt * st.rate
	var from: Vector3 = g.rig.trailer.global_transform * Vector3(0, 2, 15)
	var target: Horde.Foe = null
	if n.node:
		from = n.node.global_position + Vector3(0, 0.9, 0)
		var reach: float = {chatter = 34.0, scatter = 17.0, flame = 13.0 + lvl, arc = 21.0, harpoon = 48.0, hornet = 44.0, moth = 60.0, tick = 32.0, auntie = 11.0 + lvl}[n.id] * st.area
		target = _toughest(from, reach) if n.id == "moth" else _aim(from, reach)
		if target:
			var to := target.p - from
			var want := atan2(-to.x, -to.z)
			n.yaw = lerp_angle(n.yaw, want, minf(dt * 14.0, 1.0))
		n.node.rotation.y = n.yaw - g.rig.trailer.rotation.y
		n.kick = maxf(n.kick - dt * 7.0, 0.0)
		n.mesh.position = Vector3(0, 0, n.kick * 0.25)
		n.mesh.scale = Vector3.ONE * (1.0 + maxi(n.tier, 0) * 0.1 + n.kick * 0.08)
	if n.cd > 0.0:
		return
	if target == null and n.id != "mines" and n.id != "auntie":
		if focus and TURRETS.has(n.id):
			_pop_barrel(n, from, st)
		return
	var dmg: float = st.dmg
	var aim := Vector3(-sin(n.yaw), 0, -cos(n.yaw))
	var muzzle := from + aim * 1.6
	match n.id:
		"chatter":
			n.cd = 0.17 - lvl * 0.013 - (0.03 if evo else 0.0)
			_bullet(muzzle, aim.rotated(Vector3.UP, randf_range(-0.05, 0.05)), 34.0 * st.area, (4.6 + lvl * 1.5) * dmg * (1.7 if evo else 1.0), 5 if evo else 1, Color(0.6, 0.95, 1.0) if evo else Color(1, 0.85, 0.35), 0.16 if evo else 0.1)
			n.kick = 0.6
			g.sfx.play("shot", -15.0, 0.12)
		"scatter":
			n.cd = 1.15 - lvl * 0.07
			var pellets := 5 + lvl if not evo else 18
			for i in pellets:
				var a := (float(i) / (pellets - 1) - 0.5) * 0.8 if not evo else TAU * i / pellets
				for e in _bullet(from + aim.rotated(Vector3.UP, a), aim.rotated(Vector3.UP, a), 16.0 * st.area, (6.0 + lvl * 1.6) * dmg, 2, Color(1, 0.7, 0.3), 0.1):
					e.v += aim.rotated(Vector3.UP, a) * 5.0 / sqrt(e.d.mass)
			n.kick = 1.5
			g.sfx.play("shotgun", -9.0)
		"flame":
			n.cd = 0.1
			var reach: float = (10.0 + lvl) * st.area
			for i in 2:
				g.fx.puff(muzzle, aim.rotated(Vector3.UP, randf_range(-0.3, 0.3)) * reach * randf_range(2.6, 3.6) + Vector3(0, -3.5, 0), randf_range(0.5, 0.75) + (0.3 if evo else 0.0), 0.42, Fx.FIRE, 1.3)
			for e: Horde.Foe in g.horde.foes:
				var to := e.p - from
				to.y = 0.0
				if not e.dead and to.length() < reach + e.r and (to.normalized().dot(aim) > 0.86 or to.length() < 3.0):
					e.burn = maxf(e.burn, (7.0 + lvl * 3.5) * dmg)
					e.burn_t = 2.2
					g.horde.damage(e, (0.7 + lvl * 0.35) * dmg, false, true)
					if evo and e.dead:
						g.horde.blast(e.p, 4.5, 26.0 * dmg)
			g.sfx.play("flame", -18.0)
		"arc":
			n.cd = 1.25 - lvl * 0.09
			for k in 2 if evo else 1:
				var hit: Array = []
				var at := from + Vector3(0, 1.2, 0)
				var e: Horde.Foe = target if k == 0 else g.horde.nearest(from, 21.0 * st.area, [target])
				for j in 2 + lvl + (5 if evo else 0):
					if e == null:
						break
					hit.append(e)
					g.fx.lightning(at, e.p + Vector3(0, 1, 0), Color(1, 0.55, 0.85) if evo else Color(0.5, 0.92, 1.0), 0.2 if evo else 0.14)
					g.fx.puff(e.p + Vector3(0, 1, 0), Vector3.ZERO, 0.8, 0.1, [Color(0.8, 1, 1, 0)])
					at = e.p + Vector3(0, 1, 0)
					g.horde.damage(e, (11.0 + lvl * 4.5) * dmg)
					e = g.horde.nearest(at, 9.5 * st.area, hit)
			n.kick = 0.7
			g.sfx.play("zap", -11.0)
		"harpoon":
			n.cd = 1.7 - lvl * 0.13
			var s := _shot("spear", muzzle, (target.p - from).normalized() * Vector3(1, 0, 1) * 62.0, (26.0 + lvl * 13.0) * dmg, 1.0 * st.area, evo)
			s.life = 0.95
			n.kick = 2.0
			g.sfx.play("harpoon", -9.0)
		"hornet":
			n.cd = 2.5 - lvl * 0.12
			for i in 1 + lvl:
				var s := _shot("rocket", muzzle + Vector3(0, 0.5, 0), aim.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 15.0 + Vector3(0, 9, 0), (13.0 + lvl * 3.5) * dmg, 3.2 * st.area, evo)
				s.life = 2.6
			n.kick = 1.6
			g.sfx.play("rocket", -9.0)
		"mines":
			n.cd = 2.3 - lvl * 0.22
			for i in 3 if evo else 1:
				var s := _shot("mine", from + Vector3((i - 1) * 3.0 if evo else 0.0, -1.0, 0), Vector3((i - 1) * 2.0 if evo else randf_range(-4, 4), 4, 4), (28.0 + lvl * 13.0) * dmg, (3.6 + lvl * 0.25) * st.area, evo)
				s.life = 6.0
		"moth":
			n.cd = 1.9 - lvl * 0.17
			n.actor.fire()
			g.fx.beam(from + aim * 1.5, target.p + Vector3(0, 1, 0), 0.13, Color(1, 1, 0.85), 0.14)
			g.horde.damage(target, (30.0 + lvl * 15.0) * dmg)
			n.kick = 1.2
			g.sfx.play("shot", -10.0, 0.05, 0.55)
		"tick":
			n.cd = 2.1 - lvl * 0.2
			n.actor.fire(0.3)
			var d := from.distance_to(target.p)
			var life := clampf(d / 20.0, 0.35, 1.2)
			var v := (target.p + target.v * life * 0.5 - from) / life
			v.y = (0.4 - from.y + 0.5 * 24.0 * life * life) / life
			var s := _shot("bomb", from, v, (22.0 + lvl * 9.0) * dmg, (3.3 + lvl * 0.25) * st.area, false)
			s.life = life
			n.kick = 1.5
		"auntie":
			n.cd = 0.5
			if g.rig.hp < st.max_hp:
				g.rig.heal(0.3 + lvl * 0.22, false)
			if target and target.aboard:
				n.actor.fire()
				g.fx.lightning(from, target.p + Vector3(0, 1, 0), Color(1, 0.85, 0.4))
				g.horde.damage(target, (9.0 + lvl * 7.0) * dmg)
				g.sfx.play("zap", -13.0)


func _toughest(p: Vector3, reach: float) -> Horde.Foe:
	var best: Horde.Foe = null
	for e: Horde.Foe in g.horde.foes:
		if not e.dead and e.p.distance_to(p) < reach and (best == null or e.hp > best.hp):
			best = e
	return best


func _pop_barrel(n: Gun, from: Vector3, st: Dictionary) -> void:
	for t: World.Thing in g.world.things:
		if t.kind == "barrel" and not t.dead and t.p.distance_to(focus_at) < 4.0 and t.p.distance_to(from) < 60.0:
			n.cd = 0.25
			n.yaw = atan2(-(t.p.x - from.x), -(t.p.z - from.z))
			g.fx.beam(from, t.p + Vector3(0, 1, 0), 0.12, Color(1, 0.85, 0.35))
			g.sfx.play("shot", -15.0)
			t.hp -= 7.0 * st.dmg
			if t.hp <= 0.0:
				g.world.explode_barrel(t)
			return


## Instant-hit round. Returns whoever it struck.
func _bullet(from: Vector3, dir: Vector3, reach: float, dmg: float, pierce: int, col: Color, width: float) -> Array[Horde.Foe]:
	var list: Array[Horde.Foe] = g.horde.along(from, dir, reach, 0.25)
	if list.size() > pierce:
		list.resize(pierce)
	var end := from + dir * reach
	end.y = 0.6
	for e in list:
		if list.size() >= pierce and e == list[-1]:
			end = e.p + Vector3(0, 0.9, 0)
		g.horde.damage(e, dmg)
		if randf() < 0.5:
			g.fx.puff(e.p + Vector3(randf_range(-0.5, 0.5), 1.1, 0), Vector3(0, 3, 3), 0.32, 0.12, [Color(1, 0.95, 0.6, 0)])
		g.sfx.play("hit", -20.0)
	g.fx.beam(from, end, width, col, 0.06)
	return list


func _shot(kind: String, p: Vector3, v: Vector3, dmg: float, r: float, evo: bool) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.p = p
	s.v = v
	s.dmg = dmg
	s.r = r
	s.evo = evo
	s.node = Models.inst(kind)
	add_child(s.node)
	s.node.position = p
	shots.append(s)
	return s


func _tick_shots(dt: float) -> void:
	var born: Array = []
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		s.life -= dt
		var done := s.life <= 0.0
		match s.kind:
			"spear":
				s.p += s.v * dt
				s.p.y = maxf(s.p.y - dt * 8.0, 1.2)
				s.node.basis = Basis.looking_at(s.v)
				for e: Horde.Foe in g.horde.foes:
					if not e.dead and not s.hit.has(e) and Vector2(e.p.x - s.p.x, e.p.z - s.p.z).length() < e.r + s.r + 0.6:
						s.hit.append(e)
						g.horde.damage(e, s.dmg)
						e.v += s.v * 0.12 / sqrt(e.d.mass)
						g.sfx.play("clang", -12.0)
				if s.evo:
					s.tick -= dt
					if s.tick <= 0.0:
						s.tick = 0.1
						g.fx.explosion(s.p, 2.8)
						g.horde.blast(s.p, 3.4, s.dmg * 0.35)
			"rocket":
				if s.target == null or s.target.dead:
					s.target = g.horde.nearest(s.p + s.v * 0.3, 45.0)
				var goal := s.v
				if s.target:
					goal = (s.target.p + Vector3(0, 0.8, 0) - s.p).normalized() * 40.0
				s.v = s.v.lerp(goal, minf(dt * 5.0, 1.0))
				s.p += s.v * dt
				s.node.basis = Basis.looking_at(s.v if s.v.length() > 0.1 else Vector3.FORWARD)
				if randf() < dt * 30.0:
					g.fx.puff(s.p, Vector3.ZERO, 0.3, 0.3, Fx.FIRE)
				if s.p.y < 0.3 or (s.target and s.p.distance_to(s.target.p) < s.target.r + 0.9):
					done = true
				if done:
					_burst(s, "boom")
					if s.evo and s.r > 2.0:
						for k in 3:
							born.append([s.p + Vector3(0, 1, 0), Vector3(randf_range(-14, 14), 10, randf_range(-14, 14)), s.dmg * 0.45])
			"bomb":
				s.v.y -= 24.0 * dt
				s.p += s.v * dt
				s.node.rotate_x(dt * 8.0)
				if done:
					_burst(s, "boom")
			"mine":
				s.v.y -= 20.0 * dt
				s.p += s.v * dt
				if s.p.y <= 0.0:
					s.p.y = 0.0
					# settles, then slides back slowly so it stays a threat
					s.v = Vector3(0, 0, 5.0)
				if s.p.z > 50.0:
					done = true
				elif s.p.y < 0.5:
					var e: Horde.Foe = g.horde.nearest(s.p, 3.0)
					if (e and not e.aboard) or done:
						_burst(s, "boom")
						done = true
		s.node.position = s.p
		if done:
			s.node.queue_free()
			shots.remove_at(i)
	for b: Array in born:
		var c := _shot("rocket", b[0], b[1], b[2], 1.9, true)
		c.life = 1.6


func _burst(s: Shot, sound: String) -> void:
	g.fx.explosion(s.p, s.r)
	g.horde.blast(s.p, s.r, s.dmg)
	g.sfx.play(sound, -12.0, 0.15)


func _tick_saws(dt: float) -> void:
	var lvl: int = g.owned.saws
	var evo: bool = g.evolved.has("saws")
	_saw_a += dt * (2.0 + lvl * 0.22)
	var inner: int = lvl + 1
	for i in saws.size():
		var outer := i >= inner
		var n := saws.size() - inner if outer else inner
		var a := (-_saw_a * 0.8 if outer else _saw_a) + TAU * (i - inner if outer else i) / n
		var reach: float = (1.0 + (0.5 if outer else 0.0)) * (0.8 + 0.2 * g.stats.area)
		var p := Vector3(g.rig.x + cos(a) * 6.2 * reach, 1.2, g.rig.z + 0.5 + sin(a) * 13.5 * reach)
		saws[i].position = p
		saws[i].rotation = Vector3(0.12, -g.time * 17.0, 0)
		for e: Horde.Foe in g.horde.foes:
			if not e.dead and e.saw_cd <= 0.0 and Vector2(e.p.x - p.x, e.p.z - p.z).length() < e.r + 1.2:
				e.saw_cd = 0.28
				g.horde.damage(e, (9.0 + lvl * 4.0) * g.stats.dmg * (1.5 if evo else 1.0))
				e.v += (e.p - p).normalized() * 5.0 / sqrt(e.d.mass)
				g.fx.puff(p, Vector3(0, 4, 5), 0.35, 0.15, [Color(1, 0.9, 0.5, 0)])
				g.sfx.play("saw", -15.0)
