extends "res://tools/pack_walk.gd"
# godot --headless --path . --script res://tools/pack_run.gd [-- a b c d]
# Original 4x2 run edits of source/reference.png, in source/raw/run_*.png.
# Attach the camera to the runner's body, not the trailing hair or swinging shoe.
const HEAD_X=[8,23,22,18]
const CONTACT_HEIGHT=[222,214,204,218]
const FLIGHT=[7,10,5,14]
# Some source landings touch down on the trailing toe instead
# of the leading heel. Correct just the leg below the skirt on those poses.
const HEEL={"a0":[11,15],"c0":[4,11],"c4":[3,12]}
# Registration in source pixels after scaling. Roll through the foot from
# heel to toe with the body passing the support foot around the second pose.
const STEP=[
	[0,16,-3,0,-6,16,-4,0],
	[-8,19,-5,0,-8,6,-18,0],
	[-3,19,-13,0,-7,15,-13,0],
	[-3,1,-2,0,3,16,-17,0]
]

func heel_contact(cut,anchor,adjust):
	var size=cut.get_size()
	var corrected=Image.create(size.x,size.y+adjust[0],false,Image.FORMAT_RGBA8)
	for x in size.x:
		var delta=roundi(adjust[0]*smoothstep(5,21,x-anchor)-adjust[1]*smoothstep(16,47,anchor-x))
		var join=size.y-49
		corrected.blit_rect(cut,Rect2i(x,0,1,join),Vector2i(x,0))
		for y in range(join,size.y+delta):
			var source_y=y-roundi(delta*smoothstep(join,join+25,y))
			corrected.set_pixel(x,y,cut.get_pixel(x,source_y))
	return corrected.get_region(corrected.get_used_rect())

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var preview=Image.create(8*SIZE.x,4*SIZE.y,false,Image.FORMAT_RGBA8)
	preview.fill(Color("23354c"))
	var args=OS.get_cmdline_user_args()
	var ok=true
	for i in 4:
		var letter="abcd"[i]
		if not args.is_empty() and letter not in args: continue
		if not pack_run(i,preview):
			printerr("Cannot pack run_",letter)
			ok=false
	preview.resize(1536,576,Image.INTERPOLATE_BILINEAR)
	preview.save_png("res://.local/run_check.png")
	quit(0 if ok else 1)

func slice_run(path):
	if not FileAccess.file_exists(path): return []
	var source=Image.load_from_file(path)
	if not source: return []
	source.convert(Image.FORMAT_RGBA8)
	var rows=PackedByteArray()
	rows.resize(source.get_height())
	for y in source.get_height():
		for x in source.get_width():
			var c=source.get_pixel(x,y)
			if c.a<0.4 or (c.g>0.21 and c.g>maxf(c.r,c.b)*1.21):
				source.set_pixel(x,y,Color.TRANSPARENT)
			else:
				rows[y]=1
				c.g=minf(c.g,(c.r+c.b)*0.5+0.068)
				source.set_pixel(x,y,c)
	var ys=split(rows,2)
	if ys.is_empty(): return []
	var cells=[]
	for r in 2:
		var occupancy=PackedByteArray()
		occupancy.resize(source.get_width())
		for x in source.get_width():
			for y in range(ys[r],ys[r+1]):
				if source.get_pixel(x,y).a>0.4:
					occupancy[x]=1
					break
		var xs=split(occupancy,4)
		if xs.is_empty(): return []
		for j in 4:
			var cell=source.get_region(Rect2i(xs[j],ys[r],xs[j+1]-xs[j],ys[r+1]-ys[r]))
			var bounds=cell.get_used_rect()
			if bounds.size.y<source.get_height()*0.18: return []
			cells.append(cell.get_region(bounds))
	return cells

func pack_run(lane,preview):
	var file="run_"+ "abcd"[lane]+".png"
	var cells=slice_run("res://source/raw/"+file)
	if cells.size()!=8: return false
	var ratio=2.0*CONTACT_HEIGHT[lane]/(cells[0].get_height()+cells[4].get_height())
	var strip=Image.create(SIZE.x*8,SIZE.y,false,Image.FORMAT_RGBA8)
	var soles=[]
	for k in 8:
		var cut=cells[k]
		cut.premultiply_alpha()
		cut.resize(roundi(cut.get_width()*ratio),roundi(cut.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
		for y in cut.get_height():
			for x in cut.get_width():
				var c=cut.get_pixel(x,y)
				if c.a<0.42: c=Color.TRANSPARENT
				else:
					c/=c.a
					c.a=1.0
				cut.set_pixel(x,y,c)
		cut=cut.get_region(cut.get_used_rect())
		var head=headband(cut)
		var key="abcd"[lane]+str(k)
		if key in HEEL: cut=heel_contact(cut,head-HEAD_X[lane],HEEL[key])
		# Soles tuck up by different amounts in flight. Keep the head's apex
		# consistent for both half-strides instead of locking shoes to the track.
		var lift=maxi(0,CONTACT_HEIGHT[lane]+FLIGHT[lane]-cut.get_height()) if k%4==3 else 0
		var shift=STEP[lane][k]
		var pos=PIVOT+Vector2i(HEAD_X[lane]-head+roundi(shift*0.4),-cut.get_height()-lift)
		if head<0 or pos.x<=abs(shift) or pos.y<=0 or pos.x+cut.get_width()+abs(shift)>=SIZE.x:
			printerr("Unsafe crop ",file," ",k," ",pos," ",cut.get_size())
			return false
		var offset=Vector2i(SIZE.x*k,0)
		var remaining=shift-roundi(shift*0.4)
		var leg_start=cut.get_height()-48
		strip.blit_rect(cut,Rect2i(0,0,cut.get_width(),leg_start),pos+offset)
		for y in range(leg_start,cut.get_height()):
			var dx=roundi(remaining*smoothstep(leg_start,leg_start+34,y))
			strip.blit_rect(cut,Rect2i(0,y,cut.get_width(),1),pos+offset+Vector2i(dx,y))
		var ground=cut.get_region(Rect2i(0,cut.get_height()-6,cut.get_width(),6)).get_used_rect()
		soles.append([pos.x+remaining+ground.get_center().x-PIVOT.x,pos.y,lift])
		preview.fill_rect(Rect2i(offset.x,SIZE.y*lane+PIVOT.y,SIZE.x,2),Color("6484a3"))
		preview.fill_rect(Rect2i(offset.x+PIVOT.x,SIZE.y*lane+8,2,SIZE.y-16),Color("415977"))
		preview.blend_rect(strip,Rect2i(offset,SIZE),offset+Vector2i(0,lane*SIZE.y))
	print(file," [shoe x, crown y, clearance] ",soles)
	return strip.save_png("res://art/"+file)==OK
