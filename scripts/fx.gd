class_name Fx
extends Node3D
## Pooled effects drawn with MultiMeshes: puffs, chunks, beams, rings, numbers.

const MAX_PUFF := 420
const MAX_CHUNK := 220
const MAX_BEAM := 160
const MAX_RING := 64

const FIRE: Array[Color] = [Color(1, 0.98, 0.8, 0), Color(1, 0.8, 0.25, 0), Color(1, 0.42, 0.12, 0), Color(0.36, 0.22, 0.38, 1)]
const ION: Array[Color] = [Color(0.85, 1, 1, 0), Color(0.35, 0.85, 0.94, 0), Color(0.23, 0.33, 0.78, 0)]
const DUST: Array[Color] = [Color(0.98, 0.84, 0.66, 1), Color(0.93, 0.74, 0.57, 1)]

class Bit:
	var p: Vector3
	var v: Vector3
	var size := 1.0
	var end := 0.0
	var t := 0.0
	var life := 1.0
	var cols: Array
	var rot := Vector3.ZERO
	var spin := Vector3.ZERO
	var grav := 0.0
	var b := Vector3.ZERO ## beam end
	var style := 0.0

var shake := 0.0
var drift := 0.0 ## world speed, so debris falls behind the rig
var _puffs: Array[Bit] = []
var _chunks: Array[Bit] = []
var _beams: Array[Bit] = []
var _rings: Array[Bit] = []
var _mp: MultiMesh
var _mc: MultiMesh
var _mb: MultiMesh
var _mr: MultiMesh
var _labels: Array[Label3D] = []
var _label_t: Array[float] = []
var _next_label := 0


func _ready() -> void:
	_mp = _multi(Models.get_mesh("puff"), MAX_PUFF)
	_mc = _multi(Models.get_mesh("chunk"), MAX_CHUNK)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.material = Look.shader("beam")
	_mb = _multi(bm, MAX_BEAM)
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.material = Look.shader("ring")
	_mr = _multi(q, MAX_RING, true)
	for i in 36:
		var l := Label3D.new()
		l.font = Look.head()
		l.font_size = 64
		l.outline_size = 22
		l.outline_modulate = Look.INK
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.visible = false
		add_child(l)
		_labels.append(l)
		_label_t.append(0.0)


func _multi(mesh: Mesh, n: int, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-200, -20, -300), Vector3(400, 120, 400))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func clear() -> void:
	_puffs.clear()
	_chunks.clear()
	_beams.clear()
	_rings.clear()
	shake = 0.0
	for i in _labels.size():
		_labels[i].visible = false


func puff(p: Vector3, v: Vector3, size: float, life: float, cols: Array, end := 0.0) -> void:
	if _puffs.size() >= MAX_PUFF:
		return
	var b := Bit.new()
	b.p = p
	b.v = v
	b.size = size
	b.end = end
	b.life = life
	b.cols = cols
	_puffs.append(b)


func chunk(p: Vector3, v: Vector3, size: float, col: Color) -> void:
	if _chunks.size() >= MAX_CHUNK:
		return
	var b := Bit.new()
	b.p = p
	b.v = v
	b.size = size
	b.life = randf_range(0.8, 1.5)
	b.cols = [col]
	b.grav = 26.0
	b.rot = Vector3(randf(), randf(), randf()) * TAU
	b.spin = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	_chunks.append(b)


func beam(a: Vector3, z: Vector3, width: float, col: Color, life := 0.07) -> void:
	if _beams.size() >= MAX_BEAM or a.distance_squared_to(z) < 0.01:
		return
	var b := Bit.new()
	b.p = a
	b.b = z
	b.size = width
	b.life = life
	b.cols = [col]
	_beams.append(b)


func lightning(a: Vector3, z: Vector3, col: Color, width := 0.13) -> void:
	var last := a
	var n := clampi(int(a.distance_to(z) / 2.0), 2, 7)
	for i in n:
		var q := a.lerp(z, float(i + 1) / n)
		if i < n - 1:
			q += Vector3(randf_range(-0.8, 0.8), randf_range(-0.5, 0.8), randf_range(-0.8, 0.8))
		beam(last, q, width, col, 0.13)
		last = q


func ring(p: Vector3, radius: float, life: float, col: Color, warning := false) -> void:
	if _rings.size() >= MAX_RING:
		return
	var b := Bit.new()
	b.p = Vector3(p.x, 0.12, p.z)
	b.size = radius
	b.life = life
	b.cols = [col]
	b.style = 1.0 if warning else 0.0
	_rings.append(b)


func explosion(p: Vector3, radius: float, cols: Array = FIRE) -> void:
	var n := clampi(int(5 + radius * 1.6), 6, 16)
	for i in n:
		var a := randf() * TAU
		var d := Vector3(cos(a), randf_range(0.1, 1.0), sin(a))
		puff(p + d * radius * 0.25 + Vector3(0, 0.4, 0), d * radius * randf_range(1.2, 2.4), radius * randf_range(0.26, 0.46), randf_range(0.28, 0.6), cols)
	puff(p + Vector3(0, 0.5, 0), Vector3.ZERO, radius * 0.7, 0.16, [Color(1, 1, 0.92, 0)], radius * 0.9)
	ring(p, radius * 1.25, 0.28, Color(1, 0.95, 0.75, 0.9))
	shake = minf(shake + radius * 0.05, 1.0)


func debris(p: Vector3, col: Color, n: int, power := 9.0) -> void:
	for i in n:
		var c: Color = [col, Look.IRON, Look.BONE, col][i % 4]
		chunk(p + Vector3(0, 0.8, 0), Vector3(randf_range(-1, 1) * power, randf_range(0.5, 1.2) * power, randf_range(-1, 1) * power), randf_range(0.25, 0.7), c)


func text(p: Vector3, s: String, col: Color, size := 1.0) -> void:
	var l := _labels[_next_label]
	_label_t[_next_label] = 0.75
	_next_label = (_next_label + 1) % _labels.size()
	l.text = s
	l.modulate = col
	l.pixel_size = 0.016 * size
	l.position = p + Vector3(randf_range(-0.5, 0.5), 2.2, 0)
	l.visible = true


func tick(dt: float) -> void:
	shake = maxf(shake - dt * 1.8, 0.0)
	_age(_puffs, dt)
	_age(_chunks, dt)
	_age(_beams, dt)
	_age(_rings, dt)
	for i in _puffs.size():
		var b := _puffs[i]
		b.v *= 1.0 - minf(dt * 3.5, 0.9)
		b.p += b.v * dt
		b.p.z += drift * dt * 0.55
		var f := b.t / b.life
		var s := lerpf(b.size, b.end, f * f) * minf(1.0, 0.4 + f * 6.0)
		_mp.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.01)), b.p))
		_mp.set_instance_color(i, _lin(b.cols[mini(int(f * b.cols.size()), b.cols.size() - 1)]))
	_mp.visible_instance_count = _puffs.size()
	for i in _chunks.size():
		var b := _chunks[i]
		b.v.y -= b.grav * dt
		b.p += b.v * dt
		b.p.z += drift * dt * 0.7
		if b.p.y < 0.15 and b.v.y < 0.0:
			b.p.y = 0.15
			b.v *= Vector3(0.6, -0.4, 0.6)
			b.spin *= 0.6
		b.rot += b.spin * dt
		var s := b.size * minf(1.0, (b.life - b.t) * 4.0)
		_mc.set_instance_transform(i, Transform3D(Basis.from_euler(b.rot).scaled(Vector3.ONE * maxf(s, 0.01)), b.p))
		_mc.set_instance_color(i, _lin(b.cols[0]))
	_mc.visible_instance_count = _chunks.size()
	for i in _beams.size():
		var b := _beams[i]
		var d := b.b - b.p
		var w := b.size * (1.0 - b.t / b.life * 0.7)
		var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
		var bas := Basis.looking_at(d, up) * Basis.from_scale(Vector3(w, w, d.length()))
		_mb.set_instance_transform(i, Transform3D(bas, (b.p + b.b) * 0.5))
		_mb.set_instance_color(i, b.cols[0].srgb_to_linear())
	_mb.visible_instance_count = _beams.size()
	for i in _rings.size():
		var b := _rings[i]
		var f := b.t / b.life
		var r := b.size if b.style > 0.5 else b.size * (0.3 + 0.7 * sqrt(f))
		_mr.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, 1, r)), b.p))
		_mr.set_instance_color(i, _lin(b.cols[0]))
		_mr.set_instance_custom_data(i, Color(f, b.style, 0, 0))
	_mr.visible_instance_count = _rings.size()
	for i in _labels.size():
		if _label_t[i] > 0.0:
			_label_t[i] -= dt
			_labels[i].position.y += dt * 3.5
			if _label_t[i] <= 0.0:
				_labels[i].visible = false


func _lin(c: Color) -> Color:
	var l := c.srgb_to_linear()
	l.a = c.a
	return l


func _age(list: Array[Bit], dt: float) -> void:
	var i := 0
	while i < list.size():
		list[i].t += dt
		if list[i].t >= list[i].life:
			list[i] = list[list.size() - 1]
			list.pop_back()
		else:
			i += 1
