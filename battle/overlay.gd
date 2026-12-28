extends RefCounted
const Kick=preload("res://battle/camera_kick.gd")
const Impact=preload("res://battle/impact_frames.gd")
const Reaction=preload("res://battle/reactions.gd")
const Sequence=preload("res://sequence.gd")
const TEXT=Color("f0f5ff")
const SOFT=Color("a6b7ce")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const EDGE=Color("303a4d")
const PANEL=Color("151c29")

static func paint(g):
	if g.links.active:
		preload("res://battle/links_overlay.gd").paint(g)
		return
	var u=g.ui
	var s=g.seq
	var p=g.fighters[0]
	u.rect(0,0,1600,74,Color("121925"))
	u.line(0,73,1600,73,EDGE)
	u.chip("back","‹  研究室",28,16,108,42,false,MINT,"Tab  返回编辑器。两个页面共用时长、偏移与停顿")
	for r in 4:
		u.chip("row"+str(r),"%d 帧"%Sequence.COUNTS[r],147+62*r,17,57,40,r==s.row,u.LANES[r],"数字 1 至 4 选择重拳版本，从下一拳开始生效")
	for i in 2:
		u.chip("mode"+str(i),["独立原画","同源抽帧"][i],396+75*i,17,70,40,i==s.mode,MINT,"下一拳切换素材来源")
	preload("res://battle/trial_tabs.gd").draw(g)
	u.chip("compare","G  单屏" if g.layout=="compare" else "G  四格",1222,17,76,40,g.layout=="compare",MINT,"同时看四种基础反应")
	u.chip("trio","T  单屏" if g.layout=="trio" else "T  组合",1302,17,98,40,g.layout=="trio",GOLD,"将震退折腰与甩头后仰、收腹折腰同步比较")
	u.chip("swap","X  换边",1406,17,80,40,false,MINT,"交换左右站位并复位")
	u.chip("reset","R  复位",1492,17,80,40,true,MINT,"重新摆位、回血、清空统计，保留测试设置",true)
	if g.compare:
		draw_grid(g)
	else:
		u.draw_texture_rect(g.ring.get_texture(),Rect2(28,92,1200,675),false)
		u.draw_rect(Rect2(27,91,1202,677),EDGE,false,2)
		for i in 2:
			var c=g.fighters[i]
			var x=56+662*i
			var col=GOLD if i else MINT
			u.panel(x-7,107,496,70,Color(0.04,0.046,0.1,0.81),Color.TRANSPARENT,7)
			u.label("玄角    /    BOSS" if i else "大肥鱼    /    P1",x+10,129,19,TEXT,u.bold)
			u.label("无限生命" if c.immortal else "%d / %d"%[c.hp,c.max_hp],x+245,129,17,col,u.bold,225,HORIZONTAL_ALIGNMENT_RIGHT)
			u.rect(x+9,150,464,16,Color("442843"))
			for entry in [[c.trail,Color("f25860")],[c.hp,col]]:
				var width=464.0*entry[0]/c.max_hp
				u.rect(x+9+(464-width if i else 0),150,width,16,entry[1])
			for j in range(1,10):
				u.rect(x+9+46.4*j,150,2,16,Color(0,0,0,0.28))
		u.panel(571,108,114,61,Color("17182d"),Color("4b4963"))
		u.mid("已暂停" if g.paused else "∞",571,137,114,20 if g.paused else 42,TEXT,u.bold)
	if g.ended:
		u.panel(425,305,406,119,Color("17182d"),EDGE)
		u.mid("击倒 Boss" if not g.fighters[1].hp else "角色倒地",425,345,406,26,GOLD,u.bold)
		u.mid("按 R 复位继续",425,389,406,19,TEXT)
	var status="待机"
	if p.state=="heavy":
		var idx=g.recovery.frame(p,g.recovery.style)
		if g.layout=="recovery" and g.recoil.age(p)>0:
			status="解除停顿后  ·  第 %02d 帧"%g.recoil.age(p)
		elif idx<0: status="可行动"
		else: status="%d 帧  ·  %02d  %s"%[Sequence.COUNTS[p.last_row],idx+1,Sequence.PHASE[Sequence.PICKS[p.last_row][idx]]]
	else:
		status={"hurt":"受击","walk":"移动","guard":"防御","jump":"跳跃","dash":"闪身","down":"倒地"}.get(p.state,"待机")
		if p.state=="idle" and g.stance.action!="": status=g.ui.studio.poses[g.stance.action].title+"   "+"ABCD"[g.stance.row]
		if g.sprint.action!="": status=g.sprint.label_text(g.ui.studio)
		if g.flight.action!="": status=g.flight.label_text(g.ui.studio)
	if g.kit.shown(p)!="": status=g.kit.status(g,p)
	elif status=="待机": status="K  "+u.studio.book.current().title+"     − / =  换招"
	if g.stop>0: status+="  /  主角 %d  Boss %d F"%[g.freeze_left.x,g.freeze_left.y]
	u.panel(51,697,1154,51,Color(0.04,0.055,0.11,0.88),Color.TRANSPARENT,8)
	u.label(status,69,722,18,MINT,u.bold)
	var gap="间距  %d px"%roundi(absf(p.x-g.fighters[1].x))
	if g.layout=="recovery": gap="收招节奏"
	if g.layout=="recoil": gap="主角反冲"
	if g.layout=="push": gap="击退距离" if g.push.group==0 else "击退速度"
	u.label(gap,425,722,17,TEXT)
	u.label("命中  %d / %d"%[g.hits,g.swings],578,722,17,TEXT)
	u.label("格挡  %d"%g.blocks,735,722,17,TEXT)
	u.label("总伤害  %d"%g.damage,861,722,17,TEXT)
	u.label(g.last,1042,722,18,GOLD,u.bold,142,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(28,782,1200,124,PANEL,EDGE,10)
	u.chip("punch","J    重拳",48,798,158,43,true,MINT,"只在地面出拳，空中无攻击",true)
	u.chip("repeat","连续出拳",216,798,136,43,g.repeat,MINT,"收招后自动继续重拳，便于连续观察")
	u.chip("pause","P    继续" if g.paused else "P    暂停",383,798,126,43,g.paused)
	u.chip("step","N    走一帧",519,798,132,43,false,MINT,"暂停并推进一个 60 Hz 逻辑帧，包括命中停顿")
	u.label("速度",708,819,17,SOFT)
	for j in 4:
		u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],769+111*j,798,104,43,g.speed==j)
	u.label("音效 V",48,873,16,SOFT,u.bold)
	for i in g.sound.STYLES.size():
		u.chip("audio"+str(i),g.sound.STYLES[i],113+96*i,855,90,37,g.sound.style==i,GOLD,["保留原来的合成音效作对照","短促的拳峰脆响，快速收尾","增加低频拳感，保留稍长的冲击尾音"][i]+"。按 V 循环切换")
	u.chip("preview_audio","已静音   M" if g.muted else "B   试听",402,855,93,37,false,MINT,"按 M 取消静音" if g.muted else "只听当前命中音，不会出拳或改变时间轴")
	u.line(509,855,509,893,EDGE)
	u.label("特效 F",523,873,16,SOFT,u.bold)
	for i in Impact.NAMES.size():
		u.chip("fx"+str(i),Impact.NAMES[i],590+98*i,855,92,37,g.layout!="effects" and i==g.spark_style,Impact.TINT[i],"F 循环切换命中特效，暂停时可以直接换样式")
	u.chip("effects","E  单屏" if g.layout=="effects" else "E  特效对比",1084,855,124,37,g.layout=="effects",MINT,"固定⑤震退折腰，同步对比四种重拳特效")
	u.panel(1246,92,326,814,PANEL,EDGE,11)
	for i in 7:
		var id=["settings","timing","camera","push","recoil","recovery","links"][i]
		var action=id if i<2 else id+"_panel"
		u.chip(action,["实战","停顿","震动","击退","反冲","收招","衔接"][i],1254+45*i,106,41,39,g.panel==id,MINT,["Boss 行为、距离和生命","F4 命中停顿","F6 镜头震动","F7 击退","F8 主角反作用力","F9 重拳收招节奏","F10 两拳衔接对比"][i])
	if g.panel=="recovery":
		draw_recovery(g)
	elif g.panel=="recoil":
		draw_recoil(g)
	elif g.panel=="push":
		draw_push(g)
	elif g.camera_panel:
		draw_camera(g)
	elif g.timing_panel:
		draw_timing(g)
	else:
		draw_settings(g)
	draw_reactions(g)

static func draw_grid(g):
	var u=g.ui
	var c=g.fighters[1]
	var trio=g.layout=="trio"
	var effects=g.layout=="effects"
	var camera=g.layout=="camera"
	var push=g.layout=="push"
	var recovery=g.layout=="recovery"
	var recoil=g.layout=="recoil"
	var age=-1
	if effects:
		for a in g.fx:
			if a.player_hit: age=a.age
	for i in (3 if trio else 4):
		var large=trio and i==2
		var v=g.views[i]
		var style=v.get_child(0).reaction_override
		var x=28+(int(large) if trio else i%2)*604
		var y=92+(i%2 if trio else i/2)*302
		var col=Impact.TINT[i+1] if effects else (GOLD if large else u.LANES[i])
		var name=Impact.NAMES[i+1] if effects else Reaction.NAMES[style]
		var id="fx"+str(i+1) if effects else "pose"+str(style)
		var shortcut="E" if effects else ("T" if trio else "G")
		if camera:
			id="cam"+str(i+1)
			name=Kick.NAMES[i+1]
			shortcut="Q"
		if recovery:
			id="recovery"+str(i+1)
			name=g.recovery.NAMES[i+1]
			shortcut=","
		if recoil:
			id="recoil"+str(i+1)
			name=g.recoil.NAMES[i+1]
			shortcut="8"
		if push:
			id="push"+str(i)
			name=g.push.GROUPS[g.push.group][i][2]
			shortcut="Y"
		var hover=u.hit(id,x,y,596,v.size.y,"单击放大"+name+"，"+shortcut+" 返回对比")
		var area=Rect2(x,y,596,v.size.y)
		# At very long range the stage may be shorter than the large panel.
		var visible_h=mini(v.size.y,roundi(235*v.get_child(0).scale.y))
		if visible_h<v.size.y: u.draw_rect(area,PANEL)
		u.draw_texture_rect_region(v.get_texture(),Rect2(x,y+(v.size.y-visible_h)/2,596,visible_h),Rect2(0,0,596,visible_h))
		u.draw_rect(area,col if hover or large else EDGE,false,2)
		u.panel(x+10,y+10,135,35,Color(0.04,0.06,0.12,0.88),Color.TRANSPARENT,6)
		u.label(["A","B","C","D"][i] if effects or camera or push or recoil or recovery else "%02d"%style,x+21,y+27,16,col,u.mono)
		u.label(name,x+48,y+27,17,TEXT,u.bold)
		var beat=""
		if recovery:
			beat=g.recovery.beat(g.fighters[0],i+1)
			if beat=="":
				beat="可行动" if g.hits>0 and g.fighters[0].free_to_act() else "%d F"%g.recovery.duration(g.fighters[0],i+1)
			if beat=="可行动": col=MINT
		elif recoil:
			beat=g.recoil.beat(g.fighters[0],i+1)
		elif push:
			var row=g.push.GROUPS[g.push.group][i]
			var dx=g.push.travel(i,g.push.tick)
			var text="%d px  /  %d F"%[row[0],row[1]]
			if g.push.tick>=0:
				text="%4.1f px  ·  %.1f px/F"%[dx,g.push.speed(i)]
			u.panel(x+374,y+10,212,35,Color(0.04,0.06,0.12,0.88),Color.TRANSPARENT,6)
			u.mid(text,x+374,y+27,212,16,col,u.mono)
		elif camera:
			var length=Kick.duration(i+1,g.hit_pair.y if g.hit_at>=0 else g.selected_stops().y)
			var elapsed=g.clock-g.hit_at
			beat="%d F"%length
			if not g.jolt: beat="已关闭"
			elif g.hit_at>=0 and elapsed<length:
				var shift=g.camera_offset(i+1)
				beat="X%+d  Y%+d"%[shift.x,shift.y]
		elif effects:
			if g.reduced: beat="F2 已隐藏"
			elif age>=0 and age<12:
				beat="%02d / %02d F"%[age+1,Impact.LENGTH[i+1]] if age<Impact.LENGTH[i+1] else "已消散"
		elif c.state=="hurt":
			beat=Reaction.beat(style,c)
		if beat!="":
			u.panel(x+485,y+10,101,35,Color(0.04,0.06,0.12,0.88),Color.TRANSPARENT,6)
			u.mid(beat,x+485,y+27,101,17,col,u.bold)
		if not g.immortal[1] or not g.immortal[0]:
			u.panel(x+10,y+v.size.y-39,166,30,Color(0.04,0.06,0.12,0.88))
			u.mid("HP   %d   /   %d"%[g.fighters[0].hp,c.hp],x+10,y+v.size.y-24,166,15,TEXT,u.mono)
	if trio: draw_phases(u,c)

static func draw_phases(u,c):
	var t=c.tick*21/maxi(1,c.duration) if c.state=="hurt" else -1
	u.panel(632,543,596,147,PANEL,EDGE,8)
	for i in Reaction.PHASES.size():
		var phase=Reaction.PHASES[i]
		var x=649+191*i
		var on=t>=phase[0] and t<phase[1]
		var col=[u.LANES[0],u.LANES[1],GOLD][i]
		u.label("%02d – %02d F"%[phase[0]+1,phase[1]],x,568,16,col if on else SOFT,u.mono)
		u.label(phase[2],x,601,21,col if on else TEXT,u.bold)
		u.label(phase[3],x,634,16,SOFT)
		var w=180.0/(phase[1]-phase[0])
		for j in range(phase[0],phase[1]):
			u.rect(x+(j-phase[0])*w,661,w-3,8,col if j<=t else EDGE)

static func draw_reactions(g):
	var u=g.ui
	var c=g.fighters[1]
	u.label("Boss 受击   C",40,934,17,SOFT,u.bold)
	for i in Reaction.NAMES.size():
		var tint=GOLD if i in [0,Reaction.COMBINED] else u.LANES[i-1]
		u.chip("pose"+str(i),Reaction.NAMES[i],163+i*106,915,100,38,g.layout in ["","effects","camera","push","recoil","recovery"] and g.reaction==i,tint,Reaction.NOTES[i])
	u.chip("freeze_hit","H   命中暂停",808,915,158,38,g.freeze_hit,MINT,"重拳触发硬直时自动暂停，按 N 走一帧，P 继续")
	if c.state=="hurt":
		var show="同步对比" if g.compare else Reaction.beat(g.reaction,c)
		if g.freeze_left.y>0: show="停顿剩余 %d F"%g.freeze_left.y
		elif g.paused and g.compare: show="已暂停"
		u.label("%s  ·  %02d / %02d F"%[show,c.tick+1,c.duration],977,933,14,MINT,u.bold)
		for i in c.duration:
			var dx=113.0/c.duration
			u.panel(1155+dx*i,929,maxf(1,dx-1),11,MINT if i<=c.tick else EDGE,Color.TRANSPARENT,2)
	else:
		var info="A/D 双击跑  W 跳  S 防  空格冲刺  反向+空格撤步  1–4 切帧  Ctrl 蹲起  X 换边"
		if g.training: info="K  试招     − / =  换招     R  复位     Backspace  回招式库"
		if g.layout=="recovery": info="单击画面放大    ·    逗号键对比    ·    句号键切换"
		if g.layout=="recoil": info="点击画面放大   ·   8 四格对比   ·   9 切换单屏方案"
		if g.layout=="push": info="5 对比距离   ·   6 对比速度   ·   7 切换单屏方案"
		if g.layout=="camera": info="点击任意画面放大   ·   Q 四格对比   ·   0 开关震动"
		if g.layout=="effects": info="固定⑤震退折腰   ·   点击画面放大   ·   F 切换特效"
		if g.paused: info="已暂停    ·    按 N 逐帧，P 继续"
		if g.armor: info="Boss 霸体中，关闭霸体才能看到受击姿势"
		if g.behavior==1: info="持续格挡中，切换至静止或对战观察受击"
		var hint=u.detail if u.detail!="" else info
		if u.regular.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=284:
			u.label(hint,981,933,14,SOFT,u.regular,284)
		else:
			u.draw_multiline_string(u.regular,Vector2(981,929),hint,HORIZONTAL_ALIGNMENT_LEFT,284,13,2,SOFT,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)

static func draw_settings(g):
	var u=g.ui
	u.label("Boss 行为",1266,171,17,SOFT,u.bold)
	for i in 3:
		u.chip("ai"+str(i),["静止","格挡","对战"][i],1266+i*98,193,91,40,g.behavior==i,MINT,["不主动移动或出招，保留挨打反应","持续格挡，无自动反击或破防","主动接近，使用拳脚攻击"][i]+"。切换会复位")
	u.label("开场距离",1266,264,17,SOFT,u.bold)
	for i in 3:
		u.chip("distance"+str(i),["贴身","拳距","远距"][i],1266+i*98,285,91,39,g.spacing==i,MINT,"改为 %d px 间距并重置统计"%g.DISTANCES[i])
	var items=[
		["hp1","Boss 无限血量",g.immortal[1],"无限血量仍记录实际伤害和命中次数"],
		["hp0","玩家无限血量",g.immortal[0],"关掉后生命归零会结束本轮，按 R 重新开始"],
		["pinned","Boss 免击退",g.pinned,"独立控制命中后的位移，静止模式下可关掉测试击退"],
		["armor","Boss 霸体",g.armor,"仍可命中并造成伤害，Boss 不会被打断或进入硬直"],
		["diagnostic","判定框   F3",g.diagnostic,"红色为攻击范围，青色为受击范围"],
		["reduced","隐藏特效   F2",g.reduced,"隐藏火花、扬尘和受击闪烁，方便看清原画"],
		["jolt","命中震屏   0",g.jolt,"按 F6 选择模式，按 Q 四格对比"],
		["muted","静音   M",g.muted,"开关攻击与受击音效"]]
	for j in items.size():
		var item=items[j]
		var y=370+j*54
		if j in [0,4]: u.line(1266,y-27,1551,y-27,EDGE)
		var over=u.hit(item[0],1263,y-22,291,45,item[3])
		u.label(item[1],1267,y,17,MINT if over else TEXT,u.bold if over else u.regular)
		u.panel(1504,y-12,46,24,MINT if item[2] else Color("3e495e"),Color.TRANSPARENT,12)
		u.draw_circle(Vector2(1538 if item[2] else 1516,y),8,Color("102634") if item[2] else SOFT,true,-1,true)
	u.line(1266,777,1550,777,EDGE)
	var pair=g.selected_stops()
	u.label("命中停顿   主角 / Boss",1267,803,16,SOFT,u.bold)
	u.chip("stop-","−",1268,830,55,45,false,MINT,"双方同步减少 1 帧，按 F4 分开调整")
	u.chip("timing","%d / %d F"%[pair.x,pair.y],1333,830,148,45,true,MINT,"点击打开停顿实验")
	u.chip("stop+","+",1491,830,55,45,false,MINT,"双方同步增加 1 帧，按 F4 分开调整")

static func draw_timing(g):
	var u=g.ui
	var pair=g.selected_stops()
	u.label("同步停顿",1265,177,18,TEXT,u.bold)
	u.label("[  ]  切换预设",1394,177,15,SOFT,u.regular,157,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		var preset=g.PRESETS[i]
		var x=1265+58*i
		u.chip("sync"+str(i),"%d F"%preset.x,x,200,54,41,pair==preset,MINT,"双方停顿 %d 帧，下一拳生效"%preset.x)
		u.mid(str(roundi(preset.x*1000.0/60)),x,260,54,15,MINT if pair==preset else SOFT,u.mono)
	u.mid("原速时长（毫秒）",1264,285,290,14,SOFT)
	u.line(1265,305,1552,305,EDGE)
	u.label("错开停顿",1265,331,18,TEXT,u.bold)
	u.label("主角 / Boss",1420,331,15,SOFT,u.regular,130,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		var option=g.PRESETS[5+i]
		u.chip("sync"+str(5+i),"%d / %d F"%[option.x,option.y],1265+i*147,354,139,40,pair==option,GOLD,"主角先恢复" if i==0 else "Boss 先恢复")
		u.mid("主角先动" if i==0 else "Boss 先动",1265+i*147,414,139,15,GOLD if pair==option else SOFT)
	u.line(1265,440,1552,440,EDGE)
	u.label("单独调整",1265,470,18,TEXT,u.bold)
	u.chip("swap_stop","交换帧数",1449,452,103,34,false,MINT,"互换主角与 Boss 的停顿时长")
	for i in 2:
		var y=500+i*48
		var id="hero" if i==0 else "boss"
		var col=MINT if i==0 else GOLD
		u.label("主角" if i==0 else "Boss",1266,y+19,17,col,u.bold)
		u.chip(id+"-","−",1346,y,45,38,false,col,"减少 1 帧，最低 0 帧")
		u.mid("%d F"%pair[i],1393,y+19,109,20,TEXT,u.mono)
		u.chip(id+"+","+",1506,y,45,38,false,col,"增加 1 帧，最高 20 帧")
	u.line(1265,604,1552,604,EDGE)
	var age=g.clock-g.hit_at if g.hit_at>=0 else -1
	var data=g.hit_pair if age>=0 else pair
	u.label("停顿预览" if age<0 else "最近命中",1265,633,18,TEXT,u.bold)
	var status="等待出拳" if age<0 else ("+%02d F"%age if age<=20 else "已结束")
	u.label(status,1400,633,16,SOFT,u.bold,151,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		var y=666+i*51
		var col=MINT if i==0 else GOLD
		u.label("主角" if i==0 else "Boss",1265,y,16,col,u.bold)
		var state="%d F"%data[i]
		if age>=0:
			state+="   ·   "+("剩 %d F"%(data[i]-age) if age<data[i] else "无停顿" if data[i]==0 else "已释放")
		u.label(state,1346,y,15,TEXT,u.regular,205,HORIZONTAL_ALIGNMENT_RIGHT)
		for j in 20:
			var tint=EDGE if j>=data[i] else col if age<0 or j<age else Color(col,0.33)
			u.rect(1266+14.4*j,y+16,11.5,9,tint)
		if age>=0 and age<=20: u.rect(1264+14.4*age,y+12,2,17,TEXT)
	u.chip("tour","O   停止轮播    %d / 7"%(maxi(0,g.tour_index)+1) if g.touring else "O   自动轮播七组",1265,769,286,46,true,MINT,"按顺序自动出拳，每招间隔至少 60 帧，不覆盖手动参数",true)
	u.mid("H  命中暂停    N  逐帧    P  继续",1265,842,286,16,TEXT)
	var note="修改从下一拳生效"
	if g.paused: note="当前已暂停，按 P 继续"
	elif g.behavior==1 or g.spacing==2: note="建议切回静止和拳距后复位"
	elif g.touring: note="选择任意预设退出轮播"
	u.mid(note,1265,873,286,15,SOFT)

static func draw_camera(g):
	var u=g.ui
	var grid=g.layout=="camera"
	var active=g.camera_style if g.jolt and not grid else -1
	var span=g.selected_stops().y
	var age=g.clock-g.hit_at
	var live=g.hit_at>=0 and age<26 and not g.ended
	if live: span=g.hit_pair.y
	u.label("镜头震动",1265,177,19,TEXT,u.bold)
	u.chip("camera","Q  返回单屏" if grid else "Q  四格对比",1421,158,132,39,grid,MINT,"同一次重拳，四种镜头轨迹。点击一格放大")
	u.chip("cam0","关闭震动",1265,210,139,39,not g.jolt,MINT,"静止画面对照，按数字 0 快速开关")
	u.chip("cam5","原版微震",1412,210,139,39,active==5,MINT,"使用原来的衰减波形")
	for i in 4:
		var k=i+1
		var y=263+101*i
		var col=u.LANES[i]
		var on=g.jolt and (grid or active==k)
		var hover=u.hit("cam"+str(k),1264,y,288,94,Kick.NOTES[k]+"。点击切换至单屏")
		var length=Kick.duration(k,span)
		u.panel(1264,y,288,94,Color(col,0.09) if on else Color("1b2536"),col if hover else Color(col,0.4) if on else EDGE,7)
		u.label(["A","B","C","D"][i],1276,y+20,16,col,u.mono)
		u.label(Kick.NAMES[k],1300,y+20,17,TEXT,u.bold)
		u.label("%d F"%length,1472,y+20,16,col,u.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
		u.label(Kick.NOTES[k],1276,y+44,15,SOFT)
		var width=261.0/maxi(12,Kick.duration(4,span))
		var baseline=y+74
		u.line(1277,baseline,1538,baseline,Color("4b5971"))
		for axis in 2:
			var ink=MINT if axis==0 else GOLD
			var prev=Vector2.ZERO
			for j in length+1:
				var off=Kick.sample(k,j,g.punch_dir,span,g.camera_strength,0)
				var pt=Vector2(1277+j*width,baseline-off[axis]*2.0)
				if j>0 and (pt.y!=baseline or prev.y!=baseline): u.draw_line(prev,pt,ink,2,true)
				prev=pt
		if live and on and age<=length:
			var cursor=1277+age*width
			u.line(cursor,baseline-16,cursor,baseline+16,TEXT,2)
	u.label("横向 X",1267,685,15,MINT,u.bold)
	u.label("纵向 Y",1347,685,15,GOLD,u.bold)
	u.label("60 帧 / 秒",1450,685,15,SOFT,u.regular,100,HORIZONTAL_ALIGNMENT_RIGHT)
	u.line(1265,707,1552,707,EDGE)
	u.label("震动幅度",1266,734,17,TEXT,u.bold)
	u.label("0   快速开关",1410,734,15,SOFT,u.regular,140,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		u.chip("power"+str(i),["50%","100%","150%"][i],1265+i*98,756,90,39,g.jolt and g.camera_strength==i,MINT,"改变镜头位移幅度，时长不变")
	u.chip("cycle_camera","Z   切换单屏方案",1265,811,286,42,true,MINT,"循环切换四种震动、原版和关闭",true)
	u.mid("开启连续出拳，切换方案试手感",1265,877,286,15,SOFT)

static func draw_push(g):
	var u=g.ui
	var m=g.push
	var grid=g.layout=="push"
	var distance=m.group==0
	var rows=m.GROUPS[m.group]
	u.label("击退对比",1265,177,19,TEXT,u.bold)
	u.chip("push_grid","Y  返回单屏" if grid else "Y  四格对比",1420,158,131,39,grid,MINT,"四格使用静止 Boss 和拳距。点击画面切换到单屏")
	u.chip("push_distance","5  比距离",1265,209,139,39,m.enabled and distance,MINT,"固定 12 帧，对比四种距离")
	u.chip("push_speed","6  比速度",1412,209,139,39,m.enabled and not distance,MINT,"固定 42 像素，对比速度与减速曲线")
	u.mid("固定 12 帧   ·   改变击退距离" if distance else "固定 42 px   ·   改变滑行速度",1261,275,296,16,SOFT)
	for i in 4:
		var row=rows[i]
		var y=299+68*i
		var col=u.LANES[i]
		var chosen=m.enabled and (grid or m.lane==i)
		var hover=u.hit("push"+str(i),1265,y,286,60,"单独体验"+row[2]+"，Y 返回四格")
		u.panel(1265,y,286,60,Color(col,0.09) if chosen else Color("1b2536"),col if hover else Color(col,0.45) if chosen else EDGE,7)
		u.label(["A","B","C","D"][i],1277,y+19,16,col,u.mono)
		u.label(row[2],1300,y+19,17,TEXT,u.bold)
		u.label("%d px / %d F"%[row[0],row[1]],1407,y+19,16,col,u.mono,131,HORIZONTAL_ALIGNMENT_RIGHT)
		var count=12 if distance else 20
		var w=260.0/count
		for t in row[1]:
			var speed=m.sample_motion(i,t+1)-m.sample_motion(i,t)
			var bar=roundf(speed*1.48)
			var ink=col if t==m.tick-1 and chosen else Color(col,0.62 if chosen else 0.27)
			u.rect(1279+t*w,y+52-bar,w-2,maxf(1.0,bar),ink)
	u.label("每帧位移",1266,590,16,SOFT)
	u.label("7   切换单屏方案",1399,590,15,SOFT,u.regular,151,HORIZONTAL_ALIGNMENT_RIGHT)
	u.line(1265,616,1552,616,EDGE)
	u.label("实测",1266,645,17,TEXT,u.bold)
	var info="等待命中"
	if not m.enabled: info="选择方案开始测试"
	elif g.armor or g.behavior==1: info="关闭霸体和格挡"
	elif m.tick>=0:
		var duration=rows[m.lane][1] if not grid else (12 if distance else 20)
		if g.freeze_left.y>0: info="停顿中"
		elif m.tick>=duration: info="已停止"
		else: info="第 %02d 帧"%m.tick
	u.label(info,1342,645,16,MINT,u.bold,208,HORIZONTAL_ALIGNMENT_RIGHT)
	if grid:
		u.mid("各格右上角显示距离和当前速度",1262,693,295,16,SOFT)
	else:
		u.label("%.1f px"%m.travel(m.lane,m.tick),1266,690,22,TEXT,u.mono)
		u.label("%.1f px/F"%m.speed(m.lane),1398,690,20,GOLD,u.mono,152,HORIZONTAL_ALIGNMENT_RIGHT)
	u.chip("home","下拳回位",1265,738,139,39,m.auto_home,MINT,"静止测试时，下一拳前恢复上次命中位置")
	u.chip("ruler","地面标尺",1412,738,139,39,m.ruler,MINT,"标记起点与终点，每一小格为 10 像素")
	u.chip("repeat","停止连续出拳" if g.repeat else "连续出拳",1265,798,286,43,g.repeat,MINT,"自动回位后重复试拳",g.repeat)
	u.mid("H  命中暂停    N  逐帧    P  继续",1265,872,286,15,SOFT)

static func draw_recoil(g):
	var u=g.ui
	var p=g.fighters[0]
	var r=g.recoil
	var age=r.age(p)
	var grid=g.layout=="recoil"
	u.label("主角反作用力",1265,177,19,TEXT,u.bold)
	u.chip("recoil_grid","8  返回单屏" if grid else "8  四格对比",1420,158,131,39,grid,MINT,"保持同一拳，点击任意画面放大")
	u.chip("recoil0","原版   ·   无额外反冲",1265,208,286,40,not grid and r.style==0,MINT,"还原原始重拳序列")
	for i in 4:
		var k=i+1
		var y=261+96*i
		var col=u.LANES[i]
		var on=grid or r.style==k
		var over=u.hit("recoil"+str(k),1265,y,286,88,r.NOTES[k]+"，点击放大")
		u.panel(1265,y,286,88,Color(col,0.10) if on else Color("1b2536"),col if over else Color(col,0.45) if on else EDGE,7)
		u.label(["A","B","C","D"][i],1278,y+20,16,col,u.mono)
		u.label(r.NAMES[k],1302,y+20,17,TEXT,u.bold)
		u.label("%d F"%r.KEYS[k].size(),1475,y+20,16,col,u.mono,62,HORIZONTAL_ALIGNMENT_RIGHT)
		u.label(r.NOTES[k],1278,y+45,15,SOFT)
		for j in 12:
			var ink=EDGE if j>=r.KEYS[k].size() else Color(col,0.65 if on else 0.28)
			u.rect(1278+j*22,y+66,18,8,TEXT if j==age-1 and on and j<r.KEYS[k].size() else ink)
	u.label("反冲进度",1266,671,17,TEXT,u.bold)
	var beat="等待命中" if age<0 else ("停顿中" if g.freeze_left.x>0 else "第 %02d 帧"%age)
	if grid and age>12: beat="回架"
	elif not grid and age>0: beat=r.beat(p,r.style) if r.style>0 else "原版"
	u.label(beat,1380,671,16,MINT,u.bold,170,HORIZONTAL_ALIGNMENT_RIGHT)
	u.chip("guide","脚下标记",1265,704,139,39,r.guide,MINT,"白线是命中起点，色块标记当前站位")
	u.chip("repeat","连续出拳",1412,704,139,39,g.repeat,MINT,"每次收招后自动出拳")
	u.mid("白线为起点，色块为当前站位",1265,770,286,15,SOFT)
	u.chip("recoil_cycle","9   切换单屏方案",1265,799,286,43,true,MINT,"依次查看四种动作和原版",true)
	u.mid("H  命中暂停    N  逐帧    P  继续",1265,873,286,15,SOFT)

static func draw_recovery(g):
	var u=g.ui
	var p=g.fighters[0]
	var r=g.recovery
	var age=g.recoil.age(p)
	var grid=g.layout=="recovery"
	u.label("收招节奏",1265,177,20,TEXT,u.bold)
	u.chip("recovery_grid","返回单屏" if grid else "四格对比",1420,158,131,39,grid,MINT,"逗号键切换单屏和四格")
	u.chip("recovery0","原版   ·   沿用原画时长",1265,208,286,40,not grid and r.style==0,MINT,"保留当前反冲，恢复研究室收招时间")
	for i in 4:
		var k=i+1
		var y=261+96*i
		var col=u.LANES[i]
		var on=grid or r.style==k
		var duration=r.duration(p,k)
		var over=u.hit("recovery"+str(k),1265,y,286,88,r.NOTES[k]+"，点击单独试拳")
		u.panel(1265,y,286,88,Color(col,0.10) if on else Color("1b2536"),col if over else Color(col,0.45) if on else EDGE,7)
		u.label(["A","B","C","D"][i],1278,y+20,16,col,u.mono)
		u.label(r.NAMES[k],1302,y+20,17,TEXT,u.bold)
		u.label("%d F"%duration,1475,y+20,16,col,u.mono,62,HORIZONTAL_ALIGNMENT_RIGHT)
		u.label(r.NOTES[k],1278,y+45,15,SOFT)
		for j in 24:
			var ink=EDGE
			if j<duration:
				var phase=r.tracks[k][j]
				ink=Color(col,0.45 if phase<9 else 0.95)
				if not on: ink.a*=0.5
				elif age==j: ink=TEXT
			u.rect(1278+j*11,y+65,8,9,ink)
	var title="等待命中"
	if age==0: title="停顿中" if g.freeze_left.x else "接触"
	elif age>0: title="第 %02d 帧"%age
	elif p.free_to_act() and g.hits>0: title="可行动"
	u.label("解除停顿后",1265,666,16,SOFT,u.bold)
	u.label(title,1380,666,16,MINT,u.bold,170,HORIZONTAL_ALIGNMENT_RIGHT)
	u.mid("浅色为跟进，亮色为收拳与回防",1265,700,286,15,SOFT)
	u.mid("四格等最慢一组，单屏可试接拳" if grid else "当前反冲  ·  "+g.recoil.NAMES[g.recoil.style],1265,728,286,15,TEXT)
	u.chip("repeat","连续出拳",1265,752,137,40,g.repeat,MINT,"收招完成后自动出拳")
	u.chip("freeze_hit","命中暂停",1413,752,138,40,g.freeze_hit,MINT,"H 开关命中暂停")
	u.chip("recovery_cycle","句号键   ·   切换单屏方案",1265,806,286,41,true,MINT,"循环切换四种收招和原版",true)
	u.mid("逗号键  四格    N  逐帧    P  继续",1265,875,286,15,SOFT)
