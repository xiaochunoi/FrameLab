extends RefCounted
# Timestamp J at the last completed physics tick, before the next step.
# target is the last input sample that can launch punch two on time.
const NAMES=["仅当帧","短预存","标准预存","全程预存"]
const EARLY=[0,3,7]
var target=0
var timed=false
var lead=5
var last=-1
var stored=[]
var fired=false

func reset(deadline):
	target=deadline
	last=-1
	stored=[-1,-1,-1,-1]
	fired=false
	lead=clampi(lead,-4,target)

func opens(i):
	return 0 if i==3 else maxi(0,target-EARLY[i])

func sample(t,accepted):
	last=t
	for i in 4:
		if accepted[i] or t<opens(i) or t>target: continue
		stored[i]=t
		accepted[i]=true

func describe(amount):
	if amount==0: return "正好当帧"
	return ("提前 " if amount>0 else "晚了 ")+str(absi(amount))+" 帧"

func status(b,i):
	var a=b.lanes[i]
	if b.gaps[i]>0: return "第二拳命中"
	if a.swings==2: return "第二拳挥空" if a.last=="挥空" else "第二拳出手"
	if b.finished and a.hits==0: return "首拳挥空"
	if stored[i]>=0: return "已预存" if stored[i]<target else "当帧接拳"
	if last>target: return "比窗口晚 %d 帧"%(last-target)
	if last>=0: return "比窗口早 %d 帧"%(opens(i)-last)
	if not b.running and not b.finished: return "准备"
	if a.clock>target: return "未输入"
	if a.clock>=opens(i): return "现在可接"
	return "等待窗口"

func summary(b,i):
	if stored[i]>=0:
		return describe(target-stored[i])+"  ·  "+status(b,i)
	if last>=0 and last<opens(i) and b.lanes[i].clock<=target:
		return status(b,i)+"  ·  可补按"
	return status(b,i)
