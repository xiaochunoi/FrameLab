extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const PANEL=Color("151c29")
const BADGE=Color(0.04,0.06,0.12,0.92)

static func paint(g):
	var b=g.links
	var u=g.ui
	var a=b.lanes[0]
	var live=b.live
	var v=b.choices
	var c=live.gate
	var startup=b.START[v[0]].size()
	var name=[b.NAMES[v[0]],b.inputs.NAMES[v[1]],c.NAMES[v[2]],b.stun.NAMES[v[3]],b.chase.NAMES[v[4]],b.chase.STYLES[v[5]]]
	var detail=["起手 %d F"%startup,["仅当帧","4 F","8 F","全程"][v[1]],c.range_label(v[2]),"%d F"%b.stun.LENGTH[v[3]],"%d px"%b.chase.DIST[v[4]],["早 3 F","同步","末 3 F","晚 2 F"][v[5]]]
	u.draw_texture_rect(g.ring.get_texture(),Rect2(28,92,1200,675),false)
	u.draw_rect(Rect2(28,92,1200,675),EDGE,false,2)
	u.panel(46,109,1164,53,BADGE,EDGE,8)
	u.label("大肥鱼    /    P1",68,136,18,MINT,u.bold)
	var mode="综合实战     ·     远距起步" if b.wide_start else "综合实战     ·     无限生命"
	u.mid("已暂停" if g.paused else mode,384,136,488,17,TEXT,u.bold)
	u.label("玄角    /    BOSS",950,136,18,GOLD,u.bold,236,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(46,676,1164,71,BADGE,EDGE,8)
	var state=live.hint(b)
	if a.kit.shown(a.fighters[0])!="": state=a.kit.status(a,a.fighters[0])
	if a.sprint.action!="": state=a.sprint.label_text(u.studio)
	if a.flight.action!="": state=a.flight.label_text(u.studio)
	u.label(state,68,711,22,MINT if live.combo else GOLD,u.bold)
	var gap="%d F"%live.gap if live.gap>=0 else "—"
	var launch="%d F"%c.launched[0] if c.launched[0]>=0 else "—"
	u.label("接拳  "+launch,312,711,17,TEXT)
	u.label("两拳间隔  "+gap,487,711,17,TEXT)
	u.label("命中  %d"%a.hits,736,711,17,TEXT)
	u.label("被挡  %d"%a.blocks,887,711,17,TEXT)
	u.label("伤害  %d"%a.damage,1034,711,17,TEXT)
	u.panel(28,779,1200,129,PANEL,EDGE,10)
	u.chip("punch","J  自动两拳" if live.automatic else "J  出拳 / 接拳",47,795,182,43,true,MINT,"出拳",true)
	u.chip("replay","空格  重试",241,795,143,43,false)
	u.chip("pause","P  继续" if g.paused else "P  暂停",397,795,121,43,g.paused)
	u.chip("step","N  走一帧",531,795,129,43,false)
	u.label("速度",702,816,16,SOFT)
	for j in 4:
		u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],768+111*j,795,104,43,g.speed==j)
	u.chip("freeze_hit","H  首拳暂停",47,854,182,38,b.freeze_first,MINT)
	u.label("A/D 跑   W 跳   S 防   Shift 闪   Ctrl 蹲   K " + u.studio.book.current().title,249,873,16,TEXT)
	u.label("按 I 切换手动，自己控制第二拳" if live.automatic else "连按两次 J，第二次按键可以提前",758,873,16,MINT,u.bold)
	u.label("← →  切换页面      ↑ ↓  选参数      Enter  进入对应对比页      R  复位并保留配置",39,935,16,SOFT)
	u.panel(1246,92,326,814,PANEL,EDGE,11)
	u.label("当前组合",1266,127,21,TEXT,u.bold)
	u.label("点击修改",1430,127,15,SOFT,u.regular,120,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in v.size():
		var y=150+67*i
		var col=u.LANES[v[i]]
		var hover=u.hit("edit"+str(i),1262,y,294,61,"返回对比页更换方案")
		var on=i==live.cursor or hover
		u.panel(1262,y,294,61,Color(col,0.1) if on else Color("1b2536"),col if on else EDGE,8)
		u.label(b.Tabs.NAMES[i],1277,y+15,14,SOFT)
		u.label(b.LETTERS[v[i]],1277,y+42,18,col,u.mono)
		u.label(name[i],1304,y+42,18,TEXT,u.bold)
		u.label(detail[i],1410,y+42,16,col,u.bold,130,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("首次判定" if live.automatic else "最早判定",1266,575,18,TEXT,u.bold)
	var elapsed=live.auto_frame(b)+startup
	var stop=b.seq.hit_stops()
	var margin=b.stun.LENGTH[v[3]]+stop.y-stop.x-elapsed
	u.label("间隔 %d F"%(stop.x+elapsed),1410,575,17,GOLD,u.bold,140,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("停顿 %d  +  回收 %d  +  起手 %d"%[stop.x,live.auto_frame(b),startup],1266,609,16,SOFT)
	var tip="首次判定时剩 %d F 硬直"%margin if margin>0 else "同帧可防" if margin==0 else "提前 %d F 恢复"%-margin
	u.label(tip,1266,645,17,MINT if margin>0 else GOLD,u.bold)
	u.line(1265,680,1552,680,EDGE)
	u.label("Boss 行为",1266,714,18,TEXT,u.bold)
	u.chip("live_guard","恢复后立即格挡",1264,745,289,42,not live.spar and b.stun.guard,MINT)
	u.chip("live_idle","静止",1264,797,139,40,not live.spar and not b.stun.guard,MINT)
	u.chip("live_spar","主动对战",1413,797,140,40,live.spar,GOLD)
	u.mid("首拳击退 %d px    ·    点追击距离调整"%b.chase.knockback(),1264,871,289,15,SOFT)
