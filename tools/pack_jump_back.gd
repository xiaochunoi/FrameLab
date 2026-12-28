extends "res://tools/pack_dash.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_jump_back.gd [-- a b c d]
# The engine owns the jump arc. Keep every sole at the ground pivot even at apex.
# Waist corrections are measured from each cutout's centre, independent of hair
# and tail motion. Scale against extension to preserve knee compression.
const HIP_X = {
	"a": [-19,-22,-26,-28,-29,-26],
	"b": [-20,-22,-23,-32,-36,-34],
	"c": [-20,-20,-22,-21,-30,-29],
	"d": [-19,-26,-29,-30,-29,-27]
}
# Hold a constant apparent head size when the crouch fills more of a raw tile.
const SCALE_ADJ = {
	"a": [0.91,0.97,0.98,0.98,0.98,0.98],
	"b": [0.94,0.97,0.98,0.98,0.98,0.98],
	"c": [0.89,0.96,0.96,0.96,0.94,0.96],
	"d": [0.91,0.97,0.97,0.96,0.98,0.95]
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var idle = Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(CELL)
	var selected = OS.get_cmdline_user_args()
	var ok = true
	for tag in "abcd":
		if not selected.is_empty() and tag not in selected: continue
		if not pack_back(tag,idle):
			printerr("Check jump_back_",tag)
			ok = false
	quit(0 if ok else 1)

func pack_back(tag,idle):
	var id = "jump_back_"+tag
	var tiles = extract(id)
	if tiles.size()!=6: return false
	var scale = float(idle.get_used_rect().size.y+10)/maxi(tiles[1].get_height(),tiles[2].get_height())
	# In C the tucked legs were drawn before the extended passing pose.
	if tag=="c":
		var tucked = tiles[2]
		tiles[2] = tiles[3]
		tiles[3] = tucked
	var strip = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var view = Image.create(SIZE.x*3,SIZE.y*2,false,Image.FORMAT_RGBA8)
	view.fill(Color("22344b"))
	for i in 6:
		var sprite = normalize(tiles[i],scale*SCALE_ADJ[tag][i])
		var at = PIVOT-Vector2i(sprite.get_width()/2,sprite.get_height())
		at.x += HIP_X[tag][i]
		if at.y<=0 or at.x<=0 or at.x+sprite.get_width()>=SIZE.x:
			printerr(id," frame ",i+1," at ",at," size ",sprite.get_size())
			return false
		var frame = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),at)
		var box = frame.get_used_rect()
		if box.end.y!=PIVOT.y or box.size.y<100: return false
		var feet = frame.get_region(Rect2i(0,PIVOT.y-10,SIZE.x,10)).get_used_rect()
		print(id," #",i+1," size ",box.size," shoe x ",feet.position.x-PIVOT.x," / ",feet.end.x-PIVOT.x)
		strip.blit_rect(frame,CELL,Vector2i(SIZE.x*i,0))
		var origin = Vector2i(SIZE.x*(i%3),SIZE.y*(i/3))
		view.fill_rect(Rect2i(origin+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("639ca1"))
		view.blend_rect(frame,CELL,origin)
		view.fill_rect(Rect2i(origin+Vector2i(PIVOT.x,30),Vector2i(1,234)),Color("639ca1"))
	view.save_png("res://.local/"+id+".png")
	return strip.save_png("res://art/"+id+".png")==OK
