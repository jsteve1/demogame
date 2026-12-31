extends SceneTree
## Turns the raw renders from tools/bake_sprites.gd into pixel-art sheets. Needs nothing but Godot.
##   godot --headless --path . -s tools/pack_sprites.gd [-- hero0 hero1]
## Sheets are 6 frames wide (4 idle, fire, recover) by 8 facings tall, 128 px cells.

const RAW := "res://build/sprites/"
const OUT := "res://assets/sprites/"
const K := 4 ## raw pixels per sprite pixel
const CAST: Array[String] = ["hero0", "hero1", "hero2", "moth", "tick", "auntie", "raider", "rider"]


func _initialize() -> void:
	var cast := CAST.duplicate()
	if not OS.get_cmdline_user_args().is_empty():
		cast.assign(OS.get_cmdline_user_args())
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: _pack(cast[i]), cast.size())
	WorkerThreadPool.wait_for_group_task_completion(job)
	quit()


func _load(file: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(RAW + file + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _pack(id: String) -> void:
	var small: Array = []
	var pool: Array[Vector3] = []
	for f in 6:
		var s := _shrink(_load("%s_%d_rgb" % [id, f]), _load("%s_%d_id" % [id, f]))
		small.append(s)
		if f == 0 or f == 4:
			_gather(s, pool)
	var pal := _palette(pool, 56)
	var sheet := Image.create_empty(768, 1024, false, Image.FORMAT_RGBA8)
	for f in 6:
		var img := _ink(small[f], pal, 128)
		for d in 8:
			sheet.blit_rect(img, Rect2i(d % 4 * 128, d / 4 * 128, 128, 128), Vector2i(f * 128, d * 128))
	sheet.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
	if id != "rider":
		var b := _shrink(_load(id + "_bust_rgb"), _load(id + "_bust_id"))
		pool.clear()
		_gather(b, pool)
		_ink(b, _palette(pool, 72), 256).save_png(ProjectSettings.globalize_path(OUT + id + "_bust.png"))
	print("packed ", id)


## Each sprite pixel takes the average colour of whichever body part fills most of it,
## so edges stay crisp while shading keeps its gradients.
func _shrink(rgb: Image, ids: Image) -> Dictionary:
	var w := rgb.get_width()
	var a := rgb.get_data()
	var b := ids.get_data()
	var ow := w / K
	var oh := rgb.get_height() / K
	var col := PackedVector3Array()
	var part := PackedInt32Array()
	col.resize(ow * oh)
	part.resize(ow * oh)
	for y in oh:
		for x in ow:
			var n := 0
			var sum := {}
			var hits := {}
			for j in K * K:
				var o := ((y * K + j / K) * w + x * K + j % K) * 4
				if a[o + 3] < 128:
					continue
				n += 1
				var p := (b[o] << 16) + (b[o + 1] << 8) + b[o + 2] + 1
				hits[p] = hits.get(p, 0) + 1
				sum[p] = sum.get(p, Vector3.ZERO) + Vector3(a[o], a[o + 1], a[o + 2])
			if n < 8:
				continue
			var top := 0
			for p: int in hits:
				if top == 0 or hits[p] > hits[top]:
					top = p
			part[y * ow + x] = top
			col[y * ow + x] = sum[top] / hits[top]
	return {w = ow, h = oh, col = col, part = part}


func _gather(s: Dictionary, pool: Array[Vector3]) -> void:
	for i in s.col.size():
		if s.part[i] != 0:
			pool.append(s.col[i])


## Median cut, then a few rounds of averaging.
func _palette(px: Array[Vector3], n: int) -> Array[Vector3]:
	var boxes: Array = [px]
	while boxes.size() < n:
		var pick := -1
		var axis := 0
		var best := 0.0
		for i in boxes.size():
			var lo := Vector3.ONE * 999.0
			var hi := Vector3.ZERO
			for c: Vector3 in boxes[i]:
				lo = lo.min(c)
				hi = hi.max(c)
			var span := hi - lo
			var ax := span.max_axis_index()
			var score := span[ax] * pow(boxes[i].size(), 0.3)
			if boxes[i].size() > 1 and score > best:
				best = score
				pick = i
				axis = ax
		if pick < 0:
			break
		var list: Array = boxes[pick]
		list.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p[axis] < q[axis])
		boxes[pick] = list.slice(0, list.size() / 2)
		boxes.append(list.slice(list.size() / 2))
	var pal: Array[Vector3] = []
	for l: Array in boxes:
		var sum := Vector3.ZERO
		for c: Vector3 in l:
			sum += c
		pal.append(sum / l.size())
	return pal


func _ink(s: Dictionary, pal: Array[Vector3], cell: int) -> Image:
	var w: int = s.w
	var h: int = s.h
	var part: PackedInt32Array = s.part
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var area := {}
	for p in part:
		area[p] = area.get(p, 0) + 1
	var seen := {}
	for y in h:
		for x in w:
			var i := y * w + x
			if part[i] == 0:
				# one-pixel silhouette, kept inside its own cell
				var touch := false
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and q.x / cell == x / cell and q.y / cell == y / cell:
						touch = touch or part[q.y * w + q.x] != 0
				if touch:
					img.set_pixel(x, y, Color8(14, 12, 20))
				continue
			var key := Vector3i(s.col[i])
			if not seen.has(key):
				var best := INF
				for c in pal:
					var d := c.distance_squared_to(s.col[i])
					if d < best:
						best = d
						seen[key] = c
			var c: Vector3 = seen[key]
			# soft crease where two sizeable parts meet
			if x > 0 and y > 0 and area[part[i]] > 30:
				for o: int in [i - 1, i - w]:
					if part[o] != 0 and part[o] != part[i] and area[part[o]] > 30:
						c = seen[key] * 0.62
			img.set_pixel(x, y, Color8(int(c.x), int(c.y), int(c.z)))
	return img
