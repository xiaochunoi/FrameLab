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
	var r=g.recovery
	key(KEY_F9)
	expect(g.panel=="recovery","panel")
	g.activate("recoil4")
	for mode in 2:
		g.seq.mode=mode
		for row in 4:
			g.seq.row=row
			for k in 5:
				g.activate("recovery"+str(k))
				g.mirrored=(row+mode)%2==1
				g.reset()
				var stop=Vector2i(3,8) if mode else Vector2i(5,5)
				g.choose_stops(stop)
				var p=g.fighters[0]
				var x=p.x
				key(KEY_J)
				for t in 10: g.step()
				expect(g.hit_at==10 and g.damage==16 and g.hits==1,"same contact")
				var frames=[15,12,18,18,24][k]
				expect(p.duration==9+frames,"actual duration")
				for t in stop.x:
					g.step()
					expect(g.recoil.age(p)==0,"freeze independent")
				var last_frame=-1
				for t in range(1,frames):
					g.step()
					expect(p.state=="heavy" and g.recoil.age(p)==t,"in recovery")
					var idx=r.frame(p,k)
					expect(idx>=last_frame and idx<p.move.poses.size(),"no backwards or missing pose")
					last_frame=idx
				expect(p.x==x and g.swings==1 and g.hits==1,"no drift or extra hit")
				key(KEY_J)
				g.step()
				expect(p.tick==0 and p.state=="heavy" and g.swings==2,"buffered punch on first actionable frame")
				expect(g.clock-g.hit_at==frames+stop.x,"next punch matches countdown")
	g.seq.mode=0
	g.seq.row=3
	g.mirrored=false
	g.reset()
	g.choose_stops(Vector2i(5,5))
	key(KEY_COMMA)
	key(KEY_H)
	key(KEY_J)
	for t in 10: g._physics_process(1.0/60)
	var p=g.fighters[0]
	expect(g.paused and g.layout=="recovery" and g.panel=="recovery","freeze and layout")
	for t in 15: key(KEY_N)
	expect(g.recoil.age(p)==10 and p.duration==33,"wait for slowest")
	for k in range(1,5):
		expect(r.frame(p,k)==[0,11,6,9,7][k],"distinct return drawings")
	var graphics=DisplayServer.get_name()!="headless"
	if graphics:
		await settle()
		var seen={}
		for v in g.views:
			var snap_image=v.get_texture().get_image().get_region(Rect2i(75,65,240,200))
			seen[hash(snap_image.get_data())]=true
		expect(seen.size()==4,"four rendered poses")
		await press("recovery2")
	else: g.activate("recovery2")
	expect(g.layout=="" and p.duration==27 and g.recoil.age(p)==10,"enlarge same frame")
	key(KEY_PERIOD)
	expect(r.style==3 and p.duration==27 and r.frame(p,3)==9,"same duration different rhythm")
	key(KEY_PERIOD)
	expect(r.style==4 and p.duration==33,"slow return")
	key(KEY_PERIOD)
	expect(r.style==0 and p.duration==24 and g.hits==1,"restore original timing")
	key(KEY_COMMA)
	for i in 2: key(KEY_N)
	expect(r.frame(p,1)==-1 and r.beat(p,1)=="可行动","early lane resting")
	key(KEY_H)
	g.activate("recovery1")
	key(KEY_J)
	expect(g.swings==2 and p.tick==0,"immediate punch after changing to ready lane")
	g.activate("recovery4")
	for action in ["ai1","distance2"]:
		g.activate("ai0")
		g.activate(action)
		key(KEY_J)
		for t in 12: g.step()
		p=g.fighters[0]
		expect(p.duration==24 and g.hits==0 and g.recoil.age(p)<0,"miss or guard keeps original timing")
	g.activate("distance1")
	g.activate("recovery_grid")
	g.repeat=true
	for t in 300: g.step()
	expect(g.hits>=7 and g.swings-g.hits<=1,"synchronized repeated punches")
	print("Recovery: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
