extends RefCounted
## Xuanjiao's live-only drawing layer. Every motion follows the simulator's
## existing state and ticks. Even the phase change can be interrupted by hits.
const Art=preload("res://battle/art_data.gd")
const CELL=Vector2i(384,288)
const ROOT=Vector2(192,264)
const SCALE=0.46
const BASE="res://art/motion_v2/xuan_"
const GROUPS=["footwork","punch","kick","hurt"]
const ATTACK={"jab":0,"cross":6,"kick":12,"burst":18}
const TELLS={"jab":[3,3],"cross":[6,7],"kick":[7,6],"burst":[10,9]}
var sheets={}
var edges={}

static func files():
	var result=["awaken"]
	for id in GROUPS:
		result.append(id)
		result.append(id+"_hot")
	return result

static func warm():
	for id in files(): Art.warm(BASE+id+".png")

func load_art():
	if not sheets.is_empty(): return
	for id in files():
		var image=Art.read(BASE+id+".png")
		if not image or image.get_size()!=Vector2i(1536,864): continue
		sheets[id]=ImageTexture.create_from_image(image)
		var bounds=[]
		for i in 12:
			var rect=image.get_region(region(i)).get_used_rect()
			bounds.append(Vector2(rect.position.x-ROOT.x,rect.end.x-ROOT.x)*SCALE)
		edges[id]=bounds

static func region(i):
	return Rect2i(Vector2i(i%4,i/4)*CELL,CELL)

# Each action gets its own anticipation. Delay extends the held, loaded
# drawing, never the active drawing. The advancing cross commits at -7.
static func striking(f):
	var hit=f.move.start
	var end=hit+f.move.active
	var t=f.tick
	if t<hit:
		var tells=TELLS[f.state]
		return 0 if t<mini(hit/3,tells[0]) else 1 if t<hit-tells[1] else 2
	if t<end: return 3
	var recovery=maxi(1,f.duration-end)
	if t-end<recovery*0.42: return 4
	if t-end<recovery*0.85: return 5
	return -1

static func hurt(f):
	var t=f.tick
	var left=f.duration-t
	if f.state=="down":
		if t<4: return 1
		if f.y<0: return 4 if f.vy<0 else 5
		return 6 if t<10 else 7
	if f.shield_broken:
		return 1 if t<6 else 2 if t<11 else 3 if left>11 else 10 if left>5 else 11
	if f.swept:
		return [0,1,5,6,7,7,8,9,10,11][clampi(t*10/maxi(f.duration,1),0,9)]
	if f.y<0 or f.vy<0:
		return 1 if t<4 else 4 if f.vy<0 else 5
	if f.last_damage>=15 or f.last_damage==0:
		return 1 if t<5 else 2 if left>10 else 3 if left>5 else 11
	return 0 if t<5 else 2 if left>4 else 11

static func pose(g,f):
	if not f.cpu or not g.matchplay or g.kit.grabbed>0: return []
	var b=g.matchplay
	var hot=b.phase>=2
	var group="footwork"
	var frame=0
	if ATTACK.has(f.state) and not f.move.is_empty():
		var beat=striking(f)
		if beat>=0:
			var cell=ATTACK[f.state]+beat
			group="punch" if cell<12 else "kick"
			frame=cell%12
	elif f.state in ["hurt","down"]:
		group="hurt"
		frame=hurt(f)
		if f.state=="hurt" and f.tick>=16 and f.duration-f.tick<=9 and g.stage.actors.landed_throw(b):
			frame=9 if f.duration-f.tick>6 else 10 if f.duration-f.tick>3 else 11
	elif f.state=="win" and hot:
		return ["awaken",9+mini(2,f.tick/7)]
	elif f.state=="guard": frame=11 if f.guard_wait>63 else 10
	elif f.state=="walk":
		var step=(f.tick/(4 if f.chasing else 6))%4
		if f.walk_back: step=3-step
		frame=[8,9,6,7][step] if f.chasing and not f.walk_back else 4+step
	elif f.state=="idle":
		if hot and b.phase_flash>44:
			return ["awaken",clampi((80-b.phase_flash)/4,0,8)]
		# The stationary training dummy resets its walk clock every tick.
		var tick=g.clock if g.behavior==0 else f.step_clock
		frame=[0,1,2,1][(tick/(9 if hot else 12))%4]
	else: return []
	return [group+("_hot" if hot else ""),frame]

func render(stage,f)->bool:
	var pick=pose(stage.game,f)
	if pick.is_empty() or not sheets.has(pick[0]): return false
	var id=pick[0]
	var i=pick[1]
	var at=stage.offset+stage.world_pos(f)
	var limits=edges[id][i]*f.face
	at.x=clampf(at.x,2.0-minf(limits.x,limits.y),478.0-maxf(limits.x,limits.y))
	stage.draw_set_transform(at.round(),0,Vector2(f.face,1))
	var target=Rect2((-ROOT*SCALE).round(),(Vector2(CELL)*SCALE).round())
	stage.draw_texture_rect_region(sheets[id],target,region(i),stage.body_tint)
	return true
