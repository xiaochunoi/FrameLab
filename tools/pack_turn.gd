extends "res://tools/pack.gd"
# godot --headless --path . --script res://tools/pack_turn.gd
# Optional -- a b c d selects strips. A is the original idle, flipped once.
const SLOT = Rect2i(Vector2i.ZERO, SIZE)
const LETTERS = ["a","b","c","d"]

func _initialize():
	var source = Image.new()
	if source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://source/standing_reference.png")) != OK:
		quit(1)
		return
	var start = source.get_region(SLOT)
	var finish = start.duplicate()
	finish.flip_x()
	var preview = Image.create(6 * 288, 4 * 256, false, Image.FORMAT_RGBA8)
	preview.fill(Color("22344b"))
	var args = OS.get_cmdline_user_args()
	var passed = true
	for row in 4:
		var tag = LETTERS[row]
		if not args.is_empty() and not tag in args:
			continue
		var strip = Image.create(SIZE.x * 6, SIZE.y, false, Image.FORMAT_RGBA8)
		var frames = [start,start,start,finish,finish,finish]
		if row != 0:
			var cells = slice_grid("res://source/raw/turn_%s.png" % tag)
			if cells.size() != 6:
				printerr("Invalid grid: ", tag)
				passed = false
				continue
			# One scale across the strip retains knee flexion and vertical shifts.
			var scale = 448.0 / (cells[0].get_height() + cells[5].get_height())
			if tag == "b":
				# Only this raw pose has an extra tail fin behind the left curl.
				var front = cells[1]
				var x = roundi(front.get_width() * 0.113)
				var y = roundi(front.get_height() * 0.39)
				front.fill_rect(Rect2i(0,y,x,roundi(front.get_height()*0.135)),Color.TRANSPARENT)
			if tag == "d":
				# Feet gather before opening out again in the next pose.
				var together = cells[1]
				cells[1] = cells[2]
				cells[2] = together
			for k in range(1,5):
				frames[k] = register(cells[k], scale, [1.0,1.10,1.04,1.04][row])
			if tag == "b" and frames[1] and frames[2]:
				# Keep the rear and lead shoes planted until the shoulders turn.
				for k in [1,2]:
					plant(frames[k],start)
		var valid = true
		for k in 6:
			var frame = frames[k]
			if not frame or frame.get_used_rect().end.y != PIVOT.y:
				printerr("Invalid turn ",tag," pose ",k+1)
				valid = false
				continue
			var rect = frame.get_used_rect()
			print("turn ",tag," pose ",k+1, " ", rect)
			strip.blit_rect(frame,SLOT,Vector2i(SIZE.x*k,0))
			preview.blend_rect(frame,Rect2i(48,16,288,256),Vector2i(288*k,256*row))
		if not valid or strip.save_png("res://art/turn_%s.png" % tag) != OK:
			passed = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	preview.save_png("res://.local/turn_check.png")
	quit(0 if passed else 1)

func plant(frame, start):
	# Connect the original stocking bows to the unchanged idle shoe cuffs.
	const TOP = 231
	const CUFF = 241
	for left in [0,192]:
		var src = frame.get_region(Rect2i(left,TOP,192,1)).get_used_rect()
		var ref = start.get_region(Rect2i(left,CUFF,192,1)).get_used_rect()
		for y in range(TOP,CUFF):
			var target = lerpf(src.get_center().x,ref.get_center().x,float(y-TOP)/(CUFF-TOP))
			var line = start.get_region(Rect2i(left,y,192,1))
			var dx = roundi(target) - line.get_used_rect().get_center().x
			frame.blit_rect(line,Rect2i(0,0,192,1),Vector2i(left+dx,y))
	frame.blit_rect(start,Rect2i(0,CUFF,SIZE.x,SIZE.y-CUFF),Vector2i(0,CUFF))

func slice_grid(path):
	var src = Image.load_from_file(path)
	if not src: return []
	src.convert(Image.FORMAT_RGBA8)
	var w = src.get_width()
	var h = src.get_height()
	var rows = PackedByteArray()
	rows.resize(h)
	for y in h:
		for x in w:
			var c = src.get_pixel(x,y)
			if c.a < 0.4 or (c.g > 0.21 and c.g > maxf(c.r,c.b)*1.21):
				c = Color.TRANSPARENT
			else:
				rows[y] = 1
				c.g = minf(c.g, (c.r + c.b)*0.5 + 0.068)
			src.set_pixel(x,y,c)
	var ys = gaps(rows,2)
	if ys.is_empty(): return []
	var cells = []
	for r in 2:
		var columns = PackedByteArray()
		columns.resize(w)
		for x in w:
			for y in range(ys[r],ys[r+1]):
				if src.get_pixel(x,y).a > 0.4:
					columns[x] = 1
					break
		var xs = gaps(columns,3)
		if xs.is_empty(): return []
		for j in 3:
			var cell = src.get_region(Rect2i(xs[j],ys[r],xs[j+1]-xs[j],ys[r+1]-ys[r]))
			var bounds = cell.get_used_rect()
			if bounds.size.y < h * 0.21: return []
			cells.append(cell.get_region(bounds))
	return cells

func register(cut, scale, width_fit):
	cut.premultiply_alpha()
	cut.resize(roundi(scale*width_fit*cut.get_width()),roundi(scale*cut.get_height()),Image.INTERPOLATE_LANCZOS)
	for y in cut.get_height():
		for x in cut.get_width():
			var c = cut.get_pixel(x,y)
			if c.a < 0.42:
				c = Color.TRANSPARENT
			else:
				c /= c.a
				c.a = 1.0
			cut.set_pixel(x,y,c)
	cut = cut.get_region(cut.get_used_rect())
	var feet = cut.get_region(Rect2i(0,cut.get_height()-20,cut.get_width(),20)).get_used_rect()
	var pos = PIVOT - Vector2i(feet.get_center().x,cut.get_height())
	if pos.x <= 0 or pos.x + cut.get_width() >= SIZE.x or pos.y <= 0: return null
	var frame = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	frame.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos)
	return frame
