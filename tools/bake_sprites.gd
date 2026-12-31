extends SceneTree
## Renders the sculpts in sprite_people.gd to raw frames for tools/pack_sprites.gd.
##   godot --path . -s tools/bake_sprites.gd [-- hero0 hero1]
## Each output image is a 4x2 grid of the eight facings.

const CELL := 512
const SPAN := 3.2 ## world units across a cell
const PITCH := 32.0 ## matches the chase camera
const CAST := ["hero0", "hero1", "hero2", "moth", "tick", "auntie", "raider", "rider"]
const OUT := "res://build/sprites"


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var people: Object = load("res://tools/sprite_people.gd").new()
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var mat := Look.shader("bake")
	mat.set_shader_parameter("noise_tex", Look.noise())
	var nodes: Array[MeshInstance3D] = []
	for i in 8:
		var m := MeshInstance3D.new()
		m.material_override = mat
		vp.add_child(m)
		nodes.append(m)
	await process_frame
	var cast: Array = CAST if OS.get_cmdline_user_args().is_empty() else Array(OS.get_cmdline_user_args())
	for id: String in cast:
		for f in 6:
			var kit: MeshKit = people.make(id, f / 4.0 if f < 4 else 0.0, [0.0, 0.0, 0.0, 0.0, 1.0, 0.45][f])
			vp.size = Vector2i(CELL * 4, CELL * 2)
			var b := MeshKit.rot(-PITCH)
			cam.transform = Transform3D(b, b.z * 40.0)
			cam.size = SPAN * 2.0
			for i in 8:
				nodes[i].visible = true
				# facing 0 looks away from the camera, then turns anticlockwise
				nodes[i].rotation = Vector3(0, TAU * i / 8.0, 0)
				nodes[i].position = b.x * (i % 4 - 1.5) * SPAN + b.y * ((0.5 - i / 4) * SPAN - SPAN * 0.36)
			await _shoot(vp, nodes, kit, mat, "%s_%d" % [id, f])
		if id != "rider":
			var bust: MeshKit = people.make(id, 0.1, 0.0)
			vp.size = Vector2i(1024, 1024)
			for i in 8:
				nodes[i].visible = i == 0
			nodes[0].position = Vector3.ZERO
			nodes[0].rotation = Vector3.ZERO
			var look := MeshKit.rot(-6, 180 + 24)
			cam.transform = Transform3D(look, Vector3(0, 1.62, 0) + look.z * 20.0)
			cam.size = 1.45
			await _shoot(vp, nodes, bust, mat, "%s_bust" % id)
	quit()


func _shoot(vp: SubViewport, nodes: Array[MeshInstance3D], kit: MeshKit, mat: ShaderMaterial, file: String) -> void:
	for pass_id in 2:
		var mesh := kit.build() if pass_id == 0 else kit.build_ids()
		for n in nodes:
			n.mesh = mesh
		mat.set_shader_parameter("id_pass", pass_id == 1)
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s_%s.png" % [OUT, file, "id" if pass_id else "rgb"])
