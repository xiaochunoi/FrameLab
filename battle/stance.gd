extends RefCounted
# Visual transitions only. Fighter remains the authority on position, facing,
# attacks, hurtboxes and guard. This clock only runs on non-frozen player ticks.
const Pose=preload("res://pose_data.gd")
const LAST=17
var action=""
var tick=0
var row=0
var facing=1
var from_face=1
var low_row=2

func reset(side):
	facing=side
	action=""
	tick=0

func turn(studio,side):
	reset(side)
	action="turn"
	from_face=-side
	row=studio.choice(action)

func transition(studio,next,paired):
	var old=action
	var prev=row
	action=next
	row=studio.choice(next)
	if next=="crouch": low_row=row
	# Live art uses a single reversible crouch. Study variants can still mix
	# different drawings, so only they need the nearest-height lookup.
	if paired and old in ["crouch","rise"]:
		tick=LAST-tick
		return
	if old in ["crouch","rise"]:
		# A quick release or second press reverses from the current bend,
		# instead of snapping to a fully squatted or standing pose.
		var prior=studio.poses[old]
		var h=prior.heights[prev][prior.index_at(tick)]
		var sizes=studio.poses[next].heights[row]
		var nearest=0
		for i in range(1,6):
			if abs(sizes[i]-h)<abs(sizes[nearest]-h): nearest=i
		if old=="crouch" and tick>=15: nearest=0
		tick=Pose.TIMES[nearest]
	else: tick=0

func advance(studio,p,down,paired=false):
	if p.state!="idle" or p.y!=0:
		action=""
		if p.state!="jump": facing=p.face
		return
	if p.face!=facing:
		turn(studio,p.face)
		return
	if down and action!="crouch":
		transition(studio,"crouch",paired)
	elif not down and action=="crouch":
		transition(studio,"rise",paired)
	elif action!="":
		if tick<LAST: tick+=1
		elif action!="crouch": action=""

func draw(stage,studio,p,tint):
	var study=studio.poses[action]
	var k=study.index_at(tick)
	if action=="turn": stage.local_at(stage.world_pos(p),from_face)
	if action=="rise" and k==0:
		# Mixed choices must start on the exact same drawing where Ctrl was released.
		studio.poses.crouch.sprite(stage,low_row,5,Vector2.ZERO,p.SCALE,tint)
	else:
		study.sprite(stage,row,k,Vector2.ZERO,p.SCALE,tint)

