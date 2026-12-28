extends RefCounted
const INK=Color("0c1221")
const PANEL=Color("171f32")
const EDGE=Color("34415a")
const TEXT=Color("f1f5ff")
const DIM=Color("a4b4ce")
const A=Color("63efda")
const B=Color("ffb56b")
const COLORS=[A,B]
const MODES=["双屏对比","单屏预览","实战测试"]

static func button(u,id,title,x,y,w,on=false,col=A,h=46):
	var over=u.hit(id,x,y,w,h)
	u.panel(x,y,w,h,col if on else Color("273650") if over else PANEL,col if on or over else EDGE,7)
	u.mid(title,x,y+h/2,w,19,INK if on else TEXT,u.bold)

static func paint(u,b,l):
	var a=b.a
	var book=u.studio.book
	var live=l.mode==l.LIVE
	var split=l.mode==l.SPLIT
	var selected=l.choices[l.skill]
	var color=COLORS[selected]
	u.rect(0,0,1600,960,INK)
	u.rect(0,0,1600,86,Color("121b2c"))
	button(u,"home","‹   大厅   Esc",32,20,146)
	u.rect(207,26,5,34,A)
	u.label("技能特效研究室",231,43,33,TEXT,u.bold)
	u.label("大肥鱼   /   06 招 · 12 套",504,45,18,DIM)
	for i in 3:
		button(u,"mode"+str(i),MODES[i],1050+i*176,18,164,l.mode==i,B if i==2 else A,50)
	for i in 6:
		var x=32+i*258
		var id=l.IDS[i]
		var on=i==l.skill
		var over=u.hit("move"+str(i),x,104,246,88)
		var col=COLORS[l.choices[i]]
		u.panel(x,104,246,88,Color("21354a") if on else PANEL,col if on or over else EDGE,9,2 if on else 1)
		u.draw_texture_rect_region(l.fx.sheets[i],Rect2(x+2,107,80,80),l.fx.cells[i][l.choices[i]*6+2][0])
		u.label(book.by_id[id].title,x+86,131,22,TEXT,u.bold)
		u.label("%d    /    %s"%[i+1,l.INPUTS[i]],x+87,167,17,col if on else DIM,u.bold)
		u.mid("AB"[l.choices[i]],x+206,130,27,19,col,u.mono)
	if split:
		for i in 2:
			var x=32+i*778
			var tex=a.ring.get_texture() if i==0 else l.second.get_texture()
			var over=u.hit("pick"+str(i),x,212,758,490)
			var col=COLORS[i]
			u.panel(x,212,758,490,PANEL,col if selected==i or over else EDGE,8,3)
			u.draw_texture_rect_region(tex,Rect2(x+4,271,750,427),Rect2(122,58,716,408))
			u.panel(x+18,224,38,33,col)
			u.mid("AB"[i],x+18,240,38,23,INK,u.mono)
			u.label(l.NAMES[l.skill][i],x+72,240,25,TEXT,u.bold)
			u.label("已选   ✓" if selected==i else "点击选用",x+640,241,18,col if selected==i else DIM,u.bold)
	else:
		var area=b.zoom_region() if live else Rect2(120,50,720,405)
		u.panel(32,212,941,533,PANEL,color,8,2)
		u.draw_texture_rect_region(a.ring.get_texture(),Rect2(35,215,935,527),area)
		u.panel(992,212,576,533,PANEL,EDGE,9)
		u.label(book.by_id[l.IDS[l.skill]].title,1024,257,32,TEXT,u.bold)
		u.label(l.INPUTS[l.skill],1390,258,20,DIM,u.bold)
		for i in 2:
			button(u,"pick"+str(i),"AB"[i]+"     "+l.NAMES[l.skill][i],1024,304+i*68,512,i==selected,COLORS[i],56)
		u.rect(1024,451,512,1,EDGE)
		if live:
			button(u,"partner","F2    对手 · "+b.AI_NAMES[a.behavior],1024,477,248)
			button(u,"cast","Enter    释放本招",1287,477,249,true,color)
			u.label("A / D   移动      W   跳跃      S   下蹲      空格   防御",1024,563,19,TEXT)
			u.label("J / K   拳脚       U / I   重击       L / O   技能",1024,604,19,TEXT)
			u.label("1 – 6   选招       Q   换方案       R   重置位置",1024,645,19,DIM)
			u.label("无限生命与能量     /     训练场判定",1024,700,18,A,u.bold)
		else:
			u.label("特效序列     /     6 帧",1024,488,20,DIM,u.bold)
			strip(u,l,selected,1024,523,82)
			u.label("A / B   切换方案       ←  →   选择招式",1024,652,19,TEXT)
			u.label("按 Tab 进入实战，试试你选的组合",1024,699,19,DIM)
	if split:
		for i in 2:
			var x=32+i*778
			u.panel(x,710,758,68,PANEL,EDGE,7)
			u.label("序列  "+"AB"[i],x+20,744,18,COLORS[i],u.bold)
			strip(u,l,i,x+123,714,60,39)
	var y=805 if split else 784
	var total=l.duration(b)
	if live:
		u.label("实战记录",35,y,21,A,u.bold)
		u.label("   →   ".join(b.history) if b.history.size() else "等待出招",172,y,20,TEXT)
		u.label("命中   %d     /     伤害   %d     /     格挡   %d"%[a.hits,a.damage,a.blocks],1140,y,20,B,u.bold)
	else:
		var progress=clampf(float(a.clock)/total,0,1)
		var phase="准备" if l.fx.index<0 else "蓄势" if l.fx.strike<0 else "命中" if l.fx.contact>=0 else "出招"
		if a.hits>0 and (l.fx.index<0 or l.fx.contact>16): phase="收招"
		if l.fx.grab>0: phase="抛摔"
		if l.fx.slam>=0: phase="落地"
		u.label("暂停" if b.rest else phase,34,y,20,A,u.bold)
		u.rect(124,y-3,1212,6,EDGE)
		u.rect(124,y-3,1212*progress,6,color)
		u.draw_circle(Vector2(124+1212*progress,y),7,color)
		u.mid("%03d / %03d F"%[a.clock,total],1358,y,211,19,TEXT,u.mono)
	button(u,"pause","P   继续" if b.rest else "P   暂停",32,838,147,b.rest)
	button(u,"step",".   单帧",191,838,134)
	button(u,"rate","F   "+["1.0×","0.5×","0.25×"][l.rate],337,838,161,l.rate>0)
	button(u,"replay","R   重置" if live else "空格   重播",510,838,163)
	if live: button(u,"swap","Q   切换 A/B",685,838,180)
	else: button(u,"loop","T   循环播放" if l.looping else "T   播放一次",685,838,180,l.looping)
	button(u,"mute","M   已静音" if a.muted else "M   音效开",877,838,168)
	button(u,"save",["保存六招选择","已保存","读取其他窗口新档","已同步，请重新选择","保存失败，请重试"][l.save_status],1057,838,223,l.save_status==1)
	button(u,"toggle","Tab   双屏对比" if live else "Tab   进入实战",1292,838,276,true,B)
	u.label("实战可用原出招组合，或按 Enter 直接释放当前招式。" if live else "1 – 6 选招      A / B 选方案      V 切换单屏与双屏      单帧会自动暂停",34,923,18,DIM)
	u.label("其他窗口已保存，点击上方按钮放弃本页改动" if l.save_status==2 else "保存后，下一局训练和对战会使用所选特效",1160,923,17,B if l.save_status==2 else DIM)

static func strip(u,l,i,x,y,w,gap=4):
	var current=l.fx.frame(i) if l.fx.index==l.skill else -1
	for j in 6:
		var left=x+j*(w+gap)
		var hot=current==j
		u.panel(left,y,w,w,Color("263852") if hot else INK,COLORS[i] if hot else Color.TRANSPARENT,5,2)
		u.draw_texture_rect_region(l.fx.sheets[l.skill],Rect2(left+2,y+2,w-4,w-4),l.fx.cells[l.skill][i*6+j][0])
