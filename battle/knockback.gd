extends RefCounted

# Each row holds travel in stage pixels, duration in ticks and a display name.
# D in the speed group uses a constant velocity as a control.
const GROUPS=[
	[[0,12,"原地受击"],[18,12,"短距后退"],[42,12,"中距滑退"],[78,12,"长距击退"]],
	[[42,6,"快速弹退"],[42,12,"标准减速"],[42,20,"缓慢滑退"],[42,12,"匀速对照"]]
]
var group=0
var lane=2
var enabled=false
var auto_home=true
var ruler=true
var tick=-1
var origin=0.0
var face=1
var fighter_x=0.0

func reset():
	tick=-1

func start(hero,boss):
	tick=0
	origin=boss.x
	face=hero.face
	fighter_x=hero.x
	boss.vx=0.0

func sample_motion(i:int,t:int)->float:
	var row=GROUPS[group][i]
	var u=clampf(float(t)/row[1],0.0,1.0)
	# Constant deceleration, integrated from the start so the last frame
	# lands exactly on the target without accumulating rounding errors.
	var fraction=u if group==1 and i==3 else u*(2.0-u)
	return row[0]*fraction

func travel(i:int,t:int)->float:
	var room=442.0-origin if face==1 else origin-38.0
	return minf(room,sample_motion(i,t)) if tick>=0 else 0.0

func speed(i:int)->float:
	return travel(i,tick)-travel(i,tick-1)

func position(i:int)->float:
	return origin+face*travel(i,tick)

func advance(boss):
	if tick<0 or tick>20: return
	tick+=1
	if tick<=GROUPS[group][lane][1]:
		boss.x=position(lane)
		boss.vx=0.0

func offset(i:int)->float:
	if tick<0 or i<0: return 0.0
	return round(position(i))-round(position(lane))
