extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const BADGE=Color(0.04,0.06,0.12,0.92)

static func message(b):
	var c=b.cancels
	if not b.running and not b.finished: return "按两次 J 试接拳" if c.mode==c.MANUAL else "按 J 对比四组"
	if c.zero<0: return "首拳未中" if b.finished else "第一拳起手"
	if c.age(b)<0: return "命中停顿  ·  剩余 %d 帧"%-c.age(b)
	var i=b.focus
	if b.gaps[i]>0: return "命中间隔 %d F  ·  "%b.gaps[i]+c.verdict(b,i)
	return "停顿后 %02d F  ·  "%c.age(b)+c.verdict(b,i)

static func timeline(u,b,i,x,y,w):
	var c=b.cancels
	var dx=w/18.0
	for j in range(1,19):
		var color=Color("39455c")
		if j>=c.OPEN[i] and j<=c.CLOSE[i]: color=u.LANES[i]
		elif j<c.OPEN[i] and j>=c.OPEN[i]-c.life+1: color=Color(u.LANES[i],0.35)
		u.rect(x+(j-1)*dx,y,dx-2,8,color)
	if c.zero<0: return
	var f=c.age(b)
	if f>=1 and f<=18 and b.running: u.rect(x+(f-0.5)*dx-1,y-4,2,16,TEXT)
	if c.pressed[i]>=0:
		var press=clampi(c.pressed[i]-c.zero,0,19)
		u.rect(x+clampf((press-0.5)*dx,-6,w+6)-4,y-6,8,5,GOLD)
	if c.launched[i]>0:
		var mark=x+(c.launched[i]-0.5)*dx
		u.rect(mark-4,y+9,8,5,MINT)

static func caption(u,b,i,x,y,w):
	var c=b.cancels
	var col=u.LANES[i]
	u.panel(x+10,y+10,213,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,col,u.mono)
	u.label(c.NAMES[i],x+48,y+27,17,TEXT,u.bold)
	u.label(c.range_label(i),x+137,y+27,16,col,u.mono)
	u.panel(x+w-148,y+10,138,35,BADGE,Color.TRANSPARENT,6)
	u.mid(c.verdict(b,i),x+w-148,y+27,138,17,MINT if c.launched[i]>0 else col,u.bold)
	var y0=y+(256 if w==596 else 541)
	u.panel(x+12,y0,w-24,34,BADGE,Color.TRANSPARENT,5)
	timeline(u,b,i,x+25,y0+13,w-260)
	u.mid(c.detail(b,i),x+w-226,y0+17,210,15,TEXT,u.bold)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	var c=b.cancels
	u.panel(1246,92,326,814,Color("151c29"),EDGE,11)
	u.label("后摇取消窗口",1264,124,20,TEXT,u.bold)
	u.label(c.buffer_label(),1400,124,16,MINT,u.bold,151,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("%s   ·   第二拳起手 %d F"%[b.NAMES[b.choices[0]],b.START[b.choices[0]].size()],1265,159,15,SOFT)
	for i in 4:
		var y=181+105*i
		var col=u.LANES[i]
		var hover=u.hit("lane"+str(i),1262,y,294,96,"点击放大，按 L 返回四格")
		var on=b.focus==i
		u.panel(1262,y,294,96,Color(col,0.17) if on else Color("1b2536"),col if hover or on else EDGE,8)
		if b.focus==i: u.rect(1262,y+11,4,74,col)
		u.label(b.LETTERS[i],1275,y+20,16,col,u.mono)
		u.label(c.NAMES[i],1301,y+20,17,TEXT,u.bold)
		u.label(c.range_label(i),1432,y+20,16,col,u.mono,110,HORIZONTAL_ALIGNMENT_RIGHT)
		timeline(u,b,i,1277,y+43,264)
		var desc="最早省 %d 帧"%(18-c.OPEN[i]) if i<3 else "不取消，正常收招后接拳"
		if b.running or b.finished: desc=c.detail(b,i)
		u.label(desc,1277,y+75,15,TEXT)
	u.label("浅色预存    亮色可出手    白线当前帧",1264,618,15,SOFT)
	u.label("橙标  按键",1264,647,15,GOLD,u.bold)
	u.label("绿标  第二拳出手",1390,647,15,MINT,u.bold)
	u.line(1264,670,1552,670,EDGE)
	u.chip("cancel_auto","最早出手",1264,687,139,39,c.mode==c.EARLIEST,MINT,"在预输入允许范围内最多提前 3 帧")
	u.chip("cancel_manual","手动接拳",1413,687,139,39,c.mode==c.MANUAL,MINT,"同一次按键发送到四组")
	u.chip("lead_more","←",1264,738,50,38,false,GOLD,"四组一起提前一帧输入")
	u.mid("同帧输入  %d F"%c.sample_frame,1316,757,180,16,GOLD if c.mode==c.SAME else SOFT,u.bold)
	u.chip("lead_less","→",1502,738,50,38,false,GOLD,"四组一起延后一帧输入")
	for j in 4:
		var f=[5,10,13,14][j]
		u.chip("cancel"+str(f),"%d F"%f,1264+j*74,792,66,38,c.mode==c.SAME and c.sample_frame==f,MINT,"四组在相同的逻辑帧收到第二次按键")
	u.mid("选好时机按 J   ·   L 切换四格",1262,867,294,15,SOFT)
