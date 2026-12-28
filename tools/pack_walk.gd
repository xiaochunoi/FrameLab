extends "res://tools/pack_force.gd"
# A uses the supplied transparent WebP. B–D use green sheets. Keep the legs intact (idle's
# two-shoe registration would erase the swing leg). Per-pose ground
# contact measurements are relative to the common 192,264 pivot.
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var summary=Image.create(8*254,8*244,false,Image.FORMAT_RGBA8)
	summary.fill(Color("22344b"))
	var ok=true
	for d in 2:
		for j in 4:
			var id=["forward_","backward_"][d]+"abcd"[j]
			if not OS.get_cmdline_user_args().is_empty() and id not in OS.get_cmdline_user_args(): continue
			if not pack(id,4*d+j,summary): ok=false
	summary.save_png("res://.local/walk_check.png")
	quit(0 if ok else 1)

func headband(cut):
	# The white headband is well-separated from the fists, shoes and hair.
	var sum=0
	var count=0
	for y in range(12,62):
		for x in cut.get_width():
			var c=cut.get_pixel(x,y)
			if c.a>0.5 and c.r>0.78 and c.g>0.73 and c.b>0.83:
				sum+=x
				count+=1
	if count<24: return -1
	return roundi(float(sum)/count)

func pack(id,row,summary):
	var supplied=row%4==0
	var src="res://source/raw/"+id+(".webp" if supplied else ".png")
	if not FileAccess.file_exists(src):
		printerr("Missing ",src)
		return false
	var im=Image.load_from_file(src)
	if im==null or im.is_empty(): return false
	im.convert(Image.FORMAT_RGBA8)
	var w=im.get_width()
	var h=im.get_height()
	var used=PackedByteArray()
	used.resize(h)
	for y in h:
		for x in w:
			var c=im.get_pixel(x,y)
			if c.a<0.4 or (not supplied and c.g>0.21 and c.g>maxf(c.r,c.b)*1.21):
				im.set_pixel(x,y,Color.TRANSPARENT)
			else:
				used[y]=1
				if supplied: continue
				c.g=minf(c.g,(c.r+c.b)*0.5+0.068)
				im.set_pixel(x,y,c)
	var ys=split(used,2)
	if ys.is_empty():
		printerr("Missing row gap in ",id)
		return false
	var strip=Image.create(SIZE.x*8,SIZE.y,false,Image.FORMAT_RGBA8)
	var ratio=0.0
	var soles=[]
	for r in 2:
		var ux=PackedByteArray()
		ux.resize(w)
		for x in w:
			for y in range(ys[r],ys[r+1]):
				if im.get_pixel(x,y).a>0.4:
					ux[x]=1
					break
		var xs=split(ux,4)
		if xs.is_empty():
			printerr("Missing column gap in ",id," row ",r)
			return false
		for j in 4:
			var k=r*4+j
			var cell=im.get_region(Rect2i(xs[j],ys[r],xs[j+1]-xs[j],ys[r+1]-ys[r]))
			var rect=cell.get_used_rect()
			if rect.size.y<h*0.20: return false
			if not k: ratio=224.0/rect.size.y
			var cut=cell.get_region(rect)
			cut.premultiply_alpha()
			cut.resize(roundi(ratio*rect.size.x),roundi(ratio*rect.size.y),Image.INTERPOLATE_LANCZOS)
			for y in cut.get_height():
				for x in cut.get_width():
					var c=cut.get_pixel(x,y)
					if c.a<0.42:
						c=Color.TRANSPARENT
					else:
						c/=c.a
						c.a=1.0
					cut.set_pixel(x,y,c)
			cut=cut.get_region(cut.get_used_rect())
			var head=headband(cut)
			var pos=PIVOT+Vector2i(8-head,-cut.get_height())
			if head<0 or pos.x<=0 or pos.x+cut.get_width()>=SIZE.x or pos.y<=0:
				printerr("Invalid bounds in ",id," frame ",k+1)
				return false
			var frame=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
			frame.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos)
			if row%4==3: frame=follow_through(frame,k,row>=4)
			strip.blit_rect(frame,Rect2i(Vector2i.ZERO,SIZE),Vector2i(k*SIZE.x,0))
			var shoe=frame.get_region(Rect2i(0,257,SIZE.x,7)).get_used_rect()
			soles.append([shoe.position.x-192,shoe.end.x-192])
			summary.blend_rect(frame,Rect2i(60,28,254,244),Vector2i(k*254,row*244))
	print(id," sole extents ",soles)
	return strip.save_png("res://art/"+id+".png")==OK

# D only. The hair swings around the nape, with the fin lagging another
# beat. Keep the torso, dress and grounded legs out of both rotations.
# Work on whole pixels so the blue outline survives the extra posing.
func follow_through(frame,k,back):
	var hair=[0.0,-0.06,0.09,0.23,0.18,0.02,-0.10,-0.06][k]
	var fin=[0.0,0.08,0.01,-0.20,-0.25,-0.14,0.08,0.06][k]
	if back:
		hair=[0.0,0.08,-0.02,-0.09,0.05,0.16,0.12,0.03][k]
		fin=[0.0,-0.04,0.10,0.24,0.24,0.05,-0.15,-0.08][k]
	var result=frame.duplicate()
	var nape=Vector2(163,120)
	var joint=Vector2(129,170)
	for y in range(82,224):
		for x in range(60,163):
			var p=Vector2(x,y)
			var mask=smoothstep(82,113,y)*(1.0-smoothstep(186,224,y))*(1.0-smoothstep(116,163,x))
			p=nape+(p-nape).rotated(-hair*mask)
			var tip=(1.0-smoothstep(119,143,p.x))*(1.0-smoothstep(145,171,p.y))
			p=joint+(p-joint).rotated(-fin*mask*tip)
			result.set_pixel(x,y,frame.get_pixel(roundi(p.x),roundi(p.y)))
	return result
