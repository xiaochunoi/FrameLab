extends RefCounted
const NAMES=["手臂直出","前倾送肩","蹬地转腰","踏步爆发"]
const NOTES=["看肘部伸直，躯干基本不动","看肩线向前，双脚留在原地","看后脚支撑，腰肩一起转动","看屈膝下沉，再跨步前冲"]
const PHASE=["起势","预备","蓄力","加速","打点","跟进","收拳","回防"]
const CELL=Vector2(384,288)
const PIVOT=Vector2(192,264)
# Constant registration for each strip. Fist and belt positions are relative
# to the packed sprite pivot, before facing and world scale.
const REGISTER=[24,-19,13,-20]
const FIST=[Vector2(69,-112),Vector2(128,-114),Vector2(83,-120),Vector2(130,-81)]
const BELT=[
	[Vector2(5,-88),Vector2(5,-88),Vector2(5,-88),Vector2(6,-88),Vector2(7,-87),Vector2(6,-87),Vector2(5,-87),Vector2(5,-87)],
	[Vector2(10,-95),Vector2(9,-95),Vector2(9,-101),Vector2(21,-96),Vector2(26,-92),Vector2(26,-92),Vector2(15,-95),Vector2(11,-95)],
	[Vector2(15,-86),Vector2(12,-76),Vector2(16,-86),Vector2(17,-88),Vector2(14,-90),Vector2(13,-90),Vector2(15,-87),Vector2(15,-87)],
	[Vector2(12,-83),Vector2(20,-70),Vector2(-13,-61),Vector2(30,-72),Vector2(45,-62),Vector2(35,-53),Vector2(15,-81),Vector2(9,-82)]
]
var seq=preload("res://sequence.gd").new()
var strips=[]
var pick=2
var clean=false
var guide=false
var boxes=false
var speed=2

func load_strips():
	if not strips.is_empty(): return
	for code in ["a","b","c","d"]:
		var image=preload("res://battle/art_data.gd").read("res://art/force_"+code+".png",Vector2i(3072,288))
		strips.append(ImageTexture.create_from_image(image))

func pose(f):
	return f.frame() if f.state=="heavy" else 0

func draw_pose(stage,f,i):
	var k=pose(f)
	var origin=Vector2(REGISTER[i],0)
	var scale=f.SCALE
	stage.draw_texture_rect_region(strips[i],Rect2((origin-PIVOT)*scale,CELL*scale),Rect2(k*CELL.x,0,CELL.x,CELL.y))
	if not guide: return
	var base=(origin+BELT[i][0])*scale
	var marker=(origin+BELT[i][k])*scale
	var cyan=Color("6affee")
	stage.draw_dashed_line(Vector2(base.x,-109),Vector2(base.x,0),Color(0.85,1,1,0.85),1,3)
	for j in k:
		stage.draw_line((origin+BELT[i][j])*scale,(origin+BELT[i][j+1])*scale,cyan,1.5)
	stage.draw_circle(marker,3,Color("11192a"))
	stage.draw_circle(marker,2,cyan)

func command(b,g,id):
	if id=="manual":
		guide=not guide
	elif id=="compare":
		clean=not clean
		if clean: g.sound.silence()
	elif id=="diagnostic":
		boxes=not boxes
		for lane in b.lanes: lane.diagnostic=boxes
	elif id.begins_with("pose_at") or id in ["lead_more","lead_less"]:
		var k=pose(b.lanes[0].fighters[0])
		k=int(id[-1]) if id.begins_with("pose_at") else posmod(k+(-1 if id=="lead_more" else 1),8)
		# Replay the actual collision and hit-stop so a seek can resume in sync.
		b.start(g)
		for t in seq.start(seq.row,k)+1: step(b,g,true)
		g.paused=true
	elif id in ["punch","replay"]:
		g.paused=false
		b.start(g)
	elif id.begins_with("row"):
		pick=int(id[-1])
		g.update_views()
	else: return false
	return true

func step(b,g,seeking=false):
	var done=true
	for i in 4:
		var lane=b.lanes[i]
		lane.muted=seeking or clean or g.muted or i!=pick
		lane.reduced=g.reduced
		lane.step()
		var p=lane.fighters[0]
		if p.state=="heavy" and p.tick==0:
			p.move.knuckle=FIST[i]+Vector2(REGISTER[i],0)
		if lane.hits and b.first_at<0:
			b.first_at=lane.clock
			if b.freeze_first and not seeking: g.paused=true
		if not p.free_to_act() or not lane.fighters[1].free_to_act() or lane.stop>0: done=false
	if done:
		b.running=false
		b.finished=true
