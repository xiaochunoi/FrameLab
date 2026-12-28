extends RefCounted
# Coordinates are in screen space, independent of stage zoom and hit-stop.
const NIGHT=Color("0b1021")
const WHITE=Color("fff7e7")
const SOFT=Color("bac7de")
const MINT=Color("64ffe1")
const RED=Color("ff806c")
const GOLD=Color("ffc278")
const EDGE=Color("39455f")
const BARS=[Color("26daca"),Color("ff514f")]
const GLEAM=[Color("abfff0"),Color("ffbd87")]

static func poly(u,points,color):
	var vertices=PackedVector2Array()
	for i in range(0,points.size(),2):
		vertices.append(Vector2(points[i],points[i+1]))
	u.draw_colored_polygon(vertices,color)

static func plate(u,x,y,w,h,cut,color):
	poly(u,[x+cut,y,x+w,y,x+w-cut,y+h,x,y+h],color)

static func right_text(u,text,end,y,sz,color,font,w=260):
	u.label(text,end-w,y,sz,color,font,w,HORIZONTAL_ALIGNMENT_RIGHT)

static func landscape(u,b):
	var area=b.zoom_region()
	var w=u.size.x
	var h=u.size.y
	# Keep the foot line above the console. The upper sky and the floor absorb
	# aspect-ratio changes, preserving the character proportions on 16:9 screens.
	var margin=b.a.stage.position.x
	var scale_factor=minf(w/960.0,(h-25)/540.0)
	var width=minf(w,scale_factor*(960+margin*2))
	var extra=(width/scale_factor-960)*0.5
	area.position.x+=margin-extra*area.size.x/960
	area.size.x*=1.0+extra/480
	var height=540*scale_factor
	var left=(w-width)*0.5
	var top=minf(0.0,h-226.0-height*219.0/270.0)
	u.rect(0,0,w,h,NIGHT)
	if top+height<h-80:
		u.draw_texture_rect_region(b.a.ring.get_texture(),Rect2(left,0,width,h-80-height),Rect2(area.position,Vector2(area.size.x,1)))
		top=h-80-height
	u.draw_texture_rect_region(b.a.ring.get_texture(),Rect2(left,top,width,height),area)
	if left>0:
		b.Screen.fade(u,Rect2(left,0,140,h),NIGHT,Color(NIGHT,0))
		b.Screen.fade(u,Rect2(w-left-140,0,140,h),Color(NIGHT,0),NIGHT)

static func portrait(u,right,col):
	# Local origin at the outer end of the fighter's rail; mirrored for the boss.
	poly(u,[0,9,119,9,98,108,0,108],Color("080e1e"))
	poly(u,[3,12,115,12,95,105,3,105],Color(col,0.34))
	poly(u,[6,15,111,15,92,102,6,102],Color("1a2944") if not right else Color("482438"))
	for i in 4:
		plate(u,10+i*20,16,25,85,19,Color(col,0.095))
	if right and u.front.rival_portrait:
		u.draw_texture_rect(u.front.rival_portrait,Rect2(4,13,97,92),false)
	elif right:
		# Ivory crest, double horns and the mask's two ember slits.
		u.draw_set_transform(Vector2(u.size.x-88,73),0,Vector2(-2.05,2.05))
		poly(u,[-22,15,-20,9,-12,4,10,5,18,15],NIGHT)
		poly(u,[-18,15,-16,10,-6,6,7,9,12,15],Color("197270"))
		poly(u,[-15,-7,-9,-16,10,-14,16,-5,13,7,8,14,-8,12,-14,5],NIGHT)
		poly(u,[-13,-7,-8,-14,9,-12,14,-4,9,8,5,12,-6,9],Color("bc7356"))
		poly(u,[-8,-11,8,-12,13,-3,8,6,3,3,-6,5],Color("ffe5a6"))
		poly(u,[-11,-6,6,-2,15,-6,13,1,5,3,-6,1],NIGHT)
		u.rect(-4,-2,8,2,Color("ff4048"))
		u.rect(10,-3,3,2,Color("ff4048"))
		poly(u,[-4,7,9,4,8,10,2,8,-2,11],NIGHT)
		for sign_x in [-1,1]:
			var a=sign_x*8
			poly(u,[a-sign_x*4,-8,a+sign_x*10,-13,a+sign_x*14,-23,a+sign_x*16,-12,a+sign_x*11,-4,a,-2],NIGHT)
			poly(u,[a-sign_x,-8,a+sign_x*10,-11,a+sign_x*13,-18,a+sign_x*12,-10,a+sign_x*7,-6,a,-5],Color("fff0bc"))
		u.draw_set_transform(Vector2(u.size.x-32,10),0,Vector2(-1,1))
	else:
		u.draw_texture_rect_region(u.studio.idle.strip,Rect2(6,13,98,90),Rect2(121,43,120,110))
	poly(u,[0,106,96,106,116,12,120,12,100,110,0,110],col)
	u.rect(0,9,4,97,col)

static func rail(u,b,i):
	var f=b.a.fighters[i]
	var right=bool(i)
	var col=RED if right else MINT
	var len_bar=floorf(u.size.x*0.5)-246
	var x=147
	var end=x+len_bar
	# Symmetric geometry, with readable labels drawn after restoring the transform.
	u.draw_set_transform(Vector2(u.size.x-32 if right else 32,10),0,Vector2(-1 if right else 1,1))
	portrait(u,right,col)
	poly(u,[118,43,end-32,43,end-17,82,109,82],Color("070c19"))
	plate(u,115,47,len_bar+6,25,6,Color("30334a"))
	if f.trail>f.hp: u.rect(119,47,len_bar*f.trail/f.max_hp,25,Color("ffe3b9"))
	var filled=roundi(len_bar*float(f.hp)/f.max_hp)
	if filled>0:
		b.Screen.fade(u,Rect2(119,47,filled,25),BARS[i],GLEAM[i])
		u.rect(119,47,filled,3,Color(1,1,1,0.47))
		u.rect(119,68,filled,4,Color("07132926"))
		u.rect(117+filled,47,2,25,Color("fffce0"))
		if f.hp*4<=f.max_hp:
			var danger=0.4 if b.a.reduced else 0.27+0.16*sin(b.a.clock*0.14)
			u.rect(119,47,filled,25,Color("ff4531",danger))
	for j in range(1,5 if right else 10):
		var notch=119+roundi(len_bar*j/(5.0 if right else 10.0))
		u.rect(notch-1,47,4 if right else 2,25 if right else 9,Color("0c1529c4") if right else Color("0c15296b"))
	if right:
		var half_bar=119+roundi(len_bar*0.5)
		u.rect(half_bar-2,46,4,27,NIGHT)
		poly(u,[half_bar-9,43,half_bar+9,43,half_bar,57],GOLD)
	u.rect(117,76,len_bar+2,5,Color("323345"))
	u.rect(117,76,(len_bar+2)*f.shield/100.0,5,GOLD if f.shield>25 else RED)
	for j in 3:
		plate(u,end-23+j*8,48,1,23,-5,Color(col,0.95-j*0.25))
	var unit=100 if right else 50
	var energy=f.energy if right else b.meter
	var width=161 if right else 78
	for j in (1 if right else 3):
		var px=112+j*(width+7)
		var ratio=clampf(float(energy-j*unit)/unit,0,1)
		plate(u,px,90,width+4,16,5,Color("0a1024"))
		plate(u,px+2,92,width,12,4,Color("384059"))
		if ratio>0:
			plate(u,px+2,92,width*ratio,12,minf(4,width*ratio*0.4),GOLD if ratio>=1 else Color("e79258"))
			u.rect(px+6,92,maxf(1,width*ratio-4),2,Color("fff5b9"))
			if ratio>=1.0 and not b.a.reduced:
				var shimmer=posmod(b.a.clock*4-j*85,360)
				if shimmer<width-13: plate(u,px+5+shimmer,92,11,12,4,Color("fff9dba8"))
	plate(u,280 if right else 368,86,127 if right else 214,24,6,Color("10152dba"))
	u.draw_set_transform(Vector2.ZERO)
	var name_x=162 if not right else u.size.x-162-210
	var align=HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var name="玄角" if right else "大肥鱼"
	u.label(name,name_x,34,29,WHITE,u.bold,210,align)
	var tag_x=u.size.x-300 if right else 263
	plate(u,tag_x,24,61,23,6,col)
	u.mid("BOSS" if right else "P1",tag_x,35,61,16,NIGHT,u.mono)
	var edge=151+len_bar
	var hp_text="%d / %d"%[f.hp,f.max_hp]
	if f.immortal: hp_text="无限生命"
	if right: u.label(hp_text,u.size.x-edge,35,23,col,u.bold)
	else: right_text(u,hp_text,edge,35,23,col,u.bold)
	if right:
		right_text(u,"爆发就绪" if energy>=100 else "爆发",u.size.x-320,108,17,GOLD if energy>=100 else WHITE,u.bold)
		right_text(u,"二阶段" if b.phase==2 else "一阶段  /  250 血觉醒",u.size.x-323,34,17,GOLD if b.phase==2 else SOFT,u.bold)
	else:
		var text="能量    %d / 3"%int(b.meter/50)
		if b.meter>=150: text=u.front.profile.caption("Y 超必杀")+"  ·  "+("无限" if b.practice and b.infinite_meter else "就绪")
		elif b.meter>=50: text+="    "+u.front.profile.caption("O 必杀")
		u.label(text,411,108,17,GOLD if b.meter>=50 else WHITE,u.bold)
	if f.shield<=25:
		var alert="!  即将破防" if f.shield>0 else "×  破防"
		u.mid(alert,u.size.x-683 if right else 565,108,120,18,RED,u.bold)

static func top(u,b):
	b.Screen.fade(u,Rect2(0,0,u.size.x,174),Color("070c21fa"),Color("0b102100"),true)
	b.Screen.fade(u,Rect2(0,0,u.size.x,98),Color("101529b0"),Color("0b102100"),true)
	for i in 2: rail(u,b,i)
	var cx=u.size.x/2
	u.draw_set_transform(Vector2(cx,0))
	poly(u,[-94,0,94,0,64,97,0,123,-64,97],Color("070c19e8"))
	poly(u,[-82,0,82,0,56,92,0,114,-56,92],Color("bb8656"))
	poly(u,[-79,0,79,0,54,90,0,111,-54,90],Color("13192f"))
	poly(u,[-63,0,63,0,46,83,0,101,-46,83],Color("1c223a"))
	u.mid("自由训练" if b.practice else "入门对战" if b.easy else "正式对战",-70,25,140,18,GOLD,u.bold)
	u.mid("∞" if b.practice else "%02d"%ceili(b.remaining/60.0),-66,62,132,57,WHITE if b.remaining>600 else RED,u.display)
	poly(u,[0,100,6,106,0,112,-6,106],GOLD)
	u.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var f=b.a.fighters[i]
		if f.combo_clock>0 and f.combo>=2:
			var left=46 if not i else u.size.x-288
			var col=RED if i else MINT
			plate(u,left-12,169,255,65,14,Color("0b1128d8"))
			plate(u,left-12,169,19,65,14,col)
			u.mid(str(f.combo),left+6,200,74,49,col,u.display)
			u.label("连击",left+84,201,25,WHITE,u.bold)
			u.label("%d 伤害"%f.combo_dmg,left+147,203,17,col,u.bold)
	if b.notice>0 or b.phase_flash>0:
		plate(u,cx-224,148,448,48,12,Color("0a1124de"))
		if b.phase_flash>0:
			plate(u,cx-224,148,14,48,12,RED)
			plate(u,cx+210,148,14,48,12,RED)
		u.mid("玄角  ·  二阶段觉醒" if b.phase_flash>0 else b.banner,cx-214,172,428,23,GOLD,u.bold)

static func keycap(u,text,x,y,w,active=false):
	u.panel(x,y-14,w,29,Color("223c47") if active else Color("202a41"),MINT if active else Color("515d76"),5)
	u.mid(text,x,y,w,17,MINT if active else WHITE,u.mono)

static func action(u,id,key,title,x,y,w,active=false):
	var over=u.hit(id,x,y-25,w,50)
	if over: u.panel(x,y-25,w,50,Color("213049"),Color.TRANSPARENT,6)
	var kw=maxi(32,13+key.length()*11)
	var pad=(w-kw-10-title.length()*19)*0.5
	keycap(u,key,x+pad,y,kw,active or over)
	u.label(title,x+pad+kw+10,y,19,MINT if active or over else WHITE,u.bold)

static func log_strip(u,b):
	var y=u.size.y-118
	var w=u.size.x
	b.Screen.fade(u,Rect2(0,y-90,w,52),Color(NIGHT,0),Color(NIGHT,0.73),true)
	u.rect(0,y-38,w,78,Color("0c1223ee"))
	u.rect(30,y-38,w-60,1,Color("7386a154"))
	var recent=b.history
	if recent.is_empty():
		u.label("基础出招",37,y,19,MINT,u.bold)
		var x=155
		for pair in [["J","轻拳"],["K","轻踢"],["U","重拳"],["I","重踢"],["L","特殊技"],["O","必杀技"],["L+O","深渊觉醒"]]:
			var cap=u.front.profile.caption(pair[0]).replace(" ","")
			var kw=clampi(cap.length()*12+12,32,94)
			keycap(u,cap,x,y,kw)
			u.label(pair[1],x+kw+9,y,18,WHITE,u.bold)
			x+=kw+pair[1].length()*18+37
		if b.practice and x+127<w-434:
			keycap(u,"F7",x,y,36,b.a.stage.motion.enabled)
			u.label("切换美术",x+45,y,18,SOFT,u.bold)
	else:
		var hit=b.last_player_hit
		var show=b.feedback and not hit.is_empty()
		var row=y-13 if show else y
		u.label("出招记录",37,row,18,SOFT,u.bold)
		var x=152
		for j in recent.size():
			var entry=recent[j]
			u.label(entry,x,row,22,MINT if j==recent.size()-1 else WHITE,u.bold)
			x+=entry.length()*22+18
			if j<recent.size()-1:
				u.label("›",x,row-1,24,Color("7284a5"),u.bold)
				x+=30
		if show:
			var title="重拳" if hit.id=="heavy" else u.studio.book.by_id[hit.id].title
			var effects=b.skill_layer()
			if effects and hit.id in effects.IDS:
				var slot=effects.IDS.find(hit.id)
				var variant=effects.choices[slot]
				title+="    /    "+"AB"[variant]+" "+effects.NAMES[slot][variant]
			u.label("上次命中",37,y+17,17,SOFT)
			u.label("%s   ·   %s型      停顿  %d F    /    对手  %d F"%[title,hit.title,hit.stop,hit.stop+hit.lag],152,y+17,17,SOFT)
	for i in 2:
		var start=w-434+i*195
		u.rect(start,y-21,1,42,EDGE)
		u.label("本轮命中" if i==0 else "累计伤害",start+21,y,17,SOFT,u.bold)
		var val=b.a.hits if i==0 else b.a.damage
		var digits=str(val) if val<1000000 else "%.1f万"%(val/10000.0)
		u.label(digits,start+103,y,30 if val<100000 else 21,MINT if not i else GOLD,u.display)

static func console(u,b):
	var w=u.size.x
	var h=u.size.y
	var y=h-39
	if b.practice and u.front.profile.prefs.detail: log_strip(u,b)
	elif not b.practice and not u.front.profile.prefs.hints:
		action(u,"pause","Esc","暂停",w-179,y,154)
		return
	else: b.Screen.fade(u,Rect2(0,h-152,w,74),Color(NIGHT,0),Color(NIGHT,0.8),true)
	u.rect(0,h-78,w,78,NIGHT)
	u.rect(0,h-78,w,1,EDGE)
	var back=u.hit("home",27,y-25,104,50)
	u.label("‹  大厅",40,y-1,21,MINT if back else WHITE,u.bold)
	u.rect(138,y-15,1,30,EDGE)
	action(u,"guide","Tab","出招表",150,y,171)
	if b.practice:
		var gap=(w-1568)*0.18
		action(u,"partner","F2",b.AI_NAMES[b.a.behavior] if b.drill=="" else u.front.ATTACKS[b.drill],320+gap,y,164)
		action(u,"restart","R","复位",487+2*gap,y,110)
		action(u,"feedback","F3","分招反馈" if b.feedback else "原版反馈",604+3*gap,y,168,b.feedback)
		action(u,"train","F4","训练计划",781+4*gap,y,168,not u.front.previous.is_empty())
	else:
		var text=u.front.profile.caption("空格 防御   /   Shift 闪避   /   E 冲刺")
		u.label(text,370,y,19,SOFT,u.bold)
	action(u,"mute","M","已静音" if b.a.muted else "声音",w-632,y,153,b.a.muted)
	action(u,"pause","Esc","暂停",w-458,y,154)
	var over=u.hit("switch",w-262,h-65,228,52)
	plate(u,w-265,h-65,230,52,13,WHITE if over else GOLD if b.practice else MINT)
	u.mid("正式对战" if b.practice else "自由训练",w-260,y,198,22,NIGHT,u.bold)
	for i in 2: u.label("›",w-95+i*11,y-2,31,NIGHT,u.bold)

static func announcement(u,b,cx,y,title,age,accent):
	# Keep the entrance and the victor visible under the ribbon, even on
	# narrow windows. The reduced-effects variant has no moving streaks.
	var q=1.0 if b.a.reduced else smoothstep(0.0,8.0,float(age))
	var span=142+q*64
	var h=49
	u.draw_set_transform(Vector2(cx,y))
	for side in [-1,1]:
		u.draw_set_transform(Vector2(cx,y),0,Vector2(side,1))
		for i in 5:
			var length=(120-19*i)*q
			var x=span-30+11*(i%3)
			var dy=-24+i*12
			if length>0: poly(u,[x,dy-2,x+length,dy-8,x,dy+2],Color(accent,0.30 if i%2 else 0.70))
		poly(u,[0,-h,span+9,-h+9,span-28,0,span+9,h-9,0,h],Color("0a1026ed"))
		poly(u,[0,-h,span+10,-h+9,span-8,-h+13,0,-h+3],accent)
		poly(u,[0,h,span+10,h-9,span-8,h-13,0,h-3],accent)
		for i in 2:
			var x=span-1+i*17
			poly(u,[x,-20,x+8,-20,x-7,0,x+8,20,x,20,x-16,0],Color(accent,1.0-i*0.52))
	u.draw_set_transform(Vector2.ZERO)
	var size=roundi(47+12*q)
	u.mid(title,cx-174,y+3,348,size,Color("060a16"),u.bold)
	u.mid(title,cx-174,y-1,348,size,WHITE if title=="准备" else accent,u.bold)

static func overlay(u,b):
	var cx=u.size.x/2
	var cy=u.size.y/2
	if u.front.menu!="": return
	if b.practice and not b.guide and not b.rest: coach(u,b,u.front)
	if b.countdown>0 and not b.rest and not b.guide:
		var ready=b.countdown>28
		announcement(u,b,cx,cy*0.54,"准备" if ready else "开战",(90 if ready else 28)-b.countdown,MINT if ready else GOLD)
	if b.rest or b.result!="": summary(u,b,cx,cy,u.front)
	if b.guide:
		u.buttons.clear()
		u.rect(0,0,u.size.x,u.size.y,Color("080c1be8"))
		var inset=(u.size-Vector2(1600,960))*0.5
		u.draw_set_transform(inset)
		b.Screen.manual(u,b,inset)
		u.draw_set_transform(Vector2.ZERO)

static func paint(u,b):
	landscape(u,b)
	top(u,b)
	console(u,b)
	overlay(u,b)

static func coach(u,b,f):
	var cx=u.size.x*0.5
	if f.lesson>=0 or f.route>=0:
		var y=207 if b.notice>0 or b.phase_flash>0 else 147
		u.panel(cx-425,y,850,108,Color("0a152af0"),EDGE,8)
		var title="地面五连" if f.route==0 else "浮空四连"
		if f.lesson>=0: title=("入门 %d / 3   ·   "%(f.lesson+1) if f.lesson<3 else "专项   ·   ")+f.LESSONS[f.lesson]
		if f.demo: title+="   /   "+("半速示范" if f.demo==2 else "原速示范")
		u.label(title,cx-395,y+30,20,MINT,u.bold)
		var hint=""
		if f.route>=0:
			var keys=f.ROUTES[f.route]
			for i in keys.size():
				var x=cx-125+i*103 if keys.size()>2 else cx+125+i*105
				var color=MINT if i<f.index else GOLD if i==f.index else SOFT
				u.panel(x,y+11,87,37,Color(color,0.13),color,5)
				u.mid(f.key_text(keys[i]),x,y+29,87,18,color,u.bold)
			hint="命中后接下一招    ·    R 重试    /    F4 选课"
			if f.route==1: hint="上勾拳命中后起跳，空中再出拳。起跳不计命中。"
		else:
			var back="A" if f.forward_key()==KEY_D else "D"
			hint=f.profile.caption("按住 空格 挡住快拳" if f.lesson==0 else "看到抬腿，按 "+back+" + Shift 向后闪避")
		if f.failure!="":
			hint=f.failure
			if f.lesson<0: hint+="    ·    F6 练这一步    /    R 重来"
		if f.passed:
			hint="通过！" if f.lesson>=0 else "示范完成   ·   按 R 自己试试" if f.demo else "完成！    R 再练一次    /    F4 换一课"
			if f.lesson==0: hint="格挡成功！    "+f.counter_hint()
		if f.lesson in [3,4]:
			var right_hint="A 重练    /    Back 选课" if f.profile.pad else "R 重练    /    F4 选课"
			u.label(right_hint,cx+111,y+30,17,SOFT,u.bold,283,HORIZONTAL_ALIGNMENT_RIGHT)
			if f.failure=="": hint=f.guard_hint()
		u.mid(hint,cx-410,y+77,820,21,RED if f.failure!="" else WHITE,u.bold)
	if f.timeline_visible:
		var x=35
		var y=265
		u.panel(x,y,368,258,Color("0b1429eb"),EDGE,8)
		u.label("输入时间线",x+19,y+28,19,MINT,u.bold)
		u.label("F5   收起",x+258,y+28,16,SOFT,u.bold)
		for j in mini(5,f.inputs.size()):
			var row=f.inputs[-1-j]
			var py=y+68+j*32
			u.label(row.key,x+18,py,17,WHITE,u.bold,75)
			var held=(b.a.clock if row.end<0 else row.end)-row.at
			u.label("%dF"%maxi(1,held),x+93,py,16,SOFT,u.mono)
			u.label(row.state,x+161,py,16,RED if row.state=="失效" else GOLD if row.state=="等待" else MINT,u.bold)
			u.label(f.title(row.id),x+237,py,16,WHITE,u.bold)
		u.label(f.raw_outcome if f.raw_outcome!="" else "按住时显示持续帧数",x+18,y+230,17,SOFT,u.bold)

static func hp_line(f):
	var pct=100.0*f.hp/f.max_hp
	return "%d / %d    (%s%%)"%[f.hp,f.max_hp,str(snappedf(pct,0.1)).trim_suffix(".0")]

static func summary(u,b,cx,cy,f):
	u.buttons.clear()
	if b.result!="" and b.outro<36:
		announcement(u,b,cx,cy*0.54,"击倒" if b.result_reason=="ko" else "时间到",b.outro,RED if b.result=="败北" else GOLD)
		return
	var paused=b.result==""
	var title="已暂停" if paused else b.result
	var color=RED if title=="败北" else GOLD if not paused else MINT
	if f.first_win and not paused:
		b.Screen.fade(u,Rect2(0,0,u.size.x,u.size.y),Color("137a9344"),Color("ffcb7036"),true)
		for j in 24:
			u.draw_circle(Vector2(24+(j*193)%int(u.size.x),165+(j*409)%617),float(2+j%4),Color(GOLD,0.65))
	else: u.rect(0,0,u.size.x,u.size.y,Color("070b1cbe"))
	u.panel(cx-395,cy-248,790,496,Color("10182cf7"),EDGE,10,2)
	u.rect(cx-100,cy-248,200,4,color)
	if not paused:
		for side in [-1,1]:
			u.draw_set_transform(Vector2(cx,cy),0,Vector2(side,1))
			poly(u,[393,-232,393,-175,388,-207,354,-242,302,-246,380,-246],color)
			for k in 3:
				plate(u,126+k*21,-138,13,42,9,Color(color,0.66-k*0.19))
			u.rect(204,-119,145,2,Color(color,0.28))
		u.draw_set_transform(Vector2.ZERO)
	var sub=b.MODES[b.cursor] if paused else "击倒" if b.result_reason=="ko" else "时间到   /   按剩余生命比例判胜"
	if not paused and f.first_win: sub="首次通关   ·   "+sub
	u.mid(sub,cx-370,cy-190,740,20,color,u.bold)
	u.mid(title,cx-372,cy-117,744,65,WHITE if paused else color,u.bold)
	var choice="switch"
	var label="正式对战" if b.practice else "自由训练场"
	if paused:
		u.mid(f.status if Time.get_ticks_msec()<f.status_until else "训练明细、操作提示和键位可在游戏设置中调整",cx-360,cy-40,720,19,SOFT)
		b.Screen.button(u,"pause","继续游戏",cx-322,cy+11,644,color,f.selected==0)
		b.Screen.button(u,"settings","游戏设置",cx-322,cy+78,309,GOLD)
		b.Screen.button(u,"train" if b.practice else "restart","训练计划" if b.practice else "重新挑战",cx+13,cy+78,309,GOLD)
		b.Screen.button(u,"home","返回大厅",cx-322,cy+145,309)
		b.Screen.button(u,choice,label,cx+13,cy+145,309,GOLD)
		return
	u.mid("大肥鱼    "+hp_line(b.a.fighters[0])+"         玄角    "+hp_line(b.a.fighters[1]),cx-381,cy-47,762,21,WHITE,u.bold)
	var note="最长真连   %d     /     连段最高伤害   %d"%[f.top_combo,f.top_damage]
	if title=="败北" and f.tip_drill!="":
		choice="tip"
		label="练习应对"+f.ATTACKS[f.tip_drill]
		var tips={"jab":"快拳很快，靠近时提前防御","kick":"看到抬腿，向后闪避","cross":"别急着反击，挡完追拳再出手","burst":"爆发会破防，看到蓄力就闪开"}
		note=tips[f.tip_drill]+"    ·    %s累计造成 %d 伤害"%[f.ATTACKS[f.tip_drill],f.damage_by[f.tip_drill]]
	elif f.first_win: note="玄角收拳让路。大肥鱼引潮入海，城下的灯一盏也没灭。"
	elif title=="平局": note="双方剩余生命比例相同"
	u.mid(note,cx-376,cy+7,752,20,GOLD,u.bold)
	b.Screen.button(u,"restart","再战",cx-322,cy+73,644,color,f.selected==0)
	b.Screen.button(u,"home","返回大厅",cx-322,cy+144,309)
	b.Screen.button(u,choice,label,cx+13,cy+144,309,GOLD)
