extends RefCounted
## Dedicated entrance and high-commitment poses. Use the round clock for
## ceremonies, the boss's own clock for the two second-phase attacks.
const FILES=["rival_greet","rival_win","rival_rush","rival_air"]

static func pose(b,f):
	if not f.cpu: return {}
	var t=f.tick
	if b.countdown>0:
		var elapsed=90-b.countdown
		return {"id":"rival_greet","frame":0 if elapsed<10 else 1 if elapsed<25 else 2 if elapsed<48 else 3}
	if f.state=="win" and b.phase==1:
		return {"id":"rival_win","frame":0 if t<6 else 1 if t<12 else 2 if t<18 else 3}
	if b.phase!=2 or f.state not in ["burst","air"] or f.move.is_empty(): return {}
	var m=f.move
	var start=m.start
	var end=start+m.active
	var index=0
	if f.state=="burst":
		if t<start: index=0 if t<start/5 else 1 if t<start-5 else 2
		else: index=3 if t<end else 2 if t<end+4 else 0
		return {"id":"rival_rush","frame":index}
	if t<start: index=0 if t<start/2 else 1
	else: index=2 if t<end else 3
	return {"id":"rival_air","frame":index}

static func render(stage,f):
	var data=pose(stage.game.matchplay,f)
	if data.is_empty() or not stage.motion.strips.has(data.id): return false
	data.face=f.face
	stage.motion.draw_pose(stage,f,data)
	return true
