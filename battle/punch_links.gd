extends RefCounted
const Sequence=preload("res://sequence.gd")
const NAMES=["完整回架","半收抢接","借势连打","沉身再蓄"]
const NOTES=["收完第一拳，从站姿重新起手","收到胸前，省去站直和下沉","回拉途中直接蹬地出拳","压低重心蓄力，再打第二拳"]
const LETTERS=["A","B","C","D"]
# Attacker ticks after first impact, excluding its hit-stop.
const CUT=[18,12,8,12]
# Master drawing IDs for the second punch up to (excluding) contact.
const START=[
	[0,0,1,2,2,2,3,4,4],
	[2,2,2,2,3,4,4],
	[8,9,3,3,4,4],
	[9,9,1,1,1,2,2,2,2,2,2,2,3,4,4]
]
var inputs=preload("res://battle/input_windows.gd").new()
var cancels=preload("res://battle/cancel_windows.gd").new()
var stun=preload("res://battle/stun_trial.gd").new()
const Tabs=preload("res://battle/trial_tabs.gd")
var live=preload("res://battle/combo_fight.gd").new()
var wide_start=false
var air_start=false
# Each trial varies just one column. Earlier selections feed later trials.
var chase=preload("res://battle/chase.gd").new()
var choices=[1,2,1,2,2,1]
var power=preload("res://battle/force_study.gd").new()
var previous_page=0
var testing_force:bool:
	get: return page==Tabs.FORCE
var page=0
var testing_input:bool:
	get: return page==1
var testing_cancel:bool:
	get: return page==2
var testing_stun:bool:
	get: return page==3
var testing_chase:bool:
	get: return page==4
var testing_stride:bool:
	get: return page==5
var moving_trial:bool:
	get: return testing_chase or testing_stride
var uses_gate:bool:
	get: return testing_stun or moving_trial
var playing:bool:
	get: return page==Tabs.LIVE
var focus:int:
	get: return power.pick if testing_force else 0 if playing else choices[page]
var active=false
var lanes=[]
var seq
var trial_speed=2
var live_speed=3
var grid=true
var auto_link=true
var looping=false
var mirrored=false
var freeze_first=false
var running=false
var finished=false
var queued=false
var accepted=[]
var first_at=-1
var gaps=[]
var caught=[]
var rest=0
var saved={}

func open_tab(g,index):
	if index==page: return
	if testing_force: power.speed=g.speed
	elif playing: live_speed=g.speed
	else:
		trial_speed=g.speed
		grid=g.compare
	if index==Tabs.FORCE: previous_page=page
	page=index
	looping=false
	g.layout="links" if testing_force or (grid and not playing) else ""
	g.speed=power.speed if testing_force else live_speed if playing else trial_speed
	g.held.clear()
	reset(g)
	g.update_views()

func enter(g,index=0):
	previous_page=0
	page=index
	grid=true
	saved={"title":g.get_window().title,"layout":g.layout,"paused":g.paused,"speed":g.speed,"acc":g.acc}
	g.held.clear()
	g.sound.silence()
	active=true
	if lanes.is_empty():
		seq=Sequence.new()
		for i in 4:
			# Independent clocks, contacts and hurt poses, shared render/audio assets.
			var lane=g.get_script().new()
			g.add_child(lane)
			lane.ui=g.ui
			lane.sound=g.sound
			lane.sparks=g.sparks
			lane.recoil.parts=g.recoil.parts
			lane.recoil.style=4
			lane.recovery.style=3
			lane.push.auto_home=false
			lane.seq=seq
			lanes.append(lane)
	seq.prefs=g.seq.prefs.duplicate(true)
	seq.mode=g.seq.mode
	seq.row=3
	mirrored=g.mirrored
	g.speed=power.speed if testing_force else live_speed if playing else trial_speed
	g.layout="" if playing else "links"
	reset(g)
	g.update_views()

func leave(g):
	wide_start=false
	air_start=false
	active=false
	looping=false
	g.sound.silence()
	g.held.clear()
	g.get_window().title=saved.title
	g.layout=saved.layout
	g.paused=saved.paused
	g.speed=saved.speed
	g.acc=saved.acc
	g.update_views()

func reset(g):
	g.get_window().title="潮汐对决 · "+Tabs.NAMES[page]
	live.release(lanes[0])
	cancels.preset=choices[1]
	stun.configure(choices[1],choices[2])
	running=false
	finished=false
	queued=false
	first_at=-1
	rest=0
	g.paused=false
	g.acc=0.0
	accepted=[false,false,false,false]
	gaps=[-1,-1,-1,-1]
	caught=[false,false,false,false]
	cancels.reset()
	stun.reset(lanes)
	chase.reset()
	if testing_input:
		var first=seq.start(seq.row,Sequence.HIT[seq.row])+1
		inputs.reset(first+seq.hit_stops().x+CUT[choices[0]]-1)
	if testing_force: power.load_strips()
	for i in 4:
		var lane=lanes[i]
		if testing_force: lane.spacing=0
		elif lane.force_id>=0: lane.spacing=1
		lane.seq=power.seq if testing_force else seq
		lane.force_id=i if testing_force else -1
		lane.force_data=power if testing_force else null
		lane.recoil.style=0 if testing_force else 4
		lane.recovery.style=0 if testing_force else 3
		lane.diagnostic=power.boxes if testing_force else moving_trial and chase.boxes
		lane.mirrored=mirrored
		lane.spark_style=g.spark_style
		lane.reset()
	if playing:
		if wide_start:
			for f in lanes[0].fighters: f.x=240.0-f.face*142
			if air_start:
				var player=lanes[0].fighters[0]
				player.x=240.0-player.face*45
				lanes[0].fighters[1].x=240.0+player.face*172
		live.begin(self)

func start(g):
	var stopped=g.paused
	reset(g)
	g.paused=stopped
	running=true
	for lane in lanes: lane.fighters[0].store("heavy")
	if auto_link and page==0: queue_second()

func queue_second():
	queued=true
	for i in 4:
		var a=lanes[i]
		var p=a.fighters[0]
		accepted[i]=a.swings==0 or (a.swings==1 and p.state=="heavy" and a.recoil.age(p)<CUT[i])

func command(g,id):
	if id in Tabs.IDS:
		open_tab(g,previous_page if testing_force and id=="tab_force" else Tabs.IDS.find(id))
	elif id in ["page_prev","page_next"]:
		if testing_force: open_tab(g,Tabs.LIVE if id=="page_prev" else 0)
		else: open_tab(g,posmod(page+(-1 if id=="page_prev" else 1),Tabs.LIVE+1))
	elif id in ["choice_prev","choice_next","links_cycle","lane0","lane1","lane2","lane3"]:
		if playing:
			live.cursor=posmod(live.cursor+(-1 if id=="choice_prev" else 1),choices.size())
		else:
			var direct=id.begins_with("lane")
			var pick=int(id[-1]) if direct else posmod(focus+(-1 if id=="choice_prev" else 1),4)
			if testing_force: power.pick=pick
			else: choices[page]=pick
			if direct or id=="links_cycle": g.layout=""
			g.sound.silence()
			g.update_views()
	elif id in ["stun_panel","cancel_panel","input_panel","links_panel","back"]:
		var idx=["links_panel","input_panel","cancel_panel","stun_panel"].find(id)
		if id=="back" or id=="links_panel" or page==idx:
			leave(g)
			if id=="back": g.close()
		else: open_tab(g,idx)
	elif id in ["toggle_cancel","toggle_window"]:
		var idx=2 if id=="toggle_cancel" else 1
		open_tab(g,0 if idx==page else idx)
	elif testing_force and power.command(self,g,id): pass
	elif not playing or not live.command(self,g,id):
		trial_command(g,id)
	g.refresh()

func trial_command(g,id):
	match id:
		"push0","push1","push2","push3":
			if moving_trial:
				chase.push_id=int(id[-1])
				reset(g)
		"diagnostic":
			if moving_trial:
				chase.boxes=not chase.boxes
				for a in lanes: a.diagnostic=chase.boxes
		"pause_early":
			if testing_stride: chase.pause_early=not chase.pause_early
		"freeze_range":
			if moving_trial: chase.freeze=not chase.freeze
		"stun_guard":
			if not uses_gate: return
			stun.guard=not stun.guard
			reset(g)
		"cancel_auto","cancel_manual","cancel5","cancel10","cancel13","cancel14":
			if not testing_cancel: return
			if id=="cancel_auto": cancels.mode=cancels.EARLIEST
			elif id=="cancel_manual": cancels.mode=cancels.MANUAL
			else:
				cancels.mode=cancels.SAME
				cancels.sample_frame=int(id.trim_prefix("cancel"))
			reset(g)
		"lead_more","lead_less","early5","early2","exact","late2":
			if uses_gate and id in ["lead_more","lead_less"]:
				var f=clampi(stun.launch_frame()+(-1 if id=="lead_more" else 1),cancels.OPEN[stun.window],cancels.CLOSE[stun.window])
				trial_command(g,"stun"+str(f))
				return
			if testing_cancel and id in ["lead_more","lead_less"]:
				cancels.mode=cancels.SAME
				cancels.sample_frame=clampi(cancels.sample_frame+(-1 if id=="lead_more" else 1),1,19)
				reset(g)
				g.refresh()
				return
			if not testing_input: return
			var samples={"early5":5,"early2":2,"exact":0,"late2":-2}
			inputs.lead=samples.get(id,inputs.lead+(1 if id=="lead_more" else -1))
			inputs.timed=true
			reset(g)
		"links_grid":
			g.layout="" if g.compare else "links"
			g.update_views()
		"punch":
			if not running: start(g)
			elif uses_gate:
				if stun.cancel.mode==cancels.MANUAL: stun.cancel.press(self,stun.window)
			elif testing_cancel:
				if cancels.mode==cancels.MANUAL: cancels.press(self)
			elif testing_input:
				if not inputs.timed: inputs.sample(lanes[0].clock,accepted)
			elif not queued: queue_second()
		"replay": start(g)
		"manual":
			if uses_gate: stun.cancel.mode=cancels.EARLIEST if stun.cancel.mode==cancels.MANUAL else cancels.MANUAL
			elif testing_cancel: cancels.mode=cancels.EARLIEST if cancels.mode==cancels.MANUAL else cancels.MANUAL
			elif testing_input: inputs.timed=not inputs.timed
			else: auto_link=not auto_link
			reset(g)
		"repeat":
			looping=not looping
			if looping and not running: start(g)
		"freeze_hit": freeze_first=not freeze_first
		"pause": g.paused=not g.paused
		"step":
			g.paused=true
			step(g)
		"reset":
			looping=false
			reset(g)
		"swap":
			mirrored=not mirrored
			reset(g)
			if playing: lanes[0].stance.turn(g.ui.studio,lanes[0].fighters[0].face)
		"muted":
			g.muted=not g.muted
			if g.muted: g.sound.silence()
		"reduced": g.reduced=not g.reduced
		_:
			if uses_gate and id.begins_with("stun") and id.trim_prefix("stun").is_valid_int():
				stun.cancel.mode=cancels.SAME
				stun.cancel.sample_frame=clampi(int(id.trim_prefix("stun")),cancels.OPEN[stun.window],cancels.CLOSE[stun.window])
				reset(g)
			elif id.begins_with("rate"): g.speed=int(id[-1])
			elif id.begins_with("row"):
				seq.row=int(id[-1])
				reset(g)

func step(g):
	if playing:
		live.step(self,g)
		return
	if not running:
		if looping:
			rest+=1
			if rest>=18: start(g)
		return
	if testing_force:
		power.step(self,g)
		return
	if testing_input and inputs.timed and not inputs.fired and lanes[0].clock==inputs.target-inputs.lead:
		inputs.sample(lanes[0].clock,accepted)
		inputs.fired=true
	var done=true
	for i in 4:
		var a=lanes[i]
		var p=a.fighters[0]
		var c=a.fighters[1]
		a.muted=g.muted or i!=focus
		a.reduced=g.reduced
		var age=a.recoil.age(p)
		var move_id=choices[0] if page>0 else i
		var link=accepted[i] and a.swings==1 and age==CUT[move_id]-1 and a.freeze_left.x==0
		if testing_cancel: link=cancels.consume(self,i)
		if uses_gate: link=stun.cancel.consume(self,i,stun.window)
		var prev=a.hits
		var was_hurt=advance(a,link,move_id,i)
		if uses_gate:
			if a.swings==1 and p.state=="heavy" and p.tick==0:
				p.move.stun=stun.LENGTH[choices[3] if moving_trial else i]
			if moving_trial:
				var first=chase.sample(a,i)
				if first and chase.freeze: g.paused=true
				if testing_stride and chase.pause_early and p.move.has("bridge") and p.tick==p.move.start-3: g.paused=true
			if a.swings==2 and stun.contact[i]<0 and (a.hits>prev or a.blocks>0):
				stun.contact[i]=a.clock-first_at
		if a.hits>prev:
			if a.hits==1:
				first_at=a.clock
				if uses_gate:
					stun.cancel.zero=a.clock+a.freeze_left.x
					stun.confirm(a,i)
					if moving_trial: chase.on_hit(a)
				if testing_cancel: cancels.zero=a.clock+a.freeze_left.x
				if freeze_first: g.paused=true
			else:
				gaps[i]=a.clock-first_at
				caught[i]=was_hurt
		if not p.free_to_act() or not c.free_to_act() or a.stop>0: done=false
	if done:
		running=false
		finished=true

func advance(a,link,move_id,lane_id=0):
	var p=a.fighters[0]
	var c=a.fighters[1]
	var shift=0.0
	if link:
		shift=p.move.recoil_shift
		p.duration=p.tick+1
		p.store("heavy")
	if p.move.has("bridge_shift") and p.tick<3:
		p.x-=p.move.bridge_shift/3.0
	if playing or moving_trial:
		var distance=lane_id if testing_chase else choices[4]
		var style=lane_id if testing_stride else choices[5] if playing else chase.SYNC
		chase.stride(a,distance,style)
	var was_hurt=c.state=="hurt" and (a.freeze_left.y>0 or c.tick+1<c.duration)
	a.step()
	if link and p.state=="heavy" and p.tick==0: set_startup(p,move_id,shift)
	return was_hurt

func set_startup(p,i,shift):
	var picks=Sequence.PICKS[p.last_row]
	var frames=[]
	for phase in START[i]:
		var idx=0
		while idx+1<picks.size() and picks[idx+1]<=phase: idx+=1
		frames.append(idx)
	var delta=frames.size()-p.move.start
	p.move.bridge=frames
	p.move.bridge_shift=shift
	p.move.start=frames.size()
	for pose in p.move.poses: pose.end+=delta
	p.move.end+=delta
	p.duration=p.move.end

func gap(i):
	return CUT[i]+START[i].size()+seq.hit_stops().x

func beat(i):
	var a=lanes[i]
	var p=a.fighters[0]
	if gaps[i]>0:
		if a.freeze_left.x>0: return "第二拳命中"
		return "硬直内命中" if caught[i] else "回架后命中"
	if a.swings==2:
		if a.blocks>0: return "第二拳被挡"
		if p.move.is_empty(): return "第二拳挥空"
		if not p.connected and p.tick>=p.move.start+p.move.active: return "第二拳挥空"
		return ["重新起手","抢接出拳","借势出拳","沉身蓄力" if p.tick<12 else "蹬地出拳"][i]
	if not running:
		if not finished: return "准备"
		return "第一拳挥空" if a.hits==0 else "未接第二拳"
	if a.hits==0: return "第一拳挥空" if a.last=="挥空" else "第一拳"
	if a.freeze_left.x>0: return "首拳停顿"
	var age=a.recoil.age(p)
	if age<0 or age>=CUT[i]: return "错过接拳"
	if not accepted[i]: return "可接 %02d F"%(CUT[i]-age)
	return "第一拳回收" if age<8 else "回架中" if i==0 else "收至胸前"
