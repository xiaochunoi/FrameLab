extends RefCounted

# The sprite origin is the contact point. +X always points through the target.
const NAMES=["原版","金焰爆星","冰蓝气环","赤红冲击","紫电裂纹"]
const TINT=[Color("ffbb55"),Color("ffd35a"),Color("69ecff"),Color("ff846e"),Color("d2acff")]
const LENGTH=[10,10,12,9,11]
const R=60
const WHITE=Color("fffef2")
var frames=[[]]
var img:Image

func _init():
	# Bake only once, outside combat. All four views sample the same 60 Hz clock.
	for style in range(1,NAMES.size()):
		var strip=[]
		for age in LENGTH[style]:
			img=Image.create(2*R,2*R,false,Image.FORMAT_RGBA8)
			match style:
				1: burst(age)
				2: wave(age)
				3: drive(age)
				4: arc_flash(age)
			strip.append(ImageTexture.create_from_image(img))
		frames.append(strip)
	img=null

func dot(p:Vector2,d:int,col:Color):
	var pos=Vector2i(p.round())+Vector2i.ONE*(R-d/2)
	img.fill_rect(Rect2i(pos,Vector2i(d,d)),col)

func line(a:Vector2,b:Vector2,d:int,col:Color):
	var diff=b-a
	var n=maxi(1,ceili(maxf(absf(diff.x),absf(diff.y))))
	for i in n+1: dot(a+diff*(float(i)/n),d,col)

# Taper both ends without a filtered edge.
func shard(a:Vector2,b:Vector2,width:float,col:Color,peak=0.35):
	var diff=b-a
	var n=maxi(2,ceili(diff.length()*2.0))
	var normal=diff.orthogonal().normalized()
	for j in n+1:
		var f=float(j)/n
		var r=normal*width*minf(f/peak,(1-f)/(1-peak))
		var pos=a+diff*f
		line(pos-r,pos+r,1,col)

func burst(age:int):
	var red=Color("be3525")
	var orange=Color("ff771a")
	var gold=Color("ffdf43")
	var size=[0.69,0.89,0.83,0.64,0.41,0.21,0.0,0.0,0.0,0.0][age]
	var rays=[Vector2(32,-23),Vector2(10,-18),Vector2(-4,-30),Vector2(-10,-11),
		Vector2(-16,-6),Vector2(-11,5),Vector2(-15,21),Vector2(1,15),
		Vector2(12,31),Vector2(17,10),Vector2(37,4),Vector2(18,-5)]
	for i in rays.size():
		var dir=rays[i].normalized()
		var p=dir*(12+(age*3.0+i%3)) + Vector2(age*0.6,age*age*0.06)
		if i%2==0 or age>2:
			shard(p,p+dir*(9-age*0.8),1.6-age*0.14,orange if i%3 else gold)
			dot(p+dir.orthogonal()*4,2 if age<6 else 1,gold)
	if size<=0: return
	for layer in 4:
		var k=size*[1.0,0.9,0.74,0.55][layer]
		var col=[red,orange,gold,WHITE][layer]
		for ray in rays:
			shard(-ray.normalized()*2,ray*k,6.5*k,col,0.22)
	dot(Vector2.ZERO,ceili(11*size),WHITE)

func wave(age:int):
	var blue=Color("1570db")
	var aqua=Color("39e7ff")
	var r=12+age*3.0-age*age*0.085
	var center=Vector2(age*1.4,0)
	# Broken crescents open outwards, leaving the knuckles visible.
	for layer in 3:
		for seg in [[-1.92,1.67],[1.87,3.14],[3.39,4.12]]:
			var start=seg[0]+age*0.052
			var span=(seg[1]-seg[0])*(1-age*0.067)
			var prev=Vector2.ZERO
			for j in 51:
				var a=start+span*j/50
				var v=Vector2.from_angle(a)
				var p=center+Vector2(v.x*0.69-v.y*0.14,v.y)*(r+layer*1.5)
				var width=roundi((5.0-layer*1.45)*sin(PI*j/50)*(1-age/13.0))
				if j and width>0: line(prev,p,width,[blue,aqua,WHITE][layer])
				prev=p
	if age in range(1,8):
		var prev=Vector2.ZERO
		for j in 32:
			var a=-1.68+0.097*j
			var v=Vector2.from_angle(a)
			var p=center+Vector2(v.x*0.69-v.y*0.14,v.y)*(r+7)+Vector2(3,0)
			if j: line(prev,p,2 if age<4 else 1,aqua)
			prev=p
	for i in 10:
		var v=Vector2.from_angle(i*0.63+0.2)
		var p=center+v*(r+5+i%3*2)
		shard(p,p+v*(7-age*0.5),1.2-age*0.08,WHITE if i%2 else aqua)
	if age<5:
		var s=1.0-age*0.18
		shard(Vector2(-20,2)*s,Vector2(27,-2)*s,4*s,aqua)
		shard(Vector2(-17,2)*s,Vector2(22,-2)*s,2*s,WHITE)
		shard(Vector2(-1,-11)*s,Vector2(1,11)*s,3*s,WHITE)

func drive(age:int):
	var t=age/9.0
	var ink=Color("76142c")
	var red=Color("ff2942")
	var coral=Color("ff9151")
	# A short compression at the contact point, then a forward fan.
	for i in 7:
		var v=Vector2(1,[0.0,-0.25,0.32,-0.65,0.77,-1.4,1.6][i])
		var length=[45,35,39,26,25,13,11][i]
		var a=Vector2(-11+i*2,0).lerp(v*length,t)
		var b=v*(length+minf(8,age*2))
		var width=(1-t)*(7 if i==0 else 4.5-i*0.27)
		for j in 4:
			var k=j*0.074
			shard(a.lerp(b,k),b.lerp(a,k),width*(1-0.28*j),[ink,red,coral,WHITE][j],0.29)
	for i in 9:
		var p=Vector2(4+age*3+i%3*5,(i-4)*(3+age*0.65))
		line(p,p+Vector2(10-age,i-4),2 if age<5 else 1,red if i%2 else coral)
	if age<4:
		var h=17-3*age
		shard(Vector2(-5,-h),Vector2(5,h),6,red)
		shard(Vector2(-3,-h+3),Vector2(3,h-3),4,WHITE)

func arc_flash(age:int):
	var violet=Color("7429d9")
	var lilac=Color("e499ff")
	var paths=[[Vector2(8,-7),Vector2(6,-15),Vector2(21,-18),Vector2(25,-31)],
		[Vector2(13,2),Vector2(18,-4),Vector2(24,2),Vector2(41,-5)],
		[Vector2(4,10),Vector2(14,14),Vector2(11,21),Vector2(23,30)],
		[Vector2(-10,6),Vector2(-9,12),Vector2(-20,13),Vector2(-24,24)],
		[Vector2(-4,-9),Vector2(-10,-10),Vector2(-6,-17),Vector2(-12,-24)]]
	for layer in 3:
		var col=[violet,lilac,WHITE][layer]
		for i in paths.size():
			var prev=Vector2.ZERO
			var pts=paths[i]
			for j in pts.size():
				var p=pts[j]*(0.84+minf(age,5)*0.06)
				if j<3: p.x+=((age/2+i+j)%3-1)*3
				var w=[5,3,1][layer]-(1 if j==3 and layer<2 else 0)
				if j>=maxi(0,(age-2)/2) and age<10:
					line(prev,p,w,col)
					if j==2: line(prev,prev+Vector2(9,-7 if i%2 else 6),maxi(1,w-2),col)
				prev=p
			if layer==2: dot(prev,3 if age<5 else 1,lilac)
	if age<6:
		var s=1-age/6.0
		for i in 2:
			var a=Vector2(14,-9 if i==0 else 15)*s
			shard(-a,a,6*s,lilac)
			shard(-a*0.83,a*0.83,4*s,WHITE)
