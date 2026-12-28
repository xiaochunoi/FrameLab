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
	var s=b.stun
	var graphics=DisplayServer.get_name()!="headless"
	if graphics:
		await snap("tabs-fight")
		await press("tab_stun")
	else: key(KEY_F5)
	expect(b.active and b.testing_stun and s.guard and g.compare,"stun entry")
	g.lost_focus()
	expect(not g.paused and g.get_window().title.ends_with("Boss 硬直"),"ready after switching windows")
	expect(s.window==1 and s.cancel.life==8,"B + C")
	for mode in 2:
		b.seq.mode=mode
		for row in 4:
			key(KEY_1+row)
			key(KEY_X)
			for stop in [Vector2i(5,5),Vector2i(3,8),Vector2i(8,3),Vector2i(0,0)]:
				b.seq.set_hit_stops(stop)
				for frame in [8,9,10]:
					g.activate("stun"+str(frame))
					key(KEY_J)
					for t in 94:
						g.step()
						if t==9:
							for i in 4:
								var c=b.lanes[i].fighters[1]
								expect(c.state=="hurt" and c.duration==[10,15,16,21][i],"first stun applied")
					expect(b.finished and b.first_at==10,"trial ended")
					for i in 4:
						var a=b.lanes[i]
						var hit=frame+7+stop.x<stop.y+s.LENGTH[i]
						expect(s.cancel.launched[i]==frame,"same B startup")
						expect(a.swings==2 and s.contact[i]==stop.x+frame+7,"real contact tick")
						expect(b.caught[i]==hit and a.hits==(2 if hit else 1) and a.blocks==int(not hit),"stun vs guard")
						expect(a.damage==(30 if hit else 16),"damage confirms real guard")
	b.seq.mode=0
	b.seq.set_hit_stops(Vector2i(5,5))
	g.activate("stun8")
	g.activate("stun_guard")
	key(KEY_J)
	for j in 90: g.step()
	expect(b.caught==[false,false,true,true],"standing target")
	for i in 4:
		var a=b.lanes[i]
		expect(a.blocks==0 and a.hits==2 and a.damage==(32 if i<2 else 30),"guard off")
	g.activate("stun_guard")
	key(KEY_I)
	for sample in [0,1,4,8,9,10,11]:
		key(KEY_R)
		key(KEY_J)
		for t in 90:
			if t==14+sample: key(KEY_J)
			g.step()
		for i in 4:
			expect(s.cancel.launched[i]==(maxi(8,sample) if sample>=1 and sample<=10 else -1),"manual C boundaries")
	g.activate("stun8")
	key(KEY_H)
	key(KEY_J)
	for j in 35: g._physics_process(1.0/60)
	expect(g.paused and b.first_at==10,"pause on hit")
	for j in 20: key(KEY_N)
	expect(b.caught==[false,false,true,true] and s.contact==[20,20,20,20],"two guard two combo")
	if graphics:
		await press("lane1")
		await snap("stun-solo")
	else: g.activate("lane1")
	expect(g.stage.game==b.lanes[1] and b.focus==1,"focus")
	key(KEY_H)
	key(KEY_L)
	for id in ["tab_motion","tab_input","tab_cancel","tab_stun","tab_motion"]:
		if graphics: await press(id)
		else: g.activate(id)
		expect(g.compare and b.active and not b.running,"switch cleanly "+id)
		expect(b.testing_input==(id=="tab_input") and b.testing_cancel==(id=="tab_cancel") and b.testing_stun==(id=="tab_stun"),"named tab "+id)
		for lane in b.lanes: expect(lane.behavior==0 and not lane.fighters[1].fixed_guard,"no guard leak")
		if b.testing_input: g.activate("early5")
		key(KEY_J)
		for t in 90: g.step()
		if id=="tab_motion":
			expect(g.get_window().title.ends_with("两拳间隔"),"interval title")
			expect(b.gaps==[32,24,19,32],"all original intervals")
			if graphics: await snap("tabs-motion")
		if b.testing_input: expect(b.gaps==[-1,-1,24,24],"original buffer")
		if b.testing_cancel: expect(b.gaps==[16,20,24,30],"original cancel")
		if b.testing_stun: expect(b.caught==[false,false,true,true],"return to stun")
	key(KEY_F10)
	expect(not b.active and g.stage.game==g,"exit lab")
	key(KEY_J)
	for j in 10: g.step()
	expect(g.fighters[1].duration==21 and g.hits==1,"normal boss duration")
	print("Boss hitstun: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
