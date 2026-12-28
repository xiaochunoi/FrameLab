extends "res://tools/pack_dash.gd"
# Godot --headless --path . --script res://tools/pack_tech.gd [-- jab straight ...]
# Only named sheets are rebuilt. Without arguments import missing sheets.
const TWEAK={}
const SCALE_FIX={}
const ORDER={}

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		for name in DirAccess.get_files_at(RAW):
			if name.begins_with("act_") and name.ends_with(".png") and not FileAccess.file_exists("res://art/"+name):
				args.append(name.get_basename().trim_prefix("act_"))
	var success=true
	for id in args:
		if not build(id):
			printerr("FAIL ",id)
			success=false
	quit(0 if success else 1)

# Wide arms, tails and kicking feet exaggerate the silhouette. Locate the
# central mass at waist level, leaving clearance for the reach on either side.
func center(im):
	var w=im.get_width()
	var h=im.get_height()
	var mass=[]
	for y in range(int(h*0.48),int(h*0.82),3):
		for x in range(0,w,2):
			if im.get_pixel(x,y).a>0.5: mass.append(x)
	if mass.is_empty(): return w/2
	mass.sort()
	var at=mass[mass.size()/2]
	var foot=im.get_region(Rect2i(0,h-10,w,10)).get_used_rect()
	return roundi(lerpf(at,clampi(foot.get_center().x,at-29,at+29),0.52))

func build(id):
	var cells=extract("act_"+id)
	if cells.size()!=6: return false
	var scale=224.0/cells[0].get_height()*SCALE_FIX.get(id,1.0)
	for im in cells: scale=minf(scale,minf(366.0/im.get_width(),258.0/im.get_height()))
	var strip=Image.create(2304,288,false,Image.FORMAT_RGBA8)
	var widths=[]
	for i in 6:
		var raw=cells[ORDER.get(id,[0,1,2,3,4,5])[i]].duplicate()
		var sprite=normalize(raw,scale)
		var dx=TWEAK.get(id,[0,0,0,0,0,0])[i]
		var x=clampi(192-center(sprite)+dx,4,380-sprite.get_width())
		var pos=Vector2i(x,264-sprite.get_height())
		if pos.y<2 or sprite.get_height()<70: return false
		strip.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(i*384,0)+pos)
		widths.append(x+sprite.get_width()-192)
	print(id," extent ",widths)
	return strip.save_png("res://art/act_"+id+".png")==OK
