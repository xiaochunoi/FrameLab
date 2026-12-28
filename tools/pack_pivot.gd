extends "res://tools/pack_turn.gd"
# Godot --headless --path . --script res://tools/pack_pivot.gd [-- a b c d]
# Keep the lean into the new direction without drifting with hair or swinging feet.
const CROWN = [
	[14,8,2,11,-16,-21],
	[20,4,6,-10,-17,-22],
	[21,17,4,-16,-21,-23],
	[20,7,10,-18,-15,-20]]
const HEIGHT = [219,214,207,218]

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var args = OS.get_cmdline_user_args()
	var check = Image.create(6*SIZE.x,4*SIZE.y,false,Image.FORMAT_RGBA8)
	check.fill(Color("23354c"))
	var ok = true
	for row in 4:
		if not args.is_empty() and LETTERS[row] not in args: continue
		if not pack_pivot(row, check):
			printerr("Check pivot_",LETTERS[row])
			ok = false
	check.resize(1536,768,Image.INTERPOLATE_BILINEAR)
	check.save_png("res://.local/pivot_check.png")
	quit(0 if ok else 1)

func pack_pivot(row,check):
	var file = "pivot_%s.png" % LETTERS[row]
	var path = "res://source/raw/"+file
	if not FileAccess.file_exists(path): return false
	var cells = slice_grid(path)
	if cells.size()!=6: return false
	var scale = 2.0 * HEIGHT[row] / (cells[0].get_height()+cells[5].get_height())
	var strip = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	for k in 6:
		var frame = register(cells[k],scale,1.0)
		if not frame: return false
		var box = frame.get_used_rect()
		var total = 0
		var count = 0
		for y in range(box.position.y+12,box.position.y+62):
			for x in range(box.position.x,box.end.x):
				var c = frame.get_pixel(x,y)
				if c.a>0.5 and c.r>0.78 and c.g>0.73 and c.b>0.83:
					total += x
					count += 1
		if count<24: return false
		var dx = PIVOT.x + CROWN[row][k] - roundi(float(total)/count)
		var soles = frame.get_region(Rect2i(0,PIVOT.y-8,SIZE.x,8)).get_used_rect()
		print(file," ",k+1," height ",box.size.y," soles ",soles.position.x+dx-PIVOT.x," / ",soles.end.x+dx-PIVOT.x)
		if box.position.x+dx<=0 or box.end.x+dx>=SIZE.x or box.end.y!=PIVOT.y: return false
		var base = Vector2i(k*SIZE.x,row*SIZE.y)
		strip.blit_rect(frame,box,Vector2i(k*SIZE.x+dx,0)+box.position)
		check.fill_rect(Rect2i(base+Vector2i(PIVOT.x,0),Vector2i(1,SIZE.y)),Color("4f617a"))
		check.fill_rect(Rect2i(base+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("6484a3"))
		check.blend_rect(frame,box,base+box.position+Vector2i(dx,0))
	return strip.save_png("res://art/"+file)==OK
