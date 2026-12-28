extends RefCounted
const RATES=[0.1,0.25,0.5,1.0]
const TAG=Color(0.035,0.06,0.11,0.90)
const COLORS=[Color("66efcd"),Color("ffc177"),Color("82c9ff"),Color("c69aff"),Color("71e2ff")]
var book
var n=0
var tick=0
var playing=true
var speed=2
var acc=0.0
var mirror=false
var guide=false
var effects=true
var picks=[0,0,0,0,0]

func _init(b):
	book=b

func active(): return book.moves[n]
func first(g): return book.by_id[book.ROWS[g][0][0]].number

func select(u,index):
	n=posmod(index,book.moves.size())
	var m=active()
	picks[m.group]=n-first(m.group)
	tick=0
	acc=0
	playing=true
	book.texture(m.id)
	u.get_window().title="潮汐对决 · 招式库 · "+m.title

func seek(t):
	tick=posmod(t,active().end)
	acc=0
	playing=false

func advance(dt):
	if not playing: return false
	acc+=dt*60*RATES[speed]
	if acc<1: return false
	tick=posmod(tick+int(acc),active().end+13)
	acc-=int(acc)
	return true

func keyboard(u,s,key):
	var ids={KEY_UP:"prev",KEY_DOWN:"next",KEY_LEFT:"prev_frame",KEY_RIGHT:"next_frame",
		KEY_BRACKETLEFT:"prev_group",KEY_BRACKETRIGHT:"next_group",KEY_ESCAPE:"menu",KEY_R:"restart",
		KEY_SPACE:"play",KEY_P:"play",KEY_N:"step",KEY_X:"mirror",KEY_I:"guide",KEY_O:"fx",
		KEY_ENTER:"apply",KEY_TAB:"trial",KEY_K:"trial"}
	if key>=KEY_1 and key<=KEY_8:
		var row=key-KEY_1
		if row<book.ROWS[active().group].size(): select(u,first(active().group)+row)
	elif ids.has(key): command(u,s,ids[key])

func command(u,s,id):
	var m=active()
	var k=book.frame(m,tick)
	match id:
		"menu": s.open(u,"menu")
		"trial":
			book.equip(n)
			s.open(u,"trial")
		"apply": book.equip(n)
		"prev","next": select(u,n+(-1 if id=="prev" else 1))
		"prev_group","next_group":
			var group=posmod(m.group+(-1 if id=="prev_group" else 1),5)
			select(u,first(group)+picks[group])
		"prev_frame","next_frame": seek(m.times[posmod(k+(-1 if id=="prev_frame" else 1),6)])
		"step": seek(0 if tick>=m.end-1 else tick+1)
		"mirror": mirror=not mirror
		"guide": guide=not guide
		"fx": effects=not effects
		"play":
			if tick>=m.end: tick=0
			playing=not playing
		"restart": select(u,n)
		_:
			if id.begins_with("slot_"): select(u,int(id.trim_prefix("slot_")))
			elif id.begins_with("group_"):
				var group=int(id[-1])
				select(u,first(group)+picks[group])
			elif id.begins_with("cell"): seek(m.times[int(id[-1])])
			elif id.begins_with("rate"): speed=int(id[-1])

func stage(u,s,m,col,t,k):
	var side=-1 if mirror else 1
	var z=3.15 if m.id=="super_wave" else 3.65 if m.id=="finisher" else 3.0 if m.id=="geyser" else 3.5 if m.id in ["fly","air_punch"] else 3.95
	var base=Vector2(598,540)
	var bias=82 if m.id=="super_wave" else 39 if m.id=="finisher" else m.travel*0.5+10
	var at=base+Vector2((book.shift(m,t)-bias)*z*side,-book.lift(m,t)*z)
	var area=Rect2(28,96,1140,510)
	u.draw_texture_rect_region(s.scenery,area,Rect2(100,142,760,340))
	u.rect(at.x-44*z,537,88*z,8,Color(0.05,0.03,0.12,0.58))
	if guide:
		u.line(36,540,1160,540,u.MINT)
		u.draw_dashed_line(Vector2(at.x,540),Vector2(at.x,115),Color(1,1,1,0.7),1.5,6)
	u.draw_set_transform(at.round(),0,Vector2(side,1))
	book.draw(u,m,t,0.46*z,Color.WHITE,effects)
	u.draw_set_transform(Vector2.ZERO)
	u.draw_rect(area,u.EDGE,false,2)
	u.panel(46,113,232,54,TAG,Color.TRANSPARENT,7)
	u.label("%02d"%[n+1],62,140,18,col,u.mono)
	u.label(m.title,107,139,23,u.TEXT,u.bold)
	u.panel(962,113,187,45,TAG,Color.TRANSPARENT,7)
	u.mid("%02d / 06    %s"%[k+1,book.phase(m,k)],962,136,187,17,col,u.bold)
	u.panel(46,551,1103,40,TAG,Color.TRANSPARENT,6)
	u.label(m.note,63,571,16,u.TEXT)
	var detail="总时长 %d F"%m.end
	if m.damage>0: detail="前摇 %d F     有效 %d F     后摇 %d F"%[m.start,m.active,m.end-m.times[4]]
	elif m.group==3: detail="无敌 %d F     位移 %d px"%[m.window[1]-m.window[0],abs(m.travel)]
	u.label(detail,705,571,15,col,u.bold,426,HORIZONTAL_ALIGNMENT_RIGHT)

func draw(u,s):
	var m=active()
	var g=m.group
	var col=COLORS[g]
	var t=mini(tick,m.end-1)
	var k=book.frame(m,t)
	u.rect(0,0,1600,76,Color("121925"))
	u.chip("menu","‹   动作总菜单",28,16,164,44)
	for i in 5:
		u.chip("group_"+str(i),book.GROUPS[i]+"   "+str(book.ROWS[i].size()),210+141*i,16,130,44,g==i,COLORS[i])
	u.chip("mirror","X  换边",938,16,104,44,mirror)
	u.chip("guide","I  参考线",1052,16,114,44,guide)
	u.chip("trial","Tab    装备并进入试招",1190,16,382,44,true,u.GOLD)
	stage(u,s,m,col,t,k)
	u.panel(28,622,1140,146,u.PANEL,u.EDGE,10)
	for j in 6:
		var x=40+j*188
		var over=u.hit("cell"+str(j),x,632,176,125,"定位原画")
		var on=j==k
		u.panel(x,632,176,125,Color(col,0.12) if on or over else Color("1b2536"),col if on or over else u.EDGE,7)
		u.draw_set_transform(Vector2(x+52,731),0,Vector2(-1 if mirror else 1,1))
		book.sprite(u,m.id,j,Vector2.ZERO,0.34)
		u.draw_set_transform(Vector2.ZERO)
		u.label("%02d"%(j+1),x+104,658,15,col,u.mono)
		u.label(book.phase(m,j),x+104,690,16,u.TEXT,u.bold)
		u.label("%d F"%(m.times[j+1]-m.times[j]),x+104,722,15,u.DIM,u.mono)
		if on: u.rect(x+5,751,166.0*(1+t-m.times[j])/(m.times[j+1]-m.times[j]),3,col)
	u.panel(28,785,1140,91,u.PANEL,u.EDGE,10)
	u.chip("play","P   暂停" if playing else "P   继续",45,807,133,45,true,col,"",true)
	u.chip("step","N   逐帧",190,807,120,45)
	u.chip("restart","R   重播",321,807,120,45)
	u.chip("fx","O   特效",452,807,120,45,effects,col)
	u.label("播放速度",628,829,16,u.DIM)
	for j in 4: u.chip("rate"+str(j),["0.1×","0.25×","0.5×","1×"][j],726+j*107,807,96,45,speed==j)
	u.label("↑ ↓  切招     [  ]  切组     ← →  切原画     空格  播放 / 暂停     试招中按 K 出招，− / = 换招",33,913,16,u.DIM)
	u.label("%02d / %02d F"%[t+1,m.end],957,913,17,col,u.mono,205,HORIZONTAL_ALIGNMENT_RIGHT)
	u.panel(1190,96,382,839,u.PANEL,u.EDGE,12)
	u.label("招式库",1212,136,24,u.TEXT,u.bold)
	u.label("%02d / %02d"%[n+1,book.moves.size()],1426,136,18,col,u.mono,121,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in book.ROWS[g].size():
		var index=first(g)+i
		var item=book.moves[index]
		var y=177+i*74
		var hot=u.hit("slot_"+str(index),1206,y,350,65)
		var on=index==n
		u.panel(1206,y,350,65,Color(col,0.13) if on or hot else Color("1b2536"),col if on or hot else u.EDGE,8)
		u.label(str(i+1),1220,y+32,15,col,u.mono)
		book.sprite(u,item.id,3,Vector2(1285,y+58),0.222)
		u.label(item.title,1336,y+32,18,u.TEXT,u.bold)
		u.label("%d F"%item.end,1480,y+32,15,u.DIM,u.mono,59,HORIZONTAL_ALIGNMENT_RIGHT)
	u.line(1210,784,1552,784,u.EDGE)
	u.label("实战 K    "+book.current().title,1214,810,17,col,u.bold)
	u.chip("apply","Enter    装备"+m.title,1209,839,344,49,true,col,"",true)
	u.label("其他窗口已更新，仅本次生效" if book.store.conflict else "保存失败，仅本次生效" if book.save_failed else "防御用 S，下蹲防御用 Ctrl + S",1213,912,15,u.DIM)
