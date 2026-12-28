extends RefCounted
# Positions relative to the fighter in battle coordinates. Positive x faces the opponent.
const Fighter=preload("res://battle/fighter.gd")
const SCALE=Fighter.SCALE
const PERIOD=32
const CELL=Vector2(384,288)
const PIVOT=Vector2(192,264)
const PREFIX=["forward_","backward_"]

static func speed(back):
	return Fighter.RETREAT_SPEED if back else Fighter.WALK_SPEED

static func path(back,lane):
	return "res://art/"+PREFIX[int(back)]+"abcd"[lane]

static func support(lane,t):
	# Index 0 is the near leg (rear foot in the fighting stance).
	return int(t/(16 if lane==0 else 8))%2

static func feet(back,lane,t):
	# A crosses the feet once each half-cycle. The other styles take two
	# compact step-and-slides in the same distance, without crossing.
	var v=speed(back)
	var dir=-1 if back else 1
	var span=16 if lane==0 else 8
	var f=fposmod(t,span)
	var p=f/span
	var hold=support(lane,t)
	if back and lane>0: hold=1-hold
	var travel=v*span
	var move=p*p*(3.0-2.0*p)*travel*2.0
	var lift=sin(PI*p)
	var foot=[Vector2.ZERO,Vector2.ZERO]
	if lane==0:
		foot[hold].x=dir*(travel*0.5-v*f)
		foot[1-hold]=Vector2(dir*(-travel*0.5+move-v*f),-10*lift)
	else:
		var first=support(lane,t)==0
		var gap=13.5 if first else 13.5+travel
		foot[hold].x=(2*hold-1)*gap-dir*v*f
		foot[1-hold]=Vector2((1-2*hold)*gap+dir*(move-v*f),-(5.8 if first else 4.0)*lift)
	return foot

static func plant(back,lane,t):
	var index=support(lane,t)
	return 1-index if back and lane!=0 else index

static func shift(back,lane,t):
	var a=TAU*t/16.0
	var dir=-1 if back else 1
	if lane==0: return Vector2(0,-3+3*cos(a))
	if lane==1: return Vector2(0,2-2*cos(a))
	# Load the pushing leg, then transfer weight over the landing foot.
	return Vector2(dir*(-7*cos(a)+3*sin(a)),6-6*cos(a-0.7))

