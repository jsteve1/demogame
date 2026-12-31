extends RefCounted
## Detailed character sculpts used only to bake sprite sheets.
## Facing -Z, feet at y = 0, about 2 units tall. `p` is loop phase 0..1, `kick` is recoil 0..1.

const SKIN := Color("b97a50")
const HAIR := Color("e4e6f0")
const LEATHER := Color("6b4430")
const STRAP := Color("3d2a26")
const WHITE := Color("eef2ff")
const COBALT := Color("3a55c8")

const BUILD := Basis(Vector3(0.9, 0, 0), Vector3(0, 1.07, 0), Vector3(0, 0, 0.9)) ## slims the older sculpts to match the driver

var k: MeshKit
var p := 0.0
var kick := 0.0


func make(id: String, phase: float, recoil: float) -> MeshKit:
	k = MeshKit.new()
	if not id.begins_with("hero"):
		k.xf = Transform3D(BUILD, Vector3.ZERO)
	p = phase * TAU
	kick = recoil
	call("_" + id)
	if not id.begins_with("hero"):
		_weather(0.7, 0.95) if id.begins_with("r") else _weather(0.6, 0.66)
	return k


## Sun-bleaches and dirties the brighter old paint. Glowing parts keep their colour.
func _weather(bright: float, tint: float) -> void:
	for i in k._c.size():
		var c := k._c[i]
		if c.a > 0.0:
			var grey := c.r * 0.3 + c.g * 0.55 + c.b * 0.15
			k._c[i] = Color(lerpf(grey, c.r, tint) * bright, lerpf(grey, c.g, tint) * bright, lerpf(grey, c.b, tint) * bright)


func _w(off := 0.0, amt := 1.0) -> float:
	return sin(p + off) * amt


func _limb(a: Vector3, b: Vector3, c: Vector3, r0: float, r1: float, r2: float, col: Color, lower := Color.TRANSPARENT) -> void:
	var was := k.group
	if was == 0:
		k.group = (1 if a.x > 0.0 else 2) + (4 if a.y > 1.2 else 0)
	k.rod(a, b, r0, col, 9, r1)
	k.ball(b, Vector3.ONE * r1 * 1.06, col, Basis.IDENTITY, 8, 6)
	k.rod(b, c, r1, col if lower == Color.TRANSPARENT else lower, 9, r2)
	k.group = was


## Everything until _body() is drawn at a realistic head size.
func _face(h: Vector3) -> void:
	var pin := h - Vector3(0, 0.17, 0)
	k.xf = Transform3D(BUILD, Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3(0.8, 0.74, 0.8)), pin * Vector3(0.2, 0.26, 0.2))
	k.group = 9


func _body() -> void:
	k.xf = Transform3D(BUILD, Vector3.ZERO)
	k.group = 0


func _boot(at: Vector3, col: Color, trim: Color) -> void:
	k.cyl(at + Vector3(0, 0.27, 0), 0.115, 0.3, col, Basis.IDENTITY, 9, 0.135)
	k.box(at + Vector3(0, 0.09, -0.08), Vector3(0.2, 0.15, 0.36), col, Basis.IDENTITY, Vector2(0.85, 0.7), Vector2(0, 0.03))
	k.box(at + Vector3(0, 0.02, -0.08), Vector3(0.22, 0.05, 0.4), STRAP)
	k.cyl(at + Vector3(0, 0.41, 0), 0.15, 0.07, trim, Basis.IDENTITY, 9)
	k.box(at + Vector3(0, 0.2, -0.12), Vector3(0.23, 0.05, 0.06), trim)


func _legs(col: Color, boot: Color, trim: Color, spread := 0.17) -> void:
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * (spread + 0.04), 0, s * 0.1)
		_limb(Vector3(s * 0.12, 0.98, 0), Vector3(s * (spread + 0.02), 0.62, -0.05 + s * 0.04), foot + Vector3(0, 0.36, 0), 0.155, 0.12, 0.1, col)
		k.box(Vector3(s * (spread + 0.02), 0.62, -0.15 + s * 0.04), Vector3(0.17, 0.2, 0.07), trim, MeshKit.rot(-8), Vector2(0.8, 1))
		_boot(foot, boot, trim)


func _belt(y: float, r: float, col: Color, buckle: Color) -> void:
	k.lathe(Vector3(0, y, 0), [Vector2(r, -0.05), Vector2(r + 0.02, 0), Vector2(r, 0.05)], col, Basis.from_scale(Vector3(1, 1, 0.76)), 12)
	k.box(Vector3(0, y, -r * 0.78), Vector3(0.13, 0.11, 0.05), buckle)
	for a: float in [-1.0, 1.0]:
		k.box(Vector3(a * r * 0.75, y - 0.07, -r * 0.5), Vector3(0.13, 0.16, 0.1), col.lightened(0.12), MeshKit.rot(0, a * -40))
		k.box(Vector3(a * r * 0.78, y - 0.01, -r * 0.55), Vector3(0.14, 0.06, 0.11), col, MeshKit.rot(0, a * -40))


func _torso(col: Color, w := 0.27, d := 0.72) -> void:
	k.lathe(Vector3(0, 0.95, 0), [Vector2(w * 0.82, 0), Vector2(w * 0.8, 0.12), Vector2(w * 1.02, 0.32), Vector2(w * 1.08, 0.46), Vector2(w * 0.8, 0.58), Vector2(0.09, 0.64)], col, Basis.from_scale(Vector3(1, 1, d)), 14)


## Strap across the chest with cartridges.
func _bandolier(shell: Color, flip := 1.0) -> void:
	for i in 7:
		var f := i / 6.0
		var x := lerpf(-0.23, 0.2, f) * flip
		var y := lerpf(1.46, 1.06, f)
		var z := -0.235 + absf(f - 0.45) * 0.09
		k.box(Vector3(x, y, z), Vector3(0.11, 0.09, 0.04), STRAP, MeshKit.rot(0, 0, -43 * flip))
		k.cyl(Vector3(x, y, z - 0.035), 0.022, 0.12, shell, MeshKit.rot(0, 0, 47 * flip), 6)


func _head(at: Vector3, skin: Color, stubble := false) -> void:
	k.cyl(at + Vector3(0, -0.2, 0.02), 0.075, 0.18, skin.darkened(0.12), Basis.IDENTITY, 8)
	k.ball(at + Vector3(0, 0.03, 0.01), Vector3(0.165, 0.19, 0.185), skin, Basis.IDENTITY, 12, 8)
	k.box(at + Vector3(0, -0.09, -0.05), Vector3(0.2, 0.13, 0.22), skin.darkened(0.14) if stubble else skin, Basis.IDENTITY, Vector2(1.25, 1.1))
	k.box(at + Vector3(0, -0.01, -0.185), Vector3(0.045, 0.1, 0.06), skin.lightened(0.08), MeshKit.rot(-14))
	k.box(at + Vector3(0, -0.095, -0.168), Vector3(0.085, 0.02, 0.02), Color("5c2f2a"))
	for s: float in [-1.0, 1.0]:
		k.ball(at + Vector3(s * 0.17, 0.0, 0.02), Vector3(0.025, 0.05, 0.04), skin, Basis.IDENTITY, 6, 5)


func _eyes(at: Vector3, iris: Color, brow: Color) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(at + Vector3(s * 0.07, 0.03, -0.172), Vector3(0.062, 0.036, 0.02), Color.WHITE)
		k.box(at + Vector3(s * 0.066, 0.03, -0.182), Vector3(0.028, 0.038, 0.02), iris)
		k.box(at + Vector3(s * 0.073, 0.072, -0.178), Vector3(0.085, 0.024, 0.03), brow, MeshKit.rot(0, 0, s * 13))


func _hand(at: Vector3, col: Color) -> void:
	k.ball(at, Vector3(0.065, 0.06, 0.075), col, Basis.IDENTITY, 7, 5)
	for i in 3:
		k.rod(at + Vector3(-0.035 + i * 0.035, 0.01, -0.04), at + Vector3(-0.035 + i * 0.035, -0.035, -0.08), 0.02, col, 5)


# ---------------------------------------------------------------- Juno Pike, three stages
# One man, seven heads tall, getting harder: junker, road captain, half machine.

const TAN := Color("b5835f")
const JACKET := Color("2c2a31")
const DENIM := Color("39445a")
const STEEL := Color("8b909c")
const GUN := Color("4a4d58")
const BRASS := Color("a57c3a")
const EMBER := Color(1.0, 0.42, 0.1, 0)


func _breath() -> float:
	return _w(0, 0.008)


## Grown man's legs: thigh, knee, calf, boot.
func _strides(col: Color, boot: Color, spread := 0.17, bulk := 1.0, only := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		if only != 0.0 and s != only:
			continue
		k.group = 1 if s > 0.0 else 2
		var hip := Vector3(s * 0.095, 0.97, 0.0)
		var knee := Vector3(s * (spread + 0.02), 0.54, -0.07 + s * 0.05)
		var foot := Vector3(s * (spread + 0.05), 0.0, s * 0.11)
		_limb(hip, knee, foot + Vector3(0, 0.2, 0.01), 0.118 * bulk, 0.078 * bulk, 0.058 * bulk, col)
		k.ball(hip.lerp(knee, 0.4) + Vector3(s * 0.012, 0, -0.03), Vector3(0.098, 0.19, 0.1) * bulk, col, Basis.IDENTITY, 9, 6)
		k.ball(knee.lerp(foot, 0.32) + Vector3(0, 0, 0.035), Vector3(0.07, 0.14, 0.075) * bulk, col.darkened(0.1), Basis.IDENTITY, 8, 6)
		for i in 2: # creases behind the knee and at the ankle
			k.cyl(knee.lerp(foot + Vector3(0, 0.2, 0), 0.12 + i * 0.66), 0.082 * bulk - i * 0.012, 0.03, col.darkened(0.22), Basis.IDENTITY, 9)
		k.cyl(foot + Vector3(0, 0.17, 0.01), 0.07, 0.2, boot, Basis.IDENTITY, 9, 0.076)
		k.box(foot + Vector3(0, 0.055, -0.07), Vector3(0.125, 0.1, 0.27), boot, Basis.IDENTITY, Vector2(0.8, 0.7), Vector2(0, 0.03))
		k.box(foot + Vector3(0, 0.012, -0.07), Vector3(0.14, 0.03, 0.29), Color("15131a"))
	k.group = 0


## Chest wider than hips, with pecs, lats and traps.
func _trunk(col: Color, bulk := 1.0, belly := 0.0) -> void:
	var b := _breath()
	k.lathe(Vector3(0, 0.93, 0), [Vector2(0.165, 0), Vector2(0.158 + belly * 0.4, 0.14), Vector2((0.2 + b) * bulk, 0.34), Vector2((0.232 + b) * bulk, 0.48), Vector2(0.2 * bulk, 0.6), Vector2(0.075, 0.68)], col, Basis.from_scale(Vector3(1, 1, 0.66)), 16)
	for s: float in [-1.0, 1.0]:
		if belly == 0.0:
			k.ball(Vector3(s * 0.1, 1.42, -0.085 - b), Vector3(0.115, 0.085, 0.065) * bulk, col, Basis.IDENTITY, 9, 6)
		k.ball(Vector3(s * 0.12, 1.57, 0.02), Vector3(0.12, 0.07, 0.085) * bulk, col, MeshKit.rot(0, 0, s * -24), 8, 6)
	if belly > 0.0:
		k.ball(Vector3(0, 1.12, -0.06), Vector3(0.15 + belly, 0.17, 0.1 + belly), col, Basis.IDENTITY, 11, 7)


func _arm(a: Vector3, b: Vector3, c: Vector3, sleeve: Color, fore: Color, bulk := 1.0) -> void:
	k.group = 5 if a.x > 0.0 else 6
	k.ball(a, Vector3(0.095, 0.1, 0.09) * bulk, sleeve, Basis.IDENTITY, 9, 6)
	_limb(a, b, c, 0.078 * bulk, 0.06 * bulk, 0.044 * bulk, sleeve, fore)
	k.ball(a.lerp(b, 0.55), Vector3.ONE * 0.08 * bulk, sleeve, Basis.IDENTITY, 8, 6)
	k.ball(b.lerp(c, 0.3), Vector3.ONE * 0.064 * bulk, fore, Basis.IDENTITY, 8, 6)
	k.group = 0


func _fist(at: Vector3, col: Color, tips := Color.TRANSPARENT) -> void:
	k.ball(at, Vector3(0.05, 0.05, 0.058), col, Basis.IDENTITY, 8, 6)
	for i in 3:
		k.ball(at + Vector3(-0.03 + i * 0.03, -0.015, -0.045), Vector3(0.017, 0.028, 0.02), col if tips == Color.TRANSPARENT else tips, Basis.IDENTITY, 5, 4)


## A proper face: brow, cheekbones, nose, jaw, ears.
func _skull(h: Vector3, skin: Color, jaw := 1.0) -> void:
	k.cyl(h + Vector3(0, -0.15, 0.02), 0.068 * jaw, 0.15, skin.darkened(0.2), Basis.IDENTITY, 9, 0.06)
	k.ball(h + Vector3(0, 0.035, 0.015), Vector3(0.102, 0.118, 0.125), skin, Basis.IDENTITY, 13, 9)
	k.box(h + Vector3(0, -0.075, -0.03), Vector3(0.12 * jaw, 0.1, 0.15), skin, Basis.IDENTITY, Vector2(1.45, 1.15))
	k.box(h + Vector3(0, -0.112, -0.088), Vector3(0.07 * jaw, 0.04, 0.05), skin.lightened(0.05))
	k.box(h + Vector3(0, 0.045, -0.105), Vector3(0.17, 0.026, 0.035), skin.darkened(0.12))
	k.box(h + Vector3(0, -0.004, -0.122), Vector3(0.03, 0.065, 0.045), skin.lightened(0.1), MeshKit.rot(-16), Vector2(0.6, 0.5))
	k.box(h + Vector3(0, -0.062, -0.108), Vector3(0.062, 0.013, 0.015), Color("55291f"))
	for s: float in [-1.0, 1.0]:
		k.ball(h + Vector3(s * 0.066, -0.012, -0.075), Vector3(0.036, 0.024, 0.036), skin, Basis.IDENTITY, 7, 5)
		k.ball(h + Vector3(s * 0.104, 0.005, 0.02), Vector3(0.016, 0.034, 0.026), skin.darkened(0.08), Basis.IDENTITY, 6, 5)


func _gaze(h: Vector3, side: float, iris: Color, brow: Color, tilt := 14.0, wide := 1.0) -> void:
	k.box(h + Vector3(side * 0.044, 0.02, -0.112), Vector3(0.04, 0.02 * wide, 0.014), Color("dcd6cc"))
	k.box(h + Vector3(side * 0.042, 0.02, -0.119), Vector3(0.017, 0.021 * minf(wide, 1.2), 0.012), iris)
	k.box(h + Vector3(side * 0.047, 0.045 + (wide - 1.0) * 0.022, -0.122), Vector3(0.058, 0.015, 0.02), brow, MeshKit.rot(0, 0, side * tilt))


func _hero0() -> void:
	# Junker: a nobody. Trucker cap, stained tee over a gut, one brace hanging, sack of scrap.
	var tee := Color("978a6d")
	var pants := Color("565540")
	_strides(pants, Color("5b4330"), 0.13, 1.08)
	for s: float in [-1.0, 1.0]: # sagging cargo pockets, odd knee patch
		k.box(Vector3(s * 0.215, 0.72, 0.0), Vector3(0.06, 0.15, 0.13), pants.darkened(0.15), MeshKit.rot(0, 0, s * 7))
	k.box(Vector3(0.15, 0.54, -0.145), Vector3(0.11, 0.12, 0.03), Color("7a3f34"), MeshKit.rot(-8, 0, 9))
	_trunk(tee, 0.9, 0.035)
	k.lathe(Vector3(0, 0.97, -0.005), [Vector2(0.186, -0.045), Vector2(0.196, 0.02)], tee.darkened(0.12), Basis.from_scale(Vector3(1, 1, 0.78)), 13)
	# grease stains and a brace that slipped off
	k.box(Vector3(-0.06, 1.2, -0.2), Vector3(0.1, 0.08, 0.015), Color("5d5240"), MeshKit.rot(-12, 0, 20))
	k.box(Vector3(0.07, 1.36, -0.163), Vector3(0.05, 0.06, 0.02), Color("655943"), MeshKit.rot(0, -10, 30))
	k.rod(Vector3(-0.1, 1.55, -0.125), Vector3(-0.11, 1.0, -0.18), 0.018, Color("7a3f34"), 5)
	k.rod(Vector3(0.14, 0.99, -0.15), Vector3(0.24, 0.76, -0.07 + _w(0, 0.03)), 0.018, Color("7a3f34"), 5)
	k.rod(Vector3(0.24, 0.76, -0.07 + _w(0, 0.03)), Vector3(0.2, 0.96, 0.08), 0.018, Color("7a3f34"), 5)
	# junk sack: hubcap, bent pipe, kettle
	k.ball(Vector3(0, 1.32, 0.25), Vector3(0.2, 0.25, 0.15), Color("6a5a41"), Basis.IDENTITY, 11, 7)
	k.lathe(Vector3(0, 1.54, 0.24), [Vector2(0.13, 0), Vector2(0.15, 0.04)], Color("4c402e"), Basis.IDENTITY, 11)
	k.cyl(Vector3(0.03, 1.3, 0.4), 0.115, 0.03, STEEL, MeshKit.rot(84, 6), 12)
	k.cyl(Vector3(0.03, 1.3, 0.42), 0.045, 0.03, Color("7a4a30"), MeshKit.rot(84, 6), 9)
	k.rod(Vector3(-0.1, 1.45, 0.25), Vector3(-0.22, 1.86, 0.3), 0.025, Color("7a4a30"), 7)
	k.rod(Vector3(-0.22, 1.86, 0.3), Vector3(-0.33, 1.88, 0.27), 0.025, Color("7a4a30"), 7)
	k.box(Vector3(0.1, 1.64, 0.26), Vector3(0.1, 0.16, 0.09), Color("5e6b62"), MeshKit.rot(8, 20, -14))
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.15, 1.6, 0.06), Vector3(s * 0.17, 1.36, -0.13), 0.02, Color("4c402e"), 5)
	# vacant face, mouth open, ears out
	var h := Vector3(0.0, 1.76 + _breath() * 0.5, -0.075)
	_skull(h, Color("c08c68"), 0.92)
	for s: float in [-1.0, 1.0]:
		_gaze(h, s, Color("4a5a50"), Color("6b4a30"), -16.0, 1.6)
		k.ball(h + Vector3(s * 0.118, 0.005, 0.02), Vector3(0.024, 0.044, 0.032), Color("b87d5c"), Basis.IDENTITY, 7, 5)
		k.box(h + Vector3(s * 0.095, -0.0, 0.05), Vector3(0.025, 0.1, 0.09), Color("6b4a30"))
	k.box(h + Vector3(0.004, -0.07, -0.112), Vector3(0.05, 0.034, 0.018), Color("3a1713"))
	k.box(h + Vector3(0.012, -0.058, -0.118), Vector3(0.018, 0.012, 0.012), Color("e3dcc4"))
	var cap := MeshKit.rot(4, 9, 5)
	k.lathe(h + Vector3(0, 0.07, 0.015), [Vector2(0.122, 0), Vector2(0.124, 0.05), Vector2(0.09, 0.105), Vector2(0, 0.118)], Color("8a3c30"), cap, 13)
	k.box(h + Vector3(-0.01, 0.13, -0.09), Vector3(0.12, 0.085, 0.045), Color("cfc4a6"), cap * MeshKit.rot(20), Vector2(0.85, 0.7))
	k.box(h + Vector3(-0.02, 0.075, -0.18), Vector3(0.165, 0.018, 0.14), Color("73312a"), cap * MeshKit.rot(-8), Vector2(0.8, 0.9))
	# both hands on a flare gun taped to a pipe
	var up := Vector3(0, kick * 0.12, 0)
	var hand := Vector3(0.07, 1.34, -0.47 + kick * 0.08) + up * 0.5
	_arm(Vector3(0.225, 1.53, 0), Vector3(0.31, 1.29, -0.17), hand, tee, Color("c08c68"), 0.86)
	_arm(Vector3(-0.225, 1.53, 0), Vector3(-0.27, 1.28, -0.2), hand + Vector3(-0.07, -0.03, 0.03), tee, Color("c08c68"), 0.86)
	_fist(hand, Color("a3602e"))
	_fist(hand + Vector3(-0.07, -0.03, 0.03), Color("a3602e"))
	var tip := hand + Vector3(-0.02, 0.08, -0.33) + up
	k.rod(hand + Vector3(0, 0.07, 0.07), tip, 0.034, Color("7a4a30"), 8, 0.04)
	k.cyl(tip, 0.052, 0.07, Color("b5482f"), MeshKit.rot(90), 9)
	k.cyl(hand.lerp(tip, 0.45) + Vector3(0, 0.03, 0), 0.046, 0.08, Color("b9b4a4"), MeshKit.rot(90), 8)
	if kick > 0.6:
		_blast(tip + Vector3(0, 0, -0.05), Color(1, 0.8, 0.5, 0), Color(1, 0.35, 0.15, 0), 0.6)


func _hair(h: Vector3, col: Color, swept := 0.0) -> void:
	k.ball(h + Vector3(0, 0.065, 0.035), Vector3(0.113, 0.105, 0.122), col, Basis.IDENTITY, 11, 7)
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		k.spike(h + Vector3(sin(a) * 0.082, 0.125 - absf(a) * 0.03, -0.085 * cos(a)), Vector3(sin(a) * 0.022, 0.03 + (i % 3) * 0.012, 0.15 + swept), 0.036, col if i % 2 else col.lightened(0.13))
	for i in 5:
		k.spike(h + Vector3((i - 2) * 0.042, 0.03, 0.125), Vector3((i - 2) * 0.012, -0.12, 0.02), 0.035, col)


func _stubble(h: Vector3, col: Color) -> void:
	k.box(h + Vector3(0, -0.083, -0.034), Vector3(0.126, 0.085, 0.155), col, Basis.IDENTITY, Vector2(1.4, 1.1))
	k.box(h + Vector3(0, -0.044, -0.113), Vector3(0.075, 0.014, 0.016), col.darkened(0.2))
	k.box(h + Vector3(0, -0.062, -0.116), Vector3(0.05, 0.011, 0.012), Color("8a4f3e"))


## Heavy leather jacket: open front, big collar, belt and flapping hem. `side` 0 is both halves.
func _leather(side := 0.0) -> void:
	k.lathe(Vector3(0, 0.96, 0.02), [Vector2(0.205, -0.08), Vector2(0.19, 0.1), Vector2(0.228, 0.32), Vector2(0.25, 0.46), Vector2(0.21, 0.6)], JACKET, Basis.from_scale(Vector3(1, 1, 0.7)), 16)
	k.box(Vector3(0, 1.36, 0.185), Vector3(0.34, 0.018, 0.02), JACKET.lightened(0.22))
	# faded painted wheel across the shoulders
	if side == 0.0:
		for i in 10:
			var a := TAU * i / 10.0
			k.box(Vector3(cos(a) * 0.085, 1.33 + sin(a) * 0.085, 0.183), Vector3(0.05, 0.026, 0.02), Color("c9b994"), MeshKit.rot(0, 0, rad_to_deg(a) + 90))
		k.box(Vector3(0, 1.33, 0.185), Vector3(0.026, 0.3, 0.02), Color("c9b994"))
	for s: float in [-1.0, 1.0]:
		if side != 0.0 and s != side:
			continue
		k.box(Vector3(s * 0.135, 1.27, -0.12), Vector3(0.13, 0.62, 0.11), JACKET, MeshKit.rot(0, s * -14, s * 3), Vector2(1.15, 1.2))
		k.box(Vector3(s * 0.082, 1.4, -0.19), Vector3(0.075, 0.27, 0.025), JACKET.lightened(0.16), MeshKit.rot(-6, s * -12, s * 14), Vector2(1.7, 1))
		k.box(Vector3(s * 0.073, 1.2, -0.187), Vector3(0.012, 0.44, 0.015), STEEL, MeshKit.rot(0, 0, s * 4))
		k.box(Vector3(s * 0.17, 1.19, -0.17), Vector3(0.085, 0.014, 0.015), STEEL, MeshKit.rot(0, 0, s * 26))
		k.box(Vector3(s * 0.1, 1.61, 0.0), Vector3(0.06, 0.12, 0.2), JACKET.lightened(0.09), MeshKit.rot(0, s * 10, s * -20))
		for i in 3: # studs
			k.ball(Vector3(s * (0.13 + i * 0.045), 1.585 - i * 0.016, -0.07), Vector3.ONE * 0.012, STEEL, Basis.IDENTITY, 5, 4)
	for i in 7:
		var a := deg_to_rad(20 + i * 23.3)
		k.box(Vector3(cos(a) * 0.205, 0.85 + _w(i, 0.008), sin(a) * 0.145 + 0.02 + _w(i, 0.012)), Vector3(0.1, 0.13, 0.03), JACKET.darkened(0.12), MeshKit.rot(0, 90 - rad_to_deg(a)) * MeshKit.rot(-10))


func _shotgun(grip: Vector3, tip: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		k.rod(grip + Vector3(s * 0.026, 0.03, -0.04), tip + Vector3(s * 0.026, 0.03, 0), 0.027, GUN, 8)
		k.cyl(tip + Vector3(s * 0.026, 0.03, 0), 0.031, 0.03, STEEL, MeshKit.rot(90), 8)
	k.box(grip.lerp(tip, 0.08) + Vector3(0, 0.02, 0), Vector3(0.085, 0.085, 0.17), GUN.lightened(0.15), Basis.looking_at(tip - grip))
	k.box(grip.lerp(tip, 0.5) + Vector3(0, -0.015, 0), Vector3(0.09, 0.06, 0.24), Color("6e4226"), Basis.looking_at(tip - grip))
	k.rod(grip + Vector3(0, 0.02, 0.02), grip + Vector3(0.025, -0.07, 0.26), 0.036, Color("6e4226"), 7, 0.055)


func _hero1() -> void:
	# Road Captain: battered black leather, steel knee, shell belt, double-barrel
	_strides(DENIM, Color("28232a"), 0.19)
	k.box(Vector3(-0.2, 0.55, -0.14), Vector3(0.14, 0.18, 0.06), STEEL, MeshKit.rot(-8), Vector2(0.7, 1))
	k.cyl(Vector3(-0.2, 0.44, -0.05), 0.078, 0.025, STRAP, Basis.IDENTITY, 9)
	for s: float in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.235, 0.22, s * 0.11), 0.084, 0.025, STEEL, Basis.IDENTITY, 9)
	_trunk(Color("6d6a68"), 0.98)
	_leather()
	# belt, buckle, holster and shells
	k.lathe(Vector3(0, 0.97, 0), [Vector2(0.18, -0.03), Vector2(0.186, 0), Vector2(0.18, 0.03)], STRAP, Basis.from_scale(Vector3(1, 1, 0.76)), 13)
	k.box(Vector3(0, 0.97, -0.142), Vector3(0.075, 0.06, 0.02), STEEL)
	k.box(Vector3(0.21, 0.82, -0.02), Vector3(0.05, 0.2, 0.1), Color("5a3b27"), MeshKit.rot(0, 0, 5))
	for i in 7:
		var f := i / 6.0
		var at := Vector3(lerpf(-0.15, 0.13, f), lerpf(1.5, 1.08, f), -0.205 + absf(f - 0.5) * 0.03)
		k.box(at, Vector3(0.075, 0.06, 0.025), Color("5a3b27"), MeshKit.rot(0, 0, -56))
		k.cyl(at + Vector3(0, 0, -0.02), 0.017, 0.085, Color("a33226"), MeshKit.rot(0, 0, 34), 6)
		k.cyl(at + Vector3(-0.022, -0.032, -0.02), 0.019, 0.02, BRASS, MeshKit.rot(0, 0, 34), 6)
	# dusty red neckerchief, tail in the wind
	k.lathe(Vector3(0, 1.62, -0.01), [Vector2(0.1, -0.03), Vector2(0.115, 0.015), Vector2(0.085, 0.05)], Color("8c2f28"), Basis.IDENTITY, 11)
	for i in 3:
		k.box(Vector3(-0.09 - i * 0.035, 1.6 + _w(i, 0.018), 0.14 + i * 0.085), Vector3(0.03, 0.09 - i * 0.015, 0.1), Color("8c2f28"), MeshKit.rot(_w(i, 12), 18, 0))
	var h := Vector3(0, 1.82 + _breath() * 0.5, -0.045)
	_skull(h, TAN, 1.12)
	_stubble(h, Color("5b4334"))
	for s: float in [-1.0, 1.0]:
		_gaze(h, s, Color("4b6f86"), Color("2a1f1c"), 16.0, 0.85)
		k.box(h + Vector3(s * 0.1, 0.0, 0.0), Vector3(0.018, 0.08, 0.05), Color("2a1f1c"))
	k.box(h + Vector3(-0.062, -0.005, -0.113), Vector3(0.008, 0.075, 0.012), Color("dca58a"), MeshKit.rot(0, 0, 14))
	_hair(h, Color("33241f"))
	# steel plate strapped over one shoulder
	k.ball(Vector3(0.275, 1.575, 0), Vector3(0.115, 0.075, 0.115), STEEL.darkened(0.15), MeshKit.rot(0, 0, -24), 10, 6)
	for i in 3:
		k.spike(Vector3(0.25 + i * 0.045, 1.635 - i * 0.025, 0), Vector3(0.03 + i * 0.015, 0.06, 0), 0.018, STEEL)
	var back := kick * 0.11
	var grip := Vector3(0.12, 1.24 + kick * 0.03, -0.27 + back)
	var tip := Vector3(0.0, 1.35 + kick * 0.13, -0.93 + back)
	var fore := grip.lerp(tip, 0.5) + Vector3(-0.01, -0.03, 0)
	_arm(Vector3(0.26, 1.53, 0), Vector3(0.36, 1.27, 0.02), grip + Vector3(0.01, -0.01, 0.03), JACKET, JACKET)
	_arm(Vector3(-0.26, 1.53, 0), Vector3(-0.28, 1.28, -0.25), fore, JACKET, JACKET)
	_shotgun(grip, tip)
	_fist(grip + Vector3(0.01, -0.02, 0.02), Color("3a2a22"), TAN)
	_fist(fore, Color("3a2a22"), TAN)
	if kick > 0.6:
		_blast(tip + Vector3(0, 0.03, -0.08), Color(1, 0.92, 0.55, 0), Color(1, 0.5, 0.12, 0), 1.0)


func _blast(at: Vector3, a: Color, b: Color, s: float) -> void:
	for i in 7:
		var q := TAU * i / 7.0
		k.spike(at, Vector3(cos(q) * 0.24, sin(q) * 0.24, -0.2) * s, 0.07 * s, b)
	k.spike(at, Vector3(0, 0, -0.5) * s, 0.12 * s, a)
	k.ball(at, Vector3.ONE * 0.11 * s, a, Basis.IDENTITY, 7, 5)


## Exposed machine limb: twin struts, a piston and a lit joint.
func _strut(a: Vector3, z: Vector3, r: float) -> void:
	var side := (z - a).cross(Vector3.FORWARD if absf((z - a).normalized().z) < 0.8 else Vector3.UP).normalized() * r * 0.62
	k.rod(a + side, z + side * 0.7, r * 0.42, STEEL, 7)
	k.rod(a - side, z - side * 0.7, r * 0.42, GUN.lightened(0.12), 7)
	k.rod(a, a.lerp(z, 0.55), r * 0.5, GUN, 7)
	k.rod(a.lerp(z, 0.5), z, r * 0.26, Color("c3c8d2"), 6)
	k.ball(a, Vector3.ONE * r * 1.25, GUN.lightened(0.1), Basis.IDENTITY, 9, 6)
	k.ball(z, Vector3.ONE * r * 1.05, STEEL, Basis.IDENTITY, 8, 6)


func _hero2() -> void:
	# Half machine: the same man and jacket, burned open down his left side over a steel frame
	_strides(DENIM.darkened(0.2), Color("28232a"), 0.2, 1.06, 1.0)
	var hip := Vector3(-0.1, 0.97, 0)
	var knee := Vector3(-0.22, 0.54, -0.12)
	var foot := Vector3(-0.25, 0, -0.11)
	k.ball(hip.lerp(knee, 0.25), Vector3(0.115, 0.17, 0.12), DENIM.darkened(0.2), Basis.IDENTITY, 9, 6)
	for i in 5: # torn denim
		var a := TAU * i / 5.0
		k.spike(hip.lerp(knee, 0.4) + Vector3(cos(a) * 0.09, 0, sin(a) * 0.09), Vector3(cos(a) * 0.01, -0.12, sin(a) * 0.01), 0.045, DENIM.darkened(0.3))
	_strut(hip.lerp(knee, 0.3), knee, 0.075)
	_strut(knee, foot + Vector3(0, 0.13, 0.02), 0.07)
	k.cyl(knee, 0.062, 0.17, BRASS, MeshKit.rot(0, 0, 90), 10)
	k.cyl(knee, 0.034, 0.18, EMBER, MeshKit.rot(0, 0, 90), 8)
	k.box(foot + Vector3(0, 0.06, -0.06), Vector3(0.15, 0.11, 0.27), GUN, Basis.IDENTITY, Vector2(0.7, 0.6), Vector2(0, 0.04))
	for i in 3:
		k.box(foot + Vector3((i - 1) * 0.052, 0.03, -0.21), Vector3(0.042, 0.055, 0.1), STEEL, Basis.IDENTITY, Vector2(0.8, 0.5))
	# trunk: shirt and leather on the right, ribs and furnace on the left
	_trunk(Color("565356"), 1.04)
	_leather(1.0)
	k.box(Vector3(-0.115, 1.33, -0.115), Vector3(0.23, 0.42, 0.13), Color("1b1a20"), MeshKit.rot(0, 10, 0))
	for i in 5:
		var y := 1.15 + i * 0.075
		k.rod(Vector3(-0.015, y + 0.012, -0.2), Vector3(-0.17, y, -0.165), 0.02, STEEL, 6)
		k.rod(Vector3(-0.17, y, -0.165), Vector3(-0.245, y - 0.012, -0.03), 0.02, STEEL.darkened(0.15), 6)
	k.rod(Vector3(-0.01, 1.1, -0.2), Vector3(-0.01, 1.52, -0.185), 0.026, GUN.lightened(0.15), 7)
	k.ball(Vector3(-0.105, 1.345, -0.17), Vector3(0.062, 0.08, 0.04) * (1.0 + _w(0, 0.07)), EMBER, Basis.IDENTITY, 9, 6)
	for i in 5: # burned jacket edge
		k.spike(Vector3(-0.01 + (i % 2) * 0.02, 1.05 + i * 0.115, -0.2), Vector3(-0.055, -0.03, -0.012), 0.028, JACKET.lightened(0.12))
	k.lathe(Vector3(0, 0.97, 0), [Vector2(0.185, -0.035), Vector2(0.192, 0), Vector2(0.185, 0.035)], STRAP, Basis.from_scale(Vector3(1, 1, 0.76)), 13)
	k.box(Vector3(0, 0.97, -0.146), Vector3(0.08, 0.065, 0.02), BRASS)
	for i in 4:
		k.box(Vector3(0.09 + i * 0.045, 0.92, -0.125 + i * 0.03), Vector3(0.04, 0.1, 0.04), Color("4b4a3a"))
	# head: his right half still a man, his left stripped to plate with a hot lens
	var h := Vector3(0, 1.85 + _breath() * 0.5, -0.05)
	_skull(h, TAN, 1.14)
	_stubble(h, Color("5b4334"))
	_gaze(h, 1.0, Color("4b6f86"), Color("2a1f1c"), 18.0, 0.85)
	k.box(h + Vector3(0.1, 0.0, 0.0), Vector3(0.018, 0.08, 0.05), Color("2a1f1c"))
	_hair(h + Vector3(0.012, 0, 0), Color("33241f"), 0.02)
	k.ball(h + Vector3(-0.05, 0.04, -0.012), Vector3(0.069, 0.11, 0.117), STEEL, Basis.IDENTITY, 11, 8)
	k.box(h + Vector3(-0.06, -0.068, -0.05), Vector3(0.062, 0.05, 0.13), STEEL.darkened(0.12), MeshKit.rot(0, 0, -10))
	k.box(h + Vector3(-0.062, -0.026, -0.085), Vector3(0.055, 0.03, 0.06), Color("c3c8d2"), MeshKit.rot(0, 14, 12))
	for i in 3: # bare teeth on the steel side
		k.box(h + Vector3(-0.014 - i * 0.017, -0.06, -0.122 + i * 0.005), Vector3(0.012, 0.024, 0.012), Color("d9d6cc"))
	k.cyl(h + Vector3(-0.048, 0.022, -0.118), 0.038, 0.035, BRASS, MeshKit.rot(90), 11)
	k.cyl(h + Vector3(-0.048, 0.022, -0.134), 0.027, 0.025, EMBER, MeshKit.rot(90), 10)
	k.cyl(h + Vector3(-0.048, 0.022, -0.149), 0.011, 0.012, Color(1, 0.95, 0.75, 0), MeshKit.rot(90), 7)
	k.cyl(h + Vector3(-0.115, 0.01, 0.02), 0.036, 0.03, GUN, MeshKit.rot(0, 0, 90), 9)
	k.rod(h + Vector3(-0.1, -0.05, 0.05), Vector3(-0.09, 1.6, 0.1), 0.014, Color("8c2f28"), 5)
	k.rod(h + Vector3(-0.07, -0.07, 0.07), Vector3(-0.05, 1.6, 0.11), 0.014, BRASS, 5)
	# back: fuel tanks and a hose to the shoulder burner
	for s: float in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.09, 1.33, 0.25), 0.078, 0.42, Color("7c3a2a"), Basis.IDENTITY, 10)
		k.ball(Vector3(s * 0.09, 1.54, 0.25), Vector3(0.078, 0.045, 0.078), STEEL.darkened(0.2), Basis.IDENTITY, 9, 5)
		k.cyl(Vector3(s * 0.09, 1.25, 0.25), 0.082, 0.03, GUN, Basis.IDENTITY, 10)
	k.rod(Vector3(0.09, 1.58, 0.25), Vector3(0.24, 1.76, 0.2), 0.022, Color("1b1a20"), 6)
	# shoulder burner, tracking where he looks
	var gun := Vector3(0.27, 1.74, 0.02)
	k.box(Vector3(0.26, 1.64, 0.02), Vector3(0.09, 0.12, 0.11), GUN)
	k.box(gun + Vector3(0, 0.01, 0.06), Vector3(0.12, 0.12, 0.24), GUN.lightened(0.12), Basis.IDENTITY, Vector2(0.75, 0.9))
	k.rod(gun + Vector3(0, 0.01, -0.05), gun + Vector3(0, 0.01, -0.3), 0.036, STEEL, 9, 0.044)
	k.cyl(gun + Vector3(0, 0.01, -0.31), 0.058, 0.07, BRASS, MeshKit.rot(90), 10)
	k.cyl(gun + Vector3(0, 0.01, -0.345), 0.038, 0.02, EMBER, MeshKit.rot(90), 9)
	k.rod(gun + Vector3(0.05, -0.035, -0.06), gun + Vector3(0.05, -0.035, -0.32), 0.013, BRASS, 5)
	k.spike(gun + Vector3(0.05, -0.02, -0.34), Vector3(0, 0.05 + _w(0, 0.02), -0.035), 0.02, Color(1, 0.75, 0.25, 0))
	# right arm in leather with a wrist blade; left arm bare steel holding the big gun up
	var back := kick * 0.1
	var grip := Vector3(0.13, 1.2 + kick * 0.03, -0.27 + back)
	var tip := Vector3(-0.02, 1.26 + kick * 0.09, -0.92 + back)
	var fore := grip.lerp(tip, 0.45) + Vector3(-0.02, -0.02, 0)
	_arm(Vector3(0.275, 1.53, 0), Vector3(0.38, 1.26, 0.02), grip + Vector3(0.01, -0.01, 0.03), JACKET, JACKET, 1.08)
	k.box(Vector3(0.36, 1.25, -0.1), Vector3(0.05, 0.09, 0.2), STEEL.darkened(0.1), MeshKit.rot(0, 38, 0))
	k.spike(Vector3(0.31, 1.27, -0.2), Vector3(-0.09, 0.03, -0.24), 0.03, Color("c3c8d2"))
	var sh := Vector3(-0.285, 1.53, 0)
	var el := Vector3(-0.35, 1.26, -0.2)
	k.ball(sh + Vector3(-0.005, 0.02, 0), Vector3(0.115, 0.1, 0.11), STEEL, MeshKit.rot(0, 0, 18), 11, 7)
	k.cyl(sh + Vector3(-0.1, 0.01, 0), 0.05, 0.03, BRASS, MeshKit.rot(0, 0, 90), 10)
	_strut(sh, el, 0.07)
	_strut(el, fore, 0.062)
	k.cyl(el, 0.036, 0.15, EMBER, MeshKit.rot(0, 0, 90), 8)
	k.ball(fore, Vector3(0.055, 0.05, 0.062), GUN.lightened(0.1), Basis.IDENTITY, 8, 6)
	for i in 3:
		k.rod(fore + Vector3(-0.035, 0.02, -0.04 + i * 0.035), fore + Vector3(0.045, 0.045, -0.04 + i * 0.035), 0.013, Color("c3c8d2"), 5)
	# rail cannon: twin plates with a hot core
	var aim := Basis.looking_at(tip - grip)
	k.box(grip.lerp(tip, 0.1), Vector3(0.12, 0.14, 0.27), GUN, aim, Vector2(0.8, 0.9))
	k.box(grip.lerp(tip, 0.6) + Vector3(0, 0.05, 0), Vector3(0.075, 0.045, 0.52), GUN.lightened(0.14), aim)
	k.box(grip.lerp(tip, 0.6) + Vector3(0, -0.04, 0), Vector3(0.075, 0.045, 0.46), GUN.lightened(0.06), aim)
	k.rod(grip.lerp(tip, 0.25), grip.lerp(tip, 0.98), 0.02 + kick * 0.012, EMBER, 7)
	for f: float in [0.45, 0.75]:
		k.box(grip.lerp(tip, f), Vector3(0.095, 0.15, 0.035), STEEL, aim)
	_fist(grip + Vector3(0.01, -0.03, 0.02), Color("3a2a22"), TAN)
	if kick > 0.6:
		_blast(tip + Vector3(0, 0, -0.08), Color(1, 0.95, 0.75, 0), EMBER, 1.0)
		_blast(gun + Vector3(0, 0.01, -0.36), Color(1, 0.9, 0.4, 0), Color(1, 0.4, 0.08, 0), 0.75)


# ---------------------------------------------------------------- hired crew

func _moth() -> void:
	# sharpshooter: dust-blue shawl, wide straw hat, long scoped rifle
	_legs(Color("5a4d42"), Color("4a3a34"), Color("9fb4d6"), 0.18)
	_torso(Color("d9d2c0"), 0.25)
	_belt(1.0, 0.24, LEATHER, Look.BONE)
	k.lathe(Vector3(0, 0, 0.02), [Vector2(0.45, 0.96 + _w(0, 0.02)), Vector2(0.37, 1.3), Vector2(0.13, 1.6)], Color("3f6fb5"), Basis.from_scale(Vector3(1, 1, 0.8)), 13)
	for i in 13:
		var a := TAU * i / 13.0
		k.box(Vector3(cos(a) * 0.43, 1.02 + _w(i, 0.015), sin(a) * 0.35 + 0.02), Vector3(0.1, 0.1, 0.03), Color("cfe0ff") if i % 2 else Color("28497e"), MeshKit.rot(0, 90 - rad_to_deg(a)) * MeshKit.rot(0, 0, 45))
	var h := Vector3(0, 1.78, -0.05)
	_face(h)
	_head(h, Color("7a4a30"), true)
	_eyes(h, Color("d9a92e"), Look.INK)
	k.box(h + Vector3(0, -0.1, -0.09), Vector3(0.27, 0.13, 0.2), Color("cfe0ff"), Basis.IDENTITY, Vector2(1, 1))
	k.lathe(h + Vector3(0, 0.13, 0), [Vector2(0.44, -0.05), Vector2(0.42, -0.01), Vector2(0.2, 0.03), Vector2(0.17, 0.18), Vector2(0.1, 0.23), Vector2(0, 0.22)], Color("dcc284"), MeshKit.rot(-6), 16)
	k.lathe(h + Vector3(0, 0.17, 0), [Vector2(0.2, 0), Vector2(0.195, 0.06)], Color("3f6fb5"), MeshKit.rot(-6), 14)
	k.spike(h + Vector3(0.17, 0.2, 0.05), Vector3(0.12, 0.28, 0.12 + _w(0, 0.04)), 0.045, Look.CORAL)
	_body()
	var b := kick * 0.1
	_limb(Vector3(0.27, 1.44, 0), Vector3(0.4, 1.24, -0.12), Vector3(0.14, 1.4, -0.26 + b), 0.085, 0.07, 0.06, Color("3f6fb5"), Color("7a4a30"))
	_limb(Vector3(-0.27, 1.44, 0), Vector3(-0.24, 1.22, -0.36), Vector3(0.05, 1.42, -0.66 + b), 0.085, 0.07, 0.06, Color("3f6fb5"), Color("7a4a30"))
	k.box(Vector3(0.14, 1.42, 0.02 + b), Vector3(0.07, 0.15, 0.34), Color("9a5a34"))
	k.rod(Vector3(0.13, 1.47, -0.1 + b), Vector3(0.05, 1.5, -1.3 + b), 0.034, Color("8e94a6"), 7)
	k.box(Vector3(0.1, 1.45, -0.45 + b), Vector3(0.075, 0.08, 0.5), Color("9a5a34"), MeshKit.rot(0, -4))
	k.cyl(Vector3(0.12, 1.57, -0.22 + b), 0.042, 0.3, Look.INK, MeshKit.rot(90, -4), 8)
	k.cyl(Vector3(0.11, 1.57, -0.38 + b), 0.045, 0.03, glowc(0.5, 1, 0.9), MeshKit.rot(90, -4), 8)
	if kick > 0.6:
		_blast(Vector3(0.05, 1.5, -1.32), Color(1, 1, 0.8, 0), Color(1, 0.7, 0.3, 0), 0.7)


func glowc(r: float, g: float, b: float) -> Color:
	return Color(r, g, b, 0)


func _tick() -> void:
	# bomber: tiny, round, delighted; padded coral suit and a satchel of grenades
	var suit := Color("e0563a")
	_legs(suit.darkened(0.1), Color("4a3a34"), Look.MUSTARD, 0.19)
	_torso(suit, 0.31, 0.85)
	_belt(1.0, 0.3, STRAP, Look.MUSTARD)
	for i in 3:
		k.lathe(Vector3(0, 1.12 + i * 0.13, 0), [Vector2(0.3, -0.045), Vector2(0.325, 0), Vector2(0.3, 0.045)], suit.lightened(0.1), Basis.from_scale(Vector3(1, 1, 0.84)), 13)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.15, 1.3, -0.27), Vector3(0.07, 0.56, 0.03), LEATHER)
	for i in 5:
		var x := -0.24 + i * 0.12
		k.ball(Vector3(x, 0.93, -0.3 + absf(x) * 0.35), Vector3(0.055, 0.07, 0.055), Color("4f6b3c"), Basis.IDENTITY, 7, 5)
	k.box(Vector3(0, 1.28, 0.32), Vector3(0.46, 0.5, 0.24), Color("8d6a42"))
	k.box(Vector3(0, 1.5, 0.33), Vector3(0.5, 0.12, 0.28), Color("6e4f30"))
	for i in 3:
		k.ball(Vector3(-0.14 + i * 0.14, 1.62, 0.32), Vector3.ONE * 0.085, Color("3b3a47"), Basis.IDENTITY, 8, 6)
	var h := Vector3(0, 1.74, -0.05)
	_face(h)
	_head(h, Color("dba27a"))
	_eyes(h, Color("3a7a3a"), Color("8a4a20"))
	k.box(h + Vector3(0, -0.09, -0.172), Vector3(0.13, 0.045, 0.02), Color.WHITE)
	k.lathe(h + Vector3(0, 0.07, 0.01), [Vector2(0.215, -0.03), Vector2(0.21, 0.05), Vector2(0.15, 0.16), Vector2(0, 0.2)], Look.MUSTARD, Basis.IDENTITY, 13)
	k.box(h + Vector3(0, 0.17, 0.01), Vector3(0.06, 0.16, 0.36), suit, Basis.IDENTITY, Vector2(1, 0.5))
	for s: float in [-1.0, 1.0]:
		k.cyl(h + Vector3(s * 0.085, 0.13, -0.19), 0.066, 0.07, LEATHER, MeshKit.rot(75), 9)
		k.cyl(h + Vector3(s * 0.085, 0.14, -0.225), 0.048, 0.03, glowc(0.6, 1, 0.7), MeshKit.rot(75), 9)
		k.box(h + Vector3(s * 0.2, -0.06, 0.02), Vector3(0.05, 0.2, 0.12), Look.MUSTARD)
	_body()
	var up := lerpf(0.0, 1.0, kick)
	var hand := Vector3(0.5, 1.75, 0.05).lerp(Vector3(0.24, 1.45, -0.66), up)
	_limb(Vector3(0.31, 1.44, 0), Vector3(0.52, 1.42 , -0.05), hand, 0.1, 0.09, 0.07, suit)
	_hand(hand, LEATHER)
	if kick < 0.5:
		k.ball(hand + Vector3(0, 0.14, -0.02), Vector3.ONE * 0.12, Color("3b3a47"), Basis.IDENTITY, 9, 6)
		k.rod(hand + Vector3(0, 0.24, -0.02), hand + Vector3(0.05, 0.34, 0), 0.015, Look.BONE, 5)
		k.ball(hand + Vector3(0.05, 0.36, 0), Vector3.ONE * (0.04 + _w(0, 0.012)), glowc(1, 0.8, 0.3), Basis.IDENTITY, 6, 4)
	_limb(Vector3(-0.31, 1.44, 0), Vector3(-0.5, 1.24, -0.1), Vector3(-0.33, 1.1, -0.36), 0.1, 0.09, 0.07, suit)
	_hand(Vector3(-0.31, 1.1, -0.4), LEATHER)


func _auntie() -> void:
	# mechanic: silver bun, magnifier specs, patched apron, wrench as long as an arm
	var shirt := Color("2f9d8f")
	_legs(Color("4c5a78"), Color("5a3d30"), Look.CORAL, 0.18)
	_torso(shirt, 0.29, 0.8)
	k.box(Vector3(0, 1.22, -0.225), Vector3(0.38, 0.5, 0.04), Color("d9c8a0"), MeshKit.rot(-4), Vector2(0.75, 1))
	k.box(Vector3(0, 0.8, -0.24), Vector3(0.46, 0.44, 0.05), Color("d9c8a0"), MeshKit.rot(8), Vector2(0.9, 1))
	k.box(Vector3(0.12, 0.84, -0.275), Vector3(0.15, 0.15, 0.03), Color("b9604a"), MeshKit.rot(8, 0, 6))
	k.box(Vector3(-0.1, 1.24, -0.255), Vector3(0.12, 0.11, 0.03), Color("5f86b8"))
	for i in 3:
		k.rod(Vector3(-0.14 + i * 0.04, 1.24, -0.28), Vector3(-0.15 + i * 0.05, 1.38, -0.27), 0.013, [Look.CORAL, Look.BONE, Look.MUSTARD][i], 5)
	_belt(1.0, 0.28, LEATHER, Look.MUSTARD)
	var h := Vector3(0, 1.75, -0.05)
	_face(h)
	_head(h, Color("c98d62"))
	k.ball(h + Vector3(0, 0.08, 0.05), Vector3(0.19, 0.17, 0.19), Color("d9d6e0"), Basis.IDENTITY, 11, 7)
	k.ball(h + Vector3(0, 0.27, 0.09), Vector3(0.11, 0.1, 0.11), Color("c3bfd0"), Basis.IDENTITY, 9, 6)
	k.rod(h + Vector3(-0.2, 0.3, 0.09), h + Vector3(0.2, 0.25, 0.09), 0.016, Look.CORAL, 5)
	for s: float in [-1.0, 1.0]:
		k.cyl(h + Vector3(s * 0.075, 0.03, -0.185), 0.066, 0.03, Look.MUSTARD, MeshKit.rot(90), 10)
		k.cyl(h + Vector3(s * 0.075, 0.03, -0.205), 0.048, 0.02, glowc(0.85, 1, 1), MeshKit.rot(90), 10)
		k.spike(h + Vector3(s * 0.17, 0.05, -0.05), Vector3(s * 0.03, -0.16, 0), 0.035, Color("d9d6e0"))
	_body()
	k.lathe(Vector3(0, 1.55, 0), [Vector2(0.17, 0), Vector2(0.2, 0.05), Vector2(0.14, 0.1)], Look.CORAL, Basis.IDENTITY, 11)
	var a := 0.35 + _w(0, 0.08) - kick * 0.9
	var hand := Vector3(0.38, 1.2, -0.38)
	var dir := Vector3(0.12, cos(a), -sin(a)).normalized()
	_limb(Vector3(0.3, 1.44, 0), Vector3(0.46, 1.2, -0.06), hand, 0.095, 0.08, 0.065, shirt, Color("c98d62"))
	k.rod(hand - dir * 0.25, hand + dir * 0.6, 0.04, Color("8e94a6"), 7)
	k.ball(hand + dir * 0.62, Vector3(0.1, 0.1, 0.06), Color("8e94a6"), Basis.IDENTITY, 8, 6)
	for s: float in [-1.0, 1.0]:
		k.rod(hand + dir * 0.64 + Vector3(s * 0.06, 0, 0), hand + dir * 0.8 + Vector3(s * 0.085, 0, 0), 0.036, Color("b3b9ca"), 6)
	_hand(hand, LEATHER)
	_limb(Vector3(-0.3, 1.44, 0), Vector3(-0.47, 1.2, 0.02), Vector3(-0.3, 1.02, -0.22), 0.095, 0.08, 0.065, shirt, Color("c98d62"))
	_hand(Vector3(-0.28, 1.01, -0.25), LEATHER)
	if kick > 0.6:
		_blast(hand + dir * 0.85, glowc(1, 1, 0.8), glowc(0.5, 0.9, 1), 0.7)


# ---------------------------------------------------------------- Magpie raiders

func _magpie(seat: float) -> Vector3:
	var hide := Color("7a4bb0")
	_torso_at(seat, Color("8478a6"))
	# feather cape: black, white and oil-sheen
	for ring in 3:
		for i in 11:
			var a := deg_to_rad(-25 + i * 23.0 + ring * 9.0)
			var r := 0.24 + ring * 0.09
			var out := Vector3(cos(a), 0, sin(a) * 0.85)
			var c: Color = [Color("5a4a86"), Color("eceaf4"), Color("2f93b8")][(i + ring) % 3]
			k.spike(Vector3(out.x * r, seat + 0.58 - ring * 0.12, out.z * r), Vector3(out.x * 0.1, -0.3 - ring * 0.05, out.z * 0.14 + _w(i + ring, 0.07)), 0.085, c)
	for i in 4:
		k.lathe(Vector3(0, seat + 0.1 + i * 0.1, 0), [Vector2(0.225, -0.02), Vector2(0.235, 0.0), Vector2(0.225, 0.02)], Color("b8b09c") if i % 2 else hide, Basis.from_scale(Vector3(1, 1, 0.75)), 11)
	var h := Vector3(0, seat + 0.82, -0.07)
	_face(h)
	k.cyl(h + Vector3(0, -0.18, 0.03), 0.08, 0.16, Look.INK, Basis.IDENTITY, 8)
	k.ball(h + Vector3(0, 0.02, 0.03), Vector3(0.19, 0.21, 0.2), hide, Basis.IDENTITY, 11, 7)
	# welded steel mask with a long beak and one lit slit
	k.box(h + Vector3(0, 0.02, -0.13), Vector3(0.27, 0.25, 0.13), Color("c9ccd6"), Basis.IDENTITY, Vector2(1.12, 0.9))
	k.box(h + Vector3(0, 0.055, -0.205), Vector3(0.23, 0.05, 0.03), Color(Look.LIME, 0))
	k.box(h + Vector3(0, 0.13, -0.2), Vector3(0.3, 0.05, 0.06), Color("7c8294"))
	k.rod(h + Vector3(0, -0.02, -0.16), h + Vector3(0, -0.15, -0.5), 0.085, Look.MUSTARD, 7, 0.012)
	k.rod(h + Vector3(0, -0.075, -0.16), h + Vector3(0, -0.17, -0.42), 0.055, Color("a8681c"), 6, 0.01)
	for s: float in [-1.0, 1.0]:
		k.ball(h + Vector3(s * 0.12, -0.05, -0.19), Vector3.ONE * 0.02, Look.INK, Basis.IDENTITY, 5, 4)
	for i in 5:
		var x := (i - 2) * 0.055
		k.spike(h + Vector3(x, 0.17, 0.02), Vector3(x * 1.6, 0.27 - absf(x), 0.17 + _w(i, 0.05)), 0.045, [Color("5a4a86"), Color("eceaf4"), Look.LIME, Color("eceaf4"), Color("5a4a86")][i])
	_body()
	return h


func _torso_at(seat: float, col: Color) -> void:
	k.lathe(Vector3(0, seat, 0), [Vector2(0.2, 0), Vector2(0.19, 0.12), Vector2(0.26, 0.34), Vector2(0.27, 0.46), Vector2(0.2, 0.58), Vector2(0.09, 0.64)], col, Basis.from_scale(Vector3(1, 1, 0.75)), 12)


func _raider() -> void:
	_legs(Color("6f6488"), Color("54466b"), Color("b8b09c"), 0.22)
	_magpie(0.96)
	_belt(0.98, 0.22, STRAP, Look.LIME)
	var a := kick
	var hand := Vector3(0.4, 1.85, -0.15).lerp(Vector3(0.18, 1.2, -0.62), a)
	_limb(Vector3(0.27, 1.46, 0), Vector3(0.48, 1.55, -0.1), hand, 0.085, 0.075, 0.06, Color("8478a6"), Color("b8b09c"))
	_hand(hand, LEATHER)
	var dir := Vector3(0.1, 0.9, 0.35).normalized().lerp(Vector3(0, 0.1, -1), a).normalized()
	k.rod(hand - dir * 0.15, hand + dir * 0.5, 0.032, Color("9a5a34"), 6)
	k.box(hand + dir * 0.5, Vector3(0.06, 0.3, 0.3), Color("c9ccd6"), Basis.looking_at(dir, Vector3.RIGHT))
	k.spike(hand + dir * 0.5, dir * 0.26, 0.06, Color("c9ccd6"))
	_limb(Vector3(-0.27, 1.46, 0), Vector3(-0.47, 1.3, -0.2), Vector3(-0.32, 1.42, -0.52), 0.085, 0.075, 0.06, Color("8478a6"), Color("b8b09c"))
	_hand(Vector3(-0.31, 1.44, -0.56), LEATHER)


func _rider() -> void:
	# seated, gripping bars
	for s: float in [-1.0, 1.0]:
		_limb(Vector3(s * 0.13, 0.5, 0), Vector3(s * 0.32, 0.5, -0.38), Vector3(s * 0.3, 0.2, -0.22), 0.13, 0.11, 0.09, Color("6f6488"))
		_boot(Vector3(s * 0.3, -0.16, -0.24), Color("54466b"), Color("b8b09c"))
	_magpie(0.48)
	for s: float in [-1.0, 1.0]:
		var j := _w(s, 0.02)
		_limb(Vector3(s * 0.26, 0.98, 0), Vector3(s * 0.46, 0.8, -0.26), Vector3(s * 0.36, 0.76 + j, -0.6), 0.085, 0.075, 0.06, Color("8478a6"), Color("b8b09c"))
		_hand(Vector3(s * 0.36, 0.77 + j, -0.63), LEATHER)
