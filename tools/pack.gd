extends SceneTree
# Offline sheet importer for green-screen sprite grids. All coordinates use the foot line.
const SIZE=Vector2i(384,288)
const PIVOT=Vector2i(192,264)
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var overview=Image.create(384*4,288*8,false,Image.FORMAT_RGBA8)
	overview.fill(Color("22344b"))
	var start=0
	for n in [4,6,8,12]:
		var im=Image.load_from_file("res://source/raw/%02d.png"%n)
		if not im:
			quit(1)
			return
		im.convert(Image.FORMAT_RGBA8)
		var w=im.get_width()
		var h=im.get_height()
		var cols=mini(n/2,4)
		var rows=n/cols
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
		var ys=gaps(used,rows)
		if ys.is_empty():
			printerr("No row gap in ",n)
			quit(1)
			return
		var strip=Image.create(n*SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		var scale=0.0
		for r in rows:
			var ux=PackedByteArray()
			ux.resize(w)
			for x in w:
				for y in range(ys[r],ys[r+1]):
					if im.get_pixel(x,y).a>0.4:
						ux[x]=1
						break
			var xs=gaps(ux,cols)
			if xs.is_empty():
				printerr("No column gap ",n," row ",r)
				quit(1)
				return
			for j in cols:
				var k=r*cols+j
				var cell=im.get_region(Rect2i(xs[j],ys[r],xs[j+1]-xs[j],ys[r+1]-ys[r]))
				var rect=cell.get_used_rect()
				if rect.size.y<h/rows*0.5:
					printerr("incomplete frame")
					quit(1)
					return
				if not k: scale=224.0/rect.size.y
				var feet=cell.get_region(Rect2i(0,rect.end.y-roundi(13/scale),cell.get_width(),roundi(13/scale))).get_used_rect()
				var x0=feet.get_center().x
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
				var pos=PIVOT+Vector2i(roundi((rect.position.x-x0)*scale),-cut.get_height())
				print(n," / ",k+1," left ",pos.x," right ",pos.x+cut.get_width()," height ",cut.get_height()," feet ",roundi(feet.size.x*scale))
				if pos.x<0 or pos.x+cut.get_width()>=SIZE.x or pos.y<0:
					printerr("canvas overflow")
					quit(1)
					return
				strip.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos+Vector2i(SIZE.x*k,0))
				var idx=start+k
				overview.blend_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),pos+Vector2i(SIZE.x*(idx%4),SIZE.y*(idx/4)))
		start+=n
		if strip.save_png("res://art/heavy_%02d.png"%n)!=OK:
			quit(1)
			return
	overview.resize(1024,1536,Image.INTERPOLATE_BILINEAR)
	overview.save_png("res://.local/contact.png")
	quit()

func gaps(used:PackedByteArray,n:int)->Array:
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
