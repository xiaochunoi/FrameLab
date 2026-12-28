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
	var b=g.links
	var graphics=DisplayServer.get_name()!="headless"
	if graphics: await press("tab_live")
	else: g.activate("tab_live")
	var a=b.lanes[0]
	var live=b.live
	expect(b.playing and not g.compare and g.stage.game==a,"live entry")
	expect(b.choices==[1,2,1,2,2,1] and g.speed==3,"default combo")
	key(KEY_J)
	ticks(30)
	expect(live.gap==20 and live.combo and a.hits==2,"default real contact")
	await snap("combo-hit")
	ticks(60)
	key(KEY_J)
	ticks(90)
	expect(a.hits==4 and live.combo and a.damage==60,"continuous repeat")
	key(KEY_LEFT)
	expect(b.testing_stride,"left to timing")
	key(KEY_LEFT)
	expect(b.testing_chase,"left to chase")
	key(KEY_LEFT)
	expect(b.testing_stun and b.focus==2 and g.compare,"left to stun")
	key(KEY_DOWN)
	key(KEY_DOWN)
	expect(b.focus==0 and g.compare,"wrap in grid")
	key(KEY_UP)
	key(KEY_L)
	key(KEY_UP)
	expect(b.focus==2 and not g.compare and g.stage.game==b.lanes[2],"up in single")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_UP)
	expect(b.page==0 and b.choices==[0,2,1,2,2,1] and not g.compare,"wrap to motion")
	key(KEY_RIGHT)
	expect(b.inputs.target==32,"full motion deadline")
	g.activate("exact")
	key(KEY_J)
	ticks(95)
	expect(b.gaps==[32,32,32,32],"input inherits full motion")
	key(KEY_UP)
	key(KEY_RIGHT)
	expect(b.cancels.life==4,"buffer B selected")
	g.activate("cancel5")
	key(KEY_J)
	ticks(95)
	expect(b.gaps==[19,22,-1,-1],"cancel uses A startup and B buffer")
	key(KEY_DOWN)
	key(KEY_RIGHT)
	expect(b.stun.window==2 and b.stun.cancel.life==4,"stun inherits selections")
	key(KEY_BRACKETRIGHT)
	key(KEY_J)
	ticks(95)
	expect(b.stun.contact==[27,27,27,27] and not b.caught.has(true),"late F13 start")
	await snap("combo-late")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_J)
	ticks(95)
	expect(live.gap==27 and a.blocks==1 and not live.combo,"combined late guard")
	key(KEY_ENTER)
	expect(b.page==0 and b.choices==[0,1,2,2,2,1],"return to edit retaining other picks")
	key(KEY_L)
	if graphics: await press("lane2")
	else: g.activate("lane2")
	expect(b.choices==[2,1,2,2,2,1],"mouse selection applied")
	g.activate("tab_live")
	if graphics: await press("edit1")
	else: g.activate("edit1")
	expect(b.page==1 and b.inputs.target==22,"click shortcut; inherited fast motion")
	g.activate("tab_live")
	# Compare all 256 combinations against real second strikes in both modes.
	for motion in 4:
		for preset in 4:
			for window in 4:
				b.open_tab(g,3)
				b.choices=[motion,preset,window,0,2,1]
				b.stun.cancel.mode=b.cancels.EARLIEST
				key(KEY_J)
				ticks(92)
				var expected=5+[4,8,12,18][window]+[9,7,6,15][motion]
				var contact=b.stun.contact.duplicate()
				var caught=b.caught.duplicate()
				b.open_tab(g,b.Tabs.LIVE)
				for stun in 4:
					b.choices[3]=stun
					key(KEY_SPACE)
					ticks(92)
					var ok=expected-5<[10,15,16,21][stun]
					expect(live.gap==expected and contact[stun]==expected,"same actual interval "+str(b.choices))
					expect(live.combo==ok and caught[stun]==ok and a.blocks==int(not ok),"same real guard "+str(b.choices))
					expect(a.damage==(30 if ok else 16) and a.swings==2,"real damage")
	b.choices=[1,2,1,2,2,1]
	key(KEY_I)
	for preset in 4:
		b.choices[1]=preset
		for early in [0,1,3,4,7,8,18]:
			key(KEY_SPACE)
			ticks(22-early)
			key(KEY_J)
			ticks(90)
			expect(live.combo==(early<=[0,3,7,22][preset]),"manual buffer "+str([preset,early]))
	key(KEY_I)
	key(KEY_R)
	var x=a.fighters[0].x
	g.held[KEY_A]=true
	ticks(12)
	g.held.clear()
	expect(a.fighters[0].x<x,"move freely")
	key(KEY_J)
	ticks(90)
	expect(a.swings==1 and a.hits==0 and live.gap<0,"whiff never cancels")
	key(KEY_W)
	ticks(2)
	expect(a.fighters[0].y<0,"jump")
	g.activate("live_spar")
	var enemy_hit=false
	for i in 90:
		g.step()
		enemy_hit=enemy_hit or a.fighters[0].state=="hurt"
	expect(enemy_hit,"active CPU lands an attack")
	g.activate("live_idle")
	b.choices=[3,0,3,0,2,1]
	key(KEY_SPACE)
	ticks(95)
	expect(a.hits==2 and a.blocks==0 and not live.combo and live.gap==38,"two separate hits")
	g.activate("live_guard")
	key(KEY_SPACE)
	ticks(95)
	expect(a.blocks==1 and live.gap==38,"guard after recovery")
	g.activate("live_spar")
	g.activate("tab_motion")
	expect(a.behavior==0 and not a.fighters[1].fixed_guard,"no AI leak")
	key(KEY_F10)
	expect(not b.active and g.stage.game==g,"original fight")
	print("Combined: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
