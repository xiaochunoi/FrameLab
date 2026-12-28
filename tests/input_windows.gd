extends "res://tests/hitstop.gd"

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
	var d=b.inputs
	var graphics=DisplayServer.get_name()!="headless"
	key(KEY_F11)
	expect(b.active and b.testing_input and g.compare and not d.timed and b.focus==2,"manual input lab")
	for pair in [Vector2i(5,5),Vector2i(0,0),Vector2i(8,3),Vector2i(3,8)]:
		for row in 4:
			b.seq.mode=row%2
			b.seq.set_hit_stops(pair)
			key(KEY_1+row)
			if row%2!=int(b.mirrored): key(KEY_X)
			var deadline=10+pair.x+12-1
			expect(d.target==deadline,"deadline counts own hit-stop")
			for sample in [0,9,10,deadline-8,deadline-7,deadline-4,deadline-3,deadline-1,deadline,deadline+1,deadline+3]:
				key(KEY_J)
				for j in 88:
					if sample==j: key(KEY_J)
					g.step()
				expect(b.finished and d.last==sample,"trial completed")
				for i in 4:
					var linked=sample>=[deadline,deadline-3,deadline-7,0][i] and sample<=deadline
					var a=b.lanes[i]
					expect(b.accepted[i]==linked,"window boundaries")
					expect(d.stored[i]==(sample if linked else -1),"stored timestamp")
					expect(a.hits==(2 if linked else 1) and a.hits==a.swings,"exactly one extra strike")
					expect(b.gaps[i]==(12+7+pair.x if linked else -1),"input cannot speed up punch")
	b.seq.mode=0
	b.seq.set_hit_stops(Vector2i(5,5))
	key(KEY_4)
	key(KEY_J)
	var echo=InputEventKey.new()
	echo.pressed=true
	echo.keycode=KEY_J
	echo.echo=true
	ui._input(echo)
	for t in 21: g.step()
	expect(d.last==-1 and b.accepted.count(true)==0,"no auto-repeat")
	key(KEY_J)
	expect(b.accepted==[false,false,true,true],"5 frames early")
	key(KEY_P)
	for t in 12: g._physics_process(1.0/60)
	expect(b.lanes[0].clock==21,"paused clock does not expire inputs")
	if graphics:
		await snap("input-early")
		await press("lane1")
	else: g.activate("lane1")
	expect(g.stage.game==b.lanes[1] and b.focus==1,"select on same frame")
	key(KEY_K)
	expect(b.focus==2 and b.lanes[2].clock==21,"switch")
	key(KEY_L)
	for t in 2: key(KEY_N)
	key(KEY_J)
	expect(b.accepted==[false,true,true,true],"correct early input")
	for t in 3: key(KEY_N)
	key(KEY_J)
	expect(d.stored==[26,23,21,21],"one latch per window")
	key(KEY_N)
	for a in b.lanes:
		expect(a.swings==2 and a.fighters[0].tick==0 and a.fighters[0].move.start==7,"identical startup")
	for t in 50: key(KEY_N)
	for a in b.lanes: expect(a.hits==2 and a.swings==2,"no third hit")
	key(KEY_R)
	expect(d.last==-1 and b.accepted.count(true)==0,"clear on reset")
	if graphics: await press("early5")
	else: g.activate("early5")
	for preset in ["early5","early2","exact","late2"]:
		g.activate(preset)
		key(KEY_J)
		for t in 90: g.step()
		expect(d.timed and d.last==d.target-d.lead,"demo sample")
		expect(b.accepted.count(true)=={"early5":2,"early2":3,"exact":4,"late2":0}[preset],"demo result")
	key(KEY_BRACKETLEFT)
	expect(d.lead==-1,"earlier")
	key(KEY_BRACKETRIGHT)
	expect(d.lead==-2,"later")
	key(KEY_I)
	key(KEY_H)
	key(KEY_J)
	for j in 30: g._physics_process(1.0/60)
	expect(g.paused and b.lanes[0].clock==10,"paused on impact")
	key(KEY_J)
	expect(b.accepted==[false,false,false,true],"hit-stop sample")
	key(KEY_U)
	expect(not b.testing_input and not b.running and b.auto_link and b.focus==1,"original mode intact")
	key(KEY_U)
	expect(b.testing_input and b.focus==2 and d.last==-1,"return to experiment")
	key(KEY_F11)
	expect(not b.active and g.stage.game==g and g.seq.row==2,"leave")
	print("Input windows: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
