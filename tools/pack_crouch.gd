extends "res://tools/pack.gd"
# Godot --headless --path . --script res://tools/pack_crouch.gd [-- a b c d]
# Independent 3x2 reference edits. Keep the standing scale for the full action.
const CELL=Rect2i(Vector2i.ZERO,SIZE)
const RAW="res://source/raw/"
const QA="res://.local/crouch-"

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var ids=OS.get_cmdline_user_args()
	var ok=true
	for letter in "abcd":
		if ids.is_empty() or letter in ids:
			if not pack_pair(letter):
				printerr("Check crouch/rise pair ",letter)
				ok=false
	quit(0 if ok else 1)

func extract(id):
	if not FileAccess.file_exists(RAW+id+".png"): return []
	var src=Image.load_from_file(ProjectSettings.globalize_path(RAW+id+".png"))
	if src==null: return []
	src.convert(Image.FORMAT_RGBA8)
	var used=PackedByteArray()
	used.resize(src.get_height())
	for y in src.get_height():
		for x in src.get_width():
			var c=src.get_pixel(x,y)
			if c.a<0.4 or (c.g>0.21 and c.g>maxf(c.r,c.b)*1.21):
				src.set_pixel(x,y,Color.TRANSPARENT)
			else:
				c.g=minf(c.g,(c.r+c.b)*0.5+0.068)
				src.set_pixel(x,y,c)
				used[y]=1
	var cuts=gaps(used,2)
	if cuts.is_empty(): return []
	var cells=[]
	for row in 2:
		var solid=PackedByteArray()
		solid.resize(src.get_width())
		for x in src.get_width():
			for y in range(cuts[row],cuts[row+1]):
				if src.get_pixel(x,y).a>0.4:
					solid[x]=1
					break
		var xs=gaps(solid,3)
		if xs.is_empty(): return []
		for col in 3:
			var tile=src.get_region(Rect2i(xs[col],cuts[row],xs[col+1]-xs[col],cuts[row+1]-cuts[row]))
			var bounds=tile.get_used_rect()
			if bounds.size.y<src.get_height()*0.175: return []
			cells.append(tile.get_region(bounds))
	return cells

func layout(id):
	var cells=extract(id)
	if cells.is_empty(): return []
	var factor=224.0/cells[5 if id.begins_with("rise") else 0].get_height()
	var frames=[]
	for i in 6:
		var sprite=cells[i]
		sprite.premultiply_alpha()
		sprite.resize(roundi(sprite.get_width()*factor),roundi(sprite.get_height()*factor),Image.INTERPOLATE_LANCZOS)
		for y in sprite.get_height():
			for x in sprite.get_width():
				var c=sprite.get_pixel(x,y)
				if c.a<0.42: c=Color.TRANSPARENT
				else:
					c/=c.a
					c.a=1.0
				sprite.set_pixel(x,y,c)
		sprite=sprite.get_region(sprite.get_used_rect())
		var feet=sprite.get_region(Rect2i(0,sprite.get_height()-13,sprite.get_width(),13)).get_used_rect()
		var pos=PIVOT-Vector2i(feet.get_center().x,sprite.get_height())
		print(id,i," H ",sprite.get_height()," feet ",feet.size.x," X ",pos.x)
		if pos.x<=0 or pos.y<=0 or pos.x+sprite.get_width()>=SIZE.x: return []
		var frame=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),pos)
		frames.append(frame)
	return frames

# Read the longest contiguous run in each half so a low skirt or hair tip
# cannot push the anchor away from the shoe.
func soles(frame):
	var result=Vector2i.ZERO
	for side in 2:
		var longest=0
		for y in range(256,263):
			var width=0
			for x in range(192*side,192*(side+1)):
				width=width+1 if frame.get_pixel(x,y).a>0.4 else 0
				if width>longest:
					longest=width
					result[side]=x+1-width/2
	return result

func align(frame,base):
	var source=soles(frame)
	var target=soles(base)
	var result=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	const CUFF=256
	const SHIN=213
	var offset=roundi((target.x-source.x+target.y-source.y)*0.5)
	result.blit_rect(frame,Rect2i(0,0,SIZE.x,SHIN),Vector2i(offset,0))
	for y in range(SHIN,PIVOT.y):
		var weight=smoothstep(SHIN,CUFF,y)
		for x in range(24,SIZE.x-24):
			var balance=smoothstep(target.x+15,target.y-15,x)
			var correction=lerpf(target.x-source.x,target.y-source.y,balance)
			var orig=x-roundi(lerpf(offset,correction,weight))
			result.set_pixel(x,y,frame.get_pixel(orig,y))
	# A deep squat can drop the middle of the skirt below the cuffs.
	# Preserve the cloth while pinning only the two sole patches.
	for x in [target.x,target.y]:
		result.blit_rect(base,Rect2i(x-19,CUFF,39,SIZE.y-CUFF),Vector2i(x-19,CUFF))
	return result

func pack_pair(letter):
	var down=layout("crouch_"+letter)
	var up=layout("rise_"+letter)
	if down.is_empty() or up.is_empty(): return false
	var base=Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(CELL)
	for k in 6:
		down[k]=align(down[k],base)
		up[k]=align(up[k],base)
	# Match contact poses and pick the independently painted recovery poses
	# in order of extension. B and C need a bridge out of the deepest bend.
	match letter:
		"a": up=[down[5],up[0],up[1],up[3],up[4],base]
		"b": up=[down[5],down[4],up[0],up[1],up[2],base]
		"c": up=[down[5],down[4],up[1],up[2],up[3],base]
		"d": up=[down[5],up[0],up[1],up[2],up[3],base]
	down[0]=base
	var preview=Image.create(6*300,2*260,false,Image.FORMAT_RGBA8)
	preview.fill(Color("22344b"))
	for row in 2:
		var frames=down if row==0 else up
		var name=("crouch_" if row==0 else "rise_")+letter
		var strip=Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
		for i in 6:
			var frame=frames[i]
			var box=frame.get_used_rect()
			if box.end.y!=PIVOT.y or box.position.x<=0 or box.end.x>=SIZE.x: return false
			if i>0:
				var delta=box.size.y-frames[i-1].get_used_rect().size.y
				if (row==0 and delta>0) or (row==1 and delta<0) or abs(delta)>26: return false
			strip.blit_rect(frame,CELL,Vector2i(i*SIZE.x,0))
			preview.blend_rect(frame,Rect2i(42,20,300,260),Vector2i(i*300,row*260))
		if strip.save_png("res://art/"+name+".png")!=OK: return false
	return preview.save_png(QA+letter+".png")==OK
