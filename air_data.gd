extends RefCounted
# Phase boundaries use the arena's 60 Hz clock. Frame zero is the loaded stance.
const IDS=["jump_up","jump_fwd","jump_back","fall","land"]
const TITLES=["原地跳跃","向前跳跃","向后跳跃","空中下落","落地缓冲"]
const DEFAULTS=[1,1,1,1,1]
const NAMES=[
	["伸展直跳","屈膝防守","单膝领跳","收膝高跳"],
	["小步跃进","提膝跃进","跨步远跳","低身飞跃"],
	["轻跳拉开","提膝避让","收膝护身","展臂远撤"],
	["自然直落","防守下落","单脚探地","展臂平衡"],
	["轻巧点地","屈膝卸力","深蹲缓冲","单手撑地"]]
const NOTES=[
	["脚尖向下，观察身体伸展","双拳护脸，离地后收腿","一膝上提，另一条腿下垂","双腿收向腹部，观察顶点姿态"],
	["小幅前移，落点最近","前膝带动身体，后脚跟进","双腿前后展开，跨过更远距离","压低弧线，向前飞跃"],
	["轻跳一小步，迅速拉开身位","单膝上提，身体斜向后退","膝盖收向胸前，双拳护脸","张开双臂平衡，后撤距离最远"],
	["双腿自然伸展，双脚一起下探","前倾护脸，留意屈膝时机","两腿有高低，观察哪只脚先落","看发梢、裙边与鲸尾上扬"],
	["轻屈脚踝，身体小幅下沉","双膝弯曲，维持防守架势","沉髋至最低点，再蹬地起身","单手触地支撑，再推地起身"]]
const HINTS=[
	["不按方向，按 W 原地跳起","按 F 查看整段跳跃"],
	["朝对手按住方向，再按 W 前跳","空中反向可调整落点"],
	["背离对手按住方向，再按 W 后跳","角色朝向对手，向后拉开距离"],
	["跳过最高点后自动进入下落","三种起跳共用此处选定的下落"],
	["落地后自动缓冲，按 J 可直接出拳","三种跳跃共用此处选定的缓冲"]]
const LIFT=["蓄力","蹬地","离地","上升","收腿","顶点"]
const BEATS=[LIFT,LIFT,LIFT,["悬停","下沉","加速","探脚","调姿","迎地"],["触地","屈膝","卸力","回弹","起身","回架"]]
const ASCENT=[0,1,3,6,10,16,22]
const DESCENT=[0,4,8,12,15,18,20]
const LANDING=[0,2,4,7,10,13,16]
const TIMES=[ASCENT,ASCENT,ASCENT,DESCENT,LANDING]
const FALL_AT=22
const LAND_AT=42
const END=58
const START=[0,0,0,FALL_AT,LAND_AT]
# B retains the old jump arc. All variants arrive at the same simulation tick.
const HEIGHT=[[67.0,77.7,85.0,94.0],[66.0,77.7,86.0,64.0],[63.0,77.7,84.0,73.0]]
const SPEED=[[0.0,0.0,0.0,0.0],[1.6,2.45,3.28,3.75],[-1.4,-2.009,-2.45,-3.1]]

static func phase(launch,t):
	return launch if t<FALL_AT else 3 if t<LAND_AT else 4

static func height(launch,row,t):
	if t<=0 or t>=LAND_AT: return 0.0
	return HEIGHT[launch][row]*(7.3*t-0.18*t*(t-1))/77.7

static func distance_at(launch,row,t):
	return SPEED[launch][row]*clampi(t,0,LAND_AT)

# Grounded drawings use the shoe line. At the apex anchor the upper silhouette
# instead, so tucking the knees doesn't also pull the head down.
static func lift_adjustment(drawing_height,altitude):
	return (drawing_height-210)*smoothstep(0.0,37.0,altitude)
