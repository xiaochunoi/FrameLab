extends RefCounted
const CombatHUD=preload("res://battle/combat_hud.gd")
const INK=Color("101528")
const ICE=Color("6df6ee")
const SUN=Color("ffb670")
const MILK=Color("fff6e2")
const FOE=Color("ff806c")
const HELP=[
	["移动与防御",["A / D","移动 · 双击奔跑"],["W","起跳 · 可带方向"],["S","下蹲"],["E / 后 + E","冲刺 / 撤步"],["空格","防御 · 适时按下完美格挡"],["S + 空格","下蹲防御"],["前 / 后 + Shift","前闪避 / 后闪避"],["S + Shift","翻滚"]],
	["拳法",["J","轻拳"],["前 + J","直拳"],["后 + J","摆拳"],["U","重拳"],["后 + U","勾拳"],["前 + U","上勾拳"],["S + J","下蹲出拳"],["空中 J","跳跃出拳"]],
	["腿法",["K","轻踢"],["I","重踢"],["S + I","低扫腿"],["前 + K","侧踢"],["后 + I","回旋踢"],["空中 K","飞踢"],["S + K","下蹲踢"],["近身 前 + I","膝击"]],
	["特殊技",["L","鲸尾横扫"],["前 + L","水流冲拳"],["S + L","水柱升龙"],["长按 U 松开","蓄力重击"],["近身 J + K","投技 · 可破格挡"],["O","必杀技 · 1 格"],["L + O","深渊觉醒 · 超必杀 · 3 格"]]
]

static func fade(u,area,c1,c2,vertical=false):
	var p=area.position
	var b=area.end
	var colors=[c1,c1,c2,c2] if vertical else [c1,c2,c2,c1]
	u.draw_polygon(PackedVector2Array([p,Vector2(b.x,p.y),b,Vector2(p.x,b.y)]),PackedColorArray(colors))

static func button(u,id,caption,x,y,w,accent=ICE,active=false):
	var on=u.hit(id,x,y,w,46) or active
	u.panel(x,y,w,46,accent if on else Color("131b31ec"),accent if on else Color("4a5269"),6)
	u.mid(caption,x,y+23,w,19,INK if on else MILK,u.bold)

static func lobby(u,b):
	u.draw_texture_rect(u.studio.scenery,Rect2(0,0,1706,960),false)
	fade(u,Rect2(0,0,1100,960),Color("0d142cfb"),Color("10143000"))
	fade(u,Rect2(0,734,1600,226),Color("0c102200"),Color("0c1022f7"),true)
	for i in 35:
		var x=fposmod(i*157+b.time*(14+i%6),1680)-40
		var y=840-fposmod(i*109+b.time*(16+i%10),835)
		u.rect(x,y,4+i%5,4,Color("ffdb9799"))
	var anchor=Vector2(1140,781)
	u.draw_set_transform(anchor,0,Vector2(1,0.095))
	u.draw_circle(Vector2.ZERO,225,Color("100e2988"))
	u.draw_set_transform(Vector2.ZERO)
	var idle=u.studio.idle
	idle.sprite(u,idle.pick,idle.index_at(int(b.time*60)),anchor,2.65)
	var focus=u.front.focus_id if u.hovered=="" else u.hovered
	u.rect(90,78,54,5,ICE)
	u.label("TIDAL DUEL     /     01",160,80,24,ICE,u.mono)
	u.label("潮汐对决",89,184,106,Color("331e49"),u.bold)
	u.label("潮汐对决",84,176,106,MILK,u.bold)
	u.label("大肥鱼    ×    玄角",94,272,28,SUN,u.bold)
	for i in [1,0]:
		var y=328+(1-i)*123
		var id="go"+str(i)
		var on=u.hit(id,90,y,596,105) or focus==id
		var col=SUN if i==1 else ICE
		u.panel(90,y,596,105,col if on else Color("10172dec"),col if on else Color("656077"),8)
		u.rect(90,y+19,4,66,col if not on else INK)
		u.panel(115,y+31,44,43,Color(INK,0.09) if on else Color(col,0.12),Color(INK,0.48) if on else col,6,2)
		u.mid(str(i+1),115,y+52,44,27,INK if on else col,u.mono)
		u.label("挑战玄角" if i else "自由训练场",187,y+34,29,INK if on else MILK,u.bold)
		var caption="99 秒单局   /   超时按剩余生命百分比判胜" if i else "自由出招   /   连招示范   /   指定招式对练"
		u.label(caption,188,y+75,19,INK if on else Color("bac7de"),u.bold)
		u.label("›",631,y+49,44,INK if on else col,u.bold)
	button(u,"intro","入门三课    ›",90,575,288,ICE,focus=="intro")
	button(u,"difficulty","挑战难度    /    "+("入门" if b.easy else "标准")+"   ›",394,575,292,SUN,focus=="difficulty")
	u.label("研究室",92,678,20,ICE,u.bold)
	u.rect(179,678,507,1,Color("85a4c578"))
	for i in 3:
		var id="go"+str(i+2)
		button(u,id,["3  动作研究","4  超必杀对比","5  技能特效"][i],90+i*202,708,192,ICE,focus==id)
	for i in 3:
		var id=["settings","records","quit"][i]
		button(u,id,["游戏设置","个人战绩","退出游戏"][i],90+i*202,798,192,SUN,focus==id)
	u.label("方向键   选择      A   确认      B   返回" if u.front.profile.pad else "↑ ↓   选择      Enter   确认      1 – 5   快速进入",94,899,19,MILK,u.bold)

static func manual(u,b,inset):
	var effects=b.skill_layer()
	u.label("出招表",52,78,44,MILK,u.bold)
	u.label("前 ＝ 朝向对手     后 ＝ 远离对手     + 表示同时按下",273,82,22,u.DIM,u.bold)
	u.draw_set_transform(Vector2.ZERO)
	button(u,"guide","Tab   收起",1348+inset.x,54+inset.y,199,ICE,true)
	u.draw_set_transform(inset)
	for i in 4:
		var x=48+380*i
		var rows=HELP[i]
		var col=[ICE,Color("9acaff"),SUN,Color("ddafff")][i]
		u.panel(x,154,364,552,Color("161f35"),Color("424e66"),9)
		u.label(rows[0],x+19,198,27,col,u.bold)
		if i==3 and effects:
			u.label("已装备特效",x+16,198,17,ICE,u.bold,328,HORIZONTAL_ALIGNMENT_RIGHT)
		for j in range(1,rows.size()):
			var y=194+j*58
			u.line(x+16,y-27,x+346,y-27,Color("313c55"))
			var shortcut=u.front.profile.caption(rows[j][0])
			u.label(shortcut,x+18,y,18 if shortcut.length()<12 else 15,col,u.bold,160)
			if i==3 and effects and j<=6:
				var variant=effects.choices[j-1]
				var effect_name=effects.NAMES[j-1][variant]
				u.label(rows[j][1],x+10,y-10,18,MILK,u.bold,336,HORIZONTAL_ALIGNMENT_RIGHT)
				u.label("AB"[variant]+"   "+effect_name,x+10,y+12,16,ICE if variant==0 else SUN,u.regular,336,HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				u.label(rows[j][1],x+10,y,18 if rows[j][1].length()<10 else 16,MILK,u.regular,336,HORIZONTAL_ALIGNMENT_RIGHT)
	u.label("命中后接下一招",52,767,24,SUN,u.bold)
	var bindings=u.front.profile
	u.label(bindings.caption("J  →  前 + J  →  U  →  后 + I"),290,767,23,MILK,u.bold)
	u.label(bindings.caption("J  →  前 + U  →  W  →  J  →  K"),858,767,23,MILK,u.bold)
	u.label(bindings.caption("J  →  前 + J  →  L  →  前 + L  →  O"),290,822,23,MILK,u.bold)
	u.label(bindings.caption("H 投技    /    Y 超必杀")+"   ·   单键替代",858,822,22,ICE,u.bold)
	u.label("橙条为防御值，耗尽后破防。训练时按 F4 选择练习，F5 查看输入时间线，F7 切换新旧动作。",52,895,21,u.DIM)

static func paint(u,b):
	if b.ocean:
		b.ocean.paint(u,b)
		return
	if b.page=="home":
		lobby(u,b)
		return
	CombatHUD.paint(u,b)
