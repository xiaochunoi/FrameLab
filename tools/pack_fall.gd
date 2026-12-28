extends "res://tools/pack_dash.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_fall.gd [-- a b c d]
# Register on the pelvis rather than the sweeping hair. Air height is applied
# by the arena, so all poses retain the same shoe anchor as the ascent.
const HIP_X={
	"a":[-21,-18,-17,-21,-18,-22],
	"b":[-18,-21,-23,-23,-22,-23],
	"c":[-17,-21,-20,-18,-20,-21],
	"d":[-20,-19,-26,-25,-21,-21]
}
# Reference scale varies across sources. B ends with both knees already bent.
const END_HEIGHT={"a":225.0,"b":211.0,"c":228.0,"d":229.0}

func _initialize():
	var selected=OS.get_cmdline_user_args()
	var ok=true
	for tag in "abcd":
		if not selected.is_empty() and tag not in selected: continue
		if not pack_fall(tag):
			printerr("Could not pack fall_",tag)
			ok=false
	quit(0 if ok else 1)

func pack_fall(tag):
	var id="fall_"+tag
	var tiles=extract(id)
	if tiles.size()!=6: return false
	var scale=END_HEIGHT[tag]/tiles[5].get_height()
	var strip=Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	for i in 6:
		var sprite=normalize(tiles[i],scale)
		var pos=PIVOT-Vector2i(sprite.get_width()/2,sprite.get_height())
		pos.x+=HIP_X[tag][i]
		if pos.y<=0 or pos.x<=0 or pos.x+sprite.get_width()>=SIZE.x:
			printerr(id," #",i+1," exceeds cell ",pos," ",sprite.get_size())
			return false
		strip.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),pos+Vector2i(i*SIZE.x,0))
		var box=strip.get_region(Rect2i(i*SIZE.x,0,SIZE.x,SIZE.y)).get_used_rect()
		if box.end.y!=PIVOT.y or box.size.y<100: return false
		print(id," #",i+1," ",box)
	return strip.save_png("res://art/"+id+".png")==OK
