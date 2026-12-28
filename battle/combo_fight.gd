extends RefCounted
# A continuous bout, sharing the comparison's launch check and motion bridge.
const Cancel=preload("res://battle/cancel_windows.gd")
var gate=Cancel.new()
var cursor=0
var automatic=true
var spar=false
var active=false
var first=-1
var gap=-1
var combo=false
var result=""
var busy=false

func release(a):
	if not active: return
	active=false
	a.behavior=0
	a.fighters[1].fixed_guard=false
	a.held.clear()

func begin(b):
	active=true
	b.lanes[0].behavior=2 if spar else 0
	gate.preset=b.choices[1]
	gate.mode=Cancel.MANUAL
	if automatic:
		gate.mode=Cancel.SAME if b.stun.cancel.mode==Cancel.SAME else Cancel.EARLIEST
		gate.sample_frame=b.stun.launch_frame()
	clear_pair()
	busy=false
	result="准备"

func auto_frame(b):
	return gate.sample_frame if gate.mode==Cancel.SAME else gate.OPEN[b.choices[2]]

func clear_pair():
	gate.reset()
	first=-1
	gap=-1
	combo=false
	result="第一拳起手"

func punch(b):
	var a=b.lanes[0]
	var p=a.fighters[0]
	if busy:
		if not automatic and gate.launched[0]<0:
			gate.record(0,a.clock+1,b.choices[2])
	elif p.free_to_act() and p.y==0 and a.freeze_left.x==0:
		clear_pair()
		busy=true
		p.store("heavy")

func command(b,g,id):
	match id:
		"punch": punch(b)
		"replay":
			b.reset(g)
			punch(b)
		"jump","dash":
			if not busy: b.lanes[0].fighters[0].store(id)
		"manual":
			automatic=not automatic
			b.reset(g)
		"live_spar","live_guard","live_idle":
			spar=id=="live_spar"
			if not spar: b.stun.guard=id=="live_guard"
			b.reset(g)
		"edit0","edit1","edit2","edit3","edit4","edit5": b.open_tab(g,int(id[-1]))
		"edit_choice": b.open_tab(g,cursor)
		"links_grid","repeat": return true
		_: return false
	return true

func step(b,g):
	var a=b.lanes[0]
	var p=a.fighters[0]
	var c=a.fighters[1]
	a.muted=g.muted
	a.reduced=g.reduced
	# Arrow keys navigate tabs only. WASD stays with the fighter.
	for k in [KEY_A,KEY_D,KEY_S,KEY_CTRL,KEY_K]: a.held[k]=g.held.get(k,false)
	var link=busy and gate.try_launch(a,0,b.choices[2])
	var hits=a.hits
	var blocks=a.blocks
	var swings=a.swings
	var was_hurt=b.advance(a,link,b.choices[0])
	if not busy: return
	if a.swings>swings and not link: p.move.stun=b.stun.LENGTH[b.choices[3]]
	if a.hits>hits and first<0:
		b.chase.on_hit(a)
		first=a.clock
		gate.zero=first+a.freeze_left.x
		result="第一拳命中"
		if not spar and b.stun.guard:
			a.behavior=1
			c.fixed_guard=true
		if b.freeze_first: g.paused=true
	elif a.hits>hits or a.blocks>blocks:
		if first>=0:
			gap=a.clock-first
			combo=was_hurt and a.hits>hits
			result="连击成立" if combo else "断连 · 格挡" if a.blocks>blocks else "断连 · 再中"
		else: result="首拳被挡"
	elif link: result="第二拳出手"
	if p.state!="heavy":
		busy=false
		if not spar:
			a.behavior=0
			c.fixed_guard=false
		if gap<0 and result!="首拳被挡":
			if p.state=="hurt": result="遭到打断"
			elif first<0: result="首拳未中"
			elif gate.launched[0]>=0: result="第二拳挥空"
			elif gate.pressed[0]<0: result="未接第二拳"
			else: result="按键过早" if gate.pressed[0]-gate.zero<gate.OPEN[b.choices[2]] else "错过窗口"

func hint(b):
	if not busy or gate.launched[0]>=0: return result
	var a=b.lanes[0]
	var w=b.choices[2]
	if first<0: return "已按第二拳" if gate.pressed[0]>=0 else result
	var f=a.clock+1-gate.zero
	if f>gate.CLOSE[w]: return "窗口已关闭"
	if gate.pressed[0]>=0:
		return "已预存" if a.clock+1-gate.pressed[0]<gate.life else "已过期，可补按"
	if automatic: return "等待接拳"
	if f>=gate.OPEN[w]: return "现在按 J"
	if f+gate.life-1>=gate.OPEN[w]: return "现在可预存"
	return "等待窗口"
