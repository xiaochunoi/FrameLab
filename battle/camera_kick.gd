extends RefCounted

# Each sample translates only the rendered world, in whole stage pixels.
# X is measured along the direction of the punch. Positive Y moves down.
const NAMES=["关闭","横向短震","上下回弹","斜向震荡","二次震动","原版微震"]
const NOTES=["静止画面，作为对照","沿出拳方向快速弹回","画面先沉，再向上回弹","斜向冲击，逐渐收住","跟随命中停顿再震一下","保留原来的轻微抖动"]
const STRENGTH=[0.5,1.0,1.5]
const HORIZONTAL=[Vector2(4,0),Vector2(-3,0),Vector2(2,0),Vector2(-1,0)]
const VERTICAL=[Vector2(0,4),Vector2(0,5),Vector2(0,2),Vector2(0,-2),Vector2(0,-3),Vector2(0,-2),Vector2(0,1),Vector2(0,1)]
const DIAGONAL=[Vector2(5,-3),Vector2(3,-2),Vector2(-4,2),Vector2(-3,2),Vector2(3,-2),Vector2(2,-1),Vector2(-2,1),Vector2(-1,1),Vector2(1,-1),Vector2(1,0)]
const FIRST=[Vector2(3,2),Vector2(-2,-1),Vector2(1,0)]
const SECOND=[Vector2(4,-2),Vector2(2,-1),Vector2(-2,2),Vector2(-1,1),Vector2(1,0)]
const ORIGINAL=5

static func echo_at(boss_stop:int)->int:
	return maxi(4,boss_stop+1)

static func duration(style:int,boss_stop:int)->int:
	match style:
		1: return HORIZONTAL.size()
		2: return VERTICAL.size()
		3: return DIAGONAL.size()
		4: return echo_at(boss_stop)+SECOND.size()
		ORIGINAL: return 8
	return 0

static func sample(style:int,age:int,direction:int,boss_stop:int,strength:int,at:int)->Vector2:
	if age<0 or age>=duration(style,boss_stop): return Vector2.ZERO
	var v=Vector2.ZERO
	match style:
		1: v=HORIZONTAL[age]
		2: v=VERTICAL[age]
		3: v=DIAGONAL[age]
		4:
			if age<FIRST.size(): v=FIRST[age]
			elif age>=echo_at(boss_stop): v=SECOND[age-echo_at(boss_stop)]
		ORIGINAL:
			var clock=at+age
			v=Vector2(sin(clock*1.47),cos(clock*2.2))*1.7*pow(0.8,age)
			direction=1
	return (v*Vector2(direction,1)*STRENGTH[strength]).round()
