extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const BADGE=Color(0.04,0.06,0.12,0.92)
const NOTES=["提前 3 帧到位","随拳到位","最后 3 帧发力","晚 2 帧到位"]

static func message(b):
	var s=b.chase
	var i=b.focus
	if s.DIST[b.choices[4]]==0: return "当前原地接拳，切回追击距离可选 C"
	if b.stun.contact[i]>=0: return "两拳接触间隔 %d F   ·   "%b.stun.contact[i]+s.outcome(b,i)
	if s.sampled[i]: return s.detail(b,i)
	if b.finished: return s.outcome(b,i)
	return "按 J 比较迈步时机" if not b.running else b.stun.message(b)

static func track(u,b,i,x,y,w):
	var s=b.chase
	var start=b.START[b.choices[0]].size()
	var dx=float(w)/(start+2)
	var col=u.LANES[i]
	for j in range(1,start+3):
		var step=s.fraction(i,start,j)-s.fraction(i,start,j-1)
		if s.DIST[b.choices[4]]==0: step=0.0
		var height=maxf(2.0,step*44)
		var px=x+(j-1)*dx
		u.rect(px,y-18,dx-2,20,Color("303c51"))
		if step>0: u.rect(px,y+2-height,dx-2,height,col)
		if j==start: u.rect(px,y-22,dx-2,3,GOLD)
		if s.elapsed[i]==j:
			u.rect(px,y+4,dx-2,3,TEXT)

static func caption(u,b,i,x,y,w):
	var s=b.chase
	var col=u.LANES[i]
	u.panel(x+10,y+10,260,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,col,u.mono)
	u.label(s.STYLES[i],x+48,y+27,17,TEXT,u.bold)
	u.label(NOTES[i],x+140,y+27,15,col,u.bold)
	u.panel(x+w-158,y+10,148,35,BADGE,Color.TRANSPARENT,6)
	var ink=MINT if b.caught[i] else GOLD if s.sampled[i] else TEXT
	u.mid(s.outcome(b,i),x+w-158,y+27,148,17,ink,u.bold)
	var y0=y+(251 if w==596 else 535)
	u.panel(x+12,y0,w-24,40,BADGE,Color.TRANSPARENT,5)
	track(u,b,i,x+25,y0+28,w-257)
	var info="等待第二拳"
	if s.sampled[i]: info="首次判定已走 %d px"%s.first_stride[i]
	elif b.stun.cancel.launched[i]>=0:
		var a=b.lanes[i]
		var moved=roundi((a.fighters[0].x-a.push.fighter_x)*a.push.face)
		info="判定前 %d F   ·   %d px"%[b.START[b.choices[0]].size()-s.elapsed[i],moved]
	elif b.finished: info=s.outcome(b,i)
	u.mid(info,x+w-221,y0+20,204,16,TEXT,u.bold)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	var s=b.chase
	u.panel(1246,92,326,814,Color("151c29"),EDGE,11)
	u.label("追击时机",1266,124,21,TEXT,u.bold)
	u.label("起手 %d F"%b.START[b.choices[0]].size(),1410,124,16,MINT,u.bold,140,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("%s %s  %d px    ·    击退 %d px"%[b.LETTERS[b.choices[4]],s.NAMES[b.choices[4]],s.DIST[b.choices[4]],s.knockback()],1266,158,15,SOFT)
	for i in 4:
		var y=181+i*106
		var col=u.LANES[i]
		var over=u.hit("lane"+str(i),1262,y,294,98,"选用并放大，按 L 返回四格")
		var on=b.focus==i
		u.panel(1262,y,294,98,Color(col,0.17) if on else Color("1b2536"),col if over or on else EDGE,8)
		if on: u.rect(1262,y+11,4,76,col)
		u.label(b.LETTERS[i],1276,y+20,17,col,u.mono)
		u.label(s.STYLES[i],1300,y+20,17,TEXT,u.bold)
		u.label(NOTES[i],1400,y+20,15,col,u.bold,140,HORIZONTAL_ALIGNMENT_RIGHT)
		track(u,b,i,1277,y+57,265)
		var touch=b.stun.contact[i]
		u.label(s.outcome(b,i),1277,y+80,15,MINT if b.caught[i] else GOLD if s.sampled[i] else SOFT,u.bold)
		var info="间隔 %d F"%touch if touch>=0 else s.detail(b,i) if s.sampled[i] else ""
		u.label(info,1380,y+80,14,SOFT,u.regular,160,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("柱高为每帧步幅   ·   白线为当前帧",1266,623,15,SOFT)
	u.label("橙线为第二拳首次判定",1266,651,15,GOLD)
	u.line(1265,672,1552,672,EDGE)
	u.chip("pause_early","判定前 3 帧暂停",1264,692,288,40,s.pause_early,MINT,"按 P 继续，按 N 走一帧")
	u.chip("freeze_range","判定帧暂停",1264,744,139,40,s.freeze,GOLD)
	u.chip("diagnostic","F3  判定框",1411,744,141,40,s.boxes,MINT)
	u.chip("stun_guard","恢复后自动格挡    "+("开" if b.stun.guard else "关"),1264,796,288,41,b.stun.guard,MINT)
	u.mid("N  逐帧    P  继续    →  综合实战",1264,871,288,15,SOFT)
