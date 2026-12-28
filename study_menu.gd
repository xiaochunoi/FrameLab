extends RefCounted
const GROUPS=["序列与命中","位移与接拳","连招与实战"]
const ITEMS=[
	["idle","战斗待机","B   呼吸起伏"],
	["tab_force","重拳发力","从手臂直出到踏步爆发"],
	["editor","重拳序列帧","4 / 6 / 8 / 12 张原画"],
	["compare","Boss 受击","四种身体反应"],
	["trio","组合受击","震退、折腰与回架"],
	["effects","打击特效","命中火花"],
	["timing","命中停顿","同步与错位停顿"],
	["camera","镜头震动","方向与强度"],
	["push_distance","击退距离","落点远近"],
	["push_speed","击退速度","快慢与减速"],
	["recoil_grid","自身反作用力","主角后坐"],
	["recovery_grid","重拳收招","回收到防守"],
	["tab_motion","两拳间隔","四种衔接动作"],
	["tab_input","按键预输入","提前按键的时机"],
	["tab_cancel","后摇取消","何时允许接拳"],
	["tab_stun","Boss 硬直","判断能否连击"],
	["tab_chase","追击距离","第二拳能否够到"],
	["tab_stride","追击时机","迈步与出拳顺序"],
	["fight","普通实战","自由调整反馈"],
	["tab_live","综合实战","带入六项连招选择"],
	["walk","前进与后退","A   原画跟步"],
	["turn","转身","换脚、转胯与发梢惯性"],
	["crouch","下蹲","比较屈膝与重心下沉"],
	["rise","起身","蹬地、伸展与回架"],
	["run","奔跑","双击方向并按住"],
	["brake","奔跑急停","跑动时松开方向"],
	["dash","向前冲刺","朝对手闪身"],
	["retreat","向后撤步","背离对手闪身"],
	["pivot","奔跑转身","跑动时反向"],
	["jump_up","原地跳跃","W 起跳"],
	["jump_fwd","向前跳跃","向前 + W"],
	["jump_back","向后跳跃","向后 + W"],
	["fall","空中下落","顶点后自动衔接"],
	["land","落地缓冲","触地后屈膝回架"]
]
const TOP=[0,1,20]
const POSTURE=[21,22,23]
const MOVEMENT=[24,25,26,27,28]
const AIR=[29,30,31,32,33]
const NEAREST=[0,2,4]
var punch
var cursor=0
var elapsed=0.0
var tick=0

func advance(dt):
	elapsed+=dt*12
	if elapsed<1: return false
	tick=(tick+int(elapsed))%120
	elapsed-=int(elapsed)
	return true

func keyboard(u,s,key):
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		s.open(u,ITEMS[cursor][0])
		return
	if key==KEY_M: s.open(u,"moves")
	if key==KEY_TAB: s.open(u,"fight")
	if key in [KEY_RIGHT,KEY_LEFT]:
		var delta=1 if key==KEY_RIGHT else -1
		if cursor in TOP: cursor=TOP[posmod(TOP.find(cursor)+delta,3)]
		elif cursor in POSTURE: cursor=POSTURE[posmod(POSTURE.find(cursor)+delta,3)]
		elif cursor in MOVEMENT: cursor=MOVEMENT[posmod(MOVEMENT.find(cursor)+delta,5)]
		elif cursor in AIR: cursor=AIR[posmod(AIR.find(cursor)+delta,5)]
		else: cursor=2+posmod(cursor-2+6*delta,18)
	if key in [KEY_UP,KEY_DOWN]:
		var down=key==KEY_DOWN
		if cursor in TOP:
			var col=TOP.find(cursor)
			cursor=POSTURE[col] if down else 7+6*col
		elif cursor in POSTURE:
			var col=POSTURE.find(cursor)
			cursor=MOVEMENT[NEAREST[col]] if down else TOP[col]
		elif cursor in MOVEMENT:
			var col=[0,0,1,2,2][MOVEMENT.find(cursor)]
			cursor=AIR[MOVEMENT.find(cursor)] if down else POSTURE[col]
		elif cursor in AIR:
			var col=[0,0,1,2,2][AIR.find(cursor)]
			cursor=2+6*col if down else MOVEMENT[AIR.find(cursor)]
		elif (cursor-2)%6==(5 if down else 0):
			var col=(cursor-2)/6
			cursor=TOP[col] if down else AIR[NEAREST[col]]
		else: cursor+=1 if down else -1

func click(u,s,id):
	if id=="home": u.arcade.home(u)
	if id=="moves": s.open(u,"moves")
	if not id.begins_with("entry_"): return
	cursor=int(id.trim_prefix("entry_"))
	s.open(u,ITEMS[cursor][0])

func banner(u,s,i):
	var x=36+516*i
	var col=[u.MINT,u.GOLD,u.LANES[0]][i]
	var over=u.hit("entry_"+str(TOP[i]),x,88,496,202)
	var focus=cursor==TOP[i] or over
	u.draw_texture_rect_region(s.scenery,Rect2(x,88,496,202),Rect2(164,203,632,257))
	# Keep text readable on the sunset while leaving the character unobscured.
	var points=PackedVector2Array([Vector2(x,88),Vector2(x+496,88),Vector2(x+496,290),Vector2(x,290)])
	var dark=Color("0e1729")
	u.draw_polygon(points,PackedColorArray([dark,Color(dark,0.0),Color(dark,0.0),dark]))
	u.draw_rect(Rect2(x,88,496,202),col if focus else u.EDGE,false,3 if focus else 2)
	u.panel(x+24,102,132,30,Color("172335"),Color.TRANSPARENT,5)
	u.mid(["01   基础姿态","02   地面攻击","21   地面移动"][i],x+24,117,132,15,col,u.bold)
	u.label(ITEMS[TOP[i]][1],x+25,162,33,u.TEXT,u.bold)
	u.label(ITEMS[TOP[i]][2],x+26,201,18,Color("e0e9f4"))
	u.panel(x+26,230,158,42,col if focus else Color("1c2539"),Color.TRANSPARENT,7)
	u.mid("进入发力实验   ›" if i==1 else "查看实战动作   ›",x+26,251,158,17,u.BG if focus else col,u.bold)
	var center=Vector2(x+366,274)
	u.draw_rect(Rect2(center.x-62,center.y-3,124,5),Color(0.05,0.04,0.14,0.58))
	if i==2:
		s.walk.sprite(u,0,(tick*4)%32,center,0.77)
	elif i==0: s.idle.sprite(u,s.applied,s.idle.index_at(tick*5),center,0.77)
	else:
		var k=[0,0,1,2,3,4,4,4,4,5,6,7,7,0,0][tick%15]
		if not punch: punch=ImageTexture.create_from_image(preload("res://battle/art_data.gd").read("res://art/force_c.png",Vector2i(3072,288)))
		u.draw_texture_rect_region(punch,Rect2(center-Vector2(192,264)*0.77,Vector2(384,288)*0.77),Rect2(k*384,0,384,288))

func posture_card(u,s,c):
	var n=POSTURE[c]
	var id=ITEMS[n][0]
	var x=36+516*c
	var ink=[u.LANES[1],u.MINT,u.GOLD][c]
	var hover=u.hit("entry_"+str(n),x,301,496,91)
	var focus=hover or cursor==n
	u.panel(x,301,496,91,Color(ink,0.16 if focus else 0.065),ink if focus else Color(ink,0.35),10,2 if focus else 1)
	u.label("%02d"%(n+1),x+20,331,16,ink,u.mono)
	u.label(ITEMS[n][1],x+62,331,22,u.TEXT,u.bold)
	u.label(ITEMS[n][2],x+62,366,16,u.DIM)
	var k=(tick/2)%12
	var variant=s.choice(id)
	var pose=s.poses[id]
	if k>=6 and c>0: pose=s.poses["rise" if c==1 else "crouch"]
	u.draw_set_transform(Vector2(x+388,387),0,Vector2(-1 if c==0 and k>=6 else 1,1))
	pose.sprite(u,variant,k%6,Vector2.ZERO,0.36)
	u.draw_set_transform(Vector2.ZERO)
	u.label("›",x+459,346,27,ink)
	u.label("实战 "+"ABCD"[variant],x+136,331,15,ink,u.bold)

func movement_card(u,s,c,air):
	var n=AIR[c] if air else MOVEMENT[c]
	var y=489 if air else 403
	var id=ITEMS[n][0]
	var x=36+309*c
	var ink=[u.LANES[0],u.GOLD,u.MINT,u.LANES[1],u.LANES[0]][c]
	var over=u.hit("entry_"+str(n),x,y,292,74)
	var on=cursor==n or over
	u.panel(x,y,292,74,Color(ink,0.18 if on else 0.07),ink if on else Color(ink,0.38),9,2 if on else 1)
	u.label("%02d"%(n+1),x+16,y+23,15,ink,u.mono)
	u.label(ITEMS[n][1],x+50,y+23,19,u.TEXT,u.bold)
	u.label(ITEMS[n][2],x+50,y+52,15,u.DIM)
	u.panel(x+217,y+21,36,32,Color(ink,0.13),Color.TRANSPARENT,6)
	u.mid("ABCD"[s.choice(id)],x+217,y+37,36,17,ink,u.bold)
	u.label("›",x+267,y+37,22,ink)

func draw(u,s):
	u.rect(0,0,1600,72,Color("121925"))
	for i in 3:
		var x=36+10*i
		var y=28-2*i
		u.draw_colored_polygon(PackedVector2Array([Vector2(x,y+28),Vector2(x+8,y),Vector2(x+15,y),Vector2(x+7,y+28)]),Color(u.MINT,0.42+i*0.29))
	u.label("潮汐对决",89,40,28,u.TEXT,u.display)
	u.line(244,24,244,56,u.EDGE)
	u.label("动作研究总菜单",270,40,23,u.TEXT,u.bold)
	u.chip("moves","M    招式库    ·    30 招    ›",513,15,262,46,true,u.GOLD,"拳法、腿法、防御、闪避与特殊技",true)
	var state="待机  B  呼吸起伏    ·    前进 A    ·    后退 A"
	u.label("实战使用    "+state,846,40,17,u.MINT,u.bold,716,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3: banner(u,s,i)
	for c in 5:
		movement_card(u,s,c,false)
		movement_card(u,s,c,true)
	for c in 3:
		var x=36+c*516
		var tint=u.LANES[c]
		posture_card(u,s,c)
		u.panel(x,576,496,320,u.PANEL,u.EDGE,12)
		u.rect(x+20,589,4,20,tint)
		u.label(GROUPS[c],x+37,599,19,u.TEXT,u.bold)
		for r in 6:
			var n=2+c*6+r
			var y=621+44*r
			var over=u.hit("entry_"+str(n),x+10,y,476,42)
			var on=over or n==cursor
			var ink=u.GOLD if n>=18 else tint
			if on: u.panel(x+10,y,476,42,Color(ink,0.13),Color(ink,0.64),7)
			elif r>0: u.line(x+22,y-1,x+474,y-1,u.EDGE)
			u.label("%02d"%(n+1),x+23,y+21,16,ink,u.mono)
			u.label(ITEMS[n][1],x+66,y+21,18,ink if on or n>=18 else u.TEXT,u.bold)
			u.label(ITEMS[n][2],x+237,y+21,16,u.DIM)
			u.label("›",x+455,y+21,23,ink if on else u.DIM)
	u.label("方向键选择      Enter  进入      Tab  普通实战",39,922,17,u.DIM)
	u.chip("home","Esc    返回游戏大厅",1332,903,230,42,true,u.MINT,"训练场与正式对战",true)
