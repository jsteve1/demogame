class_name Hud
extends Control
## HUD, menus and level-up cards, all drawn in the same thick-ink style.

var g
var hurt := 0.0
var over := false
var icons := {}
var _banner := ""
var _banner_col := Color.WHITE
var _banner_t := 0.0
var _hp_lag := 100.0
var _cards: HBoxContainer
var _menu: VBoxContainer
var _t := 0.0
var _splash_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_cards = HBoxContainer.new()
	_cards.set_anchors_and_offsets_preset(PRESET_CENTER)
	_cards.grow_horizontal = GROW_DIRECTION_BOTH
	_cards.grow_vertical = GROW_DIRECTION_BOTH
	_cards.add_theme_constant_override("separation", 34)
	add_child(_cards)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	add_child(_menu)
	_make_icons()
	refresh()


## Each icon is a snapshot of the real 3D model.
func _make_icons() -> void:
	var made := {}
	for id: String in Upgrades.DB:
		if Upgrades.DB[id].type == "crew":
			icons[id] = PixelActor.bust(id)
			continue
		var vp := SubViewport.new()
		vp.size = Vector2i(192, 192)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var mesh := Models.get_mesh(id + ":1" if Arsenal.TURRETS.has(id) else "saw" if id == "saws" else "mine" if id == "mines" else id)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		vp.add_child(m)
		var box := mesh.get_aabb()
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = box.size.length() * 0.86
		var mid := box.get_center()
		var dir := Vector3(-0.75, 0.55, -1.0)
		if id == "saws":
			dir = Vector3(-0.3, 1.0, -0.5)
		vp.add_child(c)
		c.look_at_from_position(mid + dir.normalized() * 10.0, mid)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0, 0, 0, 0)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("8f86b8")
		c.environment = e
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(-42, 160, 0)
		l.light_energy = 1.2
		vp.add_child(l)
		add_child(vp)
		made[id] = vp
	for i in 4:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	for id: String in made:
		icons[id] = ImageTexture.create_from_image(made[id].get_texture().get_image())
		made[id].queue_free()
	for c in _cards.get_children():
		c.queue_redraw()


## Full-width character reveal when the driver changes form.
func splash() -> void:
	_splash_t = 2.4


func banner(s: String, col: Color) -> void:
	_banner = s
	_banner_col = col
	_banner_t = 2.6


func refresh() -> void:
	for c in _cards.get_children():
		c.queue_free()
	for c in _menu.get_children():
		c.queue_free()
	if g.state != g.DEAD:
		over = false
	var list: Array = []
	match g.state:
		g.TITLE:
			list = [["HIT THE ROAD", g.start], ["QUIT", get_tree().quit]]
		g.PAUSE:
			list = [["KEEP DRIVING", g.toggle_pause], ["RESTART RUN", g.start], ["QUIT", get_tree().quit]]
		g.DEAD:
			if over:
				list = [["HAUL AGAIN", g.start], ["QUIT", get_tree().quit]]
	for i in list.size():
		var b := InkButton.new()
		b.label = list[i][0]
		b.main = i == 0
		b.pressed.connect(list[i][1])
		_menu.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()
	_menu.reset_size()


func show_cards(offers: Array[Dictionary]) -> void:
	refresh()
	for i in offers.size():
		var c := UpgradeCard.new()
		c.setup(g, offers[i], i)
		c.pressed.connect(g.choose.bind(offers[i]))
		_cards.add_child(c)
	await get_tree().process_frame
	if _cards.get_child_count() > 0 and is_instance_valid(_cards.get_child(0)):
		_cards.get_child(_cards.get_child_count() - offers.size()).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if g.state != g.LEVEL or not e.is_pressed() or e.is_echo():
		return
	var i: int = e.physical_keycode - KEY_1
	if i >= 0 and i < _cards.get_child_count():
		_cards.get_child(i).pressed.emit()


func _process(dt: float) -> void:
	_t += dt
	hurt = maxf(hurt - dt * 2.5, 0.0)
	_banner_t = maxf(_banner_t - dt, 0.0)
	_splash_t = maxf(_splash_t - dt, 0.0)
	_hp_lag = move_toward(_hp_lag, g.rig.hp, dt * 45.0) if _hp_lag > g.rig.hp else g.rig.hp
	match g.state:
		g.TITLE:
			_menu.position = Vector2(110, size.y * 0.56)
		_:
			_menu.position = Vector2(size.x * 0.5 - _menu.size.x * 0.5, size.y * 0.63)
	queue_redraw()


# ---------------------------------------------------------------- drawing helpers

static func slab(c: CanvasItem, r: Rect2, col: Color, slant := 12.0, border := 5.0, shadow := 7.0) -> void:
	var shape := func(q: Rect2) -> PackedVector2Array:
		return PackedVector2Array([q.position + Vector2(slant, 0), Vector2(q.end.x + slant, q.position.y), Vector2(q.end.x, q.end.y), Vector2(q.position.x, q.end.y)])
	if shadow > 0.0:
		c.draw_colored_polygon(shape.call(Rect2(r.position + Vector2(shadow, shadow), r.size).grow(border)), Color(Look.INK, 0.55))
	c.draw_colored_polygon(shape.call(r.grow(border)), Look.INK)
	if r.size.x > 1.0:
		c.draw_colored_polygon(shape.call(r), col)


static func words(c: CanvasItem, p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, head := true, ink := 10) -> void:
	var f := Look.head() if head else Look.body()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= w
	if ink > 0:
		c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink, Look.INK)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


static func clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


static func km(m: float) -> String:
	return "%.2f km" % (m / 1000.0)


func _draw() -> void:
	match g.state:
		g.TITLE:
			_draw_title()
		_:
			_draw_hud()
			if g.state == g.LEVEL:
				_draw_level()
			elif g.state == g.PAUSE:
				draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.6))
				words(self, Vector2(size.x * 0.5, size.y * 0.42), "PAUSED", 92, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true, 22)
				words(self, Vector2(size.x * 0.5, size.y * 0.5), "Steer WASD   Boost SPACE   Focus fire LEFT MOUSE   Zoom WHEEL   Mute M", 28, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false, 8)
			elif over:
				_draw_over()


func _draw_title() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.5, 0), Vector2(size.x * 0.36, size.y), Vector2(0, size.y)]), Color(Look.INK, 0.78))
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5, 0), Vector2(size.x * 0.512, 0), Vector2(size.x * 0.372, size.y), Vector2(size.x * 0.36, size.y)]), Look.CORAL)
	var y := size.y * 0.27
	draw_set_transform(Vector2(104, y), -0.05)
	words(self, Vector2(7, 9), "HELL", 150, Look.CORAL, HORIZONTAL_ALIGNMENT_LEFT, true, 0)
	words(self, Vector2.ZERO, "HELL", 150, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true, 24)
	words(self, Vector2(7, 141), "HAUL", 150, Look.CORAL, HORIZONTAL_ALIGNMENT_LEFT, true, 0)
	words(self, Vector2(0, 132), "HAUL", 150, Look.MUSTARD, HORIZONTAL_ALIGNMENT_LEFT, true, 24)
	draw_set_transform(Vector2.ZERO)
	words(self, Vector2(112, size.y * 0.5), "Three drums of clean water. One road. Every thief in the desert.", 24, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, false, 6)
	var ty := size.y * 0.84
	words(self, Vector2(112, ty), "Steer WASD   ·   Boost SPACE   ·   Focus fire LEFT MOUSE", 24, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, false, 6)
	if g.best.dist > 0.0:
		words(self, Vector2(112, ty + 40), "Best haul %s   ·   %d raiders" % [km(g.best.dist), g.best.kills], 24, Look.LIME, HORIZONTAL_ALIGNMENT_LEFT, false, 6)


func _draw_hud() -> void:
	if hurt > 0.0:
		for i in 5:
			draw_rect(Rect2(Vector2.ONE * i * 9.0, size - Vector2.ONE * i * 18.0), Color(Look.CORAL, hurt * (0.5 - i * 0.09)), false, 10.0)
	_draw_pointers()
	# scrap bar
	var w := size.x - 48.0
	slab(self, Rect2(18, 14, w, 16), Color("3a3346"), 8, 4, 0)
	slab(self, Rect2(18, 14, w * clampf(float(g.xp) / g.need(), 0, 1), 16), Look.LIME, 8, 0, 0)
	words(self, Vector2(size.x - 40, 70), "LV %d" % g.level, 34, Look.LIME, HORIZONTAL_ALIGNMENT_RIGHT)
	words(self, Vector2(34, 74), g.STAGES[g.rig.stage].name, 30, [Look.CREAM, Look.MUSTARD, Look.EMBER][g.rig.stage])
	if g.rig.stage < 2:
		words(self, Vector2(36, 102), "Next form at level %d" % g.STAGES[g.rig.stage + 1].level, 24, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, false, 6)
	words(self, Vector2(size.x * 0.5, 82), clock(g.time), 46, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true, 14)
	words(self, Vector2(size.x - 40, 106), km(g.world.dist), 30, Look.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, false, 8)
	words(self, Vector2(size.x - 40, 140), "%d raiders" % g.horde.kills, 30, Look.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, false, 8)
	# hull and boost
	var face := Rect2(26, size.y - 172, 144, 144)
	slab(self, face, [Color("8a7a5c"), Look.MUSTARD, Color("7a2f22")][g.rig.stage], 0, 5, 7)
	draw_texture_rect_region(PixelActor.bust("hero%d" % g.rig.stage), face, Rect2(58, 36, 136, 136))
	var y := size.y - 58.0
	var mx: float = g.stats.max_hp
	var hw := 300.0 + (mx - 100.0) * 0.8
	slab(self, Rect2(196, y, hw, 30), Color("3a3346"))
	slab(self, Rect2(196, y, hw * clampf(_hp_lag / mx, 0, 1), 30), Look.CREAM, 12, 0, 0)
	var low: bool = g.rig.hp < mx * 0.3
	slab(self, Rect2(196, y, hw * clampf(g.rig.hp / mx, 0, 1), 30), Look.MUSTARD if low and fmod(_t, 0.4) < 0.2 else Look.CORAL, 12, 0, 0)
	words(self, Vector2(212, y + 25), "%d / %d" % [ceili(g.rig.hp), int(mx)], 24, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true, 8)
	var ready_f: float = 1.0 - g.rig.boost_cd / maxf(9.0 - g.stats.tuned * 0.8, 1.0)
	slab(self, Rect2(196, y - 32, 190, 14), Color("3a3346"), 6, 4, 0)
	slab(self, Rect2(196, y - 32, 190 * clampf(ready_f, 0, 1), 14), Look.SKY if ready_f >= 1.0 else Look.TEAL, 6, 0, 0)
	words(self, Vector2(402, y - 18), "BOOST" if ready_f >= 1.0 else "", 20, Look.SKY, HORIZONTAL_ALIGNMENT_LEFT, true, 8)
	_draw_loadout()
	if g.horde.boss:
		var bw := size.x * 0.44
		var bx := (size.x - bw) * 0.5
		words(self, Vector2(size.x * 0.5, 126), "THE FOUNDRY", 26, Look.CORAL, HORIZONTAL_ALIGNMENT_CENTER)
		slab(self, Rect2(bx, 138, bw, 20), Color("3a3346"))
		slab(self, Rect2(bx, 138, bw * clampf(g.horde.boss.hp / g.horde.boss.max_hp, 0, 1), 20), Look.CORAL, 12, 0, 0)
	if _splash_t > 0.0 and g.state == g.PLAY:
		_draw_splash()
	elif _banner_t > 0.0 and g.state != g.LEVEL:
		var a := clampf(_banner_t * 2.0, 0, 1) * clampf((2.6 - _banner_t) * 6.0, 0, 1)
		var bwid := Look.head().get_string_size(_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x + 90
		var r := Rect2(size.x * 0.5 - bwid * 0.5 * a, size.y * 0.24, bwid * a, 76)
		slab(self, r, Look.INK, 20, 4, 0)
		if a > 0.95:
			words(self, Vector2(size.x * 0.5 + 8, size.y * 0.24 + 57), _banner, 54, _banner_col, HORIZONTAL_ALIGNMENT_CENTER, true, 0)


func _draw_loadout() -> void:
	var x := size.x - 74.0
	var rows := {weapon = 0, crew = 0, gear = 0}
	for id: String in g.owned:
		var type: String = Upgrades.DB[id].type
		var row: int = {weapon = 0, crew = 1, gear = 2}[type]
		var s := 58.0 if row == 0 else 46.0
		var p := Vector2(x - rows[type] * (s + 12.0) + (0.0 if row == 0 else 12.0), size.y - 78.0 - [0, 64, 122][row])
		rows[type] += 1
		var evo: bool = g.evolved.has(id)
		slab(self, Rect2(p, Vector2(s, s)), Look.PINK if evo else {weapon = Color("6b4a8f"), crew = Look.TEAL, gear = Color("6a5a4a")}[type], 0, 4, 0)
		if icons.has(id):
			draw_texture_rect(icons[id], Rect2(p, Vector2(s, s)), false)
		for i in g.owned[id]:
			draw_rect(Rect2(p + Vector2(3 + i * (s - 6) / 5.0, s - 7), Vector2((s - 6) / 5.0 - 2, 5)), Look.LIME)


func _draw_splash() -> void:
	var n: int = g.rig.stage
	var f := clampf((2.4 - _splash_t) * 5.0, 0, 1) * clampf(_splash_t * 5.0, 0, 1)
	var h := 330.0 * f
	var y := size.y * 0.4
	var col: Color = [Look.RUST, Color("d98a2b"), Color("7a2f22")][n]
	draw_rect(Rect2(0, y - h * 0.5 - 10, size.x, h + 20), Look.INK)
	draw_rect(Rect2(0, y - h * 0.5, size.x, h), col)
	for i in 22:
		var x := fposmod(i * 173.0 - _t * (900.0 + i % 5 * 260.0), size.x + 400.0) - 300.0
		draw_rect(Rect2(x, y - h * 0.5 + fposmod(i * 61.0, maxf(h - 8.0, 1.0)), 300, 3 + i % 4 * 2), col.lightened(0.28))
	if f < 0.9:
		return
	var slide := (2.4 - _splash_t) * 26.0
	draw_texture_rect(PixelActor.bust("hero%d" % n, true), Rect2(size.x * 0.07 + slide, y - 265, 430, 430), false)
	words(self, Vector2(size.x * 0.4 - slide, y + 14), g.STAGES[n].name, 78, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true, 22)
	words(self, Vector2(size.x * 0.4 + 6 - slide, y + 62), g.STAGES[n].line, 34, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, false, 8)


## Arrows for raiders just outside the view.
func _draw_pointers() -> void:
	var cam: Camera3D = g.cam
	if size.x < 200.0:
		return
	var view := Rect2(Vector2.ZERO, size).grow(-8)
	var shown := 0
	for e: Horde.Foe in g.horde.foes:
		if shown > 14 or e.dead:
			continue
		if cam.is_position_behind(e.p):
			continue
		var s := cam.unproject_position(e.p)
		if view.has_point(s) or e.p.distance_to(Vector3(g.rig.x, 0, g.rig.z)) > 46.0:
			continue
		shown += 1
		var q := s.clamp(Vector2(26, 60), size - Vector2(26, 26))
		var d := (s - q).normalized()
		var n := Vector2(-d.y, d.x)
		var big := 1.7 if e.d.mass > 5.0 or e.elite else 1.0
		draw_colored_polygon(PackedVector2Array([q + d * 17 * big, q - d * 9 * big + n * 13 * big, q - d * 9 * big - n * 13 * big]), Look.INK)
		draw_colored_polygon(PackedVector2Array([q + d * 10 * big, q - d * 5 * big + n * 7 * big, q - d * 5 * big - n * 7 * big]), Look.CORAL if big > 1.0 else Look.PINK)


func _draw_level() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.62))
	words(self, Vector2(size.x * 0.5, size.y * 0.17), "BOLT SOMETHING ON", 64, Look.LIME, HORIZONTAL_ALIGNMENT_CENTER, true, 18)
	words(self, Vector2(size.x * 0.5, size.y * 0.9), "Pick with 1, 2, 3 or click      R to reroll (%d left)" % g.rerolls, 28, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false, 8)


func _draw_over() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.66))
	var m := size.x * 0.5
	words(self, Vector2(m, size.y * 0.25), "RIG'S DONE", 104, Look.CORAL, HORIZONTAL_ALIGNMENT_CENTER, true, 26)
	words(self, Vector2(m, size.y * 0.37), km(g.world.dist), 72, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true, 18)
	words(self, Vector2(m, size.y * 0.44), "%s on the road   ·   %d raiders   ·   level %d" % [clock(g.time), g.horde.kills, g.level], 32, Look.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false, 8)
	words(self, Vector2(m, size.y * 0.51), "NEW BEST HAUL!" if g.new_best else "Best haul %s" % km(g.best.dist), 34, Look.LIME, HORIZONTAL_ALIGNMENT_CENTER, g.new_best, 10)
