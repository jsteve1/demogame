class_name InkButton
extends Button

var label := ""
var main := false


func _ready() -> void:
	custom_minimum_size = Vector2(340, 62)
	flat = true
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)


func _draw() -> void:
	var on := has_focus() or is_hovered()
	var col := Look.MUSTARD if on else (Look.CORAL if main else Color("5a4a78"))
	Hud.slab(self, Rect2(Vector2(10 if on else 4, 4), size - Vector2(28, 12)), col, 14, 5, 6)
	Hud.words(self, Vector2(34 if on else 28, 41), label, 30, Look.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true, 10)
