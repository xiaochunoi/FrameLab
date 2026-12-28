extends "res://tools/pack_turn.gd"
# Godot --headless --path . --script res://tools/pack_brake.gd [-- a b c d]
# The last standing pose sets a single scale for the entire braking action.
# Move the pivot from the detected shoe centre back under the hips when
# changing the supporting leg. The driver handles the forward travel.
const OFFSETS = {
	"a": [48,22,13,0,4,0],
	"b": [-26,10,9,-8,-15,0],
	"c": [-15,49,9,-6,-5,0],
	"d": [-28,18,3,0,4,0],
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var idle = Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(SLOT)
	var args = OS.get_cmdline_user_args()
	var passed = true
	for tag in LETTERS:
		if not args.is_empty() and tag not in args: continue
		if not pack_stop(tag,idle):
			printerr("Check brake_",tag)
			passed = false
	quit(0 if passed else 1)

func pack_stop(tag,idle):
	var path = "res://source/raw/brake_%s.png" % tag
	if not FileAccess.file_exists(path): return false
	var cells = slice_grid(path)
	if cells.size() != 6: return false
	var scale = float(idle.get_used_rect().size.y) / cells[5].get_height()
	var strip = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var preview = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	preview.fill(Color("22344b"))
	preview.fill_rect(Rect2i(0,PIVOT.y,SIZE.x*6,1),Color("8cb1ac"))
	for i in 6:
		var frame = register(cells[i],scale,1.0) if i < 5 else idle
		if not frame:
			printerr("Invalid placement ",i+1)
			return false
		if tag=="a" and i==2:
			# The source has a short ground shadow on the lifted heel.
			frame.fill_rect(Rect2i(132,258,10,3),Color.TRANSPARENT)
			frame.fill_rect(Rect2i(170,258,10,3),Color.TRANSPARENT)
		var offset = OFFSETS[tag][i]
		var box = frame.get_used_rect()
		if box.position.x+offset<=0 or box.end.x+offset>=SIZE.x or box.end.y!=PIVOT.y: return false
		var shoes = frame.get_region(Rect2i(0,PIVOT.y-10,SIZE.x,10)).get_used_rect()
		print(tag,i+1," height ",box.size.y," soles ",shoes.position.x+offset-PIVOT.x," / ",shoes.end.x+offset-PIVOT.x)
		var dst = Vector2i(SIZE.x*i+offset,0)
		strip.blit_rect(frame,SLOT,dst)
		preview.fill_rect(Rect2i(SIZE.x*i+PIVOT.x,0,1,SIZE.y),Color("455569"))
		preview.blend_rect(frame,SLOT,dst)
	preview.save_png("res://.local/brake_%s.png" % tag)
	return strip.save_png("res://art/brake_%s.png" % tag)==OK
