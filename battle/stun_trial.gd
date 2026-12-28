extends RefCounted
const Cancel=preload("res://battle/cancel_windows.gd")
const NAMES=["短硬直","临界前","临界后","原版硬直"]
const LENGTH=[10,15,16,21]
var window=1
var cancel=Cancel.new()
var guard=true
var guarding=[false,false,false,false]
var contact=[]
var boss_stop=0

func configure(preset,choice):
	cancel.preset=preset
	if window!=choice:
		window=choice
		cancel.sample_frame=Cancel.OPEN[window]

func reset(lanes):
	cancel.reset()
	contact=[-1,-1,-1,-1]
	for i in 4:
		if guarding[i]:
			lanes[i].behavior=0
			guarding[i]=false

func confirm(a,i):
	# Request an ordinary guard on the first actionable tick, including a
	# same-tick recovery. Fighter.step still enforces the full hurt state.
	boss_stop=a.freeze_left.y
	if guard:
		a.behavior=1
		a.fighters[1].fixed_guard=true
		guarding[i]=true

func launch_frame():
	return cancel.sample_frame if cancel.mode==Cancel.SAME else Cancel.OPEN[window]

func outcome(b,i):
	var a=b.lanes[i]
	if contact[i]>=0:
		if a.blocks: return "断连 · 格挡"
		return "连击成立" if b.caught[i] else "断连 · 再中"
	if b.finished: return "首拳未中" if a.hits==0 else "未接第二拳" if a.swings<2 else "第二拳挥空"
	if b.first_at<0: return "第一拳" if b.running else "准备"
	if a.freeze_left.y>0: return "命中停顿"
	var c=a.fighters[1]
	if c.state=="hurt": return "剩 %d 帧"%(c.duration-c.tick)
	return "已防御" if c.state=="guard" else "可行动"

func detail(b,i):
	if contact[i]>=0:
		var margin=LENGTH[i]+boss_stop-contact[i]
		if margin>0: return "命中时还剩 %d 帧硬直"%margin
		if margin==0: return "同帧恢复，已可行动"
		return "提前 %d 帧恢复行动"%-margin
	if b.finished: return outcome(b,i)
	if cancel.launched[i]>0: return "第 %d 帧接第二拳"%cancel.launched[i]
	if cancel.zero>=0:
		var age=cancel.age(b)
		if age>=Cancel.CLOSE[window]: return "已错过取消窗口"
		if cancel.pressed[i]>=0:
			return "按键已过期，可补按" if age-(cancel.pressed[i]-cancel.zero)>=cancel.life-1 else "第二拳已预存"
		if age>=Cancel.OPEN[window]-1: return "现在可以取消"
	return "恢复后立即格挡" if guard else "恢复后保持站立"

func message(b):
	var i=b.focus
	if contact[i]>=0: return "两拳间隔 %d F  ·  "%contact[i]+outcome(b,i)
	if b.running or b.finished: return detail(b,i)
	return "按两次 J 试接拳" if cancel.mode==Cancel.MANUAL else "按 J 观察谁能挡住第二拳" if guard else "按 J 对比连击与两次独立命中"
