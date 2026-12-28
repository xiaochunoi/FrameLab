extends RefCounted
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const PANEL=Color("151c29")
const BADGE=Color(0.04,0.06,0.12,0.90)

static func caption(u,b,i,x,y,w):
	var a=b.lanes[i]
	var v=b.power
	var k=v.pose(a.fighters[0])
	var ink=u.LANES[i]
	u.panel(x+10,y+10,146,35,BADGE,Color.TRANSPARENT,6)
	u.label(b.LETTERS[i],x+23,y+27,17,ink,u.mono)
	u.label(v.NAMES[i],x+50,y+27,17,TEXT,u.bold)
	u.panel(x+w-143,y+10,133,35,BADGE,Color.TRANSPARENT,6)
	var phase="命中" if a.freeze_left.x>0 else v.PHASE[k]
	u.mid("%02d   %s"%[k+1,phase],x+w-143,y+27,133,16,GOLD if k==4 else TEXT,u.bold)

static func controls(g):
	var u=g.ui
	var b=g.links
	var v=b.power
	var a=b.lanes[b.focus]
	var k=v.pose(a.fighters[0])
	var accent=u.LANES[b.focus]
	u.panel(28,700,1200,120,BADGE,EDGE,9)
	for j in 8:
		var x=37+148*j
		var on=k==j
		var ink=GOLD if j==4 else accent
		var over=u.hit("pose_at"+str(j),x,708,139,104,"同步定位到第 %d 张原画，按 P 继续"%(j+1))
		u.panel(x,708,139,104,Color(ink,0.16) if on or over else PANEL,ink if on or over else EDGE,6)
		u.draw_texture_rect_region(v.strips[b.focus],Rect2(x+16,709,108,81),Rect2(j*384,0,384,288))
		u.mid("%02d   %s"%[j+1,v.PHASE[j]],x,797,139,15,ink if on or j==4 else SOFT,u.bold)
	u.chip("punch","J   重拳",28,834,137,42,true,MINT,"从头演示四种动作",true)
	u.chip("pause","P   继续" if g.paused else "P   暂停",173,834,115,42,g.paused)
	u.chip("step","N   走一帧",296,834,126,42,false)
	u.chip("repeat","循环播放",430,834,112,42,b.looping,MINT)
	u.chip("freeze_hit","H   命中暂停",550,834,156,42,b.freeze_first,GOLD)
	for j in 4:
		u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],738+124*j,834,116,42,g.speed==j)
	u.label("↑ ↓  选择动作     L  放大 / 四格     [  ]  切换原画     空格  重播     F10  返回实战",34,908,16,SOFT)
	u.chip("compare","G    恢复对打" if v.clean else "G    只看主角",1000,898,226,45,v.clean,MINT,"隐藏 Boss 和特效，关闭声音与镜头震动，保留命中停顿")
	u.label("点击上方原画可让四组同步暂停。先看第 3 张如何蓄力，再比较第 5 张的出拳。",34,936,15,SOFT)
	u.panel(1246,92,326,814,PANEL,EDGE,11)
	u.label("重心转移与全身发力",1265,126,21,TEXT,u.bold)
	u.label("固定节奏、伤害和命中反馈",1265,160,16,SOFT)
	for i in 4:
		var y=188+i*104
		var ink=u.LANES[i]
		var sel=b.focus==i
		var over=u.hit("lane"+str(i),1261,y,296,94,"放大 "+v.NAMES[i])
		u.panel(1261,y,296,94,Color(ink,0.14) if sel else Color("1b2536"),ink if over or sel else EDGE,8)
		u.label(b.LETTERS[i],1276,y+26,18,ink,u.mono)
		u.label(v.NAMES[i],1305,y+26,18,TEXT,u.bold)
		if sel: u.label("已选",1504,y+26,15,ink,u.bold)
		u.label(v.NOTES[i],1276,y+62,16,SOFT)
	u.line(1265,617,1551,617,EDGE)
	u.label("第 %d 张   ·   "%(k+1)+v.PHASE[k],1266,648,18,accent,u.bold)
	u.label("%02d F"%a.clock,1455,648,17,TEXT,u.mono,92,HORIZONTAL_ALIGNMENT_RIGHT)
	var status="按 J 出拳" if a.swings==0 else "出拳中"
	if a.hit_at>=0: status="第 %d F 命中    ·    伤害 %d"%[a.hit_at,a.damage]
	u.label(status,1266,685,16,TEXT)
	u.label("60 帧 / 秒    ·    命中停顿 5 F",1266,718,16,SOFT)
	u.chip("manual","I    腰部轨迹",1263,755,145,42,v.guide,MINT)
	u.chip("diagnostic","F3   判定框",1417,755,137,42,v.boxes,GOLD)
	u.label("虚线标记起势时的腰带位置",1265,828,15,SOFT)
	u.label("青点跟踪腰带，辅助观察重心转移",1265,857,15,SOFT)
	u.label("手工标记，仅供视觉参考",1265,884,15,SOFT)
