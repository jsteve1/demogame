class_name UpgradeCard
extends Button

var g
var o: Dictionary
var index := 0
var _in := 0.0
var _guard := 0.5 ## ignore Space and clicks at first, so boosting never picks a card


func setup(game, offer: Dictionary, i: int) -> void:
	g = game
	o = offer
	index = i


func _ready() -> void:
	custom_minimum_size = Vector2(330, 470)
	flat = true
	disabled = true
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	var d: Dictionary = Upgrades.DB[o.id]
	var l := Label.new()
	l.text = d.evo_desc if o.kind == "evo" else d.up if o.kind == "up" else d.desc
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Look.body())
	l.add_theme_font_size_override("font_size", 27)
	l.add_theme_color_override("font_color", Look.INK)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	# size last: before wrapping is on, a long line would stretch the label past the card
	l.position = Vector2(30, 338)
	l.size = Vector2(270, 90)


func _process(dt: float) -> void:
	_in = minf(_in + dt * 5.0, 1.0)
	_guard -= dt
	disabled = _guard > 0.0
	pivot_offset = size * 0.5
	var on := has_focus()
	scale = scale.lerp(Vector2.ONE * (1.06 if on else 0.97) * (0.8 + 0.2 * _in), minf(dt * 16.0, 1.0))
	rotation = lerpf(rotation, 0.0 if on else (index - 1) * 0.022, minf(dt * 12.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var d: Dictionary = Upgrades.DB[o.id]
	var evo: bool = o.kind == "evo"
	var col: Color = Look.PINK if evo else {weapon = Color("7f5bb0"), crew = Look.TEAL, gear = Look.RUST, patch = Look.CORAL}[d.type]
	var on := has_focus()
	if on:
		Hud.slab(self, Rect2(Vector2(-7, -7), size + Vector2(14, 14)), Look.LIME, 0, 5, 0)
	Hud.slab(self, Rect2(Vector2.ZERO, size), Look.CREAM, 0, 6, 12)
	draw_rect(Rect2(0, 0, size.x, 262), col)
	# speed lines behind the art
	for i in 14:
		var a: float = TAU * i / 14.0 + g._t * 0.15
		var c := Vector2(size.x * 0.5, 140)
		var v := Vector2(cos(a), sin(a))
		var n := Vector2(-v.y, v.x)
		var pts := PackedVector2Array([c + v * 60, c + v * 118 + n * 9, c + v * 118 - n * 9])
		draw_colored_polygon(pts, col.lightened(0.18))
	draw_rect(Rect2(0, 260, size.x, 6), Look.INK)
	if g.hud.icons.has(o.id):
		draw_texture_rect(g.hud.icons[o.id], Rect2(size.x * 0.5 - 112, 28, 224, 224), false)
	var tag: String = "EVOLVE!" if evo else {weapon = "WEAPON", crew = "CREW", gear = "RIG", patch = "REPAIR"}[d.type]
	Hud.words(self, Vector2(16, 34), tag, 22, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true, 8)
	var lvl: int = g.owned.get(o.id, 0)
	if o.kind == "new" and d.type != "patch":
		Hud.words(self, Vector2(size.x - 16, 34), "NEW", 22, Look.LIME, HORIZONTAL_ALIGNMENT_RIGHT, true, 8)
	elif o.kind == "up":
		Hud.words(self, Vector2(size.x - 16, 34), "LV %d" % (lvl + 1), 22, Look.LIME, HORIZONTAL_ALIGNMENT_RIGHT, true, 8)
	var title: String = d.evo if evo else d.name
	var sz := 30
	while Look.head().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > size.x - 24.0:
		sz -= 1
	Hud.words(self, Vector2(size.x * 0.5, 312), title, sz, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, true, 0)
	if d.type == "weapon" and not evo and not g.owned.has(d.need):
		Hud.words(self, Vector2(size.x * 0.5, size.y - 44), "Evolves with " + Upgrades.DB[d.need].name, 21, Color("8a3f6a"), HORIZONTAL_ALIGNMENT_CENTER, false, 0)
	Hud.words(self, Vector2(size.x * 0.5, size.y - 14), str(index + 1), 22, Color(Look.INK, 0.55), HORIZONTAL_ALIGNMENT_CENTER, true, 0)
