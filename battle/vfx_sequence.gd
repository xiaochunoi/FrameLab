extends RefCounted
const Art=preload("res://battle/art_data.gd")
const Anchors=preload("res://battle/art_anchors.gd")

# 3 columns × 4 rows, each pair of rows forms an independent animation.
var sheets=[]
var cells=[]
var index=-1
var life=0
var side=1
var start=0
var strike=-1
var contact=-1
var slam=-1
var grab=0
var power=0.0
var base=Vector2.ZERO
var point=Vector2.ZERO
var anchor=Vector2.ZERO
var phase=0.0
var last_move={}

func load_sheets(ids):
	if sheets.size()==ids.size(): return
	for id in ids:
		var path="res://art/vfx_"+id+".png"
		var atlas=Art.read(path,Vector2i(1086,1448))
		sheets.append(ImageTexture.create_from_image(atlas))
		var rows=[0,341,724,1064,1448] if id=="geyser" else [0,362,724,1086,1448]
		var frames=[]
		for row in 4:
			for col in 3:
				var region=Rect2i(col*362,rows[row],362,rows[row+1]-rows[row])
				frames.append([Rect2(region),Anchors.BOTTOMS[id][row*3+col]])
		cells.append(frames)

func reset():
	index=-1
	life=0
	contact=-1
	slam=-1
	strike=-1
	grab=0
	power=0.0
	phase=0.0

func update(b,ids):
	var a=b.a
	var p=a.fighters[0]
	var id=ids.find(p.move.get("id","")) if p.state=="tech" else -1
	# Hit-stop can outlast the painted sequence. Only arm on a new move instance.
	if id>=0 and not is_same(last_move,p.move):
		last_move=p.move
		reset()
		index=id
		start=p.move.start
		side=p.face
		base=p.pos()
		anchor=base
	elif index<0: return
	else: life+=1
	if id==index:
		phase=clampf(float(p.tick)/start,0,1)
		if index==3:
			power=a.kit.charge_ticks/42.0
			phase=minf(1.0,(p.tick+a.kit.charge_ticks*0.27)/start)
		if strike<0:
			anchor=p.pos()
			point=Vector2(p.x+side*[77,65,52,63,50,87][index],219.0+p.move.y)
			if p.tick>=start: strike=0
		else: strike+=1
		if p.move.has("contact_at") and contact<0:
			contact=0
			strike=0
			point=b.focus
		elif contact>=0: contact+=1
	else:
		if strike<0 or p.state in ["hurt","down"] or b.sea.live:
			reset()
			return
		strike+=1
		if contact>=0: contact+=1
	if index==4:
		if grab>0 and a.kit.grabbed==0 and a.hit_at==a.clock:
			slam=0
			point=b.focus
		elif slam>=0: slam+=1
		grab=a.kit.grabbed
		if slam>22 or (grab==0 and slam<0 and strike>6): reset()
	elif strike>span(): reset()

func span():
	return [20,16,25,25,22,32][index]

func frame(lane):
	if index<0: return -1
	if index==4:
		if slam>=0: return mini(5,(3 if lane else 2)+int(slam/5.0))
		if grab>0: return 2 if lane and grab<8 else 1
		return 0
	if strike<0:
		if index==3 and phase>0.94: return 3 if lane==0 else 2
		return mini(2,int(phase*3))
	if index==0 and lane==1 and strike<4: return 2
	if index==1 and strike>=5 and contact>=0: return 4 if strike<10 else 5
	return mini(5,3+int(3.45*strike/span()))

func tint(lane):
	if index==3 and lane==1: return Color("c886ff")
	if index==4 and lane==0: return Color("ffbd65")
	return Color("56e8ff") if lane else Color("70beff")

func draw(s,lane,front):
	if s.game.reduced: return
	var fresh=s.motion.enabled and s.tide.tiles.has("foam")
	var n=frame(lane)
	var after=slam if index==4 else strike
	var fade=1.0-smoothstep(span()*0.61,float(span()),float(after))
	var hot=tint(lane)
	var at=point
	var extent=120.0
	var ground=false
	var spin=0.0
	var t=clampf(float(maxi(0,after))/span(),0,1)
	var q=smoothstep(0.0,1.0,phase)
	var alpha=smoothstep(0.0,0.22,phase)*fade
	if strike>=0 and contact<0: alpha*=1.0-smoothstep(1.0,9.0,float(strike))
	match index:
		0:
			ground=true
			extent=(82+q*76+24*t)*(1.12 if lane else 1.0)
			at=Vector2(lerpf(base.x+side*5,point.x-side*16,q)+side*t*41,220)
		1:
			extent=45+q*87+30*t
			at=Vector2(lerpf(anchor.x+side*22,point.x-side*16,q),point.y)
			if n>=4: at.x=point.x+side*(t*45-23)
		2:
			ground=true
			extent=(96+q*97+12*t)*(1.0 if lane else 1.06)
			at=Vector2(point.x,220)
		3:
			at=anchor+Vector2(side*(33+13*phase),-44)
			extent=36+q*36+power*41+sin(life*0.35)*3
			if strike<0:
				spin=sin(life*0.12)*0.16 if lane else life*0.075
			else:
				at=point
				extent=119+power*56+smoothstep(0.0,0.55,t)*64
		4:
			ground=true
			if slam<0:
				extent=62+q*66
				at=Vector2(anchor.x+side*52,204)
				if grab>0:
					at.y-=sin(PI*grab/16.0)*27.0
					extent+=34
				if grab==0 and alpha>0: alpha*=0.48
			else:
				at.y=220
				extent=159+54*t
		5:
			ground=lane==0
			extent=101+q*108+t*17
			var vortex_x=point.x
			if contact>=0:
				var victim=s.game.fighters[1]
				vortex_x=lerpf(point.x,victim.x,smoothstep(0.0,5.0,float(contact)))
			at=Vector2(vortex_x,220 if ground else 136)
			if lane: spin=life*0.065
	# Start from the casting hand. The last pre-hit drawing must never look
	# like the explosion, even during a long charge or a blocked attack.
	if fresh:
		if strike<0 and index!=3:
			extent*=0.48+0.28*q
			alpha*=0.5+0.30*q
			at.x=lerpf(anchor.x+side*18,at.x,q)
		if index==1 and strike>=0: at.x=point.x+side*(-17+26*t)
		if index==5 and contact<0: at.x=lerpf(anchor.x+side*30,point.x,q)
		if index in [0,1,2,5] and strike>=0: extent*=0.88
		if front:
			crest(s,lane,alpha,hot)
			return
	# Keep the source of each effect visible at both walls. The foam may
	# extend past the edge, but the hit spark stays on the actual contact.
	at.x=clampf(at.x,31,449)
	if not front:
		var shade=0.31 if index in [3,5] else 0.18
		s.local_at()
		s.draw_rect(Rect2(-144,-24,768,318),Color(0.016,0.035,0.13,shade*alpha))
		if index==3 and strike<0:
			for i in 17:
				var progress=fposmod(life/23.0+i*0.318,1.0)
				var dir=Vector2.from_angle(i*2.40+life*0.034)
				var a=at+dir*(1.0-progress)*(71+power*33)
				s.draw_line(a,a-dir*6,Color(hot,alpha*sin(progress*PI)),1+i%2)
	if alpha>0.001:
		var cell=cells[index][lane*6+n]
		var area=cell[0]
		var size=area.size*(extent/362.0)
		var pivot=Vector2(size.x/2.0,cell[1]*extent/362.0 if ground else size.y/2.0)
		var veil=0.43 if index in [0,1,4] else 0.24
		if index==3 and strike<0: veil=0.67+0.22*power
		s.draw_set_transform((s.offset+at).round(),spin*side,Vector2(side,1))
		s.draw_texture_rect_region(sheets[index],Rect2(-pivot,size),area,Color(1,1,1,alpha*(veil if front else 1.0)))
	s.local_at()
	if front and contact>=0:
		var age=slam if index==4 else contact
		if age>=0 and age<20: burst(s,age,hot)

func crest(s,lane,alpha,hot):
	# A distinct breaking edge, not a second pass of the entire back sheet.
	# Foam and contact accents start on the real connection (or the landing
	# for a throw). Cast and whiff show only the travelling body of water.
	var age=slam if index==4 else contact
	if age<0 or age>=20: return
	var beat=0 if age<3 else 1 if age<8 else 2
	var fade=alpha*(1.0-smoothstep(5.0,17.0,float(age)))
	var size=[74,79,83,86+power*29,108,122][index]*(0.77+0.40*minf(1,age/8.0))
	var center=point
	var row=0
	var tilt=0.0
	if index==1 or (index==3 and lane==0):
		row=1
		center.x+=side*(-size*0.25+age*1.9)
	elif index in [2,4,5]:
		row=2
		center.y=222
		center.x+=side*(age*0.67 if index==5 else 0.0)
	else:
		tilt=-0.42+age*0.10
		center+=Vector2(side*age,2-age*0.68)
	var tint=Color.WHITE.lerp(hot,0.32)
	s.tide.foam(s,row*3+beat,center,side,size,fade*(0.68 if row==2 else 0.55),tilt,tint)
	burst(s,age,hot)

func burst(s,age,hot):
	# Deterministic particles keep the two views and paused frames in lockstep.
	s.local_at(point,side)
	var q=age/20.0
	var strength=(1.0-q)*lerpf(0.48,1.0,s.game.sound.flash_strength)
	var count=22 if index in [3,4,5] else 14
	for i in count:
		var angle=i*2.4
		var dir=Vector2.from_angle(angle)
		if index==4: dir.y=-absf(dir.y)
		if index==2: dir.y-=0.6
		var r=(1.0-strength*strength)*(31+i*17%59)
		var pos=dir*r+Vector2(0,q*q*41)
		if pos.y+point.y>222: continue
		var color=Color(Color.WHITE if i%3==0 else hot,strength)
		s.draw_line(pos,pos+dir*(1+strength*9),color,1+i%2)
	if age<=5:
		for i in 8:
			var dir=Vector2.from_angle(i*PI/4+0.2)
			var length=(37 if i%2==0 else 16)*(1.0-age/6.0)
			s.draw_line(-dir*3,dir*length,Color("fffce5",strength),2)
		s.draw_circle(Vector2.ZERO,7-age,Color(Color.WHITE,strength))
	s.local_at()
