extends RefCounted
# All animation clocks are provided by the arena. No emitters survive reset,
# and no particles advance independently of pause / frame stepping.
const Art=preload("res://battle/art_data.gd")
const FILES={"harbor":Vector2i(1460,556),"foam":Vector2i(1296,1296),"leviathan":Vector2i(1600,1056)}
const NOSE=[Vector2(777,19),Vector2(755,36),Vector2(757,135),Vector2(757,224),Vector2(700,332),Vector2(667,255)]
var tiles={}

static func warm():
	for id in FILES: Art.warm("res://art/"+id+".png")

func load_art():
	if tiles: return
	for id in FILES:
		var im=Art.read("res://art/"+id+".png",FILES[id])
		if im and im.get_used_rect().has_area(): tiles[id]=ImageTexture.create_from_image(im)

func harbor(s):
	if not s.game.matchplay or not s.motion.enabled: return null
	return tiles.get("harbor")

func breeze(s,clock,storm):
	# The sun trace runs from the horizon to the edge of the jetty.
	if storm: s.draw_rect(Rect2(-128,-8,736,286),Color("45205136"))
	if s.game.reduced: return
	var t=clock*0.032
	for i in 41:
		var y=151+(i*17)%52
		var phase=t*(1.1+(i%5)*0.28)+i*13
		var x=240+sin(i*17.23)*((y-148)*0.56+9)+cos(phase)*7
		s.box(x,y,2+i%8,1,Color(1,0.90,0.59,0.16+sin(phase)*0.14))
	for post in [Vector2(28,98),Vector2(28,114),Vector2(538,78),Vector2(574,65),Vector2(384,163)]:
		for k in 3:
			s.disc(post,3+3*k,Color(1.0,0.56,0.2,0.06+0.028*sin(t*1.5+post.x)))
	for i in (43 if storm else 26):
		var v=0.38+(i%5)*0.079
		var y=fposmod(i*23.3+clock*v*0.42,234.0)-7
		var x=fposmod(i*123.4+clock*v*(1.8 if storm else 1.0)+sin(t*0.64+i)*11,743)-132
		var a=sin(t*1.1+i*7)
		var color=Color("ffad68") if storm else Color("ffa2be")
		color.a=(0.39+0.39*absf(a))*(1.0-smoothstep(188.0,222.0,y))
		s.box(x,y,2+i%3,1,color)
		s.box(x+1,y+a,1+i%2,1,Color(Color.WHITE,color.a*0.7))

func embers(s,f,flash):
	if f.state=="down": return
	var t=s.game.clock
	var just_changed=smoothstep(8.0,66.0,float(flash))
	var hot=f.state=="burst"
	var at=s.world_pos(f)
	s.local_at(at,f.face)
	for i in (25 if hot or flash>30 else 10):
		var q=fposmod(t*(0.012+0.004*(i%3))+i*0.186,1.0)
		var x=(1 if i%2 else -1)*(19.0+i%11*2.1+q*12.0)+sin(i*9+q*5)*5
		var y=-q*(88+i%7*8)
		var gain=(0.48+0.46*just_changed)*sin(q*PI)
		var col=Color("ffcf68" if i%3 else "ff7153",gain)
		s.draw_line(Vector2(x,y),Vector2(x-1,y+2+i%4),col,1+i%2)
	if flash>46:
		var age=80-flash
		var radius=17+2.2*age
		s.draw_set_transform((s.offset+Vector2(at.x,219)).round(),0,Vector2(1,0.17))
		s.draw_arc(Vector2.ZERO,radius,0,TAU,48,Color("ffb557",just_changed),3)
		s.draw_arc(Vector2.ZERO,radius*0.8,0,PI,24,Color("fff7cd",just_changed),2)
	s.local_at()

func shadow(s,f,x):
	var height=clampf(-f.y/110.0,0.0,1.0)
	var span=(36.0 if f.cpu else 30.0)*(1-height*0.46)
	if f.state=="down": span*=1.22
	var foot=Vector2(x,220).round()
	for j in 3:
		var width=span*(1.34-0.24*j)
		s.draw_set_transform(s.offset+foot,0,Vector2(1.0,0.14))
		s.draw_circle(Vector2.ZERO,width,Color(0.06,0.035,0.16,0.29-height*0.15))
	s.local_at()

func foam(s,index,pos,side,w,alpha=1.0,angle=0.0,tint=Color.WHITE):
	if alpha<0.01 or not tiles.has("foam"): return
	var src=Rect2(Vector2(index%3,index/3)*432,Vector2(432,432))
	var pivot=Vector2(0.50,0.95 if index>=6 else 0.50)
	s.draw_set_transform((s.offset+pos).round(),angle*side,Vector2(side,1))
	s.draw_texture_rect_region(tiles.foam,Rect2(-pivot*w,Vector2.ONE*w),src,Color(tint,alpha))
	s.local_at()

func whale(s,index,pos,side,w,alpha):
	if alpha<0.01 or not tiles.has("leviathan"): return
	var size=Vector2(800,352)
	var src=Rect2(Vector2(index%2,index/2)*size,size)
	var ratio=w/size.x
	s.draw_set_transform((s.offset+pos).round(),0,Vector2(side,1))
	s.draw_texture_rect_region(tiles.leviathan,Rect2(-NOSE[index]*ratio,size*ratio),src,Color(1,1.05,1.15,alpha))
	s.local_at()

func slash(s,f):
	if f.cpu or s.game.reduced or not s.game.matchplay.feedback: return
	if f.state not in ["heavy","tech"]: return
	var m=f.move
	var id=m.get("id","heavy")
	if id not in s.motion.BASIC and id not in ["heavy","fly","air_punch","low_punch","low_kick"]: return
	var age=f.tick-m.start
	# Once contact occurs the arm holds, but the thin speed accents dissipate.
	if m.has("contact_at"): age=maxi(age,s.game.clock-m.contact_at)
	if age < -2 or age>4: return
	var progress=clampf((age+2)/2.0,0,1)
	var alpha=(0.52+0.34*progress)*(1.0-smoothstep(0.0,5.0,float(age)))
	var tip=Vector2(m.get("reach",57),m.get("y",-57))
	if id=="heavy": tip=(f.punch_center()-f.pos())*Vector2(f.face,1)
	var turn=id in ["spin","swing","upper","heavy_kick","sweep","hook","knee"]
	var rise=-1 if id in ["sweep","air_punch","fly"] else 1
	var length=18 if id in ["jab","light_kick","low_punch"] else 34
	if not turn: tip.y+=7
	tip.x-=4+(1-progress)*length*0.59
	for i in 2:
		var head=tip-Vector2(5*i,6*i)
		var tail=head+Vector2(-length+i*6,(21 if turn else 4)*rise)
		var mid=(head+tail)*0.5+Vector2(5 if turn else 0,(5 if turn else 0)*rise)
		var points=PackedVector2Array([head,mid+Vector2(1,1.8),tail,mid-Vector2(1,1.8)])
		s.draw_colored_polygon(points,Color(Color("ffedbb") if i else Color("d4ffff"),alpha*(0.41 if i else 0.83)))

func spark(s,a):
	var f=a.feedback
	var age=a.age
	var light=f.kind=="light"
	var lifetime=6 if light else 11
	if age>=lifetime: return
	var t=age/float(lifetime)
	var gain=0.45+0.55*s.game.sound.flash_strength
	var hot=Color("78eaff") if f.kind in ["spin","launch"] else Color("ff9446")
	var reach=15 if light else 34
	s.draw_set_transform((s.offset+a.p).round(),f.angle*a.face,Vector2(a.face,1)*f.scale)
	var count=7 if light else 12
	for i in count:
		var dir=Vector2.from_angle(i*TAU/count+0.13+sin(13*i)*0.14)
		var length=reach*(0.61+0.46*cos(i*2.17))
		# Shorten the return-facing points so they don't cross the attacker's eyes.
		if (dir*f.scale).rotated(f.angle).x<0: length*=0.54
		var start=dir*length*t*1.5
		var tip=start+dir*length*(1.0-t*0.87)
		var half=dir.orthogonal()*(1.2 if light else 2.5)*(1-t)
		var color=Color(hot if i%3 else Color.WHITE,(1-t*t)*gain)
		s.draw_colored_polygon(PackedVector2Array([start-half,tip,start+half]),color)
		if i%2==0 and age>=2:
			s.draw_line(tip+dir*3,tip+dir*(7-t*3),Color(1,0.95,0.76,(1-t)*gain),1.2)
	if age<4:
		var r=(4-age)*(1.4 if light else 2.3)
		s.draw_circle(Vector2.ZERO,r,Color(1,0.99,0.87,gain))
		s.draw_line(Vector2(-1.8*r,0),Vector2(r*2.4,0),Color(1,1,1,gain),1.5)
	s.local_at()
