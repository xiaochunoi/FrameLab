extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const BADGE=Color(0.04,0.06,0.12,0.92)

static func ink(b,i):
	if b.caught[i]: return MINT
	return GOLD if b.chase.sampled[i] else TEXT

static func caption(u,b,i,x,y,w):
	var s=b.chase
	var col=u.LANES[i]
	u.panel(x+10,y+10,218,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,col,u.mono)
	u.label(s.NAMES[i],x+49,y+27,17,TEXT,u.bold)
	u.label("%d px"%s.DIST[i],x+151,y+27,16,col,u.mono)
	u.panel(x+w-158,y+10,148,35,BADGE,Color.TRANSPARENT,6)
	u.mid(s.outcome(b,i),x+w-158,y+27,148,17,ink(b,i),u.bold)
	var y0=y+(256 if w==596 else 541)
	u.panel(x+12,y0,w-24,34,BADGE,Color.TRANSPARENT,5)
	var pair=b.lanes[i].fighters
	var space=s.separation[i] if s.sampled[i] else roundi(absf(pair[0].x-pair[1].x))
	u.label(("出拳间距  " if s.sampled[i] else "当前间距  ")+"%d px"%space,x+27,y0+17,15,SOFT)
	u.label(s.detail(b,i),x+w-244,y0+17,16,ink(b,i),u.bold,215,HORIZONTAL_ALIGNMENT_RIGHT)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	var s=b.chase
	u.panel(1246,92,326,814,Color("151c29"),EDGE,11)
	u.label("第二拳追击距离",1265,124,20,TEXT,u.bold)
	u.label("首拳击退 %d px    ·    硬直 %d F"%[s.knockback(),b.stun.LENGTH[b.choices[3]]],1265,159,16,SOFT)
	for i in 4:
		var y=183+i*102
		var col=u.LANES[i]
		var over=u.hit("lane"+str(i),1262,y,294,93,"选用并放大，按 L 返回四格")
		var on=b.focus==i
		u.panel(1262,y,294,93,Color(col,0.17) if on else Color("1b2536"),col if over or on else EDGE,8)
		if on: u.rect(1262,y+11,4,71,col)
		u.label(b.LETTERS[i],1276,y+22,17,col,u.mono)
		u.label(s.NAMES[i],1301,y+22,17,TEXT,u.bold)
		u.label("%d px"%s.DIST[i],1430,y+22,16,col,u.mono,110,HORIZONTAL_ALIGNMENT_RIGHT)
		u.rect(1277,y+43,262,7,EDGE)
		u.rect(1277,y+43,s.DIST[i]*3.3,7,col)
		u.rect(1277+s.knockback()*3.3,y+39,3,15,TEXT)
		u.label(s.outcome(b,i),1277,y+72,15,ink(b,i),u.bold)
		if s.sampled[i]: u.label(s.detail(b,i),1375,y+72,14,SOFT,u.regular,164,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("色条为追击上限，白线为击退距离",1266,605,15,SOFT)
	u.line(1265,630,1552,630,EDGE)
	u.label("首拳击退",1265,662,17,TEXT,u.bold)
	u.label("像素  /  px",1420,662,15,SOFT,u.regular,128,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		u.chip("push"+str(i),str(s.Push.GROUPS[0][i][0]),1264+74*i,690,66,38,s.push_id==i,MINT,"切换四组共同的击退距离")
	u.chip("diagnostic","F3  判定框",1264,745,139,41,s.boxes,MINT)
	u.chip("freeze_range","第二拳暂停",1411,745,141,41,s.freeze,GOLD,"停在第二拳首次判定，按 N 逐帧")
	u.chip("stun_guard","恢复后自动格挡    "+("开" if b.stun.guard else "关"),1264,801,288,42,b.stun.guard,GOLD)
	u.mid("选好后按 J   ·   → 进入综合实战",1264,873,288,15,SOFT)
