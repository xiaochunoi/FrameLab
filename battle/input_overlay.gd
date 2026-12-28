extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const RED=Color("ff9489")
const BADGE=Color(0.04,0.06,0.12,0.92)
const EDGE=Color("303a4d")

static func message(b):
	var d=b.inputs
	if d.last>=0:
		var diff=d.target-d.last
		return "最近按键  "+d.describe(diff)+"   ·   %d / 4 组接收"%b.accepted.count(true)
	if b.finished: return "未按第二次 J，按 J 再试"
	if d.timed: return "定时输入  ·  "+d.describe(d.lead)
	if not b.running: return "按 J 出第一拳，再按 J 接拳"
	var left=d.target-b.lanes[0].clock
	if left<0: return "窗口已关闭，按空格重试"
	return "距离接拳点  %02d 帧"%left if left else "现在按 J"

static func ink(b,i):
	if b.inputs.stored[i]>=0: return MINT
	if b.inputs.last>=0: return RED
	return TEXT

static func timeline(u,b,i,x,y,w):
	var d=b.inputs
	var t=b.lanes[i].clock
	var n=d.target+5
	var dx=float(w)/n
	var color=u.LANES[i]
	for j in n:
		var fill=color if j>=d.opens(i) and j<=d.target else Color("39455c")
		u.rect(x+j*dx,y,maxf(1,dx-1),8,fill)
	u.rect(x+d.target*dx,y-2,maxf(2,dx-1),12,GOLD)
	if b.running and t<n:
		u.rect(x+(t+0.5)*dx-1,y-4,2,16,TEXT)
	var pos=d.stored[i] if d.stored[i]>=0 else d.last
	if pos>=0:
		var cx=x+(mini(pos,n-1)+0.5)*dx
		u.rect(cx-3,y-4,6,16,BADGE)
		u.rect(cx-2,y-4,4,16,ink(b,i))

static func caption(u,b,i,x,y,w):
	var d=b.inputs
	u.panel(x+10,y+10,154,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,u.LANES[i],u.mono)
	u.label(d.NAMES[i],x+49,y+27,17,TEXT,u.bold)
	u.panel(x+w-145,y+10,135,35,BADGE,Color.TRANSPARENT,6)
	u.mid(d.status(b,i),x+w-145,y+27,135,16,ink(b,i),u.bold)
	var y0=y+(258 if w==596 else 542)
	u.panel(x+12,y0,w-24,32,BADGE,Color.TRANSPARENT,5)
	u.label("%d F"%(d.target-d.opens(i)+1),x+25,y0+16,15,u.LANES[i],u.mono)
	timeline(u,b,i,x+84,y0+12,w-112)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	var d=b.inputs
	u.panel(1246,92,326,814,Color("151c29"),EDGE,11)
	u.label("第二拳输入窗口",1264,124,20,TEXT,u.bold)
	u.label("60 帧 / 秒",1435,124,15,SOFT,u.mono,115,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("沿用 %s %s   ·   间隔 %d F"%[b.LETTERS[b.choices[0]],b.NAMES[b.choices[0]],b.gap(b.choices[0])],1265,158,16,SOFT)
	for i in 4:
		var y=182+106*i
		var col=u.LANES[i]
		var selected=b.focus==i
		var over=u.hit("lane"+str(i),1262,y,294,96,"单击放大，按 L 返回四格")
		u.panel(1262,y,294,96,Color(col,0.17) if selected else Color("1b2536"),col if over or selected else EDGE,8)
		if b.focus==i: u.rect(1262,y+11,4,74,col)
		u.label(b.LETTERS[i],1275,y+20,16,col,u.mono)
		u.label(d.NAMES[i],1300,y+20,17,TEXT,u.bold)
		var note=["不预存","可早 3 帧","可早 7 帧","从起手可存"][i]
		u.label(note,1414,y+20,15,col,u.bold,128,HORIZONTAL_ALIGNMENT_RIGHT)
		timeline(u,b,i,1276,y+42,264)
		u.label(d.summary(b,i),1276,y+73,15,ink(b,i))
	u.label("橙格为接拳点   ·   白线为当前帧",1265,619,15,SOFT)
	u.label("绿色已接收        红色未接收",1265,646,15,SOFT)
	u.line(1265,670,1552,670,EDGE)
	u.label("定时演示",1265,697,17,TEXT,u.bold)
	u.label("点选后按 J",1390,697,15,SOFT,u.regular,160,HORIZONTAL_ALIGNMENT_RIGHT)
	u.chip("lead_more","←",1264,721,52,38,false,GOLD,"提前一帧")
	u.mid(d.describe(d.lead),1324,740,169,17,GOLD,u.bold)
	u.chip("lead_less","→",1500,721,52,38,false,GOLD,"延后一帧")
	for j in 4:
		var id=["early5","early2","exact","late2"][j]
		var on=d.timed and d.lead==[5,2,0,-2][j]
		u.chip(id,["早 5 帧","早 2 帧","当帧","晚 2 帧"][j],1264+(j%2)*149,774+(j/2)*43,139,36,on,MINT,"使用相同的第二次按键比较四组")
	u.mid("I  切换手动 / 定时    L  四格",1262,875,294,15,SOFT)
