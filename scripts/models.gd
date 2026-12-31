class_name Models
extends RefCounted
## Every model in the game, built in code once and cached. Forward is -Z.

static var _cache := {}


static func get_mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var k := MeshKit.new()
		var parts := id.split(":")
		var fn := "_" + parts[0]
		if parts.size() > 1:
			Models.new().call(fn, k, parts[1])
		else:
			Models.new().call(fn, k)
		_cache[id] = k.build()
	return _cache[id]


static func inst(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = get_mesh(id)
	return m


# ---------------------------------------------------------------- the rig

func _cab(k: MeshKit) -> void:
	k.box(Vector3(0, 0.85, 0.4), Vector3(2.2, 0.5, 6.0), Look.DARK)
	# tall cab-over body with a raked glasshouse, painted in two tones
	k.box(Vector3(0, 1.85, -0.9), Vector3(3.4, 1.7, 2.9), Look.TEAL, Basis.IDENTITY, Vector2(0.97, 0.98))
	k.box(Vector3(0, 1.45, -0.9), Vector3(3.5, 0.3, 3.0), Look.CREAM)
	k.box(Vector3(0, 3.2, -0.75), Vector3(3.2, 1.1, 2.6), Look.TEAL, Basis.IDENTITY, Vector2(0.84, 0.72), Vector2(0, 0.2))
	k.box(Vector3(0, 3.2, -1.97), Vector3(2.5, 0.72, 0.1), Color("2c4a66"), MeshKit.rot(20))
	k.box(Vector3(0, 3.2, -2.0), Vector3(0.12, 0.8, 0.14), Look.TEAL, MeshKit.rot(20))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.52, 3.15, -0.7), Vector3(0.12, 0.6, 1.3), Color("2c4a66"), MeshKit.rot(0, 0, s * 13))
		k.box(Vector3(s * 1.85, 0.95, -1.6), Vector3(0.5, 0.35, 1.7), Look.CORAL)
		k.box(Vector3(s * 2.05, 3.0, -1.9), Vector3(0.14, 0.7, 0.35), Look.DARK)
	k.cyl(Vector3(0, 3.78, -0.5), 0.85, 0.16, Look.MUSTARD, Basis.IDENTITY, 12)
	# single off-centre searchlight and a riveted grin of a grille
	k.cyl(Vector3(-0.75, 2.15, -2.45), 0.48, 0.35, Look.IRON, MeshKit.rot(90), 12)
	k.cyl(Vector3(-0.75, 2.15, -2.64), 0.36, 0.06, Color(1.0, 0.93, 0.6, 0), MeshKit.rot(90), 12)
	k.cyl(Vector3(1.0, 2.0, -2.42), 0.25, 0.2, Color(1.0, 0.7, 0.3, 0), MeshKit.rot(90), 10)
	for i in 6:
		k.box(Vector3(-1.25 + i * 0.5, 1.5, -2.44), Vector3(0.24, 0.5, 0.16), Look.BONE)
	k.box(Vector3(0, 0.95, -2.5), Vector3(3.7, 0.45, 0.4), Look.IRON)
	# engine block, tanks and twin crooked stacks behind the cab, all on one side
	k.box(Vector3(0, 1.7, 1.5), Vector3(2.2, 1.2, 1.5), Look.IRON)
	k.box(Vector3(0, 2.4, 1.5), Vector3(1.2, 0.35, 1.0), Look.CORAL)
	for i in 2:
		var z := 0.95 + i * 0.8
		k.rod(Vector3(1.45, 1.3, z), Vector3(1.6, 3.9, z + 0.1), 0.2, Look.MUSTARD, 8)
		k.rod(Vector3(1.6, 3.8, z + 0.1), Vector3(2.0, 4.5, z + 0.5), 0.24, Look.DARK, 8)
	k.cyl(Vector3(-1.55, 1.5, 1.5), 0.45, 1.7, Look.CORAL, MeshKit.rot(90), 10)
	k.box(Vector3(0, 1.25, 2.9), Vector3(1.6, 0.35, 1.4), Look.DARK)


## Three fat ribbed water drums slung in a cradle under a gun deck.
func _trailer(k: MeshKit) -> void:
	k.box(Vector3(0, 1.1, 7.0), Vector3(2.0, 0.4, 14.6), Look.DARK)
	for i in 3:
		var z := 2.3 + i * 4.7
		var body: Color = [Look.CREAM, Look.MUSTARD, Look.CREAM][i]
		k.lathe(Vector3(0, 2.45, z), [Vector2(0, -2.2), Vector2(0.9, -2.15), Vector2(1.5, -1.8), Vector2(1.75, -1.2),
			Vector2(1.8, -0.35), Vector2(1.8, 0.35), Vector2(1.75, 1.2), Vector2(1.5, 1.8), Vector2(0.9, 2.15), Vector2(0, 2.2)],
			body, MeshKit.rot(90), 16, true, [null, null, null, null, Look.TEAL if i != 1 else Look.CORAL])
		for r: float in [-1.25, 1.25]:
			k.lathe(Vector3(0, 2.45, z + r), [Vector2(1.7, -0.13), Vector2(1.93, -0.13), Vector2(1.93, 0.13), Vector2(1.7, 0.13)], Look.IRON, MeshKit.rot(90), 16, false)
		k.cyl(Vector3(0, 2.45, z + 2.35), 0.35, 0.4, Look.RUST, MeshKit.rot(90), 8)
		# painted water drop on each flank
		for s: float in [-1.0, 1.0]:
			k.ball(Vector3(s * 1.8, 2.35, z), Vector3(0.06, 0.3, 0.3), Color("2f7fd0"))
			k.box(Vector3(s * 1.82, 2.65, z), Vector3(0.05, 0.38, 0.38), Color("2f7fd0"), MeshKit.rot(45), Vector2(1, 1))
	k.box(Vector3(0, 4.35, 7.0), Vector3(1.9, 0.16, 14.2), Look.RUST)
	for i in 8:
		k.box(Vector3(0, 4.45, 0.6 + i * 1.83), Vector3(2.1, 0.08, 0.3), Look.DARK)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 1.05, 4.9, 0.1), Vector3(s * 1.05, 4.9, 13.9), 0.05, Look.MUSTARD, 5)
		for i in 5:
			k.rod(Vector3(s * 1.0, 4.35, 0.2 + i * 3.4), Vector3(s * 1.05, 4.9, 0.2 + i * 3.4), 0.05, Look.MUSTARD, 5)
		k.box(Vector3(s * 1.6, 0.95, 7.0), Vector3(0.25, 0.6, 7.5), Look.TEAL)
		k.box(Vector3(s * 1.3, 1.4, 14.35), Vector3(0.5, 0.35, 0.15), Color(1.0, 0.25, 0.2, 0))
	k.box(Vector3(0, 1.1, 14.4), Vector3(3.5, 0.35, 0.3), Look.CORAL)


## Stage 2 bolt-on armour.
func _cab2(k: MeshKit) -> void:
	_cab(k)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.85, 1.9, -0.9), Vector3(0.18, 1.5, 2.5), Look.IRON, MeshKit.rot(0, 0, s * 6), Vector2(1, 0.8))
		k.box(Vector3(s * 1.3, 4.0, -1.2), Vector3(0.35, 0.35, 0.35), Color(1.0, 0.85, 0.5, 0))
	for i in 5:
		k.box(Vector3(-1.0 + i * 0.5, 3.25, -2.12), Vector3(0.12, 0.85, 0.12), Look.MUSTARD, MeshKit.rot(20))
	k.box(Vector3(0, 2.72, -2.35), Vector3(3.1, 0.25, 0.4), Look.CORAL)


func _trailer2(k: MeshKit) -> void:
	_trailer(k)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 2.0, 1.15, 7.0), Vector3(0.2, 0.9, 13.6), Look.CORAL, MeshKit.rot(0, 0, s * -10))
		for i in 7:
			k.box(Vector3(s * 2.12, 1.15, 1.0 + i * 2.0), Vector3(0.12, 0.7, 0.4), Look.CREAM, MeshKit.rot(24, 0, s * -10))


## Stage 3: the hauler rebuilt as a hovering slab of dark steel with a furnace inside.
func _cab3(k: MeshKit) -> void:
	var white := Color("8d919c")
	var blue := Color("35323d")
	var glow := Color(Look.EMBER, 0)
	k.box(Vector3(0, 1.3, 0.3), Vector3(3.5, 0.9, 6.6), white, Basis.IDENTITY, Vector2(0.86, 0.94))
	k.box(Vector3(0, 1.3, -3.7), Vector3(3.3, 0.8, 1.9), blue, Basis.IDENTITY, Vector2(0.4, 0.25), Vector2(0, 0.55))
	k.box(Vector3(0, 2.5, -0.2), Vector3(3.0, 1.5, 4.0), white, Basis.IDENTITY, Vector2(0.62, 0.55), Vector2(0, 0.7))
	k.box(Vector3(0, 2.6, -1.66), Vector3(2.0, 0.28, 0.2), glow, MeshKit.rot(48))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 2.05, 1.5, 0.6), Vector3(0.9, 0.7, 4.4), blue, MeshKit.rot(0, 0, s * -18), Vector2(0.6, 0.75))
		k.box(Vector3(s * 1.3, 1.2, -3.0), Vector3(0.22, 0.22, 1.6), glow, MeshKit.rot(0, s * 24))
		k.cyl(Vector3(s * 1.9, 1.5, 2.9), 0.4, 0.3, glow, MeshKit.rot(90), 10)
		k.box(Vector3(s * 1.2, 0.72, 0), Vector3(0.8, 0.2, 5.0), glow)
		k.spike(Vector3(s * 1.5, 2.6, 1.6), Vector3(s * 0.9, 1.5, 1.6), 0.2, blue)


func _trailer3(k: MeshKit) -> void:
	var white := Color("8d919c")
	var blue := Color("35323d")
	var glow := Color(Look.EMBER, 0)
	k.box(Vector3(0, 1.3, 7.0), Vector3(3.2, 0.8, 14.4), blue, Basis.IDENTITY, Vector2(0.85, 0.98))
	for i in 3:
		var z := 2.3 + i * 4.7
		k.lathe(Vector3(0, 2.55, z), [Vector2(0, -2.2), Vector2(1.1, -2.1), Vector2(1.75, -1.5), Vector2(1.85, 0), Vector2(1.75, 1.5), Vector2(1.1, 2.1), Vector2(0, 2.2)], white, MeshKit.rot(90), 8, false)
		for r: float in [-0.75, 0.75]:
			k.lathe(Vector3(0, 2.55, z + r), [Vector2(1.7, -0.1), Vector2(1.93, -0.1), Vector2(1.93, 0.1), Vector2(1.7, 0.1)], glow, MeshKit.rot(90), 8, false)
	k.box(Vector3(0, 4.35, 7.0), Vector3(2.0, 0.2, 14.2), blue)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.05, 4.5, 7.0), Vector3(0.1, 0.12, 14.0), glow)
		k.box(Vector3(s * 2.1, 1.5, 7.0), Vector3(0.7, 0.6, 11.5), white, MeshKit.rot(0, 0, s * -20), Vector2(0.5, 0.9))
		k.box(Vector3(s * 1.1, 0.8, 7.0), Vector3(0.7, 0.2, 12.5), glow)
		k.box(Vector3(s * 1.7, 3.6, 13.2), Vector3(0.18, 2.4, 2.2), blue, MeshKit.rot(0, 0, s * -22), Vector2(1, 0.45), Vector2(0, 0.7))
		k.cyl(Vector3(s * 0.95, 1.9, 14.5), 0.6, 0.4, white, MeshKit.rot(90), 10)
		k.cyl(Vector3(s * 0.95, 1.9, 14.72), 0.45, 0.1, glow, MeshKit.rot(90), 10)


func _laser(k: MeshKit) -> void:
	k.ball(Vector3(0, 0.3, 0), Vector3(0.4, 0.3, 0.4), Color("35323d"))
	k.box(Vector3(0, 0.6, 0), Vector3(0.42, 0.36, 0.9), Color("8d919c"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.17, 0.62, -0.85), Vector3(0.09, 0.2, 1.0), Color("8d919c"))
	k.box(Vector3(0, 0.62, -0.8), Vector3(0.12, 0.1, 1.1), Color(Look.EMBER, 0))


func _bigwheel(k: MeshKit) -> void:
	k.wheel(Vector3.ZERO, 0.85, 0.7, Look.CORAL)
	for i in 4:
		var a := TAU * i / 4.0
		k.box(Vector3(0, cos(a) * 0.62, sin(a) * 0.62), Vector3(0.78, 0.2, 0.2), Look.BONE, MeshKit.rot(rad_to_deg(a)))


func _rigplow(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.15, 0.95, -3.35), Vector3(2.5, 1.5, 0.3), Look.MUSTARD, MeshKit.rot(12, s * -28), Vector2(1.05, 1))
		for i in 3:
			k.spike(Vector3(s * (0.4 + i * 0.75), 0.6, -3.7 + i * 0.38), Vector3(s * 0.2, 0, -0.8), 0.15, Look.BONE)


func _rigspikes(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 9:
			k.spike(Vector3(s * 1.65, 1.0 + (i % 2) * 0.25, 0.8 + i * 1.55), Vector3(s * 0.95, 0.1, 0), 0.17, Look.BONE)


func _rigplates(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.box(Vector3(s * 2.02, 2.1, 2.3 + i * 4.7), Vector3(0.16, 1.7, 2.7), [Look.IRON, Look.RUST, Look.IRON][i], MeshKit.rot(0, 0, s * 9), Vector2(1, 0.8))
			for q: Vector2 in [Vector2(-1, -0.6), Vector2(1, -0.6), Vector2(-0.8, 0.6), Vector2(0.8, 0.6)]:
				k.ball(Vector3(s * 2.12 - s * q.y * 0.1, 2.1 + q.y, 2.3 + i * 4.7 + q.x), Vector3.ONE * 0.1, Look.BONE, Basis.IDENTITY, 6, 4)


# ---------------------------------------------------------------- enemies

## Dart: a three-wheeled dirt bike with a sharpened nose.
func _dart(k: MeshKit) -> void:
	k.wheel(Vector3(0, 0.5, -1.2), 0.5, 0.35, Look.LIME)
	k.wheel(Vector3(0.38, 0.5, 1.0), 0.5, 0.32, Look.LIME)
	k.wheel(Vector3(-0.38, 0.5, 1.0), 0.5, 0.32, Look.LIME)
	k.box(Vector3(0, 0.85, 0), Vector3(0.5, 0.45, 2.0), Look.VIOLET, Basis.IDENTITY, Vector2(0.8, 0.8))
	k.spike(Vector3(0, 0.9, -1.0), Vector3(0, 0.05, -1.35), 0.24, Look.BONE)
	k.rod(Vector3(-0.55, 1.3, -0.7), Vector3(0.55, 1.3, -0.7), 0.06, Look.IRON)
	k.rod(Vector3(0.3, 0.8, 0.9), Vector3(0.45, 1.2, 1.7), 0.11, Look.IRON)


## Skiff: open buggy, driver plus a gunner on a swivel.
func _skiff(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.wheel(Vector3(s * 1.15, 0.6, -1.4), 0.6, 0.5, Look.LIME)
		k.wheel(Vector3(s * 1.2, 0.75, 1.4), 0.75, 0.6, Look.LIME)
		k.rod(Vector3(s * 0.8, 1.0, -0.9), Vector3(s * 0.6, 2.2, 0.1), 0.08, Look.BONE)
		k.rod(Vector3(s * 0.6, 2.2, 0.1), Vector3(s * 0.8, 1.1, 1.6), 0.08, Look.BONE)
		k.spike(Vector3(s * 0.7, 0.75, -2.1), Vector3(s * 0.1, 0.1, -0.9), 0.16, Look.BONE)
	k.box(Vector3(0, 0.85, 0), Vector3(1.6, 0.5, 4.0), Look.VIOLET, Basis.IDENTITY, Vector2(0.9, 0.85))
	k.box(Vector3(0, 1.15, -1.4), Vector3(1.3, 0.3, 1.1), Look.CREAM, MeshKit.rot(12))
	k.box(Vector3(0, 1.3, 1.6), Vector3(1.1, 0.7, 0.8), Look.IRON)
	k.rod(Vector3(-0.6, 2.2, 0.1), Vector3(0.6, 2.2, 0.1), 0.08, Look.BONE)
	k.rod(Vector3(0.45, 2.4, 1.1), Vector3(0.45, 2.5, -0.1), 0.09, Look.IRON)


## Hopper: spring-legged pogo bike whose rider leaps aboard.
func _hopper(k: MeshKit) -> void:
	k.wheel(Vector3(0, 0.55, -1.1), 0.55, 0.3, Look.PINK)
	k.wheel(Vector3(0, 0.55, 1.1), 0.55, 0.4, Look.PINK)
	k.box(Vector3(0, 0.95, 0), Vector3(0.45, 0.4, 1.9), Look.BONE)
	k.rod(Vector3(0, 0.6, -1.1), Vector3(0, 1.6, -0.7), 0.08, Look.IRON)
	k.rod(Vector3(-0.5, 1.6, -0.7), Vector3(0.5, 1.6, -0.7), 0.06, Look.IRON)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.4, 0.9, 0.7), Vector3(s * 0.7, 2.6, 1.2), 0.05, Look.IRON)
		k.box(Vector3(s * 0.75, 2.5, 1.35), Vector3(0.05, 0.6, 0.7), Look.PINK)


## Lobber: flatbed with a kettle mortar.
func _lobber(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.8, 1.0, 2.2]:
			k.wheel(Vector3(s * 1.25, 0.65, z), 0.65, 0.5, Look.LIME)
	k.box(Vector3(0, 1.0, 0.2), Vector3(2.2, 0.4, 5.6), Look.DARK)
	k.box(Vector3(0, 1.8, -1.8), Vector3(2.1, 1.4, 1.5), Look.VIOLET, Basis.IDENTITY, Vector2(0.85, 0.7), Vector2(0, 0.15))
	k.box(Vector3(0, 2.0, -2.5), Vector3(1.6, 0.45, 0.1), Color(Look.LIME, 0), MeshKit.rot(15))
	k.lathe(Vector3(0, 2.1, 1.3), [Vector2(0, -0.8), Vector2(0.8, -0.6), Vector2(0.95, 0), Vector2(0.75, 0.8), Vector2(0.95, 1.0), Vector2(0.6, 1.0), Vector2(0.5, 0.3), Vector2(0, 0.3)], Look.RUST, MeshKit.rot(-28), 12)
	k.cyl(Vector3(0, 2.75, 0.95), 0.55, 0.1, Color(1.0, 0.6, 0.15, 0), MeshKit.rot(-28), 12)


## Bruiser: a dozer-bladed armoured hearse.
func _bruiser(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.0, 0.4, 2.4]:
			k.wheel(Vector3(s * 1.6, 0.8, z), 0.8, 0.65, Look.CORAL)
		k.box(Vector3(s * 1.55, 1.9, 0.3), Vector3(0.25, 1.3, 4.6), Look.IRON, MeshKit.rot(0, 0, s * 10))
		k.spike(Vector3(s * 1.6, 2.2, -1.2), Vector3(s * 0.9, 0.3, -0.2), 0.18, Look.BONE)
		k.spike(Vector3(s * 1.6, 2.2, 1.2), Vector3(s * 0.9, 0.3, 0.2), 0.18, Look.BONE)
	k.box(Vector3(0, 1.6, 0.2), Vector3(2.7, 1.6, 5.6), Look.PLUM, Basis.IDENTITY, Vector2(0.85, 0.92))
	k.box(Vector3(0, 2.8, 0.4), Vector3(2.0, 0.9, 2.8), Look.DARK, Basis.IDENTITY, Vector2(0.8, 0.75))
	k.box(Vector3(0, 2.75, -1.0), Vector3(1.3, 0.2, 0.12), Color(Look.CORAL, 0))
	k.box(Vector3(0, 1.1, -3.2), Vector3(3.9, 1.6, 0.35), Look.MUSTARD, MeshKit.rot(-14))
	for i in 5:
		k.box(Vector3(-1.5 + i * 0.75, 1.1, -3.4), Vector3(0.3, 1.5, 0.1), Look.INK, MeshKit.rot(-14, 0, 25))


## The Foundry: a rolling smelter, boss of the Magpies.
func _foundry(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
			k.wheel(Vector3(s * 2.7, 1.2, z), 1.2, 0.95, Look.LIME)
		k.box(Vector3(s * 2.6, 3.2, 0), Vector3(0.4, 2.0, 11.0), Look.PLUM, MeshKit.rot(0, 0, s * 8))
		for i in 5:
			k.spike(Vector3(s * 2.7, 3.6, -4 + i * 2), Vector3(s * 1.4, 0.7, 0), 0.28, Look.BONE)
		k.rod(Vector3(s * 1.5, 4, 3.4), Vector3(s * 2.1, 8.4, 4.3), 0.5, Look.IRON, 10, 0.7)
		k.cyl(Vector3(s * 2.12, 8.5, 4.32), 0.6, 0.12, Color(1.0, 0.45, 0.1, 0))
	k.box(Vector3(0, 2.4, 0), Vector3(4.6, 1.8, 12.0), Look.DARK)
	# crucible belly
	k.lathe(Vector3(0, 4.0, 1.0), [Vector2(0, -1.6), Vector2(2.0, -1.4), Vector2(2.5, 0.2), Vector2(2.2, 1.6), Vector2(2.5, 1.9), Vector2(1.8, 1.9), Vector2(1.7, 1.2), Vector2(0, 1.2)], Look.RUST, Basis.IDENTITY, 16)
	k.cyl(Vector3(0, 5.5, 1.0), 1.75, 0.15, Color(1.0, 0.55, 0.1, 0), Basis.IDENTITY, 16)
	# beaked figurehead cab
	k.box(Vector3(0, 4.2, -4.0), Vector3(3.6, 2.4, 2.8), Look.VIOLET, Basis.IDENTITY, Vector2(0.75, 0.7), Vector2(0, 0.3))
	k.box(Vector3(0, 4.4, -5.35), Vector3(2.6, 0.35, 0.2), Color(Look.LIME, 0), MeshKit.rot(18))
	k.rod(Vector3(0, 3.8, -5.0), Vector3(0, 2.6, -8.2), 1.05, Look.BONE, 8, 0.05)
	k.box(Vector3(0, 1.4, -6.4), Vector3(5.6, 1.5, 0.5), Look.MUSTARD, MeshKit.rot(-15))
	for i in 5:
		k.spike(Vector3(-1.2 + i * 0.6, 5.3, -3.7), Vector3(-0.6 + i * 0.3, 1.5, 0.8), 0.2, Look.INK if i % 2 else Look.BONE)


# ---------------------------------------------------------------- turrets (origin at mount, aim -Z)

func _base(k: MeshKit, col := Look.IRON) -> void:
	k.cyl(Vector3(0, 0.15, 0), 0.6, 0.3, Look.DARK, Basis.IDENTITY, 10)
	k.cyl(Vector3(0, 0.45, 0), 0.32, 0.4, col, Basis.IDENTITY, 8)


func _chatter(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	k.box(Vector3(0, 0.85, 0.1), Vector3(0.6, 0.5, 1.0), [Look.MUSTARD, Look.CORAL, Look.SKY][t])
	var n := t + 1
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.3
		k.rod(Vector3(x, 0.9, -0.3), Vector3(x, 0.9, -1.5 - t * 0.2), 0.1, Look.IRON, 6)
		k.cyl(Vector3(x, 0.9, -1.5 - t * 0.2), 0.15, 0.25, Look.INK, MeshKit.rot(90), 6)
	k.cyl(Vector3(0.45, 0.8, 0.1), 0.32, 0.3, Look.RUST, MeshKit.rot(0, 0, 90), 8)


func _scatter(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	k.box(Vector3(0, 0.85, 0.2), Vector3(0.9, 0.55, 0.9), [Look.RUST, Look.CORAL, Look.PINK][t])
	for x: float in [-0.25, 0.25]:
		k.rod(Vector3(x, 0.9, -0.1), Vector3(x, 0.9, -1.1), 0.2, Look.IRON, 8, 0.28 + t * 0.05)
		k.cyl(Vector3(x, 0.9, -1.12), 0.2, 0.05, Look.INK, MeshKit.rot(90), 8)
	if t > 0:
		k.rod(Vector3(0, 1.3, 0), Vector3(0, 1.3, -1.1), 0.2, Look.IRON, 8, 0.32)


func _flame(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	for x: float in [-0.36, 0.36]:
		k.lathe(Vector3(x, 0.95, 0.4), [Vector2(0, -0.5), Vector2(0.28, -0.35), Vector2(0.28, 0.35), Vector2(0, 0.5)], [Look.CORAL, Look.MUSTARD, Look.PINK][t], MeshKit.rot(90), 8)
	k.rod(Vector3(0, 0.85, 0.1), Vector3(0, 0.85, -1.0), 0.14, Look.IRON, 6)
	k.rod(Vector3(0, 0.85, -0.9), Vector3(0, 0.9, -1.35 - t * 0.15), 0.15, Look.RUST, 8, 0.36 + t * 0.08)
	k.ball(Vector3(0, 0.7, -1.3), Vector3.ONE * 0.12, Color(1.0, 0.6, 0.1, 0), Basis.IDENTITY, 6, 4)


func _arc(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	k.rod(Vector3(0, 0.5, 0), Vector3(0, 1.7 + t * 0.3, 0), 0.24, Look.RUST, 8, 0.14)
	for i in 3 + t:
		k.cyl(Vector3(0, 0.75 + i * 0.3, 0), 0.42 - i * 0.05, 0.12, Look.CREAM, Basis.IDENTITY, 10)
	k.ball(Vector3(0, 1.95 + t * 0.3, 0), Vector3.ONE * (0.34 + t * 0.07), Color([Look.SKY, Look.SKY, Look.PINK][t], 0))


func _harpoon(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	k.box(Vector3(0, 0.85, 0.2), Vector3(0.35, 0.35, 1.7), [Look.TEAL, Look.TEAL, Look.LIME][t])
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(0, 0.9, -0.5), Vector3(s * (0.95 + t * 0.15), 0.9, -0.05), 0.1, Look.MUSTARD)
		k.rod(Vector3(s * (0.95 + t * 0.15), 0.9, -0.05), Vector3(0, 0.95, 0.8), 0.03, Look.BONE, 4)
	k.rod(Vector3(0, 1.1, 0.8), Vector3(0, 1.1, -1.1), 0.07, Look.BONE)
	k.spike(Vector3(0, 1.1, -1.0), Vector3(0, 0, -0.7), 0.2, Look.CORAL)


func _hornet(k: MeshKit, tier: String) -> void:
	_base(k)
	var t := int(tier)
	k.box(Vector3(0, 1.1, 0), Vector3(1.15, 0.9 + t * 0.1, 1.2), [Look.MUSTARD, Look.CORAL, Look.VIOLET][t], MeshKit.rot(22))
	for x: float in [-0.34, 0.0, 0.34]:
		for y: float in [-0.2, 0.2]:
			var p := Vector3(0, 1.1, 0) + MeshKit.rot(22) * Vector3(x, y, -0.62)
			k.cyl(p, 0.14, 0.1, Look.INK, MeshKit.rot(112), 8)
			k.spike(p, MeshKit.rot(22) * Vector3(0, 0, -0.28), 0.1, Look.CORAL)


func _saw(k: MeshKit) -> void:
	k.cyl(Vector3.ZERO, 0.85, 0.12, Look.BONE, Basis.IDENTITY, 12)
	k.cyl(Vector3.ZERO, 0.35, 0.24, Look.CORAL, Basis.IDENTITY, 8)
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		k.spike(d * 0.75, (d + Vector3(-d.z, 0, d.x) * 0.6) * 0.45, 0.16, Look.BONE)


func _mine(k: MeshKit) -> void:
	k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.7, 0.05), Vector2(0.8, 0.25), Vector2(0.45, 0.45), Vector2(0, 0.45)], Look.RUST, Basis.IDENTITY, 10)
	k.ball(Vector3(0, 0.5, 0), Vector3.ONE * 0.2, Color(1.0, 0.3, 0.2, 0), Basis.IDENTITY, 8, 4)
	for i in 5:
		var a := TAU * i / 5.0
		k.spike(Vector3(cos(a) * 0.65, 0.3, sin(a) * 0.65), Vector3(cos(a), 0.6, sin(a)) * 0.4, 0.1, Look.BONE)


func _rocket(k: MeshKit) -> void:
	k.rod(Vector3(0, 0, 0.5), Vector3(0, 0, -0.35), 0.16, Look.CREAM, 8)
	k.spike(Vector3(0, 0, -0.35), Vector3(0, 0, -0.4), 0.18, Look.CORAL)
	for a: float in [0.0, 90.0]:
		k.box(Vector3(0, 0, 0.45), Vector3(0.6, 0.05, 0.25), Look.CORAL, MeshKit.rot(0, 0, a))
	k.ball(Vector3(0, 0, 0.6), Vector3(0.14, 0.14, 0.3), Color(1.0, 0.75, 0.2, 0), Basis.IDENTITY, 6, 4)


func _spear(k: MeshKit) -> void:
	k.rod(Vector3(0, 0, 1.6), Vector3(0, 0, -1.0), 0.1, Look.BONE)
	k.spike(Vector3(0, 0, -0.9), Vector3(0, 0, -1.0), 0.3, Look.CORAL)
	k.box(Vector3(0, 0, 1.5), Vector3(0.6, 0.06, 0.5), Look.TEAL)


func _bomb(k: MeshKit) -> void:
	k.ball(Vector3.ZERO, Vector3.ONE * 0.42, Look.DARK, Basis.IDENTITY, 10, 6)
	k.cyl(Vector3(0, 0.42, 0), 0.14, 0.2, Look.RUST, Basis.IDENTITY, 6)
	k.ball(Vector3(0, 0.58, 0), Vector3.ONE * 0.13, Color(1.0, 0.7, 0.2, 0), Basis.IDENTITY, 6, 4)


func _bolt(k: MeshKit) -> void:
	k.ball(Vector3.ZERO, Vector3(0.24, 0.24, 0.5), Color(1.0, 0.35, 0.55, 0), Basis.IDENTITY, 6, 4)


# ---------------------------------------------------------------- upgrade icons

func _hotload(k: MeshKit) -> void:
	for i in 3:
		var x := (i - 1) * 0.55
		k.cyl(Vector3(x, 0.5, 0), 0.22, 0.9, Look.MUSTARD, Basis.IDENTITY, 10)
		k.lathe(Vector3(x, 0.95, 0), [Vector2(0.21, 0), Vector2(0.17, 0.3), Vector2(0, 0.6)], Look.CORAL, Basis.IDENTITY, 10)


func _coolant(k: MeshKit) -> void:
	k.box(Vector3(0, 0.75, 0), Vector3(1.1, 1.4, 0.55), Look.SKY)
	k.box(Vector3(0, 0.75, -0.3), Vector3(0.7, 0.2, 0.06), Look.CREAM, MeshKit.rot(0, 0, 45))
	k.box(Vector3(0, 0.75, -0.3), Vector3(0.7, 0.2, 0.06), Look.CREAM, MeshKit.rot(0, 0, -45))
	k.box(Vector3(0.1, 1.6, 0), Vector3(0.6, 0.12, 0.2), Look.IRON)
	k.cyl(Vector3(-0.38, 1.6, 0), 0.14, 0.35, Look.CORAL, MeshKit.rot(0, 0, 25), 8)


func _barrels(k: MeshKit) -> void:
	for i in 2:
		k.rod(Vector3(-0.7, 0.4 + i * 0.6, 0.2), Vector3(0.7, 0.7 + i * 0.6, -0.2), 0.2, Look.IRON, 10)
		k.rod(Vector3(0.55, 0.66 + i * 0.6, -0.16), Vector3(0.95, 0.75 + i * 0.6, -0.27), 0.28, Look.CORAL, 10)


func _plates(k: MeshKit) -> void:
	k.box(Vector3(0, 0.8, 0), Vector3(1.4, 1.5, 0.2), Look.IRON, Basis.IDENTITY, Vector2(1.1, 1))
	k.box(Vector3(0.1, 0.75, -0.18), Vector3(0.9, 0.8, 0.14), Look.RUST, MeshKit.rot(0, 0, 14))
	for q: Vector2 in [Vector2(-0.55, 0.25), Vector2(0.55, 0.25), Vector2(-0.6, 1.35), Vector2(0.6, 1.35)]:
		k.ball(Vector3(q.x, q.y, -0.14), Vector3.ONE * 0.1, Look.BONE, Basis.IDENTITY, 6, 4)


func _spikes(k: MeshKit) -> void:
	k.box(Vector3(0, 0.25, 0), Vector3(1.6, 0.3, 0.6), Look.CORAL)
	for i in 4:
		k.spike(Vector3(-0.6 + i * 0.4, 0.4, 0), Vector3((i - 1.5) * 0.15, 1.1, 0), 0.2, Look.BONE)


func _plow(k: MeshKit) -> void:
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.45), Vector3(0, 0.3, 1.4))
	_rigplow(k)


func _magnet(k: MeshKit) -> void:
	for i in 7:
		var a0 := PI * i / 7.0
		var a1 := PI * (i + 1) / 7.0
		k.rod(Vector3(cos(a0) * 0.6, 0.85 + sin(a0) * 0.6, 0), Vector3(cos(a1) * 0.6, 0.85 + sin(a1) * 0.6, 0), 0.21, Look.CORAL, 8)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.6, 0.9, 0), Vector3(s * 0.6, 0.45, 0), 0.21, Look.CORAL, 8)
		k.rod(Vector3(s * 0.6, 0.45, 0), Vector3(s * 0.6, 0.15, 0), 0.22, Look.BONE, 8)


func _wrench(k: MeshKit) -> void:
	k.rod(Vector3(-0.45, 0.2, 0), Vector3(0.35, 1.3, 0), 0.15, Look.TEAL, 6)
	for a: float in [-1.0, 1.0]:
		k.box(Vector3(0.45, 1.45, 0) + MeshKit.rot(0, 0, -36) * Vector3(a * 0.26, 0.14, 0), Vector3(0.2, 0.55, 0.26), Look.TEAL, MeshKit.rot(0, 0, -36))
	k.box(Vector3(0.42, 1.36, 0), Vector3(0.6, 0.24, 0.26), Look.TEAL, MeshKit.rot(0, 0, -36))


func _lucky(k: MeshKit) -> void:
	k.box(Vector3(-0.25, 0.5, 0), Vector3(0.85, 0.85, 0.85), Look.CREAM, MeshKit.rot(0, 25))
	k.box(Vector3(0.35, 1.25, 0), Vector3(0.7, 0.7, 0.7), Look.LIME, MeshKit.rot(20, 40, 15))
	for q: Vector2 in [Vector2(-0.2, 0.2), Vector2(0, 0), Vector2(0.2, -0.2)]:
		k.ball(Vector3(-0.25, 0.5, 0) + MeshKit.rot(0, 25) * Vector3(q.x, q.y, -0.43), Vector3(0.09, 0.09, 0.04), Look.INK, Basis.IDENTITY, 6, 4)


func _tuned(k: MeshKit) -> void:
	k.box(Vector3(0, 0.5, 0), Vector3(1.0, 0.8, 0.9), Look.IRON)
	k.box(Vector3(0, 1.05, 0), Vector3(0.6, 0.35, 0.7), Look.CORAL)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.rod(Vector3(s * 0.45, 0.75, -0.3 + i * 0.3), Vector3(s * 0.95, 1.35, -0.25 + i * 0.3), 0.1, Look.MUSTARD, 6, 0.14)


func _patch(k: MeshKit) -> void:
	_repair(k)


# ---------------------------------------------------------------- road and scenery

func _scrap(k: MeshKit) -> void:
	k.lathe(Vector3.ZERO, [Vector2(0.18, -0.14), Vector2(0.45, -0.14), Vector2(0.45, 0.14), Vector2(0.18, 0.14), Vector2(0.18, -0.14)], Color(1, 1, 1, 0), MeshKit.rot(90), 6, false)


func _repair(k: MeshKit) -> void:
	k.box(Vector3(0, 0.75, 0), Vector3(1.5, 1.1, 0.9), Look.CORAL)
	k.box(Vector3(0, 0.75, -0.48), Vector3(0.75, 0.22, 0.08), Color(1, 1, 0.9, 0))
	k.box(Vector3(0, 0.75, -0.48), Vector3(0.22, 0.75, 0.08), Color(1, 1, 0.9, 0))
	k.box(Vector3(0, 0.75, 0.48), Vector3(0.75, 0.22, 0.08), Color(1, 1, 0.9, 0))
	k.box(Vector3(0, 0.75, 0.48), Vector3(0.22, 0.75, 0.08), Color(1, 1, 0.9, 0))
	k.box(Vector3(0, 1.45, 0), Vector3(0.7, 0.2, 0.2), Look.IRON)


func _crate(k: MeshKit) -> void:
	k.box(Vector3(0, 0.8, 0), Vector3(1.9, 1.2, 1.4), Look.MUSTARD)
	k.box(Vector3(0, 1.5, 0), Vector3(2.0, 0.35, 1.5), Look.RUST, Basis.IDENTITY, Vector2(0.9, 0.8))
	for x: float in [-0.7, 0.7]:
		k.box(Vector3(x, 0.95, 0), Vector3(0.2, 1.5, 1.6), Look.IRON)
	k.box(Vector3(0, 1.1, -0.75), Vector3(0.4, 0.4, 0.15), Color(Look.LIME, 0))
	k.box(Vector3(0, 1.1, 0.75), Vector3(0.4, 0.4, 0.15), Color(Look.LIME, 0))


func _wreck(k: MeshKit) -> void:
	k.xf = Transform3D(MeshKit.rot(4, 35, 8), Vector3(0, 0.1, 0))
	k.box(Vector3(0, 0.8, 0), Vector3(2.2, 0.8, 4.8), Look.RUST)
	k.box(Vector3(0, 1.5, 0.4), Vector3(1.9, 0.8, 2.2), Color("8c4a34"), Basis.IDENTITY, Vector2(0.8, 0.7))
	k.box(Vector3(0, 1.45, -0.65), Vector3(1.5, 0.5, 0.2), Look.INK, MeshKit.rot(30))
	k.wheel(Vector3(1.1, 0.5, 1.5), 0.5, 0.4, Look.IRON)
	k.wheel(Vector3(-1.1, 0.5, 1.5), 0.5, 0.4, Look.IRON)
	k.box(Vector3(0.3, 1.35, -1.8), Vector3(1.7, 0.1, 1.5), Look.RUST, MeshKit.rot(38, 0, 6))


func _rock(k: MeshKit) -> void:
	k.cyl(Vector3(0, 0.8, 0), 1.9, 1.8, Color("a8776a"), MeshKit.rot(5, 0, 6), 6, 1.1)
	k.cyl(Vector3(1.2, 0.5, 0.8), 0.9, 1.1, Color("946258"), MeshKit.rot(0, 30, -8), 5, 0.5)


func _barrel(k: MeshKit) -> void:
	for p: Vector3 in [Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0.2), Vector3(0, 0, -0.95)]:
		k.lathe(p, [Vector2(0, 0), Vector2(0.55, 0), Vector2(0.6, 0.5), Vector2(0.6, 1.0), Vector2(0.55, 1.5), Vector2(0, 1.5)], Look.CORAL, Basis.IDENTITY, 10, true, [null, null, Look.MUSTARD])
		k.cyl(p + Vector3(0, 1.52, 0), 0.25, 0.08, Color(1.0, 0.7, 0.2, 0), Basis.IDENTITY, 8)


func _barricade(k: MeshKit) -> void:
	for i in 3:
		k.box(Vector3(-1.9 + i * 1.9, 0.9, 0), Vector3(0.3, 1.8, 0.3), Look.DARK, MeshKit.rot(0, 0, (i - 1) * 7))
	for i in 5:
		k.box(Vector3(-2.0 + i, 1.2, -0.2), Vector3(1.0, 0.5, 0.18), Look.MUSTARD if i % 2 else Look.INK, MeshKit.rot(0, 0, 3))
	for i in 6:
		k.spike(Vector3(-2.2 + i * 0.88, 0.5, -0.1), Vector3(0, 0.3, 1.0), 0.13, Look.BONE)


func _mesa(k: MeshKit) -> void:
	var cols := [Color("b56a52"), Color("cf8560"), Color("b56a52"), Color("dd9a6c")]
	var r := 15.0
	var y := 0.0
	for i in 4:
		var h: float = [9.0, 5.0, 8.0, 3.0][i]
		k.cyl(Vector3(i * 0.7, y + h * 0.5, 0), r, h, cols[i], MeshKit.rot(0, i * 17), 9, r * 0.86)
		y += h
		r *= 0.84
	k.cyl(Vector3(14, 4, 6), 6, 8, cols[1], MeshKit.rot(0, 20), 7, 4)


func _spire(k: MeshKit) -> void:
	k.cyl(Vector3(0, 3.5, 0), 2.6, 7, Color("b56a52"), MeshKit.rot(3), 6, 1.6)
	k.cyl(Vector3(0.4, 9, 0), 2.3, 4.5, Color("cf8560"), MeshKit.rot(-3, 30), 6, 2.0)
	k.cyl(Vector3(0.4, 12, 0), 3.1, 1.8, Color("dd9a6c"), MeshKit.rot(4, 10), 7, 2.3)


func _arch(k: MeshKit) -> void:
	var last := Vector3(-9, -1, 0)
	for i in 9:
		var a := PI * (i + 1) / 9.0
		var p := Vector3(-cos(a) * 9, sin(a) * 11 - (1 if i == 8 else 0), sin(a * 2) * 1.5)
		k.rod(last, p, 2.6 - sin(a) * 1.0, Color("cf8560") if i % 2 else Color("b56a52"), 7, 2.6 - sin(a) * 1.2)
		last = p.lerp(last, 0.08)


func _ribs(k: MeshKit) -> void:
	for i in 6:
		var z := i * 2.2 - 6
		var h := 5.0 - absf(i - 2.5) * 0.9
		k.rod(Vector3(0, 0.5, z - 1.2), Vector3(0, 0.5, z + 1.2), 0.5, Look.BONE)
		for s: float in [-1.0, 1.0]:
			k.rod(Vector3(0, 0.6, z), Vector3(s * 2.6, h * 0.6, z), 0.32, Look.BONE)
			k.rod(Vector3(s * 2.55, h * 0.56, z), Vector3(s * 1.3, h * 1.25, z + 0.4), 0.3, Look.BONE, 6, 0.05)


func _pylon(k: MeshKit) -> void:
	k.xf = Transform3D(MeshKit.rot(0, 0, 9), Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 1.4, 0, 0), Vector3(s * 0.3, 15, 0), 0.2, Look.IRON)
		k.rod(Vector3(0, 11.5, 0), Vector3(s * 4, 11, 0), 0.16, Look.IRON)
		k.cyl(Vector3(s * 3.8, 10.5, 0), 0.25, 0.9, Look.TEAL)
	for i in 4:
		k.rod(Vector3(-1.2 + i * 0.25, 2.0 + i * 3, 0), Vector3(1.0 - i * 0.2, 4.6 + i * 3, 0), 0.1, Look.RUST)


func _dish(k: MeshKit) -> void:
	k.rod(Vector3(0, 0, 0), Vector3(0, 4.5, 0), 0.7, Look.IRON, 8, 0.4)
	k.lathe(Vector3(0, 6, 0), [Vector2(0, -0.6), Vector2(2.4, 0.1), Vector2(4.0, 1.5), Vector2(3.8, 1.6), Vector2(2.2, 0.4), Vector2(0, -0.2)], Look.CREAM, MeshKit.rot(50, 20), 12)
	k.rod(Vector3(0, 6, 0), Vector3(0, 6, 0) + MeshKit.rot(50, 20) * Vector3(0, 3.4, 0), 0.12, Look.CORAL)


func _scrub(k: MeshKit) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		k.spike(Vector3(cos(a), 0, sin(a)) * 0.2, Vector3(cos(a) * 1.0, 1.3 + (i % 3) * 0.4, sin(a) * 1.0), 0.2, Color("3f8f72") if i % 2 else Color("58ab7c"))


func _stones(k: MeshKit) -> void:
	k.cyl(Vector3(0, 0.6, 0), 1.6, 1.4, Color("b56a52"), MeshKit.rot(4, 0, -5), 6, 0.9)
	k.cyl(Vector3(1.9, 0.35, 0.7), 0.8, 0.8, Color("cf8560"), MeshKit.rot(0, 30), 5, 0.5)


func _puff(k: MeshKit) -> void:
	k.ball(Vector3.ZERO, Vector3.ONE, Color.WHITE, Basis.IDENTITY, 11, 7)


func _chunk(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(1, 0.5, 0.8), Color.WHITE, Basis.IDENTITY, Vector2(0.7, 0.9))
