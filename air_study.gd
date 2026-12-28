extends "res://idle_study.gd"
const Air=preload("res://air_data.gd")
var part=0
var full=true
var launch=0

func _init(id="jump_up"):
	super()
	action=id
	part=Air.IDS.find(id)
	title=Air.TITLES[part]
	names=Air.NAMES[part]
	notes=Air.NOTES[part]
	times=Air.TIMES[part]
	var beats_for_part=Air.BEATS[part]
	beats=[beats_for_part,beats_for_part,beats_for_part,beats_for_part]
	hints=Air.HINTS[part]
	pick=Air.DEFAULTS[part]
	moving=true
	speed=2
	full=part<3
	launch=part if part<3 else 0

func duration(): return Air.END if full else times[-1]
func focus_tick(): return tick-Air.START[part] if full else tick
func go_drawing(j): seek(times[posmod(j,count)]+(Air.START[part] if full else 0))

func keyboard(u,s,key):
	if key==KEY_F: command(u,s,"whole")
	else: super(u,s,key)

func command(u,s,id):
	if id in Air.IDS:
		s.open(u,id)
	elif id=="whole":
		var local=focus_tick()
		if local<0 or local>=times[-1]: local=0
		full=not full
		tick=local+Air.START[part] if full else local
		acc=0.0
	else: super(u,s,id)

func tabs(u):
	for i in Air.IDS.size():
		u.chip(Air.IDS[i],Air.TITLES[i],199+i*127,15,118,44,part==i)

func hints_panel(u):
	u.chip("whole","F   全程播放中  ·  切到单段" if full else "F   单段播放中  ·  切到全程",1262,675,294,39,full,u.MINT,hints[1])
	u.label(hints[0],1264,734,15,u.DIM)

func scene(u,s,i,x,y,w,h):
	var t=tick if full else tick+Air.START[part]
	var phase=Air.phase(launch,t)
	var study=s.poses[Air.IDS[phase]]
	var start_row=i if part<3 else s.choice(Air.IDS[launch])
	var pose_row=i if phase==part else s.choice(study.action)
	var drawing=study.index_at(t-Air.START[phase])
	var col=u.LANES[i]
	var area=Rect2(x,y,w,h)
	var z=2.0
	var factor=(0.89 if not full and part==4 else 0.56)*z
	var unit=factor/0.46
	var side=-1 if mirror else 1
	var floor_y=y+h-32*z
	var from_x=x+w/2.0
	if launch!=0 and full:
		from_x-=side*unit*(76 if launch==1 else -62)
	elif not full and part==4:
		from_x-=side*unit*Air.distance_at(launch,start_row,Air.LAND_AT)
	elif not full:
		from_x-=side*unit*Air.distance_at(launch,start_row,Air.START[part]+times[-1]/2)
	var d=Air.distance_at(launch,start_row,t)
	var altitude=Air.height(launch,start_row,t)
	var base=Vector2(from_x+side*unit*d,floor_y-altitude*unit)
	u.draw_texture_rect_region(s.scenery,area,Rect2(480-w/(2*z),438-h/z+32,w/z,h/z))
	var shadow=(64-0.30*altitude)*factor
	u.rect(base.x-shadow,floor_y-2*z,shadow*2,5*z,Color(0.06,0.04,0.13,0.60))
	if guide:
		u.line(x+9,floor_y,x+w-9,floor_y,u.MINT)
		if full or part!=4:
			var path=PackedVector2Array()
			for j in range(0 if full else Air.START[part],Air.LAND_AT+1 if full else Air.START[part]+times[-1]+1):
				path.append(Vector2(from_x+side*unit*Air.distance_at(launch,start_row,j),floor_y-Air.height(launch,start_row,j)*unit))
			u.draw_polyline(path,Color(0.05,0.1,0.16,0.7),3*z)
			u.draw_polyline(path,Color(u.MINT,0.9),1.3*z)
			if altitude>0: u.draw_dashed_line(base,Vector2(base.x,floor_y),Color.WHITE,1.5,5)
		else:
			var ref_y=floor_y-224*factor
			u.draw_dashed_line(Vector2(x+80*z,ref_y),Vector2(x+w-80*z,ref_y),u.GOLD,1.5,6)
	var shift=Air.lift_adjustment(study.heights[pose_row][drawing],altitude)
	u.draw_set_transform((base+Vector2(0,shift*factor)).round(),0,Vector2(side,1))
	if ghost and drawing>0:
		var prev_t=Air.START[phase]+study.times[drawing-1]
		var delta=Vector2(Air.distance_at(launch,start_row,prev_t)-d,altitude-Air.height(launch,start_row,prev_t))
		delta.y+=0.46*(Air.lift_adjustment(study.heights[pose_row][drawing-1],Air.height(launch,start_row,prev_t))-shift)
		study.sprite(u,pose_row,drawing-1,delta*unit,factor,Color(0.55,1,1,0.42))
	study.sprite(u,pose_row,drawing,Vector2.ZERO,factor)
	u.draw_set_transform(Vector2.ZERO)
	u.draw_rect(area,col,false,2)
	u.panel(x+10,y+10,148,35,BADGE,Color.TRANSPARENT,6)
	u.label("ABCD"[i],x+23,y+27,17,col,u.mono)
	u.label(names[i],x+49,y+27,17,u.TEXT,u.bold)
	u.panel(x+w-160,y+10,150,35,BADGE,Color.TRANSPARENT,6)
	var name=study.beats[pose_row][drawing]
	u.mid("%s  %02d  %s"%[("起跳" if phase<3 else "下落" if phase==3 else "着地"),drawing+1,name],x+w-160,y+27,150,15,col,u.bold)
	var info="高度 %d   位移 %d px"%[roundi(altitude),roundi(absf(d))]
	if phase==4: info="缓冲  %02d / 16 F"%(t-Air.LAND_AT+1)
	u.panel(x+10,y+h-40,180,30,BADGE,Color.TRANSPARENT,5)
	u.mid(info,x+10,y+h-25,180,14,col,u.mono)
	if full:
		var bar=(w-4)/Air.END
		for j in [0,3,4]:
			u.rect(x+2+bar*Air.START[j],y+h-7,bar*Air.TIMES[j][-1]-2,4,col if Air.phase(launch,t)==Air.phase(launch,Air.START[j]) else u.EDGE)
		u.rect(x+2+bar*t,y+h-10,3,8,Color.WHITE)
