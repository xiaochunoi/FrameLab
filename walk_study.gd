extends RefCounted
const Gait=preload("res://battle/footwork.gd")
const NAME="原画跟步"
const RATES=[0.1,0.25,0.5,1.0]
const TAG=Color(0.04,0.06,0.12,0.88)
const WORD=["前进","后退"]
enum {FORWARD,BACKWARD,ROUNDTRIP,MANUAL}
var mode=ROUNDTRIP
var strips=[]
var guide=true
var ghost=false
var mirror=false
var local=false
var playing=true
var tick=0
var back=0
var speed=2
var acc=0.0
var distance=0.0
var lap=0.0
var rest=0
var held={}
func load_art():
	if not strips.is_empty(): return
	for d in 2:
		strips.append(ImageTexture.create_from_image(preload("res://battle/art_data.gd").read(Gait.path(d,0)+".png",Vector2i(3072,288))))

func sprite(u,d,t,base,factor,tint=Color.WHITE):
	var src=Vector2(t/4,0)*Gait.CELL
	u.draw_texture_rect_region(strips[d],Rect2((base-Gait.PIVOT*factor).round(),(Gait.CELL*factor).round()),Rect2(src,Gait.CELL),tint)

func battle_pose(stage,f,tint):
	var d=int(f.walk_back)
	var t=posmod(roundi(f.walk_distance/Gait.speed(d)),32)
	sprite(stage,d,t,Vector2.ZERO,Gait.SCALE,tint)

func release_keys():
	held.clear()
	if mode==MANUAL: playing=false

func hold(code,pressed):
	if not pressed and not held.has(code): return
	held[code]=pressed
	if mode!=MANUAL:
		mode=MANUAL
		distance=0
		tick=0
	var axis=int(held.get(KEY_D,false))-int(held.get(KEY_A,false))
	playing=axis!=0
	if not playing: return
	var dir=int((axis<0)!=mirror)
	if dir!=back: tick=posmod(-tick,32)
	back=dir
	acc=0
	rest=0

func restart(which):
	release_keys()
	mode=which
	if mode!=MANUAL: back=int(mode==BACKWARD)
	tick=0
	distance=0
	lap=0
	rest=0
	acc=0
	playing=mode!=MANUAL

func seek(t):
	playing=false
	rest=0
	acc=0
	var dest=posmod(t,32)
	if mode==ROUNDTRIP:
		distance=lap+(32*Gait.speed(0) if back else 0.0)+dest*Gait.speed(back)*(1-2*back)
	else: distance+=(dest-tick)*Gait.speed(back)*(1-2*back)
	tick=dest

func step():
	if rest>0:
		rest-=1
		if rest==0:
			back=1-back
			tick=0
			if not back: lap=distance
		return
	var move=Gait.speed(back)*(1-2*back)
	tick=(tick+1)%32
	distance+=move
	if mode==ROUNDTRIP and tick==0: rest=10

func advance(dt):
	if not playing: return false
	acc+=dt*60*RATES[speed]
	if acc<1: return false
	var n=int(acc)
	acc-=n
	for j in n: step()
	return true

func keyboard(u,s,key):
	var ids={KEY_SPACE:"play",KEY_P:"play",KEY_N:"step",KEY_X:"mirror",KEY_R:"replay",
		KEY_LEFT:"prev",KEY_RIGHT:"next",KEY_BRACKETLEFT:"prev",KEY_BRACKETRIGHT:"next",
		KEY_O:"ghost",KEY_I:"guide",KEY_ESCAPE:"menu",KEY_TAB:"tab_live",
		KEY_F:"mode0",KEY_B:"mode1",KEY_T:"mode2",KEY_M:"local"}
	if ids.has(key): command(u,s,ids[key])

func command(u,s,id):
	match id:
		"menu","tab_live": s.open(u,id)
		"practice": u.arcade.enter(true)
		"mirror":
			release_keys()
			mirror=not mirror
		"play": playing=not playing
		"replay": restart(mode)
		"step":
			playing=false
			acc=0
			step()
		"prev","next": seek((tick/4+(-1 if id=="prev" else 1))*4)
		"ghost": ghost=not ghost
		"guide": guide=not guide
		"local": local=not local
		_:
			if id.begins_with("cell"): seek(int(id[-1])*4)
			elif id.begins_with("rate"): speed=int(id[-1])
			elif id.begins_with("mode"): restart(int(id[-1]))

func phase(k):
	return ["架势","移重","提脚","后撤" if back else "迈出","落脚","收步","跟进","回架"][k]

func floor_strip(u,tex,area,factor,camera):
	# Repeat the same ground in world space while the camera tracks long walks.
	var width=area.size.x/factor
	var start=fposmod(480-width/2+camera,960.0)
	var part=minf(width,960-start)
	var y=area.end.y-68*factor
	u.draw_texture_rect_region(tex,Rect2(area.position.x,y,part*factor,68*factor),Rect2(start,404,part,68))
	if part<width:
		u.draw_texture_rect_region(tex,Rect2(area.position.x+part*factor,y,(width-part)*factor,68*factor),Rect2(0,404,width-part,68))

func scene(u,s,x,y,w,h):
	var area=Rect2(x,y,w,h)
	var factor=2.0
	var col=u.LANES[0]
	var dir=-1 if mirror else 1
	var px=factor/Gait.SCALE
	var half=16*Gait.speed(0)
	var ground=distance-half
	var offset=clampf(ground,-52,52)
	if mode==ROUNDTRIP:
		offset=ground-lap
		if rest and back: offset-=32*(Gait.speed(0)-Gait.speed(1))*(10-rest)/10.0
	elif mode==BACKWARD: offset=clampf(distance+16*Gait.speed(1),-52,52)
	elif mode==MANUAL: offset=clampf(distance,-52,52)
	if local: offset=0
	var base=Vector2(x+w/2+dir*round(offset*px),y+h-34*factor)
	u.draw_texture_rect_region(s.scenery,area,Rect2(480-w/(2*factor),438-h/factor+34,w/factor,h/factor))
	if not local: floor_strip(u,s.scenery,area,factor,round(dir*(ground-offset)/Gait.SCALE))
	u.rect(base.x-67*factor,base.y-2*factor,134*factor,5*factor,Color(0.06,0.04,0.13,0.6))
	if guide:
		u.line(x+9,base.y,x+w-9,base.y,u.MINT)
		var mark=x+w/2
		if not local: mark+=dir*(offset-ground)*px
		for j in range(-10,11):
			var index=j+roundi((x+w/2-mark)/(10*px))
			var cx=mark+index*10*px
			if cx>x+8 and cx<x+w-8: u.rect(round(cx),base.y+1,1,9 if index%2==0 else 5,Color(u.MINT,0.65))
		u.draw_dashed_line(base,base-Vector2(0,227*factor),Color(1,1,1,0.7),1.2,5)
	u.draw_set_transform(base,0,Vector2(dir,1))
	if ghost:
		var prev=Vector2(0 if local else -4*(1-2*back)*Gait.speed(back)*px,0)
		sprite(u,back,posmod(tick-4,32),prev,factor,Color(0.55,1,1,0.37))
	sprite(u,back,tick,Vector2.ZERO,factor)
	u.draw_set_transform(Vector2.ZERO)
	var caption="停步" if rest else phase(tick/4)
	u.draw_rect(area,col,false,2)
	u.panel(x+10,y+10,145,34,TAG,Color.TRANSPARENT,6)
	u.label("A",x+22,y+27,17,col,u.mono)
	u.label(NAME,x+48,y+27,17,u.TEXT,u.bold)
	u.panel(x+w-112,y+10,102,34,TAG,Color.TRANSPARENT,6)
	u.mid(caption,x+w-112,y+27,102,16,col,u.bold)

func draw(u,s):
	var col=u.LANES[0]
	u.rect(0,0,1600,74,Color("121925"))
	u.chip("menu","‹   动作总菜单",28,15,158,44,false)
	u.label("前进与后退",207,37,23,u.TEXT,u.bold)
	for m in 4:
		u.chip("mode"+str(m),["F  前进","B  后退","T  往返","A/D  手动"][m],376+m*116,15,108,44,mode==m)
	u.chip("mirror","X   换边",1002,15,119,44,mirror)
	u.chip("local","M   原地" if local else "M   位移",1131,15,116,44,local)
	u.chip("tab_live","Tab    进入综合实战    ›",1262,15,310,44,true,u.GOLD)
	scene(u,s,28,92,1200,598)
	u.panel(28,701,1200,126,u.PANEL,u.EDGE,12)
	for j in 8:
		var x=37+j*148
		var over=u.hit("cell"+str(j),x,709,140,110)
		var on=tick/4==j
		u.panel(x,709,140,110,Color(col,0.14) if on or over else Color("1b2536"),col if on or over else u.EDGE,7)
		sprite(u,back,j*4,Vector2(x+42,798),0.30)
		u.label("%02d"%(j+1),x+84,738,16,col,u.mono)
		u.label(phase(j),x+84,767,16,u.TEXT,u.bold)
		u.label("4 F",x+84,793,14,u.DIM,u.mono)
		if on: u.rect(x+6,813,32*(tick%4+1),3,col)
	u.chip("play","P   暂停" if playing else "P   继续",28,842,143,44,true,u.MINT,"",true)
	u.chip("step","N   逐帧",180,842,128,44)
	u.chip("replay","R   重播",317,842,128,44)
	u.label("播放速度",473,863,16,u.DIM)
	for j in 4: u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],560+108*j,842,99,44,speed==j)
	u.mid(WORD[back]+"    %02d / 32 F"%(tick+1),1003,864,225,18,col,u.bold)
	u.label("[  ]  切换原画      A / D  手动移动      空格  播放 / 暂停",31,922,16,u.DIM)
	u.label("标尺每格 10 px" if guide else "原画播放",798,922,16,u.DIM,u.regular,426,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(1246,92,326,851,u.PANEL,u.EDGE,11)
	u.label(WORD[back]+"步法",1265,133,25,u.TEXT,u.bold)
	u.label("8 张原画   /   %.1f px 每秒"%(Gait.speed(back)*60),1266,175,16,u.DIM)
	for d in 2:
		var y=208+d*148
		var on=back==d
		var over=u.hit("mode"+str(d),1262,y,294,132)
		u.panel(1262,y,294,132,Color(col,0.12 if on else 0.03),col if on or over else u.EDGE,8)
		sprite(u,d,tick,Vector2(1334,y+119),0.46)
		u.label(WORD[d]+"   A",1406,y+45,21,col if on else u.TEXT,u.bold)
		u.label(NAME,1406,y+86,16,u.DIM)
	u.chip("mode2","T    往返播放",1262,520,294,44,mode==ROUNDTRIP)
	u.chip("guide","I   参考线",1262,622,142,42,guide)
	u.chip("ghost","O   前帧残影",1414,622,142,42,ghost)
	u.label("按住 A / D 手动移动",1265,708,16,u.DIM)
	u.line(1264,766,1553,766,u.EDGE)
	u.label("自由训练场与正式对战使用此动作",1265,805,16,u.MINT)
	u.chip("practice","进入自由训练场    ›",1263,852,292,55,true,u.GOLD,"",true)
