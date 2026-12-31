class_name MeshKit
extends RefCounted
## Builds chunky low-poly meshes out of simple solids and bakes in the extra
## data the cel and outline shaders need. Colours with alpha 0 glow.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _s := PackedFloat32Array()
var _part := 0
var _ids := PackedInt32Array()
var group := 0 ## when baking sprites, lines are only drawn between different groups or colours
var xf := Transform3D.IDENTITY ## applied to everything added after it is set


static func rot(x := 0.0, y := 0.0, z := 0.0) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))


func _tri(a: Vector3, b: Vector3, c: Vector3, hint: Vector3, col: Color,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, size := Vector2.ZERO) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot(hint) < 0.0:
		n = -n
	else: # Godot front faces wind clockwise
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	var lin := col.srgb_to_linear()
	lin.a = col.a
	for p: Vector3 in [a, b, c]:
		_v.append(xf * p)
		_n.append((xf.basis * n).normalized())
		_c.append(lin)
		_uv2.append(size)
		_ids.append(hash([group, col]))
	_uv.append(ua)
	_uv.append(ub)
	_uv.append(uc)


func _end(smooth: bool) -> void:
	var by_pos := {}
	for i in range(_part, _v.size()):
		var key := Vector3i((_v[i] * 500.0).round())
		var list: Array = by_pos.get_or_add(key, [])
		var dup := false
		for m: Vector3 in list:
			if m.dot(_n[i]) > 0.999:
				dup = true
				break
		if not dup:
			list.append(_n[i])
	for i in range(_part, _v.size()):
		var list: Array = by_pos[Vector3i((_v[i] * 500.0).round())]
		var all := Vector3.ZERO
		var near := Vector3.ZERO
		for m: Vector3 in list:
			all += m
			if m.dot(_n[i]) > 0.6:
				near += m
		all = all.normalized()
		_s.append_array([all.x, all.y, all.z])
		if smooth:
			_n[i] = near.normalized()
	_part = _v.size()


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3, col: Color, inked := true) -> void:
	var s := Vector2(a.distance_to(b), a.distance_to(d)) if inked else Vector2.ZERO
	_tri(a, b, c, hint, col, Vector2.ZERO, Vector2(s.x, 0), s, s)
	_tri(a, c, d, hint, col, Vector2.ZERO, s, Vector2(0, s.y), s)


## Box whose top can be scaled and shifted, for wedges, cabs and hoods.
func box(at: Vector3, size: Vector3, col: Color, b := Basis.IDENTITY, top := Vector2.ONE, shift := Vector2.ZERO) -> MeshKit:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var sc := top if y > 0 else Vector2.ONE
		var sh := shift if y > 0 else Vector2.ZERO
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(q.x * h.x * sc.x + sh.x, y * h.y, q.y * h.z * sc.y + sh.y))
	var mid := Vector3(shift.x * 0.5, 0, shift.y * 0.5)
	for f: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var ce := (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) * 0.25
		_quad(at + b * p[f[0]], at + b * p[f[1]], at + b * p[f[2]], at + b * p[f[3]], b * (ce - mid), col)
	_end(false)
	return self


## Spins a (radius, height) profile around the local Y axis.
func lathe(at: Vector3, profile: Array, col: Color, b := Basis.IDENTITY, sides := 12, smooth := true, stripes: Array = []) -> MeshKit:
	for i in range(profile.size() - 1):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var d := p1 - p0
		var cc: Color = stripes[i] if i < stripes.size() and stripes[i] != null else col
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var r0 := Vector3(cos(a0), 0, sin(a0))
			var r1 := Vector3(cos(a1), 0, sin(a1))
			var hint := (r0 + r1).normalized() * d.y - Vector3.UP * d.x
			var v0 := at + b * (r0 * p0.x + Vector3.UP * p0.y)
			var v1 := at + b * (r1 * p0.x + Vector3.UP * p0.y)
			var v2 := at + b * (r1 * p1.x + Vector3.UP * p1.y)
			var v3 := at + b * (r0 * p1.x + Vector3.UP * p1.y)
			var len := d.length()
			var sz := Vector2(0, len) if len > 0.12 else Vector2.ZERO
			_tri(v0, v1, v2, b * hint, cc, Vector2.ZERO, Vector2.ZERO, Vector2(0, len), sz)
			_tri(v0, v2, v3, b * hint, cc, Vector2.ZERO, Vector2(0, len), Vector2(0, len), sz)
	_end(smooth)
	return self


func cyl(at: Vector3, r: float, h: float, col: Color, b := Basis.IDENTITY, sides := 10, r_top := -1.0) -> MeshKit:
	var rt := r if r_top < 0.0 else r_top
	return lathe(at, [Vector2(0, -h * 0.5), Vector2(r, -h * 0.5), Vector2(rt, h * 0.5), Vector2(0, h * 0.5)], col, b, sides, sides > 6)


func ball(at: Vector3, r: Vector3, col: Color, b := Basis.IDENTITY, sides := 10, rings := 6) -> MeshKit:
	var prof: Array = []
	for i in rings + 1:
		var a := PI * i / rings - PI * 0.5
		prof.append(Vector2(cos(a), sin(a)))
	var start := _v.size()
	lathe(Vector3.ZERO, prof, col, Basis.IDENTITY, sides, true)
	var m := Transform3D(b * Basis.from_scale(r), at)
	var inv := m.basis.inverse().transposed()
	var ixf := xf.affine_inverse()
	for i in range(start, _v.size()):
		_v[i] = xf * (m * (ixf * _v[i]))
		_n[i] = (xf.basis * (inv * (ixf.basis * _n[i]))).normalized()
		_uv2[i] = Vector2.ZERO
		_s[i * 3] = _n[i].x
		_s[i * 3 + 1] = _n[i].y
		_s[i * 3 + 2] = _n[i].z
	return self


## Round bar between two points.
func rod(a: Vector3, z: Vector3, r: float, col: Color, sides := 6, r_end := -1.0) -> MeshKit:
	var y := (z - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return cyl((a + z) * 0.5, r, a.distance_to(z), col, Basis(x, y, x.cross(y)), sides, r_end)


func spike(at: Vector3, dir: Vector3, r: float, col: Color) -> MeshKit:
	return rod(at, at + dir, r, col, 5, 0.01)


func wheel(at: Vector3, r: float, w: float, hub: Color) -> MeshKit:
	var b := rot(0, 0, 90)
	lathe(at, [Vector2(0, -w * 0.42), Vector2(r * 0.8, -w * 0.5), Vector2(r, -w * 0.3), Vector2(r, w * 0.3), Vector2(r * 0.8, w * 0.5), Vector2(0, w * 0.42)], Color("2b2733"), b, 12)
	cyl(at, r * 0.5, w * 1.1, hub, b, 6)
	return self


## Same shape with a flat random colour per group and paint, used to find inner lines when baking sprites.
func build_ids() -> ArrayMesh:
	var keep := _c
	_c = PackedColorArray()
	for id in _ids:
		_c.append(Color.from_rgba8(id & 255, (id >> 8) & 255, (id >> 16) & 255))
	var m := build()
	_c = keep
	return m


func build() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_CUSTOM0] = _s
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, Look.cel())
	return m
