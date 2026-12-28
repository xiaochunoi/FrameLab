extends "res://tools/pack_dash.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_jump_up.gd [-- a b c d]
# Inherit the green-screen slicer and opaque pixel-art downsampling. Translation
# is applied by the jump controller, so the lower edge stays on the foot line.
const HIP_X = {
	"a":[-12,-20,-24,-26,-23,-23],
	"b":[-16,-20,-25,-26,-26,-26],
	"c":[-17,-21,-24,-19,-18,-20],
	"d":[-17,-18,-24,-27,-23,-22]
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var selected=OS.get_cmdline_user_args()
	var ok=true
	for tag in "abcd":
		if not selected.is_empty() and tag not in selected: continue
		if not pack_jump_up(tag):
			printerr("Check jump_up_",tag)
			ok=false
	quit(0 if ok else 1)

func pack_jump_up(tag):
	var id="jump_up_"+tag
	var tiles=extract(id)
	if tiles.size()!=6: return false
	# A single scale per sequence retains knee compression and leg extension.
	# C and D already have a lifted knee at push-off.
	var mean_height={"a":233.0,"b":233.0,"c":224.0,"d":217.0}
	var scale=mean_height[tag]*2/(tiles[1].get_height()+tiles[2].get_height())
	var strip=Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var view=Image.create(SIZE.x*3,SIZE.y*2,false,Image.FORMAT_RGBA8)
	view.fill(Color("22344b"))
	for i in 6:
		var frame=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var sprite=normalize(tiles[i],scale)
		var at=PIVOT-Vector2i(sprite.get_width()/2,sprite.get_height())
		at.x+=HIP_X[tag][i]
		if at.y<=0 or at.x<=0 or at.x+sprite.get_width()>=SIZE.x:
			printerr(id," #",i+1," out of bounds ",at," ",sprite.get_size())
			return false
		frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),at)
		var box=frame.get_used_rect()
		if box.end.y!=PIVOT.y or box.size.y<100: return false
		var shoe=frame.get_region(Rect2i(0,box.end.y-9,SIZE.x,9)).get_used_rect()
		print(id," #",i+1," size ",box.size," shoe x ",shoe.position.x,"..",shoe.end.x)
		strip.blit_rect(frame,CELL,Vector2i(SIZE.x*i,0))
		var origin=Vector2i(SIZE.x*(i%3),SIZE.y*(i/3))
		view.fill_rect(Rect2i(origin+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("639ca1"))
		view.fill_rect(Rect2i(origin+Vector2i(PIVOT.x,0),Vector2i(1,SIZE.y)),Color("628697"))
		view.blend_rect(frame,CELL,origin)
	view.save_png("res://.local/"+id+".png")
	return strip.save_png("res://art/"+id+".png")==OK
