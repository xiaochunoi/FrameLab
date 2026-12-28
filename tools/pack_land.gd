extends "res://tools/pack_dash.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_land.gd [-- a b c d]
# Reuse the 3 x 2 chroma-key extractor. Each row has one standing scale so
# knee compression and recovery remain visible. The last drawing returns to guard.
const ADJUST = {
	"a":[3,0,0,0,0],
	"b":[0,0,0,0,0],
	"c":[0,0,0,0,0],
	"d":[-9,-2,0,-3,-10]
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var idle=Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(CELL)
	var selected=OS.get_cmdline_user_args()
	var ok=true
	for tag in "abcd":
		if not selected.is_empty() and not tag in selected: continue
		if not pack_landing(tag,idle):
			printerr("Check land_",tag)
			ok=false
	quit(0 if ok else 1)

func pack_landing(tag,idle):
	var id="land_"+tag
	var tiles=extract(id)
	if tiles.size()!=6: return false
	var scale=float(idle.get_used_rect().size.y)/tiles[5].get_height()
	var strip=Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var view=Image.create(SIZE.x*3,SIZE.y*2,false,Image.FORMAT_RGBA8)
	var planted=idle
	view.fill(Color("22344b"))
	for i in 6:
		var frame=idle
		if i<5:
			var sprite=normalize(tiles[i],scale)
			var bottom=sprite.get_region(Rect2i(0,sprite.get_height()-12,sprite.get_width(),12)).get_used_rect()
			var pos=PIVOT-Vector2i(bottom.get_center().x,sprite.get_height())
			pos.x+=ADJUST[tag][i]
			if pos.x<=0 or pos.y<=0 or pos.x+sprite.get_width()>=SIZE.x:
				printerr(id," #",i+1," outside cell ",pos," ",sprite.get_size())
				return false
			frame=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
			frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),pos)
			# The two-foot landing holds the guard stance. A deep landing
			# plants the second shoe in frame two and opens up on recovery.
			if tag=="b": frame=align(frame,idle)
			if tag=="c":
				if i==1: planted=frame
				if i in [2,3]: frame=align(frame,planted)
				if i==4: frame=align(frame,idle)
		var box=frame.get_used_rect()
		if box.end.y!=PIVOT.y or box.size.y<90: return false
		print(id," #",i+1," rect ",box," soles ",soles(frame)-Vector2i(PIVOT.x,PIVOT.x))
		strip.blit_rect(frame,CELL,Vector2i(SIZE.x*i,0))
		var origin=Vector2i(SIZE.x*(i%3),SIZE.y*(i/3))
		view.fill_rect(Rect2i(origin+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("639ca1"))
		view.fill_rect(Rect2i(origin+Vector2i(PIVOT.x,0),Vector2i(1,SIZE.y)),Color("406070"))
		view.blend_rect(frame,CELL,origin)
	view.save_png("res://.local/"+id+".png")
	return strip.save_png("res://art/"+id+".png")==OK
