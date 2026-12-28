extends SceneTree
# Green screen importer. Each row may drift relative to the nominal grid.
const SIZE=Vector2i(384,288)
const PIVOT=Vector2i(192,264)
const SHIFT=[
	[0,0,0,0,0,0,0,0],
	[0,0,1,1,2,2,0,0],
	[0,0,1,1,-3,-2,0,0],
	[0,9,-15,10,18,14,0,0],
]
var idle="--idle" in OS.get_cmdline_user_args()
var columns=3 if idle else 4
var prefix="idle_" if idle else "force_"

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var summary=Image.create(2*columns*300,4*260,false,Image.FORMAT_RGBA8)
	summary.fill(Color("22344b"))
	var ok=true
	for i in 4:
		if not build(i,summary): ok=false
	summary.save_png("res://.local/"+prefix+"check.png")
	quit(0 if ok else 1)

func split(used,n):
	var points=[0]
	for i in range(1,n):
		var ideal=roundi(float(i)*used.size()/n)
		var best=-1
		for off in range(used.size()/n/3):
			for x in [ideal+off,ideal-off]:
				if not used[x] and not used[x-1]:
					best=x
					break
			if best!=-1: break
		if best==-1: return []
		points.append(best)
	points.append(used.size())
	return points

func build(index,summary):
	var id=prefix+"abcd"[index]+".png"
	var src="res://source/raw/"+id
	if not FileAccess.file_exists(src):
		print("Missing source: ",id)
		return false
	var im=Image.load_from_file(src)
	im.convert(Image.FORMAT_RGBA8)
	var w=im.get_width()
	var h=im.get_height()
	var used=PackedByteArray()
	used.resize(h)
	for y in h:
		for x in w:
			var c=im.get_pixel(x,y)
			if c.a<0.4 or (c.g>0.21 and c.g>maxf(c.r,c.b)*1.21):
				im.set_pixel(x,y,Color.TRANSPARENT)
			else:
				used[y]=1
				c.g=minf(c.g,(c.r+c.b)*0.5+0.068)
				im.set_pixel(x,y,c)
	var ys=split(used,2)
	if ys.is_empty():
		printerr("No row gap: ",id)
		return false
	var strip=Image.create(2*columns*SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var scale=0.0
	var base=null
	for r in 2:
		var ux=PackedByteArray()
		ux.resize(w)
		for x in w:
			for y in range(ys[r],ys[r+1]):
				if im.get_pixel(x,y).a>0.4:
					ux[x]=1
					break
		var xs=split(ux,columns)
		if xs.is_empty():
			printerr("No column gap: ",id," row ",r)
			return false
		for j in columns:
			var k=r*columns+j
			var cell=im.get_region(Rect2i(xs[j],ys[r],xs[j+1]-xs[j],ys[r+1]-ys[r]))
			var rect=cell.get_used_rect()
			if rect.size.y<h*0.20: return false
			if not k: scale=224.0/rect.size.y
			var feet=cell.get_region(Rect2i(0,rect.end.y-roundi(13/scale),cell.get_width(),roundi(13/scale))).get_used_rect()
			var cut=cell.get_region(rect)
			cut.premultiply_alpha()
			cut.resize(roundi(scale*rect.size.x),roundi(scale*rect.size.y),Image.INTERPOLATE_LANCZOS)
			for y in cut.get_height():
				for x in cut.get_width():
					var c=cut.get_pixel(x,y)
					if c.a<0.42:
						c=Color.TRANSPARENT
					else:
						c/=c.a
						c.a=1.0
					cut.set_pixel(x,y,c)
			var pos=PIVOT+Vector2i(roundi((rect.position.x-feet.get_center().x)*scale)+(0 if idle else SHIFT[index][k]),-cut.get_height())
			print(id," ",k," X ",pos.x,"-",pos.x+cut.get_width()," H ",cut.get_height()," Feet ",roundi(feet.size.x*scale))
			if pos.x<0 or pos.x+cut.get_width()>=SIZE.x or pos.y<0:
				printerr("Frame overflow")
				return false
			if idle:
				var frame=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
				frame.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos)
				if k==0: base=frame
				if index==0: frame=base
				elif k>0: frame=plant_feet(frame,base,index,k)
				cut=frame
				pos=Vector2i.ZERO
			strip.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos+Vector2i(SIZE.x*k,0))
			if idle:
				summary.blend_rect(cut,Rect2i(42,18,300,260),Vector2i(300*k,260*index))
			else:
				summary.blend_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos+Vector2i(300*k-42,260*index-18))
	return strip.save_png("res://art/"+id)==OK

# Feet are immobile throughout a defensive idle. Register each painted
# upper pose as one unit. Re-angle the two short exposed shins separately
# between the stocking tops and the original fixed cuffs.
func ankle(im,left,y):
	var row=im.get_region(Rect2i(left,y,192,1)).get_used_rect()
	return row.get_center().x

func plant_feet(frame,base,index,k):
	var travel=[0,7,11,0,-7,-11][k] if index>=2 else 0
	var correction=[[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,-2,3],[0,0,-2,0,1,-1]]
	var dx=travel+correction[index][k]
	var result=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	const KNEE=227
	const CUFF=244
	result.blit_rect(frame,Rect2i(0,0,SIZE.x,KNEE),Vector2i(dx,0))
	for left in [0,192]:
		var lock=ankle(base,left,CUFF)-ankle(frame,left,CUFF)
		for y in range(KNEE,CUFF):
			var x=roundi(lerpf(dx,lock,float(y-KNEE)/(CUFF-KNEE)))
			result.blit_rect(frame,Rect2i(left,y,192,1),Vector2i(left+x,y))
	result.blit_rect(base,Rect2i(0,CUFF,SIZE.x,SIZE.y-CUFF),Vector2i(0,CUFF))
	return result
