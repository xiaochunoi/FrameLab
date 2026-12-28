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
	var graphics=DisplayServer.get_name()!="headless"
	var old_row=g.seq.row
	key(KEY_F10)
	expect(b.active and g.layout=="links" and b.lanes.size()==4,"four matches")
	for mode in 2:
		b.seq.mode=mode
		for row in 4:
			key(KEY_1+row)
			for flipped in [false,true]:
				if b.mirrored!=flipped: key(KEY_X)
				var x=b.lanes[0].fighters[0].x
				key(KEY_J)
				var stamps=[[],[],[],[]]
				for t in 82:
					g.step()
					for i in 4:
						var a=b.lanes[i]
						var p=a.fighters[0]
						if a.hits>stamps[i].size(): stamps[i].append(a.clock)
						if p.state=="heavy":
							var idx=a.recovery.frame(p,3)
							expect(idx>=0 and idx<p.move.poses.size(),"valid pose")
				expect(b.finished and b.first_at==10,"trial finished, original first impact")
				expect(b.caught==[false,true,true,false],"real hitstun state")
				for i in 4:
					var a=b.lanes[i]
					expect(stamps[i]==[10,[42,34,29,42][i]],"timing "+str(stamps[i]))
					expect(a.hits==2 and a.swings==2 and a.damage==[32,30,30,32][i],"two real hits and scaling")
					expect(absf(a.fighters[0].x-x)<0.01,"no slide drift")
					expect(b.gaps[i]==b.gap(i),"display and actual interval")
	b.seq.mode=0
	key(KEY_4)
	key(KEY_H)
	key(KEY_J)
	for j in 30: g._physics_process(1.0/60)
	expect(g.paused and b.lanes[1].clock==10,"auto-pause")
	for j in 25: key(KEY_N)
	expect(b.lanes[2].hits==2 and b.lanes[0].hits==1,"separate impact clocks")
	if graphics:
		await settle()
		var seen={}
		for v in g.views:
			seen[hash(v.get_texture().get_image().get_data())]=true
		expect(seen.size()==4,"different poses on screen")
		await press("lane2")
		await snap("links-solo")
	else: g.activate("lane2")
	expect(not g.compare and g.stage.game==b.lanes[2],"focused actual lane")
	key(KEY_K)
	expect(b.focus==3 and g.stage.game==b.lanes[3] and b.lanes[3].clock==35,"same tick focus")
	key(KEY_L)
	key(KEY_H)
	key(KEY_I)
	expect(not b.auto_link and g.compare,"manual")
	for t in [-1,0,10,22,23,26,27,32,33]:
		key(KEY_R)
		key(KEY_J)
		for k in 82:
			if k==t:
				key(KEY_J)
				key(KEY_J)
			g.step()
		for i in 4:
			var expected=2 if t>=0 and t<15+b.CUT[i] else 1
			expect(b.lanes[i].hits==expected and b.lanes[i].swings==expected,"manual deadline %d lane %d"%[t,i])
	if graphics:
		await snap("links-manual")
	key(KEY_I)
	b.seq.set_hit_stops(Vector2i(8,3))
	key(KEY_J)
	for j in 90: g.step()
	expect(b.gaps==[35,27,22,35] and b.caught==[false,false,true,false],"independent stops")
	b.seq.set_hit_stops(Vector2i(0,20))
	key(KEY_SPACE)
	for j in 95: g.step()
	expect(b.lanes[2].swings==2 and b.gaps[2]<0 and b.lanes[2].hits==1,"invulnerability cannot be bypassed")
	b.seq.set_hit_stops(Vector2i(5,5))
	for a in b.lanes: a.spacing=2
	key(KEY_SPACE)
	for j in 70: g.step()
	for a in b.lanes:
		expect(a.hits==0 and a.swings==1,"whiff cannot start second swing")
		a.spacing=1
	g.activate("repeat")
	for j in 150: g.step()
	expect(b.lanes[0].hits==2 and b.lanes[0].clock<75,"loop restarts")
	key(KEY_W)
	key(KEY_F10)
	expect(not b.active and g.stage.game==g and g.seq.row==old_row and g.fighters[0].buffered=="","return to previous fight")
	key(KEY_J)
	for j in 40: g.step()
	expect(g.hits==1 and g.swings==1,"default punch unchanged")
	print("Punch links: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
