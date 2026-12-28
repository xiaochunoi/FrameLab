extends "res://tests/hitstop.gd"

func ticks(n):
	for t in n: g.step()

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	var graphics=DisplayServer.get_name()!="headless"
	if graphics: await press("tab_chase")
	else: g.activate("tab_chase")
	var b=g.links
	var s=b.chase
	expect(b.testing_chase and g.compare and b.choices==[1,2,1,2,2,1],"entry")
	if graphics: await press("freeze_range")
	else: g.activate("freeze_range")
	key(KEY_F3)
	key(KEY_J)
	for t in 90: g._physics_process(1.0/60)
	expect(g.paused and b.lanes[0].clock==30 and s.sampled.count(true)==4,"pause on first active frame")
	expect(s.separation==[115,97,73,55] and b.caught==[false,false,true,true],"real distances")
	expect(is_equal_approx(snappedf(s.margin[1],0.1),-8.2),"8.2 px short")
	await snap("chase-boxes")
	key(KEY_DOWN)
	expect(g.compare and b.focus==3 and b.lanes[0].clock==30,"arrow retains frame")
	key(KEY_L)
	key(KEY_UP)
	expect(g.stage.game==b.lanes[2] and not g.compare,"solo selection")
	g.activate("freeze_range")
	key(KEY_F3)
	key(KEY_L)
	if graphics: await press("push1")
	else: g.activate("push1")
	key(KEY_J)
	ticks(90)
	expect(b.caught==[false,true,true,true],"short push")
	g.activate("push0")
	key(KEY_J)
	ticks(90)
	expect(b.caught.count(true)==4 and s.separation.min()>=55,"no push, spacing clamp")
	g.activate("push3")
	key(KEY_J)
	ticks(90)
	expect(b.caught.count(true)==0 and s.separation==[151,133,109,91],"long push")
	g.activate("push2")
	key(KEY_I)
	key(KEY_J)
	ticks(19)
	key(KEY_J)
	ticks(90)
	expect(b.caught==[false,false,true,true],"manual buffer")
	key(KEY_SPACE)
	ticks(90)
	expect(not s.sampled.has(true) and b.lanes[2].swings==1,"no follow-up without second input")
	key(KEY_I)
	key(KEY_BRACKETRIGHT)
	key(KEY_J)
	ticks(90)
	expect(b.lanes[2].blocks==1 and b.stun.contact[2]==21,"later strike guarded")
	g.activate("stun_guard")
	key(KEY_J)
	ticks(90)
	expect(b.lanes[2].hits==2 and not b.caught[2],"real broken combo")
	g.activate("stun_guard")
	key(KEY_BRACKETLEFT)
	g.activate("lane1")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_J)
	ticks(90)
	expect(b.playing and b.live.result=="第二拳挥空","chosen short step misses in live")
	key(KEY_UP)
	key(KEY_UP)
	key(KEY_ENTER)
	expect(b.testing_chase and b.focus==1,"return to edit chase")
	key(KEY_DOWN)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_J)
	ticks(90)
	expect(b.live.combo and b.live.gap==20,"chosen step reaches in live")
	for j in 8:
		key(KEY_J)
		ticks(85)
		var a=b.lanes[0]
		expect(a.fighters[1].x<=442 and a.fighters[1].x-a.fighters[0].x>=55 and b.live.combo,"wall clamp and follow")
	g.activate("tab_stun")
	key(KEY_J)
	ticks(92)
	expect(b.caught==[false,false,true,true] and b.lanes[0].push.tick<0,"no leak to stun")
	for flipped in [false,true]:
		if b.mirrored!=flipped: key(KEY_X)
		for m in 4:
			for preset in 4:
				for cancel in 4:
					for hurt in 4:
						b.open_tab(g,4)
						b.choices=[m,preset,cancel,hurt,2,1]
						key(KEY_J)
						ticks(85)
						var contacts=b.stun.contact.duplicate()
						var combos=b.caught.duplicate()
						var blocks=[]
						for lane in b.lanes: blocks.append(lane.blocks)
						b.open_tab(g,b.Tabs.LIVE)
						for i in 4:
							b.choices[4]=i
							key(KEY_SPACE)
							ticks(85)
							var a=b.lanes[0]
							var gap=5+[4,8,12,18][cancel]+[9,7,6,15][m]
							var hit=i>=2 and gap<5+[10,15,16,21][hurt]
							expect(a.swings==2 and contacts[i]==(gap if i>=2 else -1) and contacts[i]==b.live.gap,"timing "+str(b.choices))
							expect(combos[i]==hit and b.live.combo==hit and blocks[i]==a.blocks and a.blocks==int(i>=2 and not hit),"result "+str(b.choices))
	print("Chase: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
