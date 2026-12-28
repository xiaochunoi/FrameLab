extends "res://tools/pack_dash.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_retreat.gd [-- a b c d]
# Keep the pelvis in a common local frame while the arena moves the character.
# Only the hop lifts the contact line. The two end poses match the guard exactly.
const HOP = [0,0,10,20,0,0]
const ALIGN_X = {
	"a": [0,-10,-19,3,-23,0],
	"b": [0,-8,-15,-17,-25,0],
	"c": [0,-14,-21,-19,-20,0],
	"d": [0,-20,-16,-8,-23,0]
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var idle = Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(CELL)
	var selected = OS.get_cmdline_user_args()
	var ok = true
	for tag in "abcd":
		if not selected.is_empty() and tag not in selected: continue
		if not pack_retreat(tag,idle):
			printerr("Check retreat_",tag)
			ok = false
	quit(0 if ok else 1)

func pack_retreat(tag,idle):
	var id = "retreat_"+tag
	var tiles = extract(id)
	if tiles.size()!=6: return false
	var scale = float(idle.get_used_rect().size.y*2)/(tiles[0].get_height()+tiles[5].get_height())
	var strip = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var view = Image.create(SIZE.x*3,SIZE.y*2,false,Image.FORMAT_RGBA8)
	view.fill(Color("22344b"))
	for i in 6:
		var frame = idle
		var lift = HOP[i] if tag=="c" else 0
		if i>0 and i<5:
			var sprite = normalize(tiles[i],scale)
			var at = PIVOT - Vector2i(sprite.get_width()/2,sprite.get_height()+lift)
			at.x += ALIGN_X[tag][i]
			if at.y<=0 or at.x<=0 or at.x+sprite.get_width()>=SIZE.x: return false
			frame = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
			frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),at)
		var box = frame.get_used_rect()
		if box.end.y!=PIVOT.y-lift or box.size.y<100: return false
		var feet = frame.get_region(Rect2i(0,box.end.y-10,SIZE.x,10)).get_used_rect()
		print(id,i+1," height ",box.size.y," lift ",lift," shoe edges ",feet.position.x-PIVOT.x," / ",feet.end.x-PIVOT.x)
		strip.blit_rect(frame,CELL,Vector2i(SIZE.x*i,0))
		var origin = Vector2i(SIZE.x*(i%3),SIZE.y*(i/3))
		view.fill_rect(Rect2i(origin+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("639ca1"))
		view.fill_rect(Rect2i(origin+Vector2i(PIVOT.x,0),Vector2i(1,SIZE.y)),Color("406070"))
		view.blend_rect(frame,CELL,origin)
	view.save_png("res://.local/"+id+".png")
	return strip.save_png("res://art/"+id+".png")==OK
