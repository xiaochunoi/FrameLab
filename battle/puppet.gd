extends Node2D
const Fighter = preload("res://battle/fighter.gd")
const Reaction=preload("res://battle/reactions.gd")
const INK = Color("171329")
const GOLD = Color("ffbb55")
const LIGHT = Color("fff1b1")
const RED = Color("e63843")
var sheets := {}
var dark:Color
var mid:Color
var lit:Color
var edge:Color
var accent:Color
var foe:bool
var body_tint := Color.WHITE

func box(x,y,w,h,c):
	draw_rect(Rect2(round(x),round(y),round(w),round(h)),c * body_tint)

func poly(coords:Array,c):
	var pts = PackedVector2Array()
	for i in range(0,coords.size(),2): pts.append(Vector2(round(coords[i]),round(coords[i+1])))
	draw_colored_polygon(pts,c * body_tint)

func stroke(a:Vector2,b:Vector2,w:float,c):
	var d = b-a
	if d.length_squared()<1: return
	var off = d.normalized().orthogonal()*w*0.5
	draw_colored_polygon(PackedVector2Array([(a-off).round(),(b-off).round(),(b+off).round(),(a+off).round()]), c * body_tint)

func disc(p:Vector2,r:float,c):
	draw_circle(p.round(),r,c * body_tint)

func load_art(folder:String, key:String, count:int, w:int, h:int):
	var path = "res://art/"+folder+"/"+key+".png"
	if not FileAccess.file_exists(path): return
	var img = preload("res://battle/art_data.gd").read(path)
	if img==null or img.is_empty() or img.get_width()*h != img.get_height()*w*count or img.get_width()%count!=0 or (folder!="stage" and img.detect_alpha()==Image.ALPHA_NONE):
		push_warning("Check PNG size / transparency: "+path)
		return
	sheets[folder+"/"+key] = ImageTexture.create_from_image(img)

func sheet(id:String, idx:int, n:int, target:Rect2, tint=Color.WHITE) -> bool:
	if not sheets.has(id): return false
	var tex:Texture2D = sheets[id]
	var w = float(tex.get_width())/n
	draw_texture_rect_region(tex,target,Rect2(idx*w,0,w,tex.get_height()),tint)
	return true

func limb(a:Vector2,b:Vector2,r:int,far:bool):
	var base = dark if far else mid
	var hi = mid if far else lit
	for layer in [0,1]:
		var color = INK if layer==0 else base
		var radius = r+2 if layer==0 else r
		stroke(a,b,radius*2,color)
		disc(a,radius,color)
		disc(b,radius,color)
	var shift = Vector2(-r*0.4,-r*0.42)
	stroke(a+shift,a.lerp(b,0.81)+shift,r*0.52,hi)
	stroke(a+Vector2(-2,r*0.44),b+Vector2(-2,r*0.44),3,dark)

func boot(p:Vector2,far:bool,kicking:bool):
	var x=p.x
	var y=p.y
	if kicking:
		disc(p,10,INK)
		box(x-5,y-12,12,24,INK)
		box(x-5,y-9,9,16,accent)
		box(x+4,y-10,2,20,LIGHT)
		box(x-8,y-5,6,10,GOLD)
		return
	poly([x-9,y-12,x+5,y-13,x+8,y-7,x+16,y-4,x+16,y+1,x-11,y+1],INK)
	poly([x-8,y-10,x+4,y-11,x+5,y-6,x+13,y-4,x+13,y-2,x-8,y-2],dark if far else accent)
	box(x-8,y-11,13,3,GOLD if not foe else edge)
	box(x+5,y-5,6,2,LIGHT)
	box(x-9,y-2,22,1,lit)

func leg(hip:Vector2,knee:Vector2,foot:Vector2,far:bool,kicking=false):
	var r = 10 if foe else 9
	limb(hip,knee,r,far)
	limb(knee,foot+Vector2(-3,0 if kicking else -9),r-2,far)
	stroke(hip.lerp(knee,0.35)+Vector2(0,-6),knee+Vector2(0,-5),2,lit)
	boot(foot,far,kicking)

func glove(hand:Vector2,elbow:Vector2,far:bool):
	var r = 12 if foe else 9
	var wrist = hand.move_toward(elbow,12)
	disc(wrist,r-1,INK)
	disc(wrist,r-3,GOLD if not foe else accent)
	var x=hand.x
	var y=hand.y
	disc(hand,r+2,INK)
	box(x-r+2,y-r-1,r*2,r*2,INK)
	disc(hand,r,mid if foe else Color("ac472d"))
	box(x-r+3,y-r+1,2*r-4,r,lit if foe else GOLD)
	box(x-r+4,y-r+1,2*r-6,2,edge if foe else LIGHT)
	for i in 3:
		var xx=x+r-3-i*(5 if foe else 4)
		box(xx,y-r+3,2,r-2,dark if foe else Color("d66829"))
	box(x-r+1,y+1,r,4,edge if foe else LIGHT)
	box(x-r+3,y+5,r,2,dark)
	box(x+r-2,y-r+3,2,r,edge if foe else LIGHT)

func arm(s:Vector2,e:Vector2,h:Vector2,far:bool):
	limb(s,e,10 if foe else 7,far)
	if foe:
		disc(s,14,INK)
		disc(s,12,mid)
		stroke(s+Vector2(-10,-5),s+Vector2(3,-11),4,lit)
		box(s.x-4,s.y-12,11,2,edge)
	limb(e,h,8 if foe else 5,far)
	glove(h,e,far)

func face_mask(head:Vector2,phase:int):
	var x=head.x
	var y=head.y
	if foe:
		# Sculpted ivory mask, horns and narrow ember slits
		poly([x-15,y-7,x-9,y-16,x+10,y-14,x+16,y-5,x+13,y+7,x+8,y+14,x-8,y+12,x-14,y+5],INK)
		poly([x-12,y-7,x-7,y-13,x+9,y-12,x+14,y-4,x+9,y+8,x+5,y+11,x-6,y+8],Color("ba8462"))
		poly([x-8,y-11,x+8,y-12,x+13,y-3,x+8,y+6,x+3,y+3,x-6,y+5],Color("ffe2a2"))
		poly([x-9,y-5,x+6,y-2,x+15,y-6,x+13,y+1,x+5,y+3,x-6,y+1],INK)
		box(x-3,y-2,7,2,RED)
		box(x+10,y-3,3,2,RED)
		poly([x-4,y+7,x+9,y+4,x+8,y+10,x+2,y+8,x-2,y+11],INK)
		for i in [-1,1]:
			var a = x+i*8
			poly([a-i*4,y-8,a+i*10,y-13,a+i*14,y-23,a+i*16,y-12,a+i*11,y-4,a,y-2],INK)
			poly([a-i*1,y-8,a+i*10,y-11,a+i*13,y-17,a+i*12,y-10,a+i*7,y-6,a,y-5],LIGHT)
	else:
		var hair=Color("fff5d7")
		disc(head+Vector2(-13,-11),8,INK)
		disc(head+Vector2(-13,-11),6,Color("d1b8b3"))
		poly([x-15,y-12,x-24,y-14-phase,x-21,y-19-phase,x-10,y-21,x-6,y-14],INK)
		poly([x-20,y-16-phase,x-16,y-19-phase,x-10,y-18,x-8,y-13],hair)
		disc(head,14,INK)
		poly([x-6,y-7,x+12,y-6,x+15,y+2,x+9,y+11,x-2,y+9,x-7,y+4],Color("c17153"))
		poly([x+1,y-6,x+11,y-3,x+14,y+2,x+9,y+9,x+3,y+5],Color("ffc388"))
		poly([x-15,y+4,x-18,y-9,x-12,y-8,x-13,y-18,x-3,y-14,x+7,y-19,x+7,y-14,x+14,y-13,x+18,y-3,x+12,y-5,x+9,y+2,x+6,y-4,x-3,y+4,x-2,y-2,x-10,y+6],INK)
		poly([x-13,y+1,x-15,y-6,x-9,y-5,x-11,y-14,x-3,y-11,x+5,y-16,x+5,y-12,x+13,y-11,x+15,y-6,x+10,y-8,x+9,y-2,x+6,y-7,x,y,x+1,y-5,x-8,y+3],hair)
		stroke(head+Vector2(-10,-9),head+Vector2(-3,-5),2,Color("c299a2"))
		box(x+5,y+1,7,2,INK)
		box(x+9,y+2,2,2,INK)
		box(x+8,y+6,4,1,INK)

func puppet(s:String,i:int,is_cpu:bool,pose:Array=[],base:Transform2D=Transform2D.IDENTITY):
	foe = is_cpu
	dark = Color("10303f") if foe else Color("282039")
	mid = Color("17535b") if foe else Color("443356")
	lit = Color("2f9394") if foe else Color("725275")
	edge = Color("85e6c5") if foe else Color("ffd692")
	accent = Color("c94c35") if foe else RED
	var swing = [0,1,2,1,0,-1][i%6]
	var hip = Vector2(0,-39+swing)
	var tilt = 6
	var h = 28 if foe else 25
	var a = Vector2(-31,0)
	var b = Vector2(29,0)
	var near_hand = Vector2(7,-49+swing)
	var far_hand = Vector2(27 if foe else 39,-63+swing)
	var kick = false
	var strike = false
	var lift = 0
	if s=="walk":
		var w = sin(i*PI/4)
		a.x += round(w*19)
		b.x -= round(w*19)
		a.y = -maxf(0,cos(i*PI/4)*8)
		b.y = -maxf(0,-cos(i*PI/4)*8)
		hip.y += abs(w)*4
		near_hand.x -= w*8
		far_hand.x += w*6
	if s=="guard":
		hip.y += 5
		near_hand = Vector2(22,-61)
		far_hand = Vector2(28,-53)
		tilt = -2
	if s=="jump" or s=="air":
		a = Vector2(-24,-12)
		b = Vector2(19,-25)
		lift = 12
		tilt = -5+i*3
		near_hand.y -= 12
	if s=="dash":
		hip += Vector2(7,8)
		tilt = 18
		a.x = -40
		near_hand = Vector2(-26,-41)
		far_hand.y += 17
	if s in ["jab","cross","burst","kick","air"]:
		var at = Fighter.FRAMES[s]-3
		var amount = [0.0,-0.3,1.0,0.46,0.09][i] if at==2 else [0.0,-0.24,-0.46,1.0,0.57,0.14][i]
		if s=="kick" or s=="air":
			kick = i>=1 and i<at+2
			tilt = round(-16*amount)
			a.x = -14
			hip.x = -4
			var end = Vector2(71,-51) if s=="kick" else Vector2(58,-21)
			if kick:
				b = Vector2(15,-30).lerp(end,maxf(amount,0))
				lift = 14 if amount<0 else 2
			near_hand = Vector2(-12,-54)
			far_hand = Vector2(22,-66)
		else:
			hip.x = 9*amount
			tilt = round(4+amount*12)
			hip.y += 5 if amount<0 else 0
			var reach = Fighter.MOVES[s].reach-8
			var target = Vector2(reach,Fighter.MOVES[s].y)
			strike = amount>0.4
			if s=="jab": far_hand = far_hand.lerp(target,amount)
			else:
				near_hand = near_hand.lerp(target,amount)
				far_hand = Vector2(21,-47).lerp(target+Vector2(-5,-11),amount if s=="burst" else 0.0)
	if s=="hurt" or s=="down":
		tilt = [-23,-15,-6,-3][i]
		hip.y += 7
		far_hand = Vector2(26,-41)
		near_hand = Vector2(-34,-42)
		b.y -= 12
		if s=="down" and i>=2:
			hip = Vector2(-3,-16)
			h = 0 if i==3 else 14
			tilt = -32
			a = Vector2(33,-6)
			b = Vector2(56,-2)
			far_hand = Vector2(-2,-13)
			near_hand = Vector2(-58,-11)
	if s=="win":
		near_hand = Vector2(-14,-70-i*15)
		far_hand = Vector2(25,-41)
		tilt = 0
	var chest = hip+Vector2(tilt,-h)
	var head = chest + Vector2(3,-16) if h>0 else chest+Vector2(-15,-2)
	if not pose.is_empty():
		hip=Reaction.pair(pose,2)
		chest=hip+Reaction.pair(pose,4)
		head=chest+Reaction.pair(pose,6)
		near_hand=chest+Reaction.pair(pose,9)
		far_hand=chest+Reaction.pair(pose,11)
		a=Reaction.pair(pose,13)
		b=Reaction.pair(pose,15)
	if not foe:
		var knot = chest+Vector2(-4,-7)
		for j in 2:
			var tip = knot+Vector2(-55+j*9, -7+j*16+swing*3)
			var prev=knot
			for u in range(1,10):
				var cur = knot.lerp(tip,u/9.0)+Vector2(0,sin(u*0.82+i*0.8+j)*3)
				stroke(prev,cur,10-u*0.48,INK)
				stroke(prev,cur,7-u*0.48,RED if j==0 else Color("aa2046"))
				prev=cur
	if pose.is_empty():
		leg(hip,hip.lerp(b,0.54)+Vector2(9,-lift),b,true,kick)
		leg(hip,hip.lerp(a,0.49)+Vector2(-6,-4),a,false)
	else:
		var knee=Reaction.joint(hip,b+Vector2(-3,-9),22,Vector2(1,-1))
		var rear=hip.lerp(a,0.49)+Vector2(-6,-4)
		if hip.y > -30:
			rear.y=lerpf(rear.y,-10,clampf((hip.y+30.0)/15,0,1))
		leg(hip,knee,b,true)
		leg(hip,rear,a,false)
	var sh = chest+Vector2(8,0)
	var elbow=sh.lerp(far_hand,0.48)+Vector2(1,3 if strike else 12)
	if not pose.is_empty(): elbow=sh.lerp(far_hand,0.5)+Vector2(-3,clampf(19-sh.distance_to(far_hand)*0.3,7,14))
	arm(sh,elbow,far_hand,true)
	var r=19 if foe else 14
	limb(hip+Vector2(0,-4),chest,r,false)
	stroke(chest+Vector2(8,-6),hip+Vector2(4,-5),5,lit)
	stroke(hip+Vector2(-14,1),hip+Vector2(14,-3),9,INK)
	stroke(hip+Vector2(-14,0),hip+Vector2(14,-3),5,accent)
	box(hip.x+5,hip.y-5,6,6,GOLD)
	box(hip.x+7,hip.y-4,3,3,INK)
	if pose.is_empty():
		face_mask(head,swing)
	stroke(chest+Vector2(-11,-9),chest+Vector2(11,-4),7,accent if not foe else dark)
	stroke(chest+Vector2(-9,-11),chest+Vector2(8,-7),2,Color("ff7953") if not foe else lit)
	var ns=chest+Vector2(-10,1)
	var near_elbow=ns.lerp(near_hand,0.5)+Vector2(-1 if strike else -6,3 if strike else 11)
	if not pose.is_empty():
		near_elbow=ns.lerp(near_hand,0.5)+Vector2(-8 if near_hand.y>ns.y else -4,clampf(16-ns.distance_to(near_hand)*0.3,5,12))
	arm(ns,near_elbow,near_hand,false)
	if not pose.is_empty():
		draw_set_transform_matrix(base*Transform2D(deg_to_rad(pose[8]),head))
		face_mask(Vector2.ZERO,0)
		draw_set_transform_matrix(base)
