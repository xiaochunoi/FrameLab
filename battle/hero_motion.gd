extends RefCounted
## Art for live bouts. Frame selection only reads simulation clocks, including
## when the two fighters have different hit-stop lengths. The study sheets stay
## independent so that their original A/B timings can still be reproduced.
const Art=preload("res://battle/art_data.gd")
const Air=preload("res://air_data.gd")
const RivalCue=preload("res://battle/rival_cue.gd")
const CELL=Vector2(384,288)
const ORIGIN=Vector2(192,264)
const BASIC=["jab","straight","swing","hook","upper","light_kick","heavy_kick","sweep","side_kick","spin","knee"]
const CAST=["tail","tide","geyser","charge","finisher","super_wave"]
const FILES=["idle","forward","backward","run","brake","turn","pivot",
	"crouch","rise","jump_up","jump_fwd","jump_back","fall","land",
	"dash","retreat","low_punch","low_kick","air_punch","fly",
	"heavy","enter","celebrate"]+BASIC+CAST
# End ticks are exclusive. Each sprint uses the same clock as MotionData.
const BEATS={
	"idle":[8,17,24,31,43,51],
	"enter":[15,43,60,90], "celebrate":[6,17,24,40],
	"brake":[2,5,8,12,16,20], "pivot":[2,5,8,11,14,17],
	"dash":[3,8,12,16], "retreat":[3,9,13,16],
	"turn":[3,6,10,14,18],
	"crouch":[3,6,10,14,18], "rise":[4,8,12,15,18],
	"jump_up":[1,4,8,14,22], "jump_fwd":[1,4,8,14,22], "jump_back":[1,4,8,14,22],
	"fall":[5,11,16,20], "land":[2,6,10,16]
}
var strips={}
var extents={}
var enabled=true

static func warm():
	for id in FILES+RivalCue.FILES: Art.warm("res://art/motion_v2/"+id+".png")

func load_art():
	if not strips.is_empty(): return
	for id in FILES+RivalCue.FILES:
		var image=Art.read("res://art/motion_v2/"+id+".png")
		if not image or image.get_height()!=288 or image.get_width()%384: continue
		var edges=[]
		for i in image.get_width()/384:
			var rect=image.get_region(Rect2i(i*384,0,384,288)).get_used_rect()
			edges.append(Vector2(rect.position.x-192,rect.end.x-192))
		extents[id]=edges
		strips[id]=ImageTexture.create_from_image(image)

func count(id):
	return extents.get(id,[]).size()

func frame(id,index,face):
	if not strips.has(id): return {}
	return {"id":id,"frame":clampi(index,0,count(id)-1),"face":face}

func contact_point(p,overlap):
	# A launcher checks the full height of the target. The centre of that
	# box can be at waist level even when the glove reaches the chin.
	var m=p.move
	var tip=overlap.get_center()
	if p.state=="heavy": tip=p.punch_center()
	elif p.state=="tech" and m.id in BASIC:
		tip=p.pos()+Vector2(m.reach*p.face,m.y)
	return tip.clamp(overlap.position,overlap.end)

func timed(id,tick,side):
	var beat=0
	for end in BEATS[id]:
		if tick<end: break
		beat+=1
	return frame(id,beat,side)

func strike(p):
	var m=p.move
	var t=p.tick
	if m.id in BASIC:
		for i in 6:
			if t<m.times[i+1]: return frame(m.id,i,p.face)
	if m.id in CAST:
		if t>=m.times[5]:
			if m.id=="geyser": return timed("land",(t-m.times[5])*16/(m.end-m.times[5]),p.face)
			if m.id=="super_wave" and t<m.end-5: return frame(m.id,0,p.face)
			return frame("idle",0,p.face)
		# The raised hands start the wave. The downward stroke coincides
		# with release, independently of the distance travelled by the whale.
		if m.id in ["super_wave","finisher"]:
			return frame(m.id,0 if t<m.times[1] else 1 if t<m.times[2] else 2 if t<m.start else 3,p.face)
		return frame(m.id,0 if t<m.times[1] else 1 if t<m.start else 2 if t<m.times[4] else 3,p.face)
	if m.id in ["low_punch","low_kick"]:
		if t>=m.times[5]: return frame("crouch",count("crouch")-1,p.face)
		var index=0 if t<m.times[1] else 1 if t<m.start else 2 if t<m.times[4] else 3
		return frame(m.id,index,p.face)
	if m.id in ["air_punch","fly"]:
		# The combat arc touches down at the start of the last recovery span.
		if t>=m.times[5]:
			return timed("land",(t-m.times[5])*16/(m.end-m.times[5]),p.face)
		var index=0 if t<m.times[1] else 1
		if m.id=="air_punch" and t>=m.times[2]: index=2
		if t>=m.start:
			index=2 if m.id=="fly" and t<m.start+5 else 3
		if t>=m.times[4]: index=4
		return frame(m.id,index,p.face)
	return {}

func pose(g,p):
	if not enabled or p.cpu or not g.matchplay: return {}
	if p.state=="win": return timed("celebrate",p.tick,p.face)
	if p.state=="idle" and g.matchplay.countdown>0 and g.matchplay.countdown<90:
		return timed("enter",90-g.matchplay.countdown,p.face)
	if p.state=="heavy":
		var m=p.move
		var stop=m.start+m.active
		var index=4
		if p.tick<m.start: index=clampi(4*p.tick/maxi(1,m.start),0,3)
		elif p.tick>=stop: index=5+mini(2,3*(p.tick-stop)/maxi(1,m.end-stop))
		return frame("heavy",index,p.face)
	if p.state=="tech": return strike(p)
	if g.kit.shown(p)!="": return {}
	var flight=g.flight
	if flight.action!="":
		var t=flight.tick
		if flight.action=="fall": t-=Air.FALL_AT
		if flight.action=="land": t-=1
		return timed(flight.action,t,flight.side)
	var sprint=g.sprint
	if sprint.action=="run": return frame("run",sprint.tick/3,sprint.side)
	if sprint.action!="": return timed(sprint.action,sprint.tick,sprint.side)
	if p.state=="walk":
		var speed=p.RETREAT_SPEED if p.walk_back else p.WALK_SPEED
		var step=posmod(roundi(p.walk_distance/speed),16)
		return frame("backward" if p.walk_back else "forward",step/4,p.face)
	if p.state!="idle": return {}
	var stance=g.stance
	if stance.action!="":
		var facing=stance.from_face if stance.action=="turn" else p.face
		return timed(stance.action,stance.tick,facing)
	return timed("idle",p.step_clock%BEATS.idle[-1],p.face)

func render(stage,p):
	var pose_data=pose(stage.game,p)
	if pose_data.is_empty(): return false
	return draw_pose(stage,p,pose_data)

func draw_pose(stage,p,pose_data):
	var id=pose_data.id
	var i=pose_data.frame
	var side=pose_data.face
	var point=stage.world_pos(p)+stage.offset
	# At full extension the side kick needs ten extra source pixels; applying
	# this at draw time leaves the toe and its outline inside the source cell.
	if id=="side_kick" and i==3: point.x+=10.0*p.SCALE*side
	# Keep even a streaming tail inside the arena. Never push the fighter or
	# move the collision boxes to accommodate the painted silhouette.
	var edge=extents[id][i]*p.SCALE*side
	point.x=clampf(point.x,2.0-minf(edge.x,edge.y),478.0-maxf(edge.x,edge.y))
	stage.draw_set_transform(point.round(),0,Vector2(side,1))
	var dest=Rect2((-ORIGIN*p.SCALE).round(),(CELL*p.SCALE).round())
	var source=Rect2(Vector2(i*384,0),CELL)
	if id in ["forward","backward"]:
		var speed=p.RETREAT_SPEED if p.walk_back else p.WALK_SPEED
		var tick=fposmod(p.walk_distance/speed+0.0001,4.0)
		var drift=(1.5-tick)*speed*(-1 if p.walk_back else 1)
		stage.draw_step(strips[id],dest,source,clampf(drift,-3.0,3.0))
	else:
		stage.draw_texture_rect_region(strips[id],dest,source,stage.body_tint)
	if id in CAST and not stage.game.reduced:
		var b=stage.game.matchplay
		if (id=="super_wave" and not b.feedback) or (id!="super_wave" and not b.skill_layer() and not b.ocean):
			preload("res://battle/move_fx.gd").paint(stage,p.move,p.tick,1.0)
	return true
