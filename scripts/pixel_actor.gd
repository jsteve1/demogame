class_name PixelActor
extends Sprite3D
## Billboard character. Picks one of eight facings from its own yaw and the camera.
## Sheets are 6 columns (4 idle, fire, recover) by 8 facings; see tools/pack_sprites.py.

const CELL := 128.0
const SPAN := 3.2

static var tint := Color.WHITE ## matches the current region's light
static var _busts := {}

var flash := 0.0
var boost := 1.0 ## lifts raiders off dark ground
var _t := randf() * 4.0
var _fire := 0.0


static func make(id: String, size := 1.0) -> PixelActor:
	var a := PixelActor.new()
	a.hframes = 6
	a.vframes = 8
	a.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	a.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	a.shaded = false
	a.pixel_size = SPAN / CELL * size
	a.offset = Vector2(0, CELL * 0.36)
	a.become(id)
	return a


## Portrait art. `big` is pre-scaled so pixels stay crisp when drawn large.
static func bust(id: String, big := false) -> Texture2D:
	var key := id + ("+" if big else "")
	if not _busts.has(key):
		var tex: Texture2D = load("res://assets/sprites/%s_bust.png" % id)
		if big:
			var img := tex.get_image()
			img.resize(1024, 1024, Image.INTERPOLATE_NEAREST)
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
		_busts[key] = tex
	return _busts[key]


func become(id: String) -> void:
	texture = load("res://assets/sprites/%s.png" % id)


func fire(seconds := 0.24) -> void:
	_fire = seconds


func _process(dt: float) -> void:
	_t += dt
	_fire = maxf(_fire - dt, 0.0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var look := global_position - cam.global_position
	var fwd := -global_basis.z
	var turn := atan2(-fwd.x, -fwd.z) - atan2(-look.x, -look.z)
	var facing := posmod(roundi(turn / (TAU / 8.0)), 8)
	var col := int(_t * 9.0) % 4
	if _fire > 0.12:
		col = 4
	elif _fire > 0.0:
		col = 5
	frame = facing * 6 + col
	modulate = (tint * boost).lerp(Color(3, 2.8, 2.4), flash)
	modulate.a = 1.0
