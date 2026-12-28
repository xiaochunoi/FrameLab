extends RefCounted
const PAPER=Color("fff6e8")
const INK=Color("0e152b")
const WASH=Color("182440")
const EDGE=Color("394b6b")
const SOFT=Color("bccae2")
const AQUA=Color("6ef4df")
const GOLD=Color("ffc37c")
const ROSE=Color("ff927b")
const SETTINGS=[["full","全屏显示"],["clear","高对比文字"],["reduced","精简特效"],["hints","对战按键提示"],["detail","训练明细"],["keys","键盘与手柄"],["master","总音量"],["sfx","战斗音量"],["music","音乐音量"],["ambience","环境音量"],["ui","界面音量"],["shake","震屏强度"],["flash","闪光强度"]]

static func focus(u,f):
	if u.buttons.is_empty() or u.hovered!="": return
	var id=f.focused()
	for btn in u.buttons:
		if btn[0]==id:
			u.draw_rect(btn[1].grow(3),AQUA,false,2)
			return

static func frame(u,title,tag,w=1120,h=748):
	var x=(u.size.x-w)*0.5
	var y=(u.size.y-h)*0.5
	u.buttons.clear()
	u.rect(0,0,u.size.x,u.size.y,Color("04091bc7"))
	u.panel(x-8,y+9,w+16,h+8,Color("070d2266"),Color.TRANSPARENT,16)
	u.panel(x,y,w,h,Color("10192efc"),EDGE,13,2)
	u.rect(x+40,y,76,5,AQUA)
	u.label(title,x+40,y+65,38,PAPER,u.bold)
	u.label(tag,x+269,y+68,19,SOFT)
	u.rect(x+40,y+117,w-80,1,EDGE)
	return Vector2(x,y)

static func btn(u,id,caption,x,y,w,col=AQUA,solid=false):
	u.arcade.Screen.button(u,id,caption,x,y,w,col,solid)

static func setting(u,id,title,value,x,y,w):
	u.panel(x,y,w,54,WASH,Color.TRANSPARENT,5)
	u.label(title,x+18,y+27,20,PAPER,u.bold)
	if value is int:
		for i in 10:
			u.rect(x+160+i*14,y+22,11,11,AQUA if i*10<value else EDGE)
		var minus=u.hit("less_"+id,x+w-155,y,42,54)
		u.mid("−",x+w-155,y+26,42,31,AQUA if minus else SOFT,u.bold)
		u.mid("%d%%"%value,x+w-112,y+28,69,19,PAPER,u.mono)
		var plus=u.hit(id,x+w-43,y,43,54)
		u.mid("+",x+w-43,y+26,43,26,AQUA if plus else SOFT,u.bold)
	elif value is bool:
		var on=u.hit(id,x,y,w,54)
		u.panel(x+w-88,y+14,64,26,AQUA if value else EDGE,PAPER if on else Color.TRANSPARENT,14)
		u.draw_circle(Vector2(x+w-(39 if value else 73),y+27),10,INK if value else PAPER)
	else:
		var on=u.hit(id,x,y,w,54)
		u.label(str(value)+"   ›",x+140,y+27,19,PAPER if on else AQUA,u.bold,w-161,HORIZONTAL_ALIGNMENT_RIGHT)

static func settings(u,f):
	var v=frame(u,"游戏设置","即时生效  /  自动保存")
	var x=v.x+40
	var y=v.y+140
	for i in SETTINGS.size():
		var k=SETTINGS[i][0]
		var val=f.profile.prefs.get(k,"自定义按键")
		setting(u,k,SETTINGS[i][1],val,x+int(i>=6)*532,y+(i if i<6 else i-6)*66,508)
	u.label("精简特效仅调整画面，保留招式判定与停顿。",x+4,y+417,18,SOFT)
	u.label("↑ ↓ 选择      ← → 调整      Esc 返回",x,v.y+679,18,SOFT)
	btn(u,"defaults","恢复默认",x+595,v.y+655,190,GOLD)
	btn(u,"close","完成",x+809,v.y+655,230,AQUA,true)

static func bindings(u,f):
	var v=frame(u,"键位设置","选择一项后按新键  /  Esc 取消  /  手柄使用右侧标注")
	var x=v.x+40
	var y=v.y+148
	for i in f.profile.KEYS.size():
		var px=x+int(i/5)*351
		var py=y+(i%5)*74
		var selected=f.listening==i
		var over=u.hit("bind_"+str(i),px,py,335,61)
		u.panel(px,py,335,61,Color("274959") if selected else WASH,AQUA if over or selected else Color.TRANSPARENT,6)
		u.label(f.profile.NAMES[i],px+17,py+30,19,PAPER,u.bold)
		u.mid("按下新键" if selected else f.profile.name_for(f.profile.mapping[i]),px+102,py+30,132,18,AQUA,u.bold)
		u.mid(f.profile.PAD[i],px+232,py+30,93,17,GOLD,u.bold)
	u.label("摇杆或十字键移动   ·   A 确认   ·   B 返回   ·   Start 暂停   ·   Back 出招表",x,v.y+548,20,SOFT)
	u.label("投技与超必杀可用单键。动作研究室仍用原键位。",x,v.y+591,19,SOFT)
	u.label(f.info,x,v.y+678,19,GOLD,u.bold)
	btn(u,"reset_keys","恢复键位",x+595,v.y+655,190,GOLD)
	btn(u,"close","返回设置",x+809,v.y+655,230,AQUA,true)

static func train(u,f):
	var v=frame(u,"训练计划","复位条件会立即重置本轮  /  R 按相同条件重试")
	var x=v.x+40
	var y=v.y+142
	var b=f.b
	var options=[["opponent","对手",b.AI_NAMES[b.a.behavior]],["spot","复位位置",f.SPOTS[f.spot]],["energy","能量","无限" if b.infinite_meter else "从零积累"],
		["drill","指定招式",f.ATTACKS[b.drill]],["phase","玄角阶段","第一阶段" if f.phase_start==1 else "第二阶段"],["random","出招间隔","随机" if b.drill_random else "固定"]]
	for i in options.size():
		var row=options[i]
		setting(u,row[0],row[1],row[2],x+i%3*352,y+int(i/3)*66,336)
	u.rect(x,y+151,1040,1,EDGE)
	for i in 2:
		var py=y+201+i*67
		u.label("地面五连" if i==0 else "浮空四连",x,py,22,GOLD if i==0 else AQUA,u.bold)
		var keys=[]
		for id in f.ROUTES[i]: keys.append(f.key_text(id))
		u.label("   ›   ".join(keys),x+129,py,20,PAPER,u.bold,392)
		btn(u,"combo_%d_0"%i,"练习",x+541,py-23,143,AQUA)
		btn(u,"combo_%d_1"%i,"原速示范",x+699,py-23,160)
		btn(u,"combo_%d_2"%i,"半速示范",x+875,py-23,165)
	btn(u,"tutorial","入门三课",x,y+319,158,GOLD)
	btn(u,"parry","精准格挡",x+170,y+319,160,GOLD)
	btn(u,"break","破防练习",x+342,y+319,160,GOLD)
	btn(u,"timeline","F5   时间线  ·  "+("开" if f.timeline_visible else "关"),x+514,y+319,191)
	btn(u,"free","结束专项",x+717,y+319,156)
	btn(u,"close","继续",x+885,y+319,155,AQUA,true)
	u.rect(x,y+400,1040,1,EDGE)
	u.label("上一轮",x,y+450,20,AQUA,u.bold)
	var last=f.previous
	var text="使用 F2 换对手、F3 切换反馈或 R 复位，可保留上一轮成绩。"
	if not last.is_empty():
		text="%s反馈    /    %s      ·      %d 命中      ·      %d 伤害      ·      最长 %d 连"%[last.feel,last.partner,last.hits,last.damage,last.combo]
	u.label(text,x+120,y+450,19,PAPER,u.bold)
	u.label("二阶段可练习追拳。无限防御适合测投技，真实防御可以破防。",x,y+520,19,SOFT)

static func records(u,f):
	var v=frame(u,"个人战绩","仅统计正式对战  /  训练成绩独立显示",1050,713)
	for i in 2:
		var rec=f.profile.records.get("easy" if i==0 else "normal",{})
		var x=v.x+40+i*499
		u.panel(x,v.y+147,470,432,WASH,EDGE,8)
		u.label("入门挑战" if i==0 else "标准挑战",x+26,v.y+194,26,AQUA if i==0 else GOLD,u.bold)
		var date=Time.get_date_string_from_unix_time(rec.first+28800) if rec.has("first") else "尚未通关"
		var list=[["首次胜利",date],["胜场",rec.get("wins",0)],["最快击倒","%.2f 秒"%(rec.fastest/60.0) if rec.has("fastest") else "—"],
			["超时获胜",rec.get("timeouts",0)],["最高真连",rec.get("combo",0)],["最高连段伤害",rec.get("damage",0)],["胜局最少失血",rec.get("lost","—")]]
		for j in list.size():
			var y=v.y+254+j*46
			u.label(list[j][0],x+26,y,19,SOFT)
			u.label(str(list[j][1]),x+195,y,21,PAPER,u.bold,244,HORIZONTAL_ALIGNMENT_RIGHT)
	btn(u,"close","返回大厅",v.x+764,v.y+619,245,AQUA,true)

static func story(u,f):
	u.buttons.clear()
	var cx=u.size.x*0.5
	var y=u.size.y-306
	u.panel(cx-588,y,1176,253,Color("0e172cf7"),EDGE,12)
	u.rect(cx-550,y,68,5,GOLD)
	u.label("落日关  /  最后一盏灯",cx-544,y+43,21,GOLD,u.bold)
	u.label("玄角",cx-544,y+92,23,ROSE,u.bold)
	u.label("闸门一开，海潮就会淹没城下的灯。你凭什么拦住它？",cx-407,y+92,24,PAPER,u.bold)
	u.label("大肥鱼",cx-544,y+136,23,AQUA,u.bold)
	u.label("给我九十九秒。赢了你，我就去把潮水引回大海。",cx-407,y+136,24,PAPER,u.bold)
	btn(u,"close","Enter   直接开战",cx+278,y+181,260,GOLD,true)
	btn(u,"tutorial","先练入门三课",cx+25,y+181,233)
	u.label("Esc   跳过",cx-544,y+206,18,SOFT)

static func draw(u,f):
	match f.menu:
		"settings": settings(u,f)
		"keys": bindings(u,f)
		"train": train(u,f)
		"records": records(u,f)
		"story": story(u,f)
		"quit","restart":
			var v=frame(u,"退出游戏" if f.menu=="quit" else "重新挑战","本局进度不会保留",720,254)
			btn(u,"close","取消",v.x+40,v.y+160,304,AQUA,true)
			btn(u,"confirm","退出" if f.menu=="quit" else "重新开始",v.x+374,v.y+160,306,ROSE)
	focus(u,f)
