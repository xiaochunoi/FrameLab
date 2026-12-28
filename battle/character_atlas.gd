extends RefCounted

# The painted gutters are irregular. Source bounds include a 2-pixel edge.
# Each row ends with the ground pivot in absolute atlas X, independent of the
# scarf, hair and striking limb. Source Y is aligned to the supporting foot.
const ARMOR=[
	[28,10,245,291,164],[335,31,247,269,478],[656,22,248,284,780],[963,9,239,292,1082],
	[21,330,247,283,166],[332,341,264,272,494],[656,375,243,237,790],[957,337,270,276,1072],
	[34,722,238,195,154],[337,633,248,240,463],[623,653,293,207,770],[938,804,306,104,1091],
	[22,953,258,284,169],[330,1000,252,237,477],[659,1026,229,208,780],[955,945,257,291,1108],
]
const STRIKE=[
	[11,13,237,284,148],[327,22,259,275,460],[639,29,290,268,766],[964,15,239,282,1103],
	[17,331,242,275,144],[336,332,252,274,456],[632,369,301,236,751],[971,335,245,271,1104],
	[17,639,227,279,151],[322,634,223,284,433],[624,643,299,275,720],[955,638,255,280,1094],
	[11,966,241,268,138],[325,993,256,241,476],[618,998,308,236,726],[970,952,246,282,1102],
]
const TIDE=[
	[68,24,228,310,204],[407,24,251,310,568],[770,37,240,296,897],[1116,29,260,305,1247],
	[56,400,254,281,217],[384,393,303,230,538],[734,426,293,229,881],[1075,532,341,142,1245],
	[46,832,293,209,190],[411,783,261,256,554],[766,761,246,279,901],[1139,725,227,318,1271],
]
const FILES=["xuanjiao","xuan_attacks","tide_reactions"]
const ATTACK={"jab":0,"cross":4,"kick":8,"air":8,"burst":12}
var textures=[]
var fierce=[]
var cells=[ARMOR,STRIKE,TIDE]

func load_art():
	if not textures.is_empty(): return
	for file in FILES:
		textures.append(read_sheet(file))
		if file!=FILES[2]: fierce.append(read_sheet(file+"_heated"))

func read_sheet(file):
	var path="res://art/"+file+".png"
	if FileAccess.file_exists(path):
		var img=preload("res://battle/art_data.gd").read(path)
		if img and not img.is_empty(): return ImageTexture.create_from_image(img)
	push_warning("Missing character atlas "+path)
	return null

func boss_pose(f,held):
	match f.state:
		"idle":
			var beat=14 if f.hp*4<f.max_hp else 23
			return (f.step_clock/beat)%2
		"walk":
			var t=(f.step_clock/6)%4
			return [0,3,2,1][3-t if f.walk_back else t]
		"guard": return 5 if f.guard_wait>63 else 4
		"jump","dash": return 9 if f.y<0 else 13
		"win": return 12 if f.tick<10 else 15
		"down":
			if f.tick<4: return 7
			return 10 if f.y<0 or f.tick<9 else 11
		"hurt":
			if held: return 10
			if f.shield_broken: return 7 if f.tick<8 else 14 if f.duration-f.tick>6 else 8
			if f.swept:
				return [7,7,10,10,11,11,11,14,14,8][clampi(f.tick*10/maxi(1,f.duration),0,9)]
			if f.y<0 or f.vy<0: return 10 if f.tick>=4 else 7
			if f.last_damage>=15: return 7 if f.tick<5 else 6 if f.duration-f.tick>5 else 8
			return 5 if f.tick<6 else 6
	return 0

func attack_pose(f):
	var base=ATTACK[f.state]
	var m=f.move
	if f.tick<m.start:
		# The raised knee is held through any added delay. Gauntlets squeeze
		# together on the second beat for the armored rush.
		var second=mini(10,m.start/2) if base==8 else maxi(2,m.start-9) if base==12 else m.start/2
		return base+int(f.tick>=second)
	return base+(2 if f.tick<m.start+m.active else 3)

func landed_throw(session):
	# The combat model keeps "hurt" during throw recovery. A later hit must
	# immediately replace this pose, including on an early cancel.
	for i in range(session.events.size()-1,-1,-1):
		var event=session.events[i]
		if event.tick<session.a.clock-23: break
		if event.outcome=="slam": return true
		if event.outcome in ["hit","break"]: return false
	return false

func player_pose(f):
	if f.state=="win": return 11 if f.tick>=9 else -1
	if f.state=="down":
		if f.tick<4: return 4
		if f.y<0 or f.tick<10: return 5 if f.vy<0 or f.tick<7 else 6
		return 7
	if f.state!="hurt": return -1
	if f.y<0 or f.vy<0: return 4 if f.tick<4 else 5 if f.vy<0 else 6
	if f.swept or f.last_damage>=17:
		var left=f.duration-f.tick
		if f.tick<6: return 2
		return 7 if left>10 else 8 if left>7 else 9 if left>4 else 10
	if f.shield_broken: return 3 if f.tick<7 else 2
	if f.last_damage>8: return 1 if f.tick<5 else 2
	return 0 if f.tick<8 else 1

# Bound the painted silhouette, not the fighter or the active boxes. In a
# throw use the rotated AABB so the head also survives the half-turn.
static func clamp_x(x:float,rect:Rect2,face:int,angle:float=0.0)->float:
	var pivot=Vector2(0,-44)
	var lo=INF
	var hi=-INF
	for corner in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
		var dx=(corner*Vector2(face,1)-pivot).rotated(angle).x
		lo=minf(dx,lo)
		hi=maxf(dx,hi)
	return clampf(x,2.0-lo,478.0-hi)

func render(s,f):
	var sheet=0
	var frame=0
	var held=f.cpu and s.game.kit.grabbed>0
	if f.cpu:
		if ATTACK.has(f.state) and not f.move.is_empty():
			sheet=1
			frame=attack_pose(f)
		elif f.state=="hurt" and not held and f.tick>=16 and landed_throw(s.game.matchplay):
			var left=f.duration-f.tick
			frame=11 if left>9 else 14 if left>4 else 8
		else: frame=boss_pose(f,held)
	else:
		sheet=2
		if s.game.kit.reaction=="broken" and f.state=="hurt" and f.tick<9: return false
		frame=player_pose(f)
		if frame<0: return false
	load_art()
	var tex=fierce[sheet] if f.cpu and s.game.matchplay.phase>=2 else textures[sheet]
	if not tex: return false
	var cell=cells[sheet][frame]
	var src=Rect2(cell[0],cell[1],cell[2],cell[3])
	var scale=0.394 if f.cpu else 0.337
	var size=(src.size*scale).round()
	var target=Rect2(Vector2(roundf((cell[0]-cell[4])*scale),1-size.y),size)
	var at=s.offset+s.world_pos(f)
	var angle=(16-s.game.kit.grabbed)*TAU/16.0*s.game.kit.grab_side if held else 0.0
	at.x=clamp_x(at.x,target,f.face,angle)
	var pivot=Vector2(0,-44)
	s.draw_set_transform((at+pivot-pivot.rotated(angle)).round(),angle,Vector2(f.face,1))
	s.draw_texture_rect_region(tex,target,src,s.body_tint)
	return true
