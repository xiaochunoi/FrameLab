extends RefCounted
const Push=preload("res://battle/knockback.gd")
const NAMES=["原地接拳","小步跟进","踏步追击","大步压近"]
const DIST=[0,18,42,60]
enum { EARLY, SYNC, BURST, LATE }
const STYLES=["先踏后打","拳步同步","末段突进","先拳后步"]
const ENDS=[-3,0,0,2]
const SPANS=[7,7,3,4]
var pause_early=false
var first_stride=[]
var elapsed=[]
var push_id=2
var boxes=false
var freeze=false
var sampled=[]
var margin=[]
var separation=[]

func reset():
	sampled=[false,false,false,false]
	margin=[-INF,-INF,-INF,-INF]
	separation=[0,0,0,0]
	first_stride=[0,0,0,0]
	elapsed=[0,0,0,0]

func knockback():
	return Push.GROUPS[0][push_id][0]

func on_hit(a):
	# Only the first confirmed strike moves the target. The arena advances
	# its existing push curve on the boss clock, including wall limits.
	a.push.lane=push_id
	a.push.start(a.fighters[0],a.fighters[1])

# Ticks are counted from the second punch's startup. Zero offset means
# the first active frame. All four curves have exactly the same total travel.
func fraction(style,start,t):
	var end=start+ENDS[style]
	var begin=maxi(0,end-SPANS[style])
	return smoothstep(float(begin),float(end),float(t))

func stride(a,index,style):
	var p=a.fighters[0]
	if a.freeze_left.x>0 or not p.move.has("bridge"): return
	var start=p.move.start
	if p.tick>=start+ENDS[style]: return
	var delta=fraction(style,start,p.tick+1)-fraction(style,start,p.tick)
	p.x+=p.face*DIST[index]*delta

func sample(a,i):
	var p=a.fighters[0]
	if not p.move.has("bridge"): return false
	elapsed[i]=mini(p.tick,p.move.start+2)
	if p.tick<p.move.start or p.tick>=p.move.start+p.move.active: return false
	var first=not sampled[i]
	if first: first_stride[i]=roundi((p.x-a.push.fighter_x)*p.face)
	var c=a.fighters[1]
	var attack=p.attack_boxes(true)[0]
	var hurt=c.hurtbox()
	var overlap=minf(attack.end.x,hurt.end.x)-maxf(attack.position.x,hurt.position.x)
	if overlap>margin[i]:
		margin[i]=overlap
		separation[i]=roundi(absf(p.x-c.x))
	sampled[i]=true
	return first

func outcome(b,i):
	if b.stun.contact[i]>=0: return b.stun.outcome(b,i)
	if sampled[i]:
		if b.finished or b.lanes[i].last=="挥空": return "第二拳挥空"
		return "距离不足" if margin[i]<=0 else "未命中"
	if b.stun.cancel.launched[i]>=0: return "第二拳起手"
	return b.stun.outcome(b,i)

func detail(b,i):
	if sampled[i]:
		if margin[i]<=0: return "拳头还差 %.1f px"%-margin[i]
		return "判定重叠 %.1f px"%margin[i]
	if b.finished: return outcome(b,i)
	if b.first_at<0: return "前进上限 %d px"%DIST[i]
	return "Boss 已退 %d px"%roundi(absf(b.lanes[i].push.origin-b.lanes[i].fighters[1].x))
