extends RefCounted
const Data=preload("res://motion_data.gd")
const TAP_WINDOW=14
var action=""
var tick=0
var row=0
var side=1
var tap_side=0
var tap_until=-1
var requested=0
var blocked=false

func clear_input():
	tap_side=0
	tap_until=-1
	requested=0

func press(dir,clock):
	if tap_side==dir and clock<=tap_until:
		clear_input()
		requested=dir
	else:
		tap_side=dir
		tap_until=clock+TAP_WINDOW

func start(studio,id,dir):
	action=id
	tick=0
	side=dir
	blocked=false
	row=studio.choice(id)
	clear_input()

# Called once for each unfrozen player tick, before arena bounds and separation.
func move_player(p,studio,dir,crouching):
	if p.state=="dash":
		if p.tick==0:
			start(studio,"dash" if p.dash_sign==p.face else "retreat",p.face)
		tick=p.tick
	elif p.state not in ["walk","idle"] or p.y!=0 or crouching:
		action=""
		clear_input()
		return false
	else:
		tick+=1
		if action in ["dash","retreat"]: action=""
		if action=="pivot" and tick>=studio.poses.pivot.times[-1]:
			start(studio,"run",-side)
		if action=="run":
			if dir==-side: start(studio,"pivot",side)
			elif not dir or blocked: start(studio,"brake",side)
			else: tick%=studio.poses.run.times[-1]
		elif action=="brake":
			if dir==-side and tick<10: start(studio,"pivot",side)
			elif tick>=studio.poses.brake.times[-1]: action=""
		if requested and requested==dir and action in ["","brake"]:
			start(studio,"run",dir)
		requested=0
	if action=="": return false
	p.x+=side*(Data.offset(action,row,tick+1)-Data.offset(action,row,tick))
	return true

func finish(p,before):
	if p.state not in ["walk","idle","dash"]:
		action=""
		clear_input()
	if action=="run": blocked=(p.x-before)*side<0.01

func draw(stage,studio,p,tint):
	var view=studio.poses[action]
	stage.local_at(stage.world_pos(p),side)
	view.sprite(stage,row,view.index_at(tick),Vector2.ZERO,p.SCALE,tint)

func label_text(studio):
	return studio.poses[action].title+"   "+"ABCD"[row]
