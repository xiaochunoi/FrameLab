extends RefCounted
## Presentation only. Use the defender's simulation clock (including hit-stop)
## and the shared grab countdown. Do not start a second motion or damage timer.
const Art=preload("res://battle/art_data.gd")
const FX=preload("res://battle/move_fx.gd")
const FILES=["guard","low_guard","block","parry","broken","hurt","down","get_up",
	"dodge_in","dodge_out","roll","throw","toss","toss_heated"]
const CELL=Vector2(384,288)
const ORIGIN=Vector2(192,264)
var strips={}
var extents={}

static func warm():
	for id in FILES:
		Art.warm("res://art/motion_v2/"+id+".png")

func load_art():
	if not strips.is_empty(): return
	for id in FILES:
		var n=8 if id in ["roll","throw"] else 4
		var sheet=Art.read("res://art/motion_v2/"+id+".png",Vector2i(384*n,288))
		var edges=[]
		for i in n:
			var used=sheet.get_region(Rect2i(i*384,0,384,288)).get_used_rect()
			if not used.has_area(): break
			edges.append(Vector2(used.position.x-192,used.end.x-192))
		if edges.size()==n:
			extents[id]=edges
			strips[id]=ImageTexture.create_from_image(sheet)

func count(id):
	return extents.get(id,[]).size()

func frame(id,index,face,shift=Vector2.ZERO):
	return {"id":id,"frame":index,"face":face,"shift":shift}

func defense(g,p):
	var id=g.kit.shown(p)
	var t=g.kit.reaction_t
	var low=g.kit.low
	if id=="block":
		if low:
			return frame("low_guard",2 if t<4 else 3 if t<10 else 2 if t<14 else 1,p.face)
		if t==0: return frame("guard",3,p.face)
		return frame("block",0 if t<4 else 1 if t<10 else 2 if t<15 else 3,p.face)
	if id=="parry":
		if low: return frame("low_guard",3 if t<8 else 2 if t<11 else 1,p.face)
		return frame("parry",1 if t<2 else 2 if t<7 else 3 if t<11 else 0,p.face)
	if id=="low_guard": return frame(id,0 if p.tick<2 else 1,p.face)
	if id=="guard": return frame(id,0 if p.tick<1 else 1 if p.tick<3 else 2,p.face)
	return {}

func injury(p):
	var t=p.tick
	var left=p.duration-t
	if p.state=="down":
		# KO has a separate outro clock. Only a recoverable knockdown gets up.
		return frame("down",0 if t<4 else 1 if t<8 else 2 if t<12 else 3,p.face)
	if p.shield_broken:
		if left<=5: return frame("get_up",3,p.face)
		return frame("broken",0 if t<2 else 1 if t<6 else 2 if t<17 else 3,p.face)
	if p.y<0 or p.vy<0:
		return frame("down",0 if t<4 else 1 if p.vy<0 else 2,p.face)
	if p.swept or p.last_damage>=17:
		if t<4: return frame("down",0,p.face)
		if t<8: return frame("down",1,p.face)
		if t<11: return frame("down",2,p.face)
		# A short knockdown must finish on a planted foot before control returns.
		if left>12 or (p.duration<=28 and left>=4): return frame("down",3,p.face)
		if p.duration<=28: return frame("get_up",clampi(4-left,1,3),p.face)
		return frame("get_up",clampi((12-left)/3,0,3),p.face)
	# Light strikes snap the chin. Body blows fold the waist for longer.
	var ratio=float(t)/maxi(1,p.duration)
	if p.last_damage<=8:
		return frame("hurt",0 if ratio<0.32 else 2 if ratio<0.68 else 3,p.face)
	return frame("hurt",1 if ratio<0.21 else 0 if ratio<0.35 else 2 if ratio<0.77 else 3,p.face)

func technique(g,p):
	var m=p.move
	var id=m.id
	var t=p.tick
	if id=="roll":
		# Tuck, shoulder, invert, back, seat, then push up. The original
		# travel window and invulnerability ticks remain owned by MovePlay.
		var i=0
		for end in [3,6,9,12,16,19,24]:
			if t<end: break
			i+=1
		return frame(id,i,p.face)
	if id in ["dodge_in","dodge_out"]:
		if t>=m.times[5]: return frame("guard",0,p.face)
		return frame(id,0 if t<m.times[1] else 1 if t<m.times[2] else 2 if t<m.times[4] else 3,p.face)
	if id!="throw": return {}
	if g.kit.grabbed>0:
		var elapsed=16-g.kit.grabbed
		return frame(id,2 if elapsed<2 else 3 if elapsed<5 else 5 if elapsed<11 else 6,p.face)
	if t<m.start: return frame(id,0 if t<m.times[1] else 4 if t<m.times[2] else 1,p.face)
	if not p.connected:
		# Misses never show a lift or a slam.
		return frame(id,2 if t<m.times[4] else 1 if t<m.times[5] else 0,p.face)
	return frame(id,6 if t<m.end-5 else 7 if t<m.end-2 else 0,p.face)

func tossed(g,f):
	if f.state not in ["hurt","down"]: return {}
	var id="toss_heated" if g.matchplay.phase>=2 else "toss"
	var side=-g.kit.grab_side
	if g.kit.grabbed>0:
		var elapsed=16-g.kit.grabbed
		# The grab collider travels away from the attacker immediately. Keep
		# the raised shoulder near her hands, then let both arcs converge.
		var i=0 if elapsed<3 else 2 if elapsed<10 else 1 if elapsed<15 else 3
		var offset=Vector2.ZERO
		if i==0:
			# Keep the skull and both hands visible on the near side of the hold.
			offset.x=g.kit.grab_side*(28.0-elapsed*14)
		elif i==2:
			offset=Vector2(-g.kit.grab_side*25.0*sin(PI*elapsed/16.0),9)
		elif i==1:
			offset=Vector2(-g.kit.grab_side*maxi(0,13-elapsed)*3,6)
		return frame(id,i,side,offset)
	if f.state=="hurt" and (f.tick<16 or f.duration-f.tick<=9): return {}
	# A new hit or a cancel overrides an old landing, even at the wall.
	var events=g.matchplay.events
	for i in range(events.size()-1,-1,-1):
		var event=events[i]
		if event.tick<g.clock-23: break
		if event.outcome=="slam": return frame(id,3,f.face)
		if event.outcome in ["hit","break"]: break
	return {}

func pose(g,f):
	if not g.matchplay: return {}
	if f.cpu: return tossed(g,f)
	if f.state in ["hurt","down"]: return injury(f)
	if f.state=="tech": return technique(g,f)
	if f.state in ["guard","idle"]: return defense(g,f)
	return {}

func render(stage,f)->bool:
	var g=stage.game
	var drawing=pose(g,f)
	if drawing.is_empty(): return false
	var id=drawing.id
	if not strips.has(id): return false
	var i=drawing.frame
	var side=drawing.face
	var point=stage.offset+stage.world_pos(f)+drawing.shift
	var edge=extents[id][i]*f.SCALE*side
	point.x=clampf(point.x,2.0-minf(edge.x,edge.y),478.0-maxf(edge.x,edge.y))
	stage.draw_set_transform(point.round(),0,Vector2(side,1))
	var target=Rect2((-ORIGIN*f.SCALE).round(),(CELL*f.SCALE).round())
	stage.draw_texture_rect_region(strips[id],target,Rect2(Vector2(i*384,0),CELL),stage.body_tint)
	if not f.cpu and f.state in ["guard","idle"] and not g.reduced and g.kit.reaction in ["block","parry"]:
		if id=="low_guard": stage.draw_set_transform(point.round()+Vector2(0,16),0,Vector2(side,1))
		FX.paint(stage,g.ui.studio.book.by_id[g.kit.reaction],g.kit.reaction_t,f.SCALE/0.46)
	return true
