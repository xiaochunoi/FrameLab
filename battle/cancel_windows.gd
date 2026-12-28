extends RefCounted
const Inputs=preload("res://battle/input_windows.gd")
const NAMES=["早取消","中段取消","晚取消","完整收招"]
const OPEN=[4,8,12,18]
const CLOSE=[6,10,14,18]
var preset=2
var life:int:
	get: return Inputs.EARLY[preset]+1 if preset<3 else 2147483647

func buffer_label():
	return ["A 仅当帧","B 预存 4 F","C 预存 8 F","D 全程预存"][preset]

enum { EARLIEST, MANUAL, SAME }
var mode=EARLIEST
var sample_frame=5
var pressed=[]
var launched=[]
var zero=-1

func reset():
	pressed=[-1,-1,-1,-1]
	launched=[-1,-1,-1,-1]
	zero=-1

# Commands go into the next physics sample. Hit-stop advances input time,
# just like preset C. Pausing the experiment does not advance it.
func record(i,t,window=-1):
	if window<0: window=i
	if launched[i]>=0: return
	if pressed[i]>=0 and zero>=0 and pressed[i]-zero>=OPEN[window]-life+1 and pressed[i]-zero<=CLOSE[window]:
		return
	pressed[i]=t

func press(b,window=-1):
	for i in 4: record(i,b.lanes[i].clock+1,window)

func consume(b,i,window=-1):
	if b.lanes[i].swings!=1 or b.lanes[i].hits!=1: return false
	if not try_launch(b.lanes[i],i,i if window<0 else window): return false
	b.accepted[i]=true
	return true

func try_launch(a,i,window):
	var p=a.fighters[0]
	if zero<0 or launched[i]>=0 or a.recoil.age(p)<0: return false
	var t=a.clock+1
	var f=t-zero
	if (mode==EARLIEST and f==OPEN[window]-mini(3,life-1)) or (mode==SAME and f==sample_frame):
		record(i,t,window)
	if a.freeze_left.x>0 or f<OPEN[window] or f>CLOSE[window]: return false
	if pressed[i]<0 or t-pressed[i]>=life: return false
	if a.recoil.age(p)+1!=f: return false
	launched[i]=f
	return true

func age(b):
	return b.lanes[0].clock-zero if zero>=0 else -1

func range_label(i):
	return "%d–%d F"%[OPEN[i],CLOSE[i]] if i<3 else "18 F"

func verdict(b,i):
	var a=b.lanes[i]
	if b.gaps[i]>0: return "硬直内命中" if b.caught[i] else "回架后命中"
	if launched[i]>=0:
		if a.last=="挥空": return "第二拳挥空"
		return "已取消" if i<3 else "正常接拳"
	if b.finished and a.hits==0: return "首拳未中"
	if zero<0:
		if pressed[i]>=0: return "等待命中"
		return "第一拳" if b.running else "准备"
	var f=age(b)
	if pressed[i]>=0:
		var sampled=pressed[i]-zero
		if sampled>CLOSE[i]: return "晚 %d 帧"%(sampled-CLOSE[i])
		if f-sampled>=life-1: return "预存已过期"
		return "已预存"
	if f>=CLOSE[i]: return "已错过"
	if f<0: return "命中停顿"
	if f+1>=OPEN[i]: return "可以取消" if i<3 else "可接拳"
	return "回收中"

func detail(b,i):
	if pressed[i]<0 or zero<0: return verdict(b,i)
	var f=pressed[i]-zero
	var when="按键 %d F"%f if f>0 else "停顿内按键" if pressed[i]>=b.first_at else "命中前按键"
	if launched[i]<0: return when+"  ·  "+verdict(b,i)
	return when+"   →   出手 %d F"%launched[i]
