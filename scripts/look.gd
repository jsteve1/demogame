class_name Look
extends RefCounted
## Shared materials, palette and fonts.

const INK := Color("17121f")
const TEAL := Color("1f9a98")
const CREAM := Color("f5e6c4")
const CORAL := Color("f0573c")
const MUSTARD := Color("f2ad2e")
const IRON := Color("565468")
const DARK := Color("4a4658")
const RUST := Color("b0552f")
const BONE := Color("eadfc8")
const VIOLET := Color("9a62e8")
const PLUM := Color("7a4a9e")
const LIME := Color("b8f03c")
const SKY := Color("58d8f0")
const EMBER := Color("ff7a2e")
const PINK := Color("ff5fa2")

static var _noise: Texture2D
static var _cel: ShaderMaterial
static var _head: Font
static var _body: Font


static func noise() -> Texture2D:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.seed = 7
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.018
		f.fractal_octaves = 3
		var img := f.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


static func shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	return m


static func cel() -> ShaderMaterial:
	if _cel == null:
		_cel = shader("cel")
		_cel.set_shader_parameter("noise_tex", noise())
		_cel.next_pass = shader("outline")
	return _cel


static func head() -> Font:
	if _head == null:
		_head = load("res://assets/fonts/Bungee.woff2")
	return _head


static func body() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/BarlowCondensed-SemiBold.woff2")
	return _body
