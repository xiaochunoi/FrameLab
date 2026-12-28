extends SceneTree
# Rebuild the contact-corrected strips without touching the eight source drawings.
const Gait=preload("res://battle/footwork.gd")
const CLEAR=Color.TRANSPARENT
var idle
var shoes=[]

func _initialize():
	idle=Image.load_from_file("res://source/standing_reference.png")
	for i in 2:
		var x=112+i*80
		var shoe=idle.get_region(Rect2i(x,244,80,20))
		shoes.append(shoe.get_region(shoe.get_used_rect()))
	var preview=Image.create(8*248,8*242,false,Image.FORMAT_RGBA8)
	preview.fill(Color("27384b"))
	var missing=0
	for d in 2:
		for i in 4:
			var path=Gait.path(d,i)
			if not FileAccess.file_exists(path+".png"):
				missing+=1
				continue
			var raw=Image.load_from_file(path+".png")
			if i==0:
				# A keeps the artist's complete pose, including the stockings and shoes.
				for k in 8:
					preview.blend_rect(raw,Rect2i(384*k+56,30,248,242),Vector2i(248*k,4*d*242))
				continue
			var atlas=Image.create(8*384,4*288,false,Image.FORMAT_RGBA8)
			for k in 8:
				var layer=raw.get_region(Rect2i(k*384,0,384,288))
				var top=layer.get_used_rect().position.y
				trim(layer,d*4+i,k)
				for sub in 4:
					var t=k*4+sub
					var body=Vector2i(Gait.shift(d,i,t).round())+Vector2i(0,40-top)
					var cell=Image.create(384,288,false,Image.FORMAT_RGBA8)
					var shoes_at=Gait.feet(d,i,t)
					for side in [1,0]: leg(cell,side,shoes_at[side],Vector2i(Gait.shift(d,i,t).round()),i)
					cell.blend_rect(layer,Rect2i(0,0,384,288),body)
					atlas.blit_rect(cell,Rect2i(0,0,384,288),Vector2i(k*384,sub*288))
					if sub==0:
						preview.blend_rect(cell,Rect2i(56,30,248,242),Vector2i(248*k,242*(d*4+i)))
			if atlas.save_png(path+"_steps.png")!=OK: missing+=1
	preview.save_png("res://.local/footwork.png")
	preview.get_region(Rect2i(0,0,1984,968)).save_png("res://.local/forward-check.png")
	quit(int(missing>0))

func trim(im,row,k):
	# Follow the dark hem under the white pleats. The seam has a curvature
	# prior and a continuity cost so isolated bright stockings cannot leak in.
	var center=HEMS[row][k]
	var hem=177+center
	var costs=[]
	var route=[]
	for x in range(104,291):
		var guide=hem-roundi(maxf(absf(x-198)-5,0)*0.23)
		if x>201 and row in [1,2,3] and k in [1,2]: guide-=roundi(0.28*(x-201))
		if x<185 and row==3 and k>=5: guide-=roundi((185-x)*0.16)
		var prev=[]
		var cur=[]
		for y in range(180,236):
			var c=im.get_pixel(x,y)
			var price=abs(y-guide)*1.1+maxi(0,y-guide-1)*24
			if c.a>0:
				price+=minf(18,c.r*27+c.g*16)
				var above=im.get_pixel(x,y-3)
				if above.r>0.55 and above.b>0.65: price-=7
				if im.get_pixel(x,y+1).a==0: price-=6
			var best=INF
			var via=0
			if not costs.is_empty():
				for other in range(maxi(180,y-2),mini(236,y+3)):
					var v=costs[other-180]+abs(y-other)*4.0
					if v<best:
						best=v
						via=other
			prev.append(via)
			cur.append(price+(0 if costs.is_empty() else best))
		costs=cur
		route.append(prev)
	var edge=costs.find(costs.min())+180

	for x in range(290,103,-1):

		im.fill_rect(Rect2i(x,edge+1,1,287-edge),CLEAR)
		if im.get_pixel(x,edge).a>0: im.set_pixel(x,edge,Color("151537"))
		edge=route[x-104][edge-180]
	im.fill_rect(Rect2i(291,190,93,98),CLEAR)
	im.fill_rect(Rect2i(0,221,104,67),CLEAR)


const INK=Color("16163a")
const DARK=Color("393168")
const SOCK=[Color("fff9ff"),Color("e4dcff")]
const SHADE=[Color("c4bfef"),Color("a9a6dc")]
const BAND=Color("5d65ad")
const SKIN=Color("f5c4bd")

func leg(im,side,foot,body,lane):
	var point=Vector2i(192,264)+Vector2i((foot/Gait.SCALE).round())
	var shoe=shoes[side]
	var ankle=Vector2(point.x-(5 if side else 3),point.y-15)
	var hip=Vector2(body)+Vector2(192+((6 if lane==0 else 22) if side else (-6 if lane==0 else -22)),194)
	var delta=ankle-hip
	# Two-link bend towards the opponent, even during a retreat.
	var bend=clampf(sqrt(maxf(0.0,34.0*34.0-delta.length_squared()*0.25)),1,16)
	var knee=hip.lerp(ankle,0.5)+Vector2(delta.y,-delta.x).normalized()*bend
	knee.y=clampf(knee.y,hip.y+7,ankle.y-7)
	var v=knee-hip
	var w=ankle-knee
	var limit=Vector2i(ankle)+Vector2i(0,5)
	for y in range(int(hip.y)-7,limit.y):
		for x in range(int(minf(hip.x,ankle.x))-13,int(maxf(hip.x,maxf(knee.x,ankle.x)))+14):
			var p=Vector2(x,y)
			var a=clampf((p-hip).dot(v)/v.length_squared(),0,1)
			var b=clampf((p-knee).dot(w)/w.length_squared(),0,1)
			var near1=p-hip-v*a
			var near2=p-knee-w*b
			var upper=near1.length_squared()<near2.length_squared()
			var across=near1 if upper else near2
			var f=a*0.5 if upper else 0.5+b*0.5
			var radius=10.5-f*3.0
			var depth=radius-across.length()
			if depth<0: continue
			var color=SOCK[side]
			if across.x+across.y*0.48<-2.5: color=SHADE[side]
			if f<0.39: color=Color("df9da7") if across.x<-1.5 else SKIN
			elif f<0.44: color=BAND
			elif f<0.51: color=SHADE[side]
			elif f>0.9: color=Color("e2e0ff")
			elif across.x>2.5: color=Color("fffaff")
			if depth<1.7: color=INK
			elif depth<2.6: color=DARK
			im.set_pixel(x,y,color)
	# Tiny stocking bow keyed to the knee.
	var tie=Vector2i(hip.lerp(knee,0.87).round())+Vector2i(5 if side else -5,1)
	for dy in range(-3,8):
		for dx in range(-6,7):
			var b=abs(dx)
			if (b<6 and abs(dy)<=b*0.56) or (dy>=0 and absf(b-dy*0.5)<1.7):
				var rim=(b>=5 or abs(dy)>b*0.56-1 or dy>=6)
				im.set_pixelv(tie+Vector2i(dx,dy),INK if rim else Color("4659a1"))
	im.fill_rect(Rect2i(tie-Vector2i.ONE,Vector2i(3,3)),Color("657ce1"))
	# Cuff and ankle overlap, so the shoe never detaches in the high step.
	im.blend_rect(shoe,Rect2i(Vector2i.ZERO,shoe.get_size()),Vector2i(point.x-shoe.get_width()/2,point.y-shoe.get_height()))


# Per-drawing skirt centre relative to the start of the hem search.
const HEMS=[
	[43,35,35,42,40,38,40,41],
	[52,42,43,44,50,40,41,42],
	[43,34,35,42,42,40,40,41],
	[46,39,40,43,44,39,39,41],
	[38,34,35,36,37,35,36,35],
	[42,42,42,42,43,42,42,42],
	[48,44,46,50,49,43,45,47],
	[49,40,39,51,51,39,40,45]]

