extends RefCounted
const NAMES=["静止架势","呼吸起伏","双腿换重","全身跟随"]
const NOTES=["固定同一姿势，观察轮廓","双脚踩稳，肩膀随呼吸升降","重心向前后脚交替移动","观察长发、裙摆和尾巴的滞后"]
const BEATS=[
	["静止","静止","静止","静止","静止","静止"],
	["中位","吸气","抬高","呼气","下沉","回升"],
	["中位","移前","前脚承重","回中","移后","后脚承重"],
	["中位","发梢甩出","尾巴抬起","回中","发梢回摆","尾巴落下"]]
const START=[0,7,15,30,37,45,60]
const RATES=[0.1,0.25,0.5,1.0]
const PIVOT=Vector2(192,264)
const SIZE=Vector2(384,288)
const BADGE=Color(0.04,0.06,0.12,0.88)
const Pose=preload("res://pose_data.gd")
const Motion=preload("res://motion_data.gd")
var moving=false
var count=6
var action="idle"
var title="战斗待机"
var names=NAMES
var notes=NOTES
var beats=BEATS
var times=START
var hints=["肩膀与发梢随呼吸轻微起伏","虚线标记站位，横线标记脚底"]
var heights={}
var strip
var tick=0
var acc=0.0
var speed=3
var pick=3
var mirror=false
var guide=false
var ghost=false
var playing=true
var looped=true

func _init(id="idle"):
	if id=="idle": return
	if id in Motion.IDS:
		var m=Motion.IDS.find(id)
		action=id
		title=Motion.TITLES[m]
		names=Motion.NAMES[m]
		notes=Motion.NOTES[m]
		times=Motion.TIMES[m]
		count=times.size()-1
		beats=[Motion.BEATS[m],Motion.BEATS[m],Motion.BEATS[m],Motion.BEATS[m]]
		hints=Motion.HINTS[m]
		pick=Motion.DEFAULTS[m]
		moving=true
		speed=2
		return
	var idx=Pose.IDS.find(id)
	action=id
	title=Pose.TITLES[idx]
	names=Pose.NAMES[idx]
	notes=Pose.NOTES[idx]
	beats=Pose.BEATS[idx]
	hints=Pose.HINTS[idx]
	times=Pose.TIMES
	pick=2
	guide=true
	speed=2

func load_art():
	if strip: return
	var path="res://art/"+action+"_"+"abcd"[pick]+".png"
	var im=preload("res://battle/art_data.gd").read(path,Vector2i(384*count,288))
	var sizes=[]
	for k in count:
		sizes.append(im.get_region(Rect2i(k*384,0,384,288)).get_used_rect().size.y)
	heights[pick]=sizes
	strip=ImageTexture.create_from_image(im)

func index_at(t):
	for j in count:
		if t%times[-1]<times[j+1]: return j
	return 0

func duration(): return times[-1]
func focus_tick(): return tick
func go_drawing(j): seek(times[posmod(j,count)])

func hints_panel(u):
	u.label(hints[0],1264,698,15,u.DIM)
	u.label(hints[1],1264,728,15,u.DIM)

func advance(dt):
	if not playing: return false
	acc+=dt*60.0*RATES[speed]
	if acc<1: return false
	tick+=int(acc)
	acc-=int(acc)
	if tick>=duration() and not looped: seek(duration()-1)
	else:
		if action in ["turn","pivot"] and (tick/times[-1])%2: mirror=not mirror
		tick%=duration()
	return true

func seek(t):
	playing=false
	acc=0.0
	tick=posmod(t,duration())

func keyboard(u,s,key):
	var ids={KEY_SPACE:"play",KEY_P:"play",KEY_N:"step",KEY_X:"mirror",KEY_R:"replay",
		KEY_LEFT:"prev",KEY_RIGHT:"next",KEY_BRACKETLEFT:"prev",KEY_BRACKETRIGHT:"next",
		KEY_O:"ghost",KEY_I:"guide",KEY_ESCAPE:"menu",KEY_TAB:"fight"}
	if ids.has(key): command(u,s,ids[key])

func command(u,s,id):
	match id:
		"practice": u.arcade.enter(true)
		"menu","fight": s.open(u,"tab_live" if id=="fight" and action!="idle" else id)
		"turn","crouch","rise","run","brake","dash","retreat","pivot": s.open(u,id)
		"mirror": mirror=not mirror
		"play":
			if not playing and tick==duration()-1: tick=0
			playing=not playing
		"replay":
			seek(0)
			playing=true
		"step":
			if action in ["turn","pivot"] and tick==times[-1]-1: mirror=not mirror
			seek(tick+1)
		"prev","next":
			var local=focus_tick()
			var j=index_at(local) if local>=0 and local<times[-1] else (0 if id=="prev" else -1)
			go_drawing(j+(-1 if id=="prev" else 1))
		"loop": looped=not looped
		"ghost": ghost=not ghost
		"guide": guide=not guide
		_:
			if id.begins_with("cell"): go_drawing(int(id[-1]))
			elif id.begins_with("rate"): speed=int(id[-1])

func sprite(u,_i,k,base,factor,tint=Color.WHITE):
	u.draw_texture_rect_region(strip,Rect2((base-PIVOT*factor).round(),(SIZE*factor).round()),Rect2(k*SIZE.x,0,SIZE.x,SIZE.y),tint)

func scene(u,s,i,x,y,w,h):
	var k=index_at(tick)
	var col=u.LANES[i]
	var area=Rect2(x,y,w,h)
	var scale=2.0
	var origin=Vector2(x+w/2.0,y+h-32*scale)
	# Track the runner with a scrolling floor. One-shot actions move across the stage.
	var travel=0.0
	if moving:
		travel=Motion.offset(action,i,tick+1)/0.46
		if mirror: travel=-travel
		if action!="run":
			var center=0.0
			if action in ["dash","retreat","brake"]:
				center={"dash":87.0,"retreat":-80.0,"brake":35.0}[action]/0.92
			origin.x+=scale*(travel+(center if mirror else -center))
	u.draw_texture_rect_region(s.scenery,area,Rect2(480-w/(2*scale),438-h/scale+32,w/scale,h/scale))
	if moving:
		var spacing=56.0*scale
		if action=="run": spacing=Motion.SPEED[i]*6.0*scale/0.46
		var at=x+fposmod(-travel*scale if action=="run" else 0.0,spacing)
		while at<x+w-6:
			u.rect(at,origin.y+9*scale,3*scale,6*scale,Color(1,0.9,0.72,0.66))
			at+=spacing
		var px=roundi(absf(travel)*0.46)
		var measure=("%.0f px/s"%(Motion.SPEED[i]*60)) if action=="run" else ("%d px"%px)
		u.panel(x+10,y+h-39,112,29,BADGE,Color.TRANSPARENT,5)
		u.mid(measure,x+10,y+h-25,112,14,col,u.mono)
	u.rect(origin.x-69*scale,origin.y-2*scale,138*scale,5*scale,Color(0.06,0.04,0.13,0.55))
	if guide:
		u.line(x+9,origin.y,x+w-9,origin.y,u.MINT)
		u.draw_dashed_line(origin,origin-Vector2(0,242*scale),Color(1,1,1,0.85),1.5,5)
		if action in ["crouch","rise"]:
			var ref_y=origin.y-224*scale
			var now_y=origin.y-heights[i][k]*scale
			u.draw_dashed_line(Vector2(origin.x-111*scale,ref_y),Vector2(origin.x+111*scale,ref_y),Color(u.GOLD,0.8),1.3,5)
			var ruler=origin.x+124*scale
			u.line(ruler,ref_y,ruler,now_y,BADGE,4)
			u.line(ruler,ref_y,ruler,now_y,u.GOLD,2)
			u.line(ruler-7,now_y,ruler+7,now_y,BADGE,4)
			u.line(ruler-6,now_y,ruler+6,now_y,u.GOLD,2)
			var read_y=maxf(y+61,now_y)
			u.panel(ruler+10,read_y-12,74,24,BADGE,Color.TRANSPARENT,5)
			u.mid("−%d px"%(224-heights[i][k]) if heights[i][k]<224 else "0 px",ruler+10,read_y,74,14,u.GOLD,u.mono)
	u.draw_set_transform(origin,0,Vector2(-1 if mirror else 1,1))
	if ghost and (action in ["idle","run"] or k>0):
		var previous=Vector2.ZERO
		if moving and action!="run":
			previous.x=(Motion.offset(action,i,times[k-1]+1)-Motion.offset(action,i,tick+1))*scale/0.46
		sprite(u,i,posmod(k-1,count),previous,scale,Color(0.57,1,1,0.38))
	sprite(u,i,k,Vector2.ZERO,scale)
	u.draw_set_transform(Vector2.ZERO)
	u.draw_rect(area,col,false,2)
	u.panel(x+10,y+10,144,35,BADGE,Color.TRANSPARENT,6)
	u.label("ABCD"[i],x+23,y+27,17,col,u.mono)
	u.label(names[i],x+49,y+27,17,u.TEXT,u.bold)
	u.panel(x+w-147,y+10,137,35,BADGE,Color.TRANSPARENT,6)
	u.mid("%02d   %s"%[k+1,beats[i][k]],x+w-147,y+27,137,16,col,u.bold)

func tabs(u):
	for i in Motion.IDS.size():
		u.chip(Motion.IDS[i],Motion.TITLES[i],199+i*127,15,118,44,action==Motion.IDS[i])

func draw(u,s):
	var local=focus_tick()
	var k=index_at(local) if local>=0 and local<times[-1] else -1
	var col=u.LANES[pick]
	u.rect(0,0,1600,74,Color("121925"))
	u.line(0,73,1600,73,u.EDGE)
	u.chip("menu","‹   动作总菜单",28,15,158,44,false)
	if moving:
		tabs(u)
	elif action=="idle":
		u.label(title,211,37,23,u.TEXT,u.bold)
	else:
		for i in 3:
			u.chip(Pose.IDS[i],Pose.TITLES[i],205+i*108,15,98,44,action==Pose.IDS[i])
	if not moving: u.label("6 张原画   /   %d F"%times[-1],334 if action=="idle" else 553,37,16,u.MINT,u.mono)
	u.chip("mirror","X   换边",1107,16,120,42,mirror)
	u.chip("fight","Tab    进入普通实战" if action=="idle" else "Tab    进入综合实战",1246,16,326,42,true,u.GOLD)
	scene(u,s,pick,28,92,1200,598)
	u.panel(28,702,1200,125,u.PANEL,u.EDGE)
	for j in count:
		var pitch=1182.0/count
		var x=37+pitch*j
		var tx=x+(80 if count==8 else 99)
		var over=u.hit("cell"+str(j),x,710,pitch-9,109)
		var on=j==k
		u.panel(x,710,pitch-9,109,Color(col,0.14) if on or over else Color("1b2536"),col if on or over else u.EDGE,7)
		u.draw_set_transform(Vector2(x+(39 if count==8 else 50),797),0,Vector2(-1 if mirror else 1,1))
		sprite(u,pick,j,Vector2.ZERO,0.32)
		u.draw_set_transform(Vector2.ZERO)
		u.label("%02d"%(j+1),tx,733,15,col,u.mono)
		u.label(beats[pick][j],tx,762,16,u.TEXT,u.bold)
		u.label("%d F"%(times[j+1]-times[j]),tx,790,15,u.DIM,u.mono)
		if on: u.rect(x+6,814,(pitch-21)*(local-times[j]+1.0)/(times[j+1]-times[j]),3,col)
	u.chip("play","P   暂停" if playing else "P   继续",28,841,147,44,true,u.MINT,"",true)
	u.chip("step","N   走一帧",184,841,143,44)
	u.chip("replay","R   重播",336,841,126,44)
	u.chip("loop","循环播放",471,841,135,44,looped)
	u.label("播放速度",673,863,16,u.DIM)
	for j in 4:
		u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],759+119*j,841,111,44,speed==j)
	u.label("[  ]  切换原画      空格  播放 / 暂停      N  逐帧      X  换边",31,922,16,u.DIM)
	u.label("第 %02d / %02d F"%[tick+1,duration()],1010,922,17,col,u.mono,215,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(1246,92,326,851,u.PANEL,u.EDGE,11)
	u.label(title,1265,133,25,u.TEXT,u.bold)
	u.label("%d 张原画    /    %d F    /    %.2f 秒"%[count,times[-1],times[-1]/60.0],1265,175,16,u.DIM)
	u.panel(1262,206,294,109,Color(col,0.10),Color(col,0.55),8)
	u.label("ABCD"[pick]+"   "+names[pick],1280,238,21,col,u.bold)
	u.label(notes[pick],1280,282,15,u.TEXT)
	u.label("动作分解",1265,357,19,u.TEXT,u.bold)
	for j in count:
		var y=395+j*209.0/count
		u.label("%02d   "%(j+1)+beats[pick][j],1267,y,16,col if k==j else u.DIM,u.bold if k==j else u.regular)
		u.label("%d F"%(times[j+1]-times[j]),1457,y,16,col if k==j else u.DIM,u.mono,88,HORIZONTAL_ALIGNMENT_RIGHT)
	u.chip("guide","I   参考线",1262,622,142,42,guide)
	u.chip("ghost","O   前帧残影",1414,622,142,42,ghost)
	hints_panel(u)
	u.line(1264,766,1553,766,u.EDGE)
	u.label("自由训练场与正式对战使用此动作",1265,805,16,u.MINT)
	u.chip("practice","进入自由训练场    ›",1263,852,292,55,true,u.GOLD,"",true)
