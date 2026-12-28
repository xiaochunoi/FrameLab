extends RefCounted
const Data=preload("res://air_data.gd")
var action=""
var launch=0
var takeoff_row=1
var row=1
var tick=0
var side=1
var horizontal=0.0
var airborne:bool:
	get: return action!="" and action!="land"

func start(studio,p,axis):
	side=p.face
	launch=0 if axis==0 else 1 if axis==side else 2
	action=Data.IDS[launch]
	takeoff_row=studio.choice(action)
	row=takeoff_row
	tick=-1
	horizontal=side*Data.SPEED[launch][row]
	p.vy=0.0

# A jump owns the vertical arc until contact or interruption. Knockback keeps
# using Fighter's integration. The first grounded tick shows the loaded knees.
func advance(studio,p,axis):
	if not airborne or p.state!="jump": return false
	tick+=1
	if tick>0:
		if axis:
			var target=axis*(absf(Data.SPEED[launch][takeoff_row]) if launch else p.WALK_SPEED)
			horizontal=move_toward(horizontal,target,0.38)
		p.x+=horizontal
	var old_y=p.y
	p.y=-Data.height(launch,takeoff_row,tick)
	p.vy=p.y-old_y
	if tick==Data.FALL_AT:
		action="fall"
		row=studio.choice(action)
	if tick==Data.LAND_AT:
		p.change("idle")
		p.vy=0
		p.air_used=false
		p.events.append("dust")
		action="land"
		row=studio.choice(action)
		tick=0
		side=p.face
	return true

func finish(p,sprint,down):
	if action=="land":
		if p.state not in ["idle","walk"] or sprint.action!="" or down or (p.state=="walk" and tick>=5):
			action=""
		elif tick>=Data.LANDING[-1]: action=""
		else: tick+=1
	elif p.state!="jump":
		action=""

func draw(stage,studio,p,tint):
	var local_tick=tick-1 if action=="land" else tick-Data.FALL_AT if action=="fall" else tick
	var study=studio.poses[action]
	stage.local_at(stage.world_pos(p),side)
	var k=study.index_at(local_tick)
	var shift=Data.lift_adjustment(study.heights[row][k],-p.y)
	study.sprite(stage,row,k,Vector2(0,shift*p.SCALE),p.SCALE,tint)

func label_text(studio):
	return studio.poses[action].title+"   "+"ABCD"[row]
