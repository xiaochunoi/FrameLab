extends RefCounted
const Power=preload("res://battle/force_overlay.gd")
const Stride=preload("res://battle/stride_overlay.gd")
const Chase=preload("res://battle/chase_overlay.gd")
const Stun=preload("res://battle/stun_overlay.gd")
const Cancel=preload("res://battle/cancel_overlay.gd")
const Windows=preload("res://battle/input_overlay.gd")
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const PANEL=Color("151c29")
const BADGE=Color(0.04,0.06,0.12,0.9)

static func paint(g):
	var u=g.ui
	var b=g.links
	var lane=b.lanes[b.focus]
	var experiment=b.testing_input
	var cancel=b.testing_cancel
	var stun=b.uses_gate
	var names=b.chase.STYLES if b.testing_stride else b.chase.NAMES if b.testing_chase else b.stun.NAMES if stun else b.cancels.NAMES if cancel else b.inputs.NAMES if experiment else b.NAMES
	u.rect(0,0,1600,74,Color("121925"))
	u.line(0,73,1600,73,EDGE)
	u.chip("links_panel","‹ 普通实战",28,16,95,42,false,MINT,"返回原来的实战设置")
	if b.testing_force:
		u.mid("全身发力   /   8 张原画",130,37,216,18,GOLD,u.bold)
	else:
		for r in 4:
			u.chip("row"+str(r),"%d 帧"%[4,6,8,12][r],130+56*r,17,51,40,r==b.seq.row,u.LANES[r],"切换原画组并复位")
	preload("res://battle/trial_tabs.gd").draw(g)
	if b.playing:
		u.chip("manual","I  自动接拳" if b.live.automatic else "I  手动接拳",1110,17,180,40,true,MINT,"切换接拳方式并复位")
	else:
		u.chip("links_grid","L 放大" if g.compare else "L 四格",1110,17,88,40,g.compare,MINT,"保留四组进度")
		u.chip("links_cycle","K 切换",1205,17,88,40,false,MINT,"切换单屏方案")
	u.chip("swap","X 换边",1301,17,80,40,false)
	u.chip("muted","M 静音" if g.muted else "M 音效",1388,17,95,40,g.muted,GOLD)
	u.chip("reset","R 复位",1490,17,82,40,false,MINT,"重新摆位，清空两拳输入")
	if b.playing:
		preload("res://battle/combo_overlay.gd").paint(g)
		return
	if g.compare:
		for i in 4:
			var x=28+(i%2)*604
			var y=92+(i/2)*302
			u.draw_texture_rect(g.views[i].get_texture(),Rect2(x,y,596,296),false)
			var over=u.hit("lane"+str(i),x,y,596,296,"放大这一组，按 L 回到四格")
			u.draw_rect(Rect2(x,y,596,296),u.LANES[i] if over or b.focus==i else EDGE,false,3 if b.focus==i else 2)
			caption(u,b,i,x,y,596)
	else:
		u.draw_texture_rect(g.ring.get_texture(),Rect2(28,92,1200,675),false)
		u.draw_rect(Rect2(28,92,1200,675),EDGE,false,2)
		caption(u,b,b.focus,28,92,1200)
	if b.testing_force:
		Power.controls(g)
		return
	u.panel(28,700,1200,59,BADGE,EDGE,8)
	var col=u.LANES[b.focus]
	var state="已暂停" if g.paused else "本组结束" if b.finished else "进行中" if b.running else "准备"
	u.label(state,48,729,17,MINT,u.bold)
	u.label("已选  "+b.LETTERS[b.focus]+"  "+names[b.focus],165,729,17,col,u.bold)
	u.label("命中  %d / %d"%[lane.hits,lane.swings],395,729,17,TEXT)
	u.label("伤害  %d"%lane.damage,556,729,17,TEXT)
	var msg="按 J 演示两拳" if b.auto_link else "先按 J 出拳，再按 J 接拳"
	if not (stun or cancel or experiment) and (b.running or b.finished):
		msg="自动接拳中" if b.auto_link else "再按 J 接拳"
		if b.queued and not b.auto_link: msg="%d / 4 组赶上接拳"%b.accepted.count(true)
		if lane.swings==2: msg="第二拳出手"
		if b.gaps[b.focus]>0: msg="两次命中相隔  %d F   ·   %d ms"%[b.gaps[b.focus],roundi(b.gaps[b.focus]*1000.0/60)]
		elif b.finished: msg=b.beat(b.focus)
	if b.testing_stride: msg=Stride.message(b)
	elif b.testing_chase: msg=b.chase.detail(b,b.focus) if b.running or b.finished else "按 J 对比四组追击距离"
	elif stun: msg=b.stun.message(b)
	elif cancel: msg=Cancel.message(b)
	elif experiment: msg=Windows.message(b)
	u.label(msg,715,729,18,GOLD,u.bold,485,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(28,779,1200,129,PANEL,EDGE,10)
	var automatic=b.cancels.mode!=b.cancels.MANUAL if cancel else b.inputs.timed if experiment else b.auto_link
	if stun: automatic=b.stun.cancel.mode!=b.cancels.MANUAL
	u.chip("punch","J   演示两拳" if automatic else "J   出拳 / 接拳",47,795,182,43,true,MINT,"手动时按两次 J，对比每组结果",true)
	u.chip("replay","空格   重试",241,795,143,43,false)
	u.chip("pause","P   继续" if g.paused else "P   暂停",397,795,121,43,g.paused)
	u.chip("step","N   走一帧",531,795,129,43,false)
	u.label("速度",702,816,16,SOFT)
	for j in 4:
		u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],768+111*j,795,104,43,g.speed==j)
	var mode="手动接拳" if not automatic else "定时演示" if experiment else "自动接拳"
	if stun: mode="自动接拳" if automatic else "手动接拳"
	if cancel: mode=["最早取消","手动接拳","同帧输入"][b.cancels.mode]
	u.chip("manual","I   "+mode,47,853,182,39,true,GOLD,"切换手动与演示模式并复位")
	u.chip("repeat","循环两拳",241,853,143,39,b.looping,MINT,"四组完成后重新开始")
	u.chip("freeze_hit","H   首拳暂停",397,853,158,39,b.freeze_first,MINT,"首拳命中自动暂停，按 N 逐帧")
	if stun:
		u.label("按 I 试手动接拳   ·   [ ] 调整取消时机" if automatic else "连按两次 J   ·   出手窗口 "+b.cancels.range_label(b.choices[2])+"   ·   "+b.cancels.buffer_label(),580,873,16,SOFT)
	elif cancel:
		u.label(["各组在允许范围内最多提前 3 帧按键","手动按两次 J，观察预存、过期和实际出手","四组同一帧按键，[ ] 调整时机"][b.cancels.mode],580,873,16,SOFT)
	elif experiment:
		u.label("按 J 演示，[ ] 调整按键时机，按 I 回到手动" if automatic else "连按两次 J 试接拳，按 I 切换定时演示",580,873,16,SOFT)
	else:
		u.label("按 I 切换手动接拳，试试第二次按 J 的时机" if b.auto_link else "手动模式  ·  第二次按 J 可提前输入，错过后按空格重试",580,873,16,SOFT)
	var note="← →  切换页面      ↑ ↓  选择方案      L  四格 / 单屏      选中的方案会带入后续对比和综合实战"
	u.label(note,39,935,16,SOFT)
	u.label("F10  返回实战" if b.moving_trial else "F5  返回实战" if stun else "F12  返回实战" if cancel else "F11  返回实战" if experiment else "F10  返回实战",1030,935,16,SOFT,u.bold)
	if b.testing_stride: Stride.sidebar(g)
	elif b.testing_chase: Chase.sidebar(g)
	elif stun: Stun.sidebar(g)
	elif cancel: Cancel.sidebar(g)
	elif experiment: Windows.sidebar(g)
	else: sidebar(g)

static func caption(u,b,i,x,y,w):
	if b.testing_force:
		Power.caption(u,b,i,x,y,w)
		return
	if b.testing_stride:
		Stride.caption(u,b,i,x,y,w)
		return
	if b.testing_chase:
		Chase.caption(u,b,i,x,y,w)
		return
	if b.testing_stun:
		Stun.caption(u,b,i,x,y,w)
		return
	if b.testing_cancel:
		Cancel.caption(u,b,i,x,y,w)
		return
	if b.testing_input:
		Windows.caption(u,b,i,x,y,w)
		return
	var col=u.LANES[i]
	u.panel(x+10,y+10,145,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+22,y+27,16,col,u.mono)
	u.label(b.NAMES[i],x+49,y+27,17,TEXT,u.bold)
	u.panel(x+w-141,y+10,131,35,BADGE,Color.TRANSPARENT,6)
	u.mid(b.beat(i),x+w-141,y+27,131,17,MINT if b.gaps[i]>0 else col,u.bold)
	if b.first_at>=0 and (not b.finished or b.gaps[i]>0):
		var t=b.lanes[i].clock-b.first_at
		u.panel(x+10,y+254,95,32,BADGE,Color.TRANSPARENT,5)
		u.mid("%02d / %02d F"%[mini(t,b.gap(i)),b.gap(i)],x+10,y+270,95,15,col,u.mono)

static func sidebar(g):
	var u=g.ui
	var b=g.links
	u.panel(1246,92,326,814,PANEL,EDGE,11)
	u.label("两拳间隔",1266,126,21,TEXT,u.bold)
	u.label("60 帧 / 秒",1420,126,15,SOFT,u.mono,130,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("从第一拳命中到第二拳命中",1266,162,16,SOFT)
	for i in 4:
		var y=191+134*i
		var col=u.LANES[i]
		var on=b.focus==i
		var hover=u.hit("lane"+str(i),1262,y,294,122,"放大并跟听 "+b.NAMES[i])
		u.panel(1262,y,294,122,Color(col,0.17) if on else Color("1b2536"),col if hover or on else EDGE,8)
		if b.focus==i: u.rect(1262,y+11,4,100,col)
		u.label(b.LETTERS[i],1276,y+23,17,col,u.mono)
		u.label(b.NAMES[i],1300,y+23,18,TEXT,u.bold)
		u.label("%d F"%b.gap(i),1450,y+23,17,col,u.mono,90,HORIZONTAL_ALIGNMENT_RIGHT)
		u.label(b.NOTES[i],1276,y+53,15,SOFT)
		var stop=b.seq.hit_stops().x
		var dx=263.0/b.gap(0)
		var t=b.lanes[i].clock-b.first_at if b.first_at>=0 else -1
		for j in b.gap(i):
			var ink=SOFT if j<stop else col if j<stop+b.CUT[i] else GOLD
			u.rect(1276+j*dx,y+77,dx-1,8,TEXT if t==j else ink)
		var detail="回收 %d F  +  起手 %d F"%[b.CUT[i],b.START[i].size()]
		if b.gaps[i]>0: detail="实测 %d F  ·  "%b.gaps[i]+("硬直内命中" if b.caught[i] else "回架后命中")
		elif b.running or b.finished: detail=b.beat(i)
		u.label(detail,1276,y+103,15,col,u.bold)
	u.label("灰色   首拳命中停顿  %d F"%b.seq.hit_stops().x,1268,759,16,SOFT)
	u.label("组色   第一拳回收",1268,795,16,MINT)
	u.label("橙色   第二拳起手",1268,831,16,GOLD)
	u.mid("↑ ↓ 选方案   ·   点击放大",1262,873,294,16,TEXT,u.bold)
