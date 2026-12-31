extends SceneTree
## Drives the real keyboard and mouse path, from title to restart.
##   godot --headless --fixed-fps 60 --path . -s tests/input_test.gd

var g
var fails := 0


func _initialize() -> void:
	_run()


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _tap(k: Key) -> void:
	_key(k, true)
	await _wait(3)
	_key(k, false)
	await _wait(3)


## Waits n sixtieths of a second, so the test behaves the same on any monitor.
func _wait(n: int) -> void:
	var left := n / 60.0
	while left > 0.001:
		await process_frame
		left -= minf(root.get_process_delta_time(), 0.05)


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _run() -> void:
	seed(3)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.keep_best = false
	await _wait(12)
	_check("starts on the title", g.state == g.TITLE)
	await _tap(KEY_ENTER)
	_check("Enter starts a run", g.state == g.PLAY)
	_key(KEY_D, true)
	await _wait(30)
	_key(KEY_D, false)
	_check("D steers right", g.rig.x > 1.0)
	var x: float = g.rig.x
	_key(KEY_LEFT, true)
	await _wait(40)
	_key(KEY_LEFT, false)
	_check("Left arrow steers left", g.rig.x < x)
	await _tap(KEY_SPACE)
	_check("Space boosts", g.rig.boost_t > 0.0)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	Input.parse_input_event(m)
	await _wait(3)
	_check("Left mouse focuses fire", g.arsenal.focus)
	m = m.duplicate()
	m.pressed = false
	Input.parse_input_event(m)
	await _tap(KEY_ESCAPE)
	_check("Esc pauses", g.state == g.PAUSE)
	await _tap(KEY_ESCAPE)
	_check("Esc resumes", g.state == g.PLAY)
	g.gain(g.need())
	await _wait(6)
	_check("Scrap triggers a level-up", g.state == g.LEVEL)
	await _tap(KEY_SPACE)
	_check("Boosting does not pick a card by accident", g.state == g.LEVEL)
	await _tap(KEY_R)
	_check("R rerolls", g.rerolls == 1 and g.state == g.LEVEL)
	await _tap(KEY_2)
	_check("2 picks a card", g.state == g.PLAY)
	g.pending = 1
	await _wait(50)
	await _tap(KEY_SPACE)
	_check("Space picks once the cards settle", g.state == g.PLAY)
	g.level = 8
	g.pending = 1
	await _wait(6)
	await _tap(KEY_1)
	_check("Level 8 brings the second form", g.rig.stage == 1)
	g.level = 18
	g.pending = 1
	await _wait(6)
	await _tap(KEY_1)
	_check("Level 18 brings the third form", g.rig.stage == 2)
	g.rig.hurt(99999.0)
	await _wait(200)
	_check("Losing the hull ends the run", g.state == g.DEAD and g.hud.over)
	await _tap(KEY_ENTER)
	_check("Enter hauls again from the first form", g.state == g.PLAY and g.rig.stage == 0 and g.level == 1)
	_check("A new run starts with a fresh hull", g.rig.hp == 100.0 and g.stats.max_hp == 100.0 and g.stats.armor == 0.0)
	print("FAILED %d" % fails if fails else "ALL PASSED")
	quit(1 if fails else 0)
