extends RefCounted

const IDS=["tab_motion","tab_input","tab_cancel","tab_stun","tab_chase","tab_stride","tab_live","tab_force"]
const NAMES=["两拳间隔","按键预输入","后摇取消","Boss 硬直","追击距离","追击时机","综合实战","全身发力"]
const HELP=["对比衔接动作和基础间隔","继承所选动作，比较按键时机","继承动作和预输入，比较取消时机","沿用前面三项，比较受击硬直","沿用前四项，比较第二拳追击距离","固定追击距离，比较迈步与出拳时机","带着六项选择自由战斗"]
const LIVE=6
const FORCE=7
const MINT=Color("69efce")
const GOLD=Color("ffbe75")

static func draw(g):
	var u=g.ui
	var b=g.links
	var x=358 if b.active else 546
	if b.active:
		u.chip("menu","动作总菜单",1246,916,126,37,false,MINT,"Backspace  返回总菜单")
		u.chip("tab_force","Home   返回上页" if b.testing_force else "Home   全身发力",1380,916,192,37,b.testing_force,GOLD,"独立对比四种重拳发力方式")
	else:
		u.chip("menu","动作总菜单",1276,915,118,38,false,MINT,"Backspace  返回总菜单")
		u.chip("tab_force","Home   全身发力",1402,915,170,38,false,GOLD,"对比手臂、送肩、转腰和踏步")
	for i in LIVE+1:
		var width=[107,121,107,112,107,107,89][i] if b.active else [96,110,96,102,96,96,78][i]
		var on=b.active and i==b.page
		var col=GOLD if i==LIVE else MINT
		var hover=u.hit(IDS[i],x,14,width-6,46,HELP[i])
		var fill=Color("314057") if hover else Color("222c3e")
		u.panel(x,14,width-6,46,col if on else fill,Color(col,0.55) if i==LIVE else Color.TRANSPARENT,7)
		var ink=Color("101926") if on else Color("e3eaf5")
		if i<LIVE:
			var pick=b.choices[i]
			u.panel(x+4,24,22,26,Color("172131") if on else Color(u.LANES[pick],0.16),Color.TRANSPARENT,5)
			u.mid(b.LETTERS[pick],x+4,37,22,16,u.LANES[pick],u.mono)
			u.mid(NAMES[i],x+26,37,width-32,15 if b.active else 14,ink,u.bold)
		else: u.mid(NAMES[i],x,37,width-6,16,ink if on else GOLD,u.bold)
		x+=width
