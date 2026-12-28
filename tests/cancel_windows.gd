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
	var d=b.cancels
	var graphics=DisplayServer.get_name()!="headless"
	key(KEY_F12)
	expect(b.active and b.testing_cancel and g.compare and d.life==8,"C preset and cancel view")
	for pair in [Vector2i(5,5),Vector2i(0,0),Vector2i(3,8),Vector2i(8,3)]:
		for row in 4:
			b.seq.mode=row%2
			b.seq.set_hit_stops(pair)
			key(KEY_1+row)
			key(KEY_X)
			key(KEY_J)
			var x=b.lanes[0].fighters[0].x
			for t in 90:
				g.step()
				for i in 4:
					var a=b.lanes[i]
					var p=a.fighters[0]
					if a.swings==2 and p.state=="heavy" and p.tick==0:
						expect(a.clock==10+pair.x+[4,8,12,18][i],"actual second startup")
						expect(p.move.start==7,"same seven tick punch")
			expect(b.finished and b.first_at==10,"finished pair")
			expect(d.launched==[4,8,12,18],"first legal slot")
			for i in 4:
				var a=b.lanes[i]
				expect(a.swings==2 and a.hits==2,"two hits")
				expect(b.gaps[i]==pair.x+d.OPEN[i]+7,"hit spacing")
				expect(b.caught[i]==(b.gaps[i]<pair.y+21),"stun comparison")
				expect(is_equal_approx(x,a.fighters[0].x),"no recoil drift")
				expect(d.pressed[i]-d.zero==d.OPEN[i]-3,"scheduled 3 ticks early")
	b.seq.mode=0
	b.seq.set_hit_stops(Vector2i(5,5))
	key(KEY_4)
	key(KEY_I)
	expect(d.mode==d.MANUAL,"manual")
	for frame in range(-6,21):
		key(KEY_R)
		key(KEY_J)
		for t in 84:
			if t==14+frame: key(KEY_J)
			g.step()
		for i in 4:
			var ok=frame>=d.OPEN[i]-7 and frame<=d.CLOSE[i]
			var launch=maxi(frame,d.OPEN[i]) if ok else -1
			expect(d.launched[i]==launch,"sample %d lane %d"%[frame,i])
			expect(b.lanes[i].swings==(2 if ok else 1),"single consumption")
			expect(b.gaps[i]==(launch+12 if ok else -1),"only confirmed strikes")
	key(KEY_R)
	key(KEY_H)
	key(KEY_J)
	for t in 40: g._physics_process(1.0/60)
	expect(g.paused and b.first_at==10 and d.zero==15,"stop at hit")
	key(KEY_J)
	for t in 9: key(KEY_N)
	expect(d.launched[0]==-1,"early input expired")
	key(KEY_J)
	for t in 2: key(KEY_N)
	expect(d.launched[0]==5,"late window correction")
	key(KEY_J)
	for t in 4: key(KEY_N)
	expect(d.launched==[5,8,-1,-1],"buffer accepted once")
	if graphics:
		await settle()
		await press("lane1")
		await snap("cancel-solo")
	else: g.activate("lane1")
	key(KEY_K)
	expect(b.focus==2 and g.stage.game==b.lanes[2] and d.age(b)==10,"preserved clock switching")
	key(KEY_L)
	key(KEY_J)
	for t in 70: key(KEY_N)
	expect(d.launched==[5,8,12,18],"correction without double hits")
	key(KEY_H)
	if graphics: await press("cancel5")
	else: g.activate("cancel5")
	expect(d.mode==d.SAME and d.sample_frame==5,"same frame preset")
	for sample in [5,10,13,14]:
		g.activate("cancel"+str(sample))
		key(KEY_J)
		for t in 85: g.step()
		print("F",sample," -> ",d.launched," / ",b.gaps," / ",b.caught)
		for i in 4:
			var ok=sample>=d.OPEN[i]-7 and sample<=d.CLOSE[i]
			expect(d.launched[i]==(maxi(sample,d.OPEN[i]) if ok else -1),"same sample")
		if sample>=13: expect(b.caught[2]==(sample==13),"hard cutoff of hitstun")
	if graphics: await snap("cancel-late")
	key(KEY_BRACKETLEFT)
	expect(d.sample_frame==13,"earlier")
	key(KEY_BRACKETRIGHT)
	expect(d.sample_frame==14,"later")
	for guarded in [false,true]:
		for a in b.lanes:
			a.spacing=1 if guarded else 2
			a.behavior=1 if guarded else 0
		g.activate("cancel_auto")
		key(KEY_J)
		for t in 90: g.step()
		for a in b.lanes:
			expect(a.hits==0 and a.swings==1 and a.blocks==int(guarded),"no cancel on whiff or guard")
			a.spacing=1
			a.behavior=0
	g.activate("repeat")
	for t in 160: g.step()
	expect(b.gaps==[16,20,24,30],"next trial resets")
	key(KEY_U)
	expect(b.testing_input and not b.testing_cancel,"input lab")
	key(KEY_O)
	expect(b.testing_cancel and not b.testing_input,"cancel lab")
	key(KEY_O)
	expect(not b.testing_cancel and not b.testing_input,"motion lab")
	key(KEY_F12)
	key(KEY_F12)
	expect(not b.active and g.stage.game==g and g.seq.row==2,"restore fight")
	print("Cancel: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
