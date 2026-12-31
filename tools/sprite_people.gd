extends RefCounted
## Detailed character sculpts used only to bake sprite sheets.
## Facing -Z, feet at y = 0, about 2 units tall. `p` is loop phase 0..1, `kick` is recoil 0..1.

const SKIN := Color("b97a50")
const HAIR := Color("e4e6f0")
const LEATHER := Color("6b4430")
const STRAP := Color("3d2a26")
const WHITE := Color("eef2ff")
const COBALT := Color("3a55c8")

var k: MeshKit
var p := 0.0
var kick := 0.0


func make(id: String, phase: float, recoil: float) -> MeshKit:
	k = MeshKit.new()
	p = phase * TAU
	kick = recoil
	call("_" + id)
	return k


func _w(off := 0.0, amt := 1.0) -> float:
	return sin(p + off) * amt


func _limb(a: Vector3, b: Vector3, c: Vector3, r0: float, r1: float, r2: float, col: Color, lower := Color.TRANSPARENT) -> void:
	k.rod(a, b, r0, col, 9, r1)
	k.ball(b, Vector3.ONE * r1 * 1.06, col, Basis.IDENTITY, 8, 6)
	k.rod(b, c, r1, col if lower == Color.TRANSPARENT else lower, 9, r2)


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

func _hero0() -> void:
	# Greenhorn: borrowed poncho, soup-pot helmet, taped-up flare pistol, wobbly stance
	_legs(Color("77705f"), Color("8a5a3a"), Color("c9a36b"), 0.13)
	_torso(Color("d9cfae"), 0.23)
	_belt(0.98, 0.22, LEATHER, Look.MUSTARD)
	var sway := _w(0, 0.03)
	# poncho in striped, frayed tiers
	var tiers := [[0.13, 1.56, 0.32, 1.42, Color("d98a2b")], [0.31, 1.44, 0.43, 1.24, Color("c4512f")], [0.42, 1.26, 0.5, 1.08, Color("e2b04a")], [0.49, 1.1, 0.545, 0.95, Color("8f3b2c")]]
	for i in tiers.size():
		var q: Array = tiers[i]
		k.lathe(Vector3(sway * i * 0.4, 0, sway * i * 0.5), [Vector2(q[2], q[3]), Vector2(q[0], q[1])], q[4], Basis.from_scale(Vector3(1, 1, 0.82)), 14)
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector3(cos(a) * 0.53, 0.97, sin(a) * 0.44)
		k.spike(d, Vector3(cos(a) * 0.03 + sway, -0.13 - (i % 3) * 0.03, sin(a) * 0.03 + _w(i, 0.03)), 0.05, Color("8f3b2c") if i % 2 else Color("e2b04a"))
	k.box(Vector3(-0.2, 1.17, -0.37), Vector3(0.16, 0.15, 0.03), Color("4f7f86"), MeshKit.rot(12, 18, 8))
	var h := Vector3(sway * 0.4, 1.76, -0.03)
	_head(h, SKIN)
	_eyes(h + Vector3(0, 0.01, 0), Color("2b5f6b"), Color("b9bccb"))
	# messy silver hair poking out from under the pot
	for i in 11:
		var a := PI * i / 10.0
		k.spike(h + Vector3(cos(a) * 0.15, 0.06, 0.02 + sin(a) * 0.13), Vector3(cos(a) * 0.12, -0.13 + (i % 2) * 0.05, sin(a) * 0.12), 0.05, HAIR)
	for x: float in [-0.09, 0.02, 0.1]:
		k.spike(h + Vector3(x, 0.13, -0.15), Vector3(x * 0.4, -0.09, -0.04), 0.035, HAIR)
	var tilt := MeshKit.rot(5, 0, 9)
	k.lathe(h + Vector3(0, 0.1, 0), [Vector2(0.2, 0), Vector2(0.225, 0.02), Vector2(0.2, 0.05), Vector2(0.205, 0.22), Vector2(0.18, 0.25), Vector2(0, 0.25)], Color("8b93a3"), tilt, 14)
	k.rod(h + Vector3(0.2, 0.17, 0), h + Vector3(0.52, 0.24, 0.05), 0.027, STRAP, 6)
	k.ball(h + Vector3(-0.1, 0.27, -0.12), Vector3(0.05, 0.05, 0.02), Color("5e6473"), Basis.IDENTITY, 6, 4)
	k.rod(h + Vector3(0.17, 0.08, -0.05), h + Vector3(0.05, -0.16, -0.12), 0.012, STRAP, 5)
	# arms and flare pistol
	var lift := kick * 0.16
	var hand := Vector3(0.12, 1.34 + lift, -0.66 + kick * 0.12)
	_limb(Vector3(0.24, 1.42, 0), Vector3(0.32, 1.22, -0.3), hand, 0.075, 0.065, 0.05, Color("d9cfae"), SKIN)
	_limb(Vector3(-0.24, 1.42, 0), Vector3(-0.3, 1.2, -0.28), hand + Vector3(-0.09, -0.05, 0.05), 0.075, 0.065, 0.05, Color("d9cfae"), SKIN)
	_hand(hand, SKIN)
	var up := Vector3(0, lift * 0.8, 0)
	k.rod(hand + Vector3(0, 0.08, 0.06), hand + Vector3(0, 0.1, -0.34) + up, 0.062, Look.CORAL, 9, 0.085)
	k.box(hand + Vector3(0, 0.07, -0.02), Vector3(0.1, 0.12, 0.12), Look.MUSTARD)
	k.cyl(hand + Vector3(0, 0.09, -0.16) + up * 0.5, 0.082, 0.06, Color("cfd3da"), MeshKit.rot(90), 9)


func _coat(col: Color, trim: Color, lining: Color) -> void:
	# long skirted coat split at the front, hem lifting in the wind
	var n := 13
	for i in n:
		var a0 := deg_to_rad(lerpf(-62, 242, float(i) / n))
		var a1 := deg_to_rad(lerpf(-62, 242, float(i + 1) / n))
		var a := (a0 + a1) * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var top := Vector3(out.x * 0.27, 1.04, out.z * 0.21)
		var hem := Vector3(out.x * (0.42 + _w(i * 0.9, 0.03)), 0.34 + _w(i * 0.9, 0.035), out.z * 0.36 + 0.07 + _w(i * 0.9 + 1.0, 0.05))
		var b := MeshKit.rot(0, 90 - rad_to_deg(a))
		var mid := (top + hem) * 0.5
		var ln := top.distance_to(hem)
		var tilt := Basis(b.x, (top - hem).normalized(), b.x.cross((top - hem).normalized()).normalized())
		k.box(mid, Vector3(0.24, ln, 0.045), col if i % 2 else col.lightened(0.07), tilt, Vector2(0.6, 1))
		k.box(hem + Vector3(0, 0.04, 0), Vector3(0.245, 0.08, 0.06), trim, tilt)
		if i % 3 == 0:
			k.box(mid + out * 0.035, Vector3(0.11, 0.13, 0.03), lining, tilt * MeshKit.rot(0, 0, 45))


func _braid(at: Vector3, col: Color, tie: Color, glow := false) -> void:
	var c := Color(col, 0) if glow else col
	var pos := at
	for i in 7:
		k.ball(pos, Vector3(0.085 - i * 0.006, 0.075, 0.075 - i * 0.005), c if i % 2 else col, MeshKit.rot(0, 0, 25 if i % 2 else -25), 7, 5)
		pos += Vector3(_w(i * 0.6, 0.02), -0.1, 0.035 + _w(i * 0.6, 0.02))
	k.cyl(pos + Vector3(0, 0.04, 0), 0.05, 0.05, tie, Basis.IDENTITY, 7)
	k.spike(pos + Vector3(0, 0.03, 0), Vector3(0, -0.15, 0.04), 0.05, col)


func _hero1() -> void:
	# Road Captain: quilted teal greatcoat, mustard mantle, silver braid, four-barrel blunderbuss
	var coat := Color("23868a")
	_legs(Color("4a4458"), Color("7a4c33"), Look.MUSTARD, 0.2)
	_torso(Color("e8dcc0"), 0.29)
	_belt(1.0, 0.27, LEATHER, Look.MUSTARD)
	_coat(coat, Color("e2a93a"), Color("2fa8a3"))
	# coat body, open at the chest with quilting studs
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.2, 1.27, -0.05), Vector3(0.24, 0.56, 0.4), coat, MeshKit.rot(0, s * 8, s * 4), Vector2(1.15, 1))
		k.box(Vector3(s * 0.12, 1.32, -0.25), Vector3(0.08, 0.5, 0.05), Color("e2a93a"), MeshKit.rot(0, 0, s * -9))
		for i in 4:
			k.ball(Vector3(s * 0.23, 1.1 + i * 0.12, -0.265), Vector3.ONE * 0.022, Look.BONE, Basis.IDENTITY, 5, 4)
	k.box(Vector3(0, 1.27, 0.19), Vector3(0.5, 0.56, 0.12), coat, Basis.IDENTITY, Vector2(1.12, 1))
	_bandolier(Color("d8553a"))
	# mantle with stitched scales
	for ring in 2:
		for i in 14:
			var a := TAU * i / 14.0 + ring * 0.22
			var r := 0.27 + ring * 0.12
			k.box(Vector3(cos(a) * r, 1.55 - ring * 0.085, sin(a) * r * 0.76), Vector3(0.14, 0.17, 0.035), Color("e2a93a") if (i + ring) % 2 else Color("c9872a"), MeshKit.rot(0, 90 - rad_to_deg(a)) * MeshKit.rot(-34), Vector2(0.8, 1))
	k.lathe(Vector3(0, 1.58, 0), [Vector2(0.15, 0), Vector2(0.19, 0.07), Vector2(0.17, 0.12)], Color("c4452f"), Basis.IDENTITY, 12)
	for i in 3:
		k.box(Vector3(-0.2 - i * 0.08, 1.5 - i * 0.02 + _w(i, 0.03), 0.2 + i * 0.14), Vector3(0.12, 0.16, 0.18), Color("c4452f"), MeshKit.rot(20, _w(i, 14), 0))
	var h := Vector3(0, 1.84, -0.04)
	_head(h, SKIN)
	_eyes(h, Color("2b5f6b"), Color("aeb2c4"))
	k.box(h + Vector3(0.09, -0.03, -0.165), Vector3(0.015, 0.12, 0.02), Color("e0a88a"), MeshKit.rot(0, 0, -18))
	# swept-back silver hair, goggles pushed up
	k.ball(h + Vector3(0, 0.09, 0.05), Vector3(0.185, 0.16, 0.19), HAIR, Basis.IDENTITY, 11, 7)
	for i in 9:
		var a := lerpf(-1.1, 1.1, i / 8.0)
		k.spike(h + Vector3(sin(a) * 0.15, 0.15, -0.1 * cos(a)), Vector3(sin(a) * 0.1, 0.1, 0.25), 0.06, HAIR if i % 2 else Color("c3c7d8"))
	for s: float in [-1.0, 1.0]:
		k.spike(h + Vector3(s * 0.16, 0.08, -0.07), Vector3(s * 0.02, -0.19, 0), 0.035, HAIR)
		k.cyl(h + Vector3(s * 0.075, 0.15, -0.165), 0.06, 0.06, Look.MUSTARD, MeshKit.rot(70), 9)
		k.cyl(h + Vector3(s * 0.075, 0.16, -0.195), 0.042, 0.03, Color(0.45, 0.95, 1.0, 0), MeshKit.rot(70), 9)
	_braid(h + Vector3(0, 0.0, 0.2), HAIR, Look.CORAL)
	# blunderbuss
	var back := kick * 0.14
	var g0 := Vector3(0.1, 1.27 + kick * 0.05, -0.1 + back)
	var tip := Vector3(0.02, 1.36 + kick * 0.2, -0.98 + back)
	_limb(Vector3(0.33, 1.47, 0), Vector3(0.42, 1.2, -0.12), g0 + Vector3(0.04, 0, -0.08), 0.1, 0.085, 0.07, coat, Color("1c6f73"))
	var fore := g0.lerp(tip, 0.52) + Vector3(0, -0.07, 0)
	_limb(Vector3(-0.33, 1.47, 0), Vector3(-0.32, 1.22, -0.32), fore, 0.1, 0.085, 0.07, coat, Color("1c6f73"))
	_hand(g0 + Vector3(0.04, 0, -0.08), LEATHER)
	_hand(fore, LEATHER)
	k.rod(g0 + Vector3(0.02, -0.05, 0.3), g0, 0.075, Color("9a5a34"), 7, 0.06)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var o := Vector3(q.x * 0.045, q.y * 0.045, 0)
		k.rod(g0 + o, tip + o * 1.7, 0.042, Color("8e94a6"), 8, 0.07)
		k.cyl(tip + o * 1.7, 0.05, 0.03, Look.INK, MeshKit.rot(90), 8)
	for f: float in [0.18, 0.62]:
		k.cyl(g0.lerp(tip, f), 0.125, 0.06, Look.MUSTARD, MeshKit.rot(84), 9)
	if kick > 0.6:
		_blast(tip + Vector3(0, 0, -0.12), Color(1, 0.9, 0.45, 0), Color(1, 0.55, 0.15, 0), 1.0)


func _blast(at: Vector3, a: Color, b: Color, s: float) -> void:
	for i in 7:
		var q := TAU * i / 7.0
		k.spike(at, Vector3(cos(q) * 0.24, sin(q) * 0.24, -0.2) * s, 0.07 * s, b)
	k.spike(at, Vector3(0, 0, -0.5) * s, 0.12 * s, a)
	k.ball(at, Vector3.ONE * 0.11 * s, a, Basis.IDENTITY, 7, 5)


func _hero2() -> void:
	# Circuit Saint: ceramic plates over cobalt weave, halo antenna, prism cannon arm
	var weave := Color("27305e")
	var glow := Color(Look.SKY, 0)
	var gold := Color("e9b84a")
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * 0.24, 0, s * 0.1)
		_limb(Vector3(s * 0.13, 1.0, 0), Vector3(s * 0.21, 0.62, -0.05), foot + Vector3(0, 0.3, 0), 0.15, 0.11, 0.1, weave)
		k.box(Vector3(s * 0.19, 0.83, -0.09), Vector3(0.2, 0.28, 0.13), WHITE, MeshKit.rot(-6, 0, s * 6), Vector2(1.15, 1))
		k.box(foot + Vector3(0, 0.38, -0.07), Vector3(0.21, 0.4, 0.2), WHITE, Basis.IDENTITY, Vector2(1.2, 1.1))
		k.box(foot + Vector3(0, 0.4, -0.185), Vector3(0.05, 0.28, 0.03), glow)
		k.box(foot + Vector3(0, 0.09, -0.09), Vector3(0.24, 0.17, 0.42), COBALT, Basis.IDENTITY, Vector2(0.8, 0.65), Vector2(0, 0.05))
		k.ball(Vector3(s * 0.21, 0.63, -0.13), Vector3(0.09, 0.1, 0.07), gold, Basis.IDENTITY, 8, 5)
	_torso(weave, 0.28)
	k.box(Vector3(0, 1.38, -0.13), Vector3(0.5, 0.34, 0.24), WHITE, MeshKit.rot(-8), Vector2(1.15, 0.8))
	k.box(Vector3(0, 1.38, 0.13), Vector3(0.48, 0.38, 0.2), WHITE, MeshKit.rot(6), Vector2(1.15, 0.8))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.14, 1.42, -0.265), Vector3(0.18, 0.04, 0.03), glow, MeshKit.rot(-8, 0, s * 24))
		k.box(Vector3(s * 0.13, 1.12, -0.17), Vector3(0.15, 0.09, 0.06), WHITE, MeshKit.rot(0, s * -16, s * 8))
	k.cyl(Vector3(0, 1.35, -0.28), 0.085, 0.05, gold, MeshKit.rot(82), 10)
	k.cyl(Vector3(0, 1.35, -0.305), 0.058, 0.04, glow, MeshKit.rot(82), 10)
	_belt(1.0, 0.25, COBALT, gold)
	for i in 5:
		var a := deg_to_rad(20 + i * 35)
		k.box(Vector3(cos(a) * 0.3, 0.84 + _w(i, 0.02), sin(a) * 0.24 + 0.05), Vector3(0.17, 0.36, 0.05), COBALT if i % 2 else WHITE, MeshKit.rot(0, 90 - rad_to_deg(a)) * MeshKit.rot(-16), Vector2(0.75, 1))
	# face: visor above, same scarred grin below, braid now fibre-optic
	var h := Vector3(0, 1.86, -0.03)
	_head(h, SKIN)
	k.ball(h + Vector3(0, 0.08, 0.03), Vector3(0.2, 0.18, 0.205), WHITE, Basis.IDENTITY, 12, 7)
	k.box(h + Vector3(0, 0.045, -0.15), Vector3(0.34, 0.1, 0.12), COBALT, Basis.IDENTITY, Vector2(0.95, 0.9))
	k.box(h + Vector3(0, 0.045, -0.212), Vector3(0.27, 0.055, 0.03), glow)
	k.box(h + Vector3(0, 0.2, -0.05), Vector3(0.05, 0.1, 0.3), gold, Basis.IDENTITY, Vector2(1, 0.6))
	for s: float in [-1.0, 1.0]:
		k.cyl(h + Vector3(s * 0.19, 0.03, 0.02), 0.075, 0.06, gold, MeshKit.rot(0, 0, 90), 9)
	_braid(h + Vector3(0, -0.02, 0.21), Color("9fe8ff"), gold, true)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var c := h + Vector3(0, 0.1, 0.24)
		if i % 4 != 0:
			k.rod(c + Vector3(cos(a0), sin(a0), 0) * 0.4, c + Vector3(cos(a1), sin(a1), 0) * 0.4, 0.024, Color(1.0, 0.82, 0.35, 0), 5)
		else:
			k.rod(c + Vector3(cos(a0), sin(a0), 0) * 0.36, c + Vector3(cos(a0), sin(a0), 0) * 0.52, 0.03, gold, 5, 0.01)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.39, 1.51, 0), Vector3(0.17, 0.15, 0.18), WHITE, MeshKit.rot(0, 0, s * -18), 10, 6)
		k.lathe(Vector3(s * 0.4, 1.46, 0), [Vector2(0.165, -0.03), Vector2(0.18, 0), Vector2(0.165, 0.03)], gold, MeshKit.rot(0, 0, s * -18), 10)
	# left arm intact, right arm a prism cannon
	_limb(Vector3(-0.38, 1.46, 0), Vector3(-0.42, 1.18, -0.16), Vector3(-0.2, 1.24, -0.5), 0.09, 0.085, 0.07, weave, WHITE)
	_hand(Vector3(-0.17, 1.25, -0.55), SKIN)
	var back := kick * 0.1
	k.rod(Vector3(0.39, 1.46, 0), Vector3(0.38, 1.3, -0.24 + back), 0.1, weave, 9)
	k.rod(Vector3(0.38, 1.33, -0.12 + back), Vector3(0.3, 1.35, -0.62 + back), 0.14, WHITE, 10, 0.17)
	for f: float in [0.3, 0.75]:
		k.cyl(Vector3(0.38, 1.33, -0.12 + back).lerp(Vector3(0.3, 1.35, -0.62 + back), f), 0.175, 0.05, COBALT if f < 0.5 else gold, MeshKit.rot(90, 9), 10)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.spike(Vector3(0.3 + cos(a) * 0.12, 1.35 + sin(a) * 0.12, -0.6 + back), Vector3(-0.05 - cos(a) * 0.04, -sin(a) * 0.04, -0.46), 0.055, COBALT)
	k.ball(Vector3(0.28, 1.35, -0.76 + back), Vector3(0.075, 0.075, 0.18) * (1.0 + _w(0, 0.15) + kick), glow, Basis.IDENTITY, 8, 5)
	if kick > 0.6:
		_blast(Vector3(0.25, 1.35, -1.02), Color(0.9, 1, 1, 0), glow, 1.0)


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
	_head(h, Color("7a4a30"), true)
	_eyes(h, Color("d9a92e"), Look.INK)
	k.box(h + Vector3(0, -0.1, -0.09), Vector3(0.27, 0.13, 0.2), Color("cfe0ff"), Basis.IDENTITY, Vector2(1, 1))
	k.lathe(h + Vector3(0, 0.13, 0), [Vector2(0.44, -0.05), Vector2(0.42, -0.01), Vector2(0.2, 0.03), Vector2(0.17, 0.18), Vector2(0.1, 0.23), Vector2(0, 0.22)], Color("dcc284"), MeshKit.rot(-6), 16)
	k.lathe(h + Vector3(0, 0.17, 0), [Vector2(0.2, 0), Vector2(0.195, 0.06)], Color("3f6fb5"), MeshKit.rot(-6), 14)
	k.spike(h + Vector3(0.17, 0.2, 0.05), Vector3(0.12, 0.28, 0.12 + _w(0, 0.04)), 0.045, Look.CORAL)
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
	_head(h, Color("dba27a"))
	_eyes(h, Color("3a7a3a"), Color("8a4a20"))
	k.box(h + Vector3(0, -0.09, -0.172), Vector3(0.13, 0.045, 0.02), Color.WHITE)
	k.lathe(h + Vector3(0, 0.07, 0.01), [Vector2(0.215, -0.03), Vector2(0.21, 0.05), Vector2(0.15, 0.16), Vector2(0, 0.2)], Look.MUSTARD, Basis.IDENTITY, 13)
	k.box(h + Vector3(0, 0.17, 0.01), Vector3(0.06, 0.16, 0.36), suit, Basis.IDENTITY, Vector2(1, 0.5))
	for s: float in [-1.0, 1.0]:
		k.cyl(h + Vector3(s * 0.085, 0.13, -0.19), 0.066, 0.07, LEATHER, MeshKit.rot(75), 9)
		k.cyl(h + Vector3(s * 0.085, 0.14, -0.225), 0.048, 0.03, glowc(0.6, 1, 0.7), MeshKit.rot(75), 9)
		k.box(h + Vector3(s * 0.2, -0.06, 0.02), Vector3(0.05, 0.2, 0.12), Look.MUSTARD)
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
	_head(h, Color("c98d62"))
	k.ball(h + Vector3(0, 0.08, 0.05), Vector3(0.19, 0.17, 0.19), Color("d9d6e0"), Basis.IDENTITY, 11, 7)
	k.ball(h + Vector3(0, 0.27, 0.09), Vector3(0.11, 0.1, 0.11), Color("c3bfd0"), Basis.IDENTITY, 9, 6)
	k.rod(h + Vector3(-0.2, 0.3, 0.09), h + Vector3(0.2, 0.25, 0.09), 0.016, Look.CORAL, 5)
	for s: float in [-1.0, 1.0]:
		k.cyl(h + Vector3(s * 0.075, 0.03, -0.185), 0.066, 0.03, Look.MUSTARD, MeshKit.rot(90), 10)
		k.cyl(h + Vector3(s * 0.075, 0.03, -0.205), 0.048, 0.02, glowc(0.85, 1, 1), MeshKit.rot(90), 10)
		k.spike(h + Vector3(s * 0.17, 0.05, -0.05), Vector3(s * 0.03, -0.16, 0), 0.035, Color("d9d6e0"))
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
