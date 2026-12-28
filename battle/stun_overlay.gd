extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const BADGE=Color(0.04,0.06,0.12,0.92)

static func result_color(b,i):
	if b.stun.contact[i]<0: return TEXT
	return MINT if b.caught[i] else GOLD

static func track(u,b,i,x,y,w):
	var s=b.stun
	var elapsed=b.lanes[i].clock-b.first_at-s.boss_stop
	var tick=s.contact[i]-s.boss_stop if s.contact[i]>=0 else elapsed
	var n=maxi(22,s.cancel.CLOSE[s.window]+b.START[b.choices[0]].size()+3+b.seq.hit_stops().x-b.seq.hit_stops().y)
	var dx=float(w)/n
	for j in n:
		var color=u.LANES[i] if j<s.LENGTH[i] else Color("38455d")
		if b.first_at>=0 and j<tick and j<s.LENGTH[i]: color.a=0.46
		u.rect(x+dx*j,y,dx-1.5,9,color)
	if b.first_at>=0 and tick>=0 and tick<n:
		var mark=x+(tick+0.5)*dx
		u.rect(mark-3,y-4,6,17,BADGE)
		u.rect(mark-1.5,y-4,3,17,result_color(b,i))

static func caption(u,b,i,x,y,w):
	var s=b.stun
	u.panel(x+10,y+10,206,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,u.LANES[i],u.mono)
	u.label(s.NAMES[i],x+49,y+27,17,TEXT,u.bold)
	u.label("%d F"%s.LENGTH[i],x+149,y+27,16,u.LANES[i],u.mono)
	u.panel(x+w-153,y+10,143,35,BADGE,Color.TRANSPARENT,6)
	u.mid(s.outcome(b,i),x+w-153,y+27,143,17,result_color(b,i),u.bold)
	var y0=y+(256 if w==596 else 541)
	u.panel(x+12,y0,w-24,34,BADGE,Color.TRANSPARENT,5)
	track(u,b,i,x+24,y0+12,w-268)
	u.mid(s.detail(b,i),x+w-235,y0+17,218,15,TEXT,u.bold)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	var s=b.stun
	var manual=s.cancel.mode==s.cancel.MANUAL
	u.panel(1246,92,326,814,Color("151c29"),EDGE,11)
	u.label("Boss 受击硬直",1265,124,20,TEXT,u.bold)
	u.label("首拳",1465,124,16,SOFT,u.bold,85,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("%s %s  %s   ·   %s"%[b.LETTERS[s.window],s.cancel.NAMES[s.window],s.cancel.range_label(s.window),s.cancel.buffer_label()],1265,159,15,MINT,u.bold)
	for i in 4:
		var y=182+i*105
		var col=u.LANES[i]
		var over=u.hit("lane"+str(i),1262,y,294,96,"点击放大，按 L 返回四格")
		var selected=i==b.focus
		u.panel(1262,y,294,96,Color(col,0.17) if selected else Color("1b2536"),col if over or selected else EDGE,8)
		if b.focus==i: u.rect(1262,y+11,4,74,col)
		u.label(b.LETTERS[i],1276,y+20,17,col,u.mono)
		u.label(s.NAMES[i],1301,y+20,17,TEXT,u.bold)
		u.label("%d F   /   %d ms"%[s.LENGTH[i],roundi(s.LENGTH[i]*1000.0/60)],1398,y+20,15,col,u.mono,144,HORIZONTAL_ALIGNMENT_RIGHT)
		track(u,b,i,1276,y+42,265.0)
		u.label(s.outcome(b,i),1276,y+74,15,result_color(b,i),u.bold)
		var a=b.lanes[i]
		u.label("命中 %d  ·  格挡 %d"%[a.hits,a.blocks],1398,y+74,15,SOFT,u.regular,144,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("色条为硬直，灰格为可行动时间",1265,620,15,SOFT)
	u.label("白线在第二拳接触时停住",1265,647,15,SOFT)
	u.line(1265,668,1552,668,EDGE)
	u.label("第二拳出手时机",1265,698,17,TEXT,u.bold)
	u.label("手动" if manual else "自动",1465,698,16,MINT,u.bold,85,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in (1 if s.window==3 else 3):
		var f=s.cancel.OPEN[s.window]+j
		u.chip("stun"+str(f),"%d F"%f,1264+98*j,720,288 if s.window==3 else 91,39,not manual and f==s.launch_frame(),MINT,"停顿结束后第 %d 帧接第二拳"%f)
	u.chip("stun_guard","恢复后自动格挡    "+("开" if s.guard else "关"),1264,778,288,43,s.guard,GOLD,"关闭后可观察断连后再次命中")
	u.mid("选好后按 J   ·   L 回四格",1264,862,288,16,SOFT)
