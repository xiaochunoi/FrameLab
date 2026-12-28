extends Control
const Sequence=preload("res://sequence.gd")
const Art=preload("res://battle/art_data.gd")
const Anchors=preload("res://battle/art_anchors.gd")
const BG=Color("0d111b")
const PANEL=Color("151c29")
const EDGE=Color("303a4d")
const DIM=Color("9aaac2")
const TEXT=Color("f0f5ff")
const MINT=Color("69efce")
const GOLD=Color("ffbe75")
const LANES=[Color("79c6ff"),Color("caabff"),Color("69efce"),Color("ffaf80")]
const LEFT=140.0
const WIDTH=1042.0
const TOP=642
const RH=63
var seq=Sequence.new()
var arena
var arcade=preload("res://battle/arcade.gd").new()
var front=preload("res://battle/player_front.gd").new()
var studio=preload("res://studio.gd").new()

func start_fight():
	if arena: arena.training=false
	if not arena:
		arena=preload("res://battle/arena.gd").new()
		add_child(arena)
		arena.setup(self)
	arena.open()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and arcade and arcade.playing(): arcade.focus_lost()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and studio and studio.page=="walk": studio.walk.release_keys()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and arena and arena.active: arena.lost_focus()
var regular=SystemFont.new()
var bold=SystemFont.new()
var mono=SystemFont.new()
var display=SystemFont.new()
var sheets=[]
var centers=[]
var buttons=[]
var hovered=""
var detail=""
var dragging=false
var message=""
var expires=0
var solo=false
var reset_until=0
var mouse=Vector2.ZERO

func _exit_tree():
	Art.finish()

func _ready():
	for n in Sequence.COUNTS: Art.warm("res://art/heavy_%02d.png"%n)
	preload("res://battle/hero_motion.gd").warm()
	preload("res://battle/exchange_art.gd").warm()
	preload("res://battle/xuan_art.gd").warm()
	preload("res://battle/tidal_fx.gd").warm()
	for id in ["xuanjiao","xuanjiao_heated","xuan_attacks","xuan_attacks_heated","tide_reactions","ocean_atlas"]:
		Art.warm("res://art/"+id+".png")
	for id in arcade.loadout.IDS: Art.warm("res://art/vfx_"+id+".png")
	for m in studio.book.moves: Art.warm("res://art/act_"+m.id+".png")
	for id in studio.poses: Art.warm("res://art/"+id+"_"+"abcd"[studio.choice(id)]+".png")
	regular.font_names=["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"]
	bold.font_names=regular.font_names
	bold.font_weight=700
	mono.font_names=["Consolas","DejaVu Sans Mono"]
	mono.font_weight=700
	display.font_names=["Arial","Microsoft YaHei"]
	display.font_weight=800
	var font_path="res://fonts/NotoSansCJKsc-Regular.otf"
	if FileAccess.file_exists(font_path):
		var cjk=FontFile.new()
		if cjk.load_dynamic_font(font_path)==OK:
			for f in [regular,bold,display,mono]: f.fallbacks=[cjk]
	get_window().min_size=Vector2i(960,576)
	if DisplayServer.get_name()!="headless" and not OS.has_environment("TIDE_QA_DIR"):
		var screen=DisplayServer.screen_get_usable_rect(get_window().current_screen)
		var factor=minf(1.0,minf((screen.size.x-40)/1600.0,(screen.size.y-70)/960.0))
		get_window().size=Vector2i(Vector2(1600,960)*factor)
		get_window().position=screen.position+(screen.size-get_window().size)/2
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for n in Sequence.COUNTS:
		var im=Art.read("res://art/heavy_%02d.png"%n)
		if im==null or im.get_size()!=Vector2i(384*n,288):
			push_error("Invalid strip %d"%n)
			get_tree().quit(1)
			return
		var row=[]
		var mass=[]
		for i in n:
			var piece=im.get_region(Rect2i(i*384,0,384,288))
			var point=Anchors.CENTERS[n][i]
			mass.append(Vector2(point[0],point[1])/point[2])
			piece.generate_mipmaps()
			row.append(ImageTexture.create_from_image(piece))
		sheets.append(row)
		centers.append(mass)
	if not seq.load_settings(): notify("参数文件格式异常，已使用默认值。")
	set_process(true)
	studio.load_choice()
	front.setup(self)
	var flags=OS.get_cmdline_user_args()
	for id in studio.Motion.IDS+studio.Air.IDS:
		if "--"+id in flags:
			studio.open(self,id)
			return
	if "--home" in flags or (flags.is_empty() and get_tree().current_scene==self):
		arcade.home(self)
	elif "--vfx" in flags:
		arcade.home(self)
		arcade.open_vfx()
	elif "--ocean" in flags:
		arcade.home(self)
		arcade.open_ocean()
	elif "--practice" in flags or "--versus" in flags:
		arcade.home(self)
		arcade.enter("--practice" in flags)
	elif "--moves" in flags:
		studio.open(self,"moves")
	elif "--walk" in flags:
		studio.open(self,"walk")
	elif "--idle" in flags:
		studio.open(self,"idle")
	elif "--menu" in flags:
		studio.open(self,"menu")
	elif "--fight" in OS.get_cmdline_user_args():
		start_fight()
		if "--force" in OS.get_cmdline_user_args():
			arena.activate("tab_force")
			arena.activate("repeat")
		elif "--stride" in OS.get_cmdline_user_args():
			arena.activate("tab_stride")
		elif "--chase" in OS.get_cmdline_user_args():
			arena.activate("tab_chase")
		elif "--combo" in OS.get_cmdline_user_args():
			arena.activate("tab_live")
		elif "--stun" in OS.get_cmdline_user_args():
			arena.activate("stun_panel")
		elif "--cancel" in OS.get_cmdline_user_args():
			arena.activate("cancel_panel")
		elif "--buffer" in OS.get_cmdline_user_args():
			arena.activate("input_panel")
		elif "--links" in OS.get_cmdline_user_args():
			arena.activate("links_panel")
		elif "--recovery" in OS.get_cmdline_user_args():
			arena.activate("row3")
			arena.activate("recoil4")
			arena.activate("recovery_grid")
			arena.activate("rate2")
		elif "--recoil" in OS.get_cmdline_user_args():
			arena.activate("recoil_grid")
			arena.activate("rate2")
		elif "--push" in OS.get_cmdline_user_args():
			arena.activate("push_distance")
			arena.activate("rate2")
		elif "--camera" in OS.get_cmdline_user_args():
			arena.activate("camera")
		elif "--hitstop" in OS.get_cmdline_user_args():
			arena.activate("timing")
		elif "--effects" in OS.get_cmdline_user_args():
			arena.activate("rate2")
			arena.activate("effects")
		elif "--trio" in OS.get_cmdline_user_args():
			arena.activate("rate2")
			arena.activate("trio")
		elif "--compare" in OS.get_cmdline_user_args():
			arena.activate("rate2")
			arena.activate("compare")

func _process(dt):
	if arcade.page!="":
		arcade.update(dt)
		return
	if studio.page!="":
		studio.update(self,dt)
		return
	if arena and arena.active: return
	if seq.update(dt): queue_redraw()
	var now=Time.get_ticks_msec()
	if message!="" and now>expires:
		message=""
		queue_redraw()
	if reset_until!=0 and now>reset_until:
		reset_until=0
		queue_redraw()

func notify(s):
	message=s
	expires=Time.get_ticks_msec()+2600
	queue_redraw()

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(x,y,x2,y2,c,w=1):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func panel(x,y,w,h,c,border=Color.TRANSPARENT,r=9,stroke=1):
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(r)
	if border.a>0:
		s.set_border_width_all(stroke)
		s.border_color=border
	draw_style_box(s,Rect2(x,y,w,h))

# y is the text center. Use a shared baseline for Latin labels and Chinese text.
func label(value,x,y,sz=16,color=TEXT,font=null,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	var f=font if font else regular
	if arcade.page!="" and front.profile.prefs.clear:
		if f==regular: f=bold
		if color.get_luminance()>0.25: color=color.lightened(0.27)
	var baseline=round(y+(f.get_ascent(sz)-f.get_descent(sz))*0.5)
	draw_string(f,Vector2(round(x),baseline),str(value),align,width,sz,color)

func mid(value,x,y,width,sz=16,color=TEXT,font=null):
	label(value,x,y,sz,color,font,width,HORIZONTAL_ALIGNMENT_CENTER)

func hit(id,x,y,w,h,hint=""):
	buttons.append([id,Rect2(x,y,w,h),hint])
	return hovered==id

func chip(id,title,x,y,w,h,on=false,accent=MINT,help="",solid=false):
	var over=hit(id,x,y,w,h,help)
	var fill=Color("222c3e") if not over else Color("314057")
	var ink=TEXT if over else DIM
	if on:
		fill=accent if solid else Color(accent,0.19 if over else 0.12)
		ink=BG if solid else accent
	panel(x,y,w,h,fill,Color(accent,0.4) if on and not solid else Color.TRANSPARENT,7)
	mid(title,x,y+h/2.0,w,16,ink,bold if on else regular)

func triangle(a,b,c,col):
	draw_colored_polygon(PackedVector2Array([a,b,c]),col)

func transport(id,x,kind,help):
	var over=hit(id,x,484,46,44,help)
	var center=Vector2(x+23,506)
	var is_play=kind=="play"
	var col=BG if is_play else (MINT if over else TEXT)
	panel(x,484,46,44,(MINT.lightened(0.18) if over else MINT) if is_play else (Color("35445c") if over else Color("222c3e")),Color.TRANSPARENT,9)
	if is_play and seq.running:
		for i in [-6,2]: rect(center.x+i,497,4,18,col)
	elif kind=="loop":
		draw_arc(center,10,0.2,5.45,32,col,2,true)
		triangle(center+Vector2(3,-6),center+Vector2(10,-4),center+Vector2(9,-13),col)
	else:
		var dir=-1 if kind=="back" else 1
		var p=center+Vector2(2 if is_play else -dir,0)
		triangle(p+Vector2(-6*dir,-9),p+Vector2(8*dir,0),p+Vector2(-6*dir,9),col)
		if not is_play: line(p.x+10*dir,497,p.x+10*dir,515,col,2.5)

func _draw():
	draw_page()
	var audio=preload("res://battle/sound.gd").missing
	if not Art.missing.is_empty() or not audio.is_empty():
		var file=Art.missing.back() if not Art.missing.is_empty() else audio.back()
		panel(size.x/2-298,78,596,40,PANEL,GOLD)
		mid("资源异常 · "+file.get_file()+"，请重新解压游戏",size.x/2-298,98,596,17,GOLD,bold)

func draw_page():
	buttons.clear()
	rect(0,0,1600,960,BG)
	if arcade.page!="":
		arcade.paint()
		front.paint()
		return
	if studio.page!="":
		studio.paint(self)
		if studio.page=="menu":
			label("研究室 J 重拳    /    实战 %s 轻拳"%front.profile.caption("J"),650,922,17,GOLD,bold)
		return
	if arena and arena.active:
		arena.HUD.paint(arena)
		return
	header()
	if solo:
		stage(seq.row,28,94,1544,369,true)
	else:
		for r in 4: stage(r,28+389*r,94,377,369,false)
	toolbar()
	timeline()
	inspector()
	footer()

func header():
	rect(0,0,1600,74,Color("121925"))
	line(0,73,1600,73,EDGE)
	for i in 3:
		var x=30+9*i
		var y=25-i*2
		draw_colored_polygon(PackedVector2Array([Vector2(x,y+27),Vector2(x+8,y),Vector2(x+15,y),Vector2(x+7,y+27)]),Color(MINT,0.42+i*0.29))
	label("潮汐对决",79,36,26,TEXT,display)
	line(239,22,239,52,EDGE)
	label("重拳序列对比",263,36,21,TEXT,bold)
	panel(413,23,94,28,Color("212d40"),Color.TRANSPARENT,5)
	mid("60 Hz",413,37,94,16,DIM,mono)
	chip("menu","‹  动作总菜单",547,17,165,40,false,MINT,"Backspace  返回动作研究总菜单")
	chip("idle","战斗待机",722,17,153,40,false)
	chip("fight","进入实战   Tab",905,17,169,40,true,GOLD,"使用选中的重拳进入对战，带入当前编辑参数")
	var base=1103
	panel(base-4,14,284,46,BG,EDGE)
	chip("mode0","独立原画",base,18,136,38,seq.mode==0,MINT,"四张独立生成的原图，各自保留完整动作")
	chip("mode1","同源抽帧",base+140,18,136,38,seq.mode==1,MINT,"只从 12 帧那一组取图，控制角色造型和机位差异")
	chip("save","保存参数"+(" *" if seq.dirty else ""),1410,15,162,44,true,MINT,"Ctrl + S    保存两套模式的节奏、偏移和显示选项到项目目录",true)
	if message!="": label(message,526,37,16,GOLD,bold,361,HORIZONTAL_ALIGNMENT_RIGHT)

func sprite(r,i,anchor,scale,tint=Color.WHITE):
	var src=seq.source(r,i)
	var f=seq.track(r)[i]
	var p=anchor+(Vector2(f.x,f.y)-Vector2(192,264))*scale
	draw_texture_rect(sheets[src.x][src.y],Rect2(p.round(),Vector2(384,288)*scale),false,tint)

func stage(r,x,y,w,h,large):
	var color=LANES[r]
	var selected=seq.row==r
	var idx=seq.frame(r)
	var over=hit("lane"+str(r),x,y,w,h,"单击选择轨道，双击放大或返回四组对比")
	var ax=x+floor(w*0.5)
	var ay=y+302
	var point=Vector2(ax,ay)
	var scale=1.20 if large else 1.01
	panel(x,y,w,h,Color("1a2538") if selected else Color("182134"),color if selected else (DIM if over else EDGE),13,2 if selected else 1)
	for k in range(-28 if large else -6,29 if large else 7):
		var xx=ax+k*26
		line(xx,y+59,xx,ay,Color("263349") if k!=0 else Color("35465f"))
	for k in range(1,10):
		line(x+3,ay-k*26,x+w-3,ay-k*26,Color("263349"))
	if seq.ground:
		line(x+3,ay,x+w-3,ay,Color("67839f"),1.5)
		for k in range(-35 if large else -8,36 if large else 9):
			line(ax+k*20,ay,ax+k*20,ay+(8 if k%4==0 else 4),Color("657792"))
		line(ax-5,ay,ax+5,ay,color,2)
		line(ax,ay-5,ax,ay+5,color,2)
	draw_set_transform(point-Vector2(0,2),0,Vector2(1,0.093))
	draw_circle(Vector2.ZERO,95*scale,Color(0.02,0.04,0.09,0.47))
	draw_set_transform(Vector2.ZERO)
	if seq.onion:
		if idx>0: sprite(r,idx-1,point,scale,Color(0.4,1.0,0.92,0.32))
		if idx+1<Sequence.COUNTS[r]: sprite(r,idx+1,point,scale,Color(1.0,0.52,0.58,0.29))
	sprite(r,idx,point,scale)
	if seq.trace:
		var dots=PackedVector2Array()
		for j in Sequence.COUNTS[r]:
			var src=seq.source(r,j)
			var f=seq.track(r)[j]
			dots.append(point+(centers[src.x][src.y]-Vector2(192,264)+Vector2(f.x,f.y))*scale)
		draw_polyline(dots,Color("101522"),5,true)
		draw_polyline(dots,GOLD,2,true)
		for p in dots: draw_circle(p,2.5,GOLD)
		draw_circle(dots[idx],6,BG)
		draw_circle(dots[idx],4,Color.WHITE)
	if seq.boxes and idx==Sequence.HIT[r]:
		var src=seq.source(r,idx)
		var f=seq.track(r)[idx]
		var p=point+(Sequence.FISTS[src.x]-Vector2(192,264)+Vector2(f.x,f.y))*scale
		var box=Rect2(p-Vector2(24,18)*scale,Vector2(48,36)*scale)
		draw_rect(box,Color(1.0,0.34,0.37,0.20))
		draw_rect(box,Color("ff7078"),false,2)
	panel(x+18,y+19,5,23,color,Color.TRANSPARENT,2)
	label("%02d"%Sequence.COUNTS[r],x+34,y+30,29,TEXT,display)
	label("帧",x+76,y+32,17,DIM,bold)
	var status=seq.phase(r)
	var tint=GOLD if status in ["打点","停顿"] else color
	panel(x+w-82,y+16,64,29,Color(tint,0.11),Color.TRANSPARENT,6)
	mid(status,x+w-82,y+30,64,16,tint,bold)
	if large:
		chip("exit","返回四组",x+120,y+13,112,36,true,MINT)
		for d in [-1,1]:
			var prev=posmod(idx+d,Sequence.COUNTS[r])
			var px=ax+d*506
			var split=ax+d*291
			line(split,y+60,split,ay-10,Color("435369"))
			var f=seq.track(r)[prev]
			sprite(r,prev,Vector2(px,ay),0.85,Color(1,1,1,0.72))
			var caption=("上一张" if d<0 else "下一张")+"  ·  %02d  %s  /  %d F"%[prev+1,Sequence.PHASE[Sequence.PICKS[r][prev]],f.ticks]
			mid(caption,px-165,y+83,330,17,DIM,bold)
			hit("cell%d_%d"%[r,prev],px-170,y+65,340,235,"单击跳转到这张原画")
	var range_w=w-150
	var step=range_w/float(Sequence.COUNTS[r])
	for j in Sequence.COUNTS[r]:
		panel(x+18+step*j,y+335,step-4,7,color if j==idx else Color(color,0.36 if j<idx else 0.14),Color.TRANSPARENT,2)
	label("%02d / %02d"%[idx+1,Sequence.COUNTS[r]],x+w-107,y+339,18,TEXT,mono,86,HORIZONTAL_ALIGNMENT_RIGHT)

func toolbar():
	panel(28,475,1544,63,PANEL,EDGE,11)
	transport("prev",39,"back","←  上一张原画，按当前选中的轨道跳转")
	transport("play",92,"play","空格  播放或暂停四组动作")
	transport("next",145,"next","→  下一张原画，按当前选中的轨道跳转")
	chip("loop","循环",202,487,74,38,seq.looped,MINT,"关闭后停在最后一帧，按空格从头播放")
	line(293,489,293,524,EDGE)
	for j in Sequence.SPEED.size():
		var v=Sequence.SPEED[j]
		chip("speed"+str(j),str(v).trim_suffix(".0")+"×",310+j*74,488,70,36,j==seq.speed,MINT,"调整整体播放速度，保留每张图的逻辑帧数")
	line(842,489,842,524,EDGE)
	for j in 4:
		var item=[["onion","洋葱皮","O  上一张青色，下一张红色，推荐暂停后开启"],["ground","脚底线","B  显示脚底基准与等距刻度"],["trace","重心轨迹","T  以中段不透明像素的平均位置近似身体重心"],["boxes","攻击框","H  仅在打点图显示手工标注的拳头范围"]][j]
		chip(item[0],item[1],868+125*j,487,116,38,seq.get(item[0]),MINT,item[2])
	chip("zoom","四组对比" if solo else "单组放大",1410,487,145,38,solo,MINT,"双击预览切换，按 Esc 返回")

func timeline():
	panel(28,553,1176,352,PANEL,EDGE,11)
	label("动作时间轴",49,582,20,TEXT,bold)
	var count=seq.total()
	var unit=WIDTH/count
	var gap=seq.tick>=count
	label(("间隔 %02d"%[seq.tick-count+1] if gap else "%02d / %02d F"%[seq.tick+1,count]),186,582,18,MINT,mono)
	draw_circle(Vector2(732,582),5,GOLD)
	label("打点",745,581,15,DIM)
	for i in 5: line(812+i*4,589,820+i*4,575,Color(MINT,0.7),1.5)
	label("命中停顿",845,581,15,DIM)
	chip("minus","− 1 F",982,565,91,34,false,MINT,"[  后退一个逻辑帧")
	chip("plus","+ 1 F",1082,565,100,34,false,MINT,"]  前进一个逻辑帧")
	var jump=1
	while jump*unit<32: jump+=1
	for t in range(0,count,jump):
		var px=LEFT+t*unit
		label("%02d"%(t+1),px+3,620,14,DIM,mono)
		line(px,631,px,637,EDGE)
	hit("seek",LEFT,606,WIDTH,34,"拖动标尺定位到指定逻辑帧")
	for r in 4:
		var y=TOP+r*RH
		var active=seq.row==r
		var color=LANES[r]
		var over=hit("lane"+str(r),41,y,90,56,"选择这组动作进行编辑")
		panel(41,y,90,56,Color(color,0.14 if active or over else 0.045),color if active else Color.TRANSPARENT,7)
		mid("%02d 帧"%Sequence.COUNTS[r],41,y+18,90,17,color,bold)
		mid("%d F"%seq.length(r),41,y+40,90,13,DIM,mono)
		for j in Sequence.COUNTS[r]:
			var px=LEFT+unit*seq.start(r,j)
			var width=unit*seq.span(r,j)
			var current=j==seq.frame(r)
			var highlight=hit("cell%d_%d"%[r,j],px,y,width,56,"%02d 帧组   第 %d 张 · %s   持续 %d F   单击暂停并选中，滚轮调时长"%[Sequence.COUNTS[r],j+1,Sequence.PHASE[Sequence.PICKS[r][j]],seq.track(r)[j].ticks])
			var bg=Color("222e42").lerp(color,0.19 if current else (0.12 if highlight else 0.025))
			panel(px+1,y,width-2,56,bg,color if current else (Color(color,0.6) if highlight else Color.TRANSPARENT),5,2 if active else 1)
			if j==Sequence.HIT[r]:
				var hit_w=seq.current().stop*unit
				if hit_w>0:
					for q in range(3,int(hit_w),7):
						var a=minf(51,hit_w-q)
						line(px+q,y+54,px+q+a,y+54-a,Color(MINT,0.17))
				if width>16: draw_circle(Vector2(px+9,y+8),4,GOLD)
			var src=seq.source(r,j)
			var s=minf(0.226,(width-3)/342.0)
			if s>0.02:
				draw_texture_rect(sheets[src.x][src.y],Rect2(px+width*0.5-192*s,y+28-152*s,384*s,288*s),false,Color.WHITE if current else Color(1,1,1,0.86))
			if width>96: label("%02d"%(j+1),px+8,y+41,13,color if current else DIM,mono)
	if not gap:
		var x=LEFT+unit*(seq.tick+0.5)
		line(x,637,x,889,Color(0.04,0.08,0.09,0.75),4)
		line(x,637,x,889,MINT,2)
		triangle(Vector2(x-7,630),Vector2(x+7,630),Vector2(x,640),MINT)

func stepper(key,title,y,val,unit,help):
	label(title,1244,y,16,DIM)
	if unit!="": label(unit,1322,y,14,Color("8091ab"),mono)
	panel(1366,y-16,184,32,BG,Color.TRANSPARENT,6)
	chip(key+"-","−",1366,y-16,40,32,false,MINT,help)
	mid(val,1406,y,104,18,TEXT,mono)
	chip(key+"+","+",1510,y-16,40,32,false,MINT,help)

func inspector():
	panel(1218,553,354,352,PANEL,EDGE,11)
	var r=seq.row
	var j=seq.frame(r)
	var f=seq.track(r)[j]
	label("参数",1243,583,20,TEXT,bold)
	label("%02d 帧组  /  第 %02d 张"%[Sequence.COUNTS[r],j+1],1309,583,16,LANES[r],bold)
	line(1244,609,1549,609,EDGE)
	stepper("ticks","图片时长",637,f.ticks,"F","当前图片持续的逻辑帧数，不含停顿。编辑会暂停播放")
	stepper("x","水平偏移",681,f.x,"px","只调整当前原画，右移为正")
	stepper("y","垂直偏移",725,f.y,"px","只调整当前原画，下移为正")
	line(1244,750,1549,750,EDGE)
	stepper("stop","命中停顿",777,seq.current().stop,"F","调整后主角与 Boss 同步停顿，设为 0 取消停顿")
	stepper("rest","循环间隔",820,seq.current().rest,"F","四组播放结束后保持最后一张的时间")
	chip("impact","定位打点",1243,855,147,35,true,GOLD,"I  暂停在所选组拳头伸出的第一帧")
	chip("reset","确认重置" if reset_until!=0 else "重置本模式",1402,855,149,35,reset_until!=0,GOLD,"恢复当前模式下四条轨道的默认时长、位置与停顿")

func footer():
	rect(0,920,1600,40,Color("111724"))
	if detail!="":
		label(detail,31,939,15,MINT)
	else:
		label("空格  播放 / 暂停         ← →  切换原画         [  ]  逐帧         1 – 4  选组         I  打点         双击预览  放大",31,939,15,DIM)
	var source_text="独立原画  ·  30 张" if not seq.mode else "同源抽帧  ·  第 %02d / 12 张"%(seq.source(seq.row,seq.frame(seq.row)).y+1)
	label(source_text,1260,939,15,DIM,regular,308,HORIZONTAL_ALIGNMENT_RIGHT)

func hover_at(p):
	var target=""
	var hint=""
	for i in range(buttons.size()-1,-1,-1):
		var b=buttons[i]
		if b[1].has_point(p):
			target=b[0]
			hint=b[2]
			break
	if target!=hovered or hint!=detail:
		hovered=target
		detail=hint
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if target!="" else CURSOR_ARROW
		queue_redraw()
	return target

func _gui_input(event):
	if arcade.page!="":
		if event is InputEventMouseMotion: hover_at(event.position)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			front.click(hover_at(event.position))
		return
	if studio.page!="":
		if event is InputEventMouseMotion: hover_at(event.position)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			studio.click(self,hover_at(event.position))
		return
	if arena and arena.active:
		if event is InputEventMouseMotion:
			hover_at(event.position)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var target=hover_at(event.position)
			if target=="menu": studio.open(self,"menu")
			else: arena.activate(target)
		return
	if event is InputEventMouseMotion:
		mouse=event.position
		hover_at(mouse)
		if dragging:
			seek_at(mouse.x)
	elif event is InputEventMouseButton:
		mouse=event.position
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT: dragging=false
			return
		var id=hover_at(mouse)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if id=="seek":
				dragging=true
				seek_at(mouse.x)
			elif id.begins_with("lane") and event.double_click and mouse.y<465:
				invoke("zoom")
			else: invoke(id)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and id.begins_with("cell"):
			invoke(id)
			seq.edit("ticks",1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			queue_redraw()

func seek_at(x):
	seq.seek(floori((x-LEFT)*seq.total()/WIDTH))
	queue_redraw()

func invoke(id):
	if id in ["menu","idle"]:
		studio.open(self,id)
		return
	if id=="fight":
		start_fight()
		return
	if id!="reset": reset_until=0
	match id:
		"save":
			notify("已保存到用户目录 timing.json" if seq.save_settings() else seq.save_message)
		"reset":
			if reset_until>Time.get_ticks_msec():
				seq.restore()
				reset_until=0
			else: reset_until=Time.get_ticks_msec()+3000
		"zoom","exit": solo=not solo
		"prev","next": seq.pose(-1 if id=="prev" else 1)
		"minus","plus": seq.seek(posmod(mini(seq.tick,seq.total()-1)+(-1 if id=="minus" else 1),seq.total()))
		"play": seq.play()
		"impact": seq.seek(seq.start(seq.row,Sequence.HIT[seq.row]))
		"loop","ground","trace","boxes","onion":
			var prop="looped" if id=="loop" else id
			seq.set(prop,not seq.get(prop))
			seq.dirty=true
		"mode0","mode1":
			var keep=seq.running
			seq.mode=int(id[-1])
			seq.seek(seq.tick)
			seq.running=keep
			seq.dirty=true
		_:
			if id.begins_with("speed"):
				seq.speed=int(id[-1])
				seq.dirty=true
			elif id.begins_with("lane"):
				seq.row=int(id[-1])
			elif id.begins_with("cell"):
				var parts=id.substr(4).split("_")
				seq.row=int(parts[0])
				seq.seek(seq.start(seq.row,int(parts[1])))
			elif id.ends_with("-") or id.ends_with("+"):
				seq.edit(id.left(-1),1 if id.ends_with("+") else -1)
	queue_redraw()

func _input(e):
	if arcade.page!="":
		if front.event(e):
			get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
		if arena and arena.active: studio.open(self,"menu")
		arcade.home(self)
		get_viewport().set_input_as_handled()
		return
	if studio.page=="menu" and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if not e.echo: arcade.home(self)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and e.keycode==KEY_BACKSPACE:
		if not e.echo: studio.open(self,"moves" if arena and arena.active and arena.training else "menu")
		get_viewport().set_input_as_handled()
		return
	if studio.page!="":
		if e is InputEventKey:
			studio.keyboard(self,e)
			get_viewport().set_input_as_handled()
		return
	if arena and arena.active:
		arena.keyboard(e)
		if e is InputEventKey: get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_TAB,KEY_F1]:
		start_fight()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed:
		var map={KEY_SPACE:"play",KEY_LEFT:"prev",KEY_RIGHT:"next",KEY_BRACKETLEFT:"minus",KEY_BRACKETRIGHT:"plus",KEY_I:"impact",KEY_T:"trace",KEY_O:"onion",KEY_B:"ground",KEY_H:"boxes",KEY_1:"lane0",KEY_2:"lane1",KEY_3:"lane2",KEY_4:"lane3"}
		if e.echo and not e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_BRACKETLEFT,KEY_BRACKETRIGHT]: return
		if e.ctrl_pressed and e.keycode==KEY_S: invoke("save")
		elif e.keycode==KEY_ESCAPE and solo: invoke("exit")
		elif e.keycode in map: invoke(map[e.keycode])
